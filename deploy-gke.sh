#!/usr/bin/env bash
# =============================================================================
# deploy-gke.sh – End-to-end TempConv deployment to Google Kubernetes Engine
#
# WHAT THIS SCRIPT DOES (in order):
#   1. Validates prerequisites (gcloud, docker, kubectl, k6)
#   2. Sets GCP project and zone
#   3. Configures Docker to push to GCR
#   4. Builds and pushes the backend Docker image
#   5. Builds and pushes the frontend Docker image (compiles Flutter web inside Docker)
#   6. Creates the GKE cluster (e2-standard-2, 3 nodes, spot VMs for cost savings)
#   7. Gets cluster credentials (configures kubectl)
#   8. Substitutes PROJECT_ID in K8s manifests and applies them
#   9. Waits for all pods to be ready
#  10. Prints the frontend external IP and a test command
#
# USAGE:
#   ./deploy-gke.sh                    # Deploy everything
#   ./deploy-gke.sh --skip-build       # Skip Docker build (reuse existing images)
#   ./deploy-gke.sh --skip-cluster     # Skip cluster creation (update existing)
#   ./deploy-gke.sh --load-test        # Also run the k6 load test after deploy
#
# COST NOTE:
#   3× e2-standard-2 spot VMs ≈ $0.10/hour (~$2.40/day).
#   Delete with: gcloud container clusters delete tempconv-cluster --zone=us-central1-a
# =============================================================================

set -euo pipefail

# ── Colour helpers ────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

info()    { echo -e "${BLUE}ℹ${NC}  $*"; }
success() { echo -e "${GREEN}✅${NC} $*"; }
warn()    { echo -e "${YELLOW}⚠️${NC}  $*"; }
error()   { echo -e "${RED}❌${NC} $*" >&2; exit 1; }
step()    { echo -e "\n${BOLD}${CYAN}══ $* ══${NC}"; }

# ── Parse flags ───────────────────────────────────────────────────────────────
SKIP_BUILD=false
SKIP_CLUSTER=false
RUN_LOAD_TEST=false
for arg in "$@"; do
  case $arg in
    --skip-build)   SKIP_BUILD=true ;;
    --skip-cluster) SKIP_CLUSTER=true ;;
    --load-test)    RUN_LOAD_TEST=true ;;
    *) error "Unknown argument: $arg. Use --skip-build, --skip-cluster, --load-test" ;;
  esac
done

# ── Configuration ─────────────────────────────────────────────────────────────
PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
CLUSTER_NAME="tempconv-cluster"
ZONE="us-central1-a"
REGION="us-central1"
IMAGE_TAG="v1"
BACKEND_IMAGE="gcr.io/${PROJECT_ID}/tempconv-backend:${IMAGE_TAG}"
FRONTEND_IMAGE="gcr.io/${PROJECT_ID}/tempconv-frontend:${IMAGE_TAG}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
K8S_DIR="${SCRIPT_DIR}/k8s"

[[ -z "$PROJECT_ID" ]] && error "No GCP project set. Run: gcloud config set project YOUR_PROJECT_ID"

echo -e "${BOLD}"
cat << 'EOF'
   ______                     ______
  /_  __/__  ____ ___  ____  / ____/___  ____ _   __
   / / / _ \/ __ `__ \/ __ \/ /   / __ \/ __ \ | / /
  / / /  __/ / / / / / /_/ / /___/ /_/ / / / / |/ /
 /_/  \___/_/ /_/ /_/ .___/\____/\____/_/ /_/|___/
                    /_/
  GKE Deployment Script
EOF
echo -e "${NC}"

info "Project:  ${PROJECT_ID}"
info "Cluster:  ${CLUSTER_NAME}"
info "Zone:     ${ZONE}"
info "Images:   ${BACKEND_IMAGE}"
info "          ${FRONTEND_IMAGE}"

# ── Step 1: Prerequisites ─────────────────────────────────────────────────────
step "Checking prerequisites"
for cmd in gcloud docker kubectl; do
  command -v "$cmd" &>/dev/null || error "$cmd is not installed"
  success "$cmd found"
done
if $RUN_LOAD_TEST; then
  command -v k6 &>/dev/null || warn "k6 not found – install from https://k6.io/docs/getting-started/installation/"
fi

# ── Step 2: Configure GCR auth ───────────────────────────────────────────────
step "Configuring Docker for GCR"
gcloud auth configure-docker --quiet
success "Docker configured to push to gcr.io"

# ── Step 3: Build & push images ──────────────────────────────────────────────
if ! $SKIP_BUILD; then
  step "Building backend Docker image"
  docker build \
    --platform linux/amd64 \
    -t "${BACKEND_IMAGE}" \
    "${SCRIPT_DIR}/backend"
  success "Backend image built"

  step "Pushing backend image to GCR"
  docker push "${BACKEND_IMAGE}"
  success "Backend image pushed: ${BACKEND_IMAGE}"

  step "Building frontend Docker image (Flutter web build inside Docker – ~5 min)"
  # We pass the grpc-web proxy path as build-args.
  # At runtime, Flutter web talks to its own nginx which proxies /grpc/* → Envoy.
  # So BACKEND_HOST is the nginx container itself (localhost) and we route via /grpc path.
  # BUT: Flutter web uses XHR, so the actual host is the LoadBalancer IP.
  # We use relative URLs by setting BACKEND_HOST to empty and BACKEND_PORT to 80,
  # so the Flutter grpc-web calls go to the same origin (nginx forwards them).
  docker build \
    --platform linux/amd64 \
    --build-arg BACKEND_HOST="" \
    --build-arg BACKEND_PORT="80" \
    -t "${FRONTEND_IMAGE}" \
    "${SCRIPT_DIR}/frontend"
  success "Frontend image built"

  step "Pushing frontend image to GCR"
  docker push "${FRONTEND_IMAGE}"
  success "Frontend image pushed: ${FRONTEND_IMAGE}"
else
  warn "Skipping Docker build (--skip-build)"
fi

# ── Step 4: Create GKE cluster ───────────────────────────────────────────────
if ! $SKIP_CLUSTER; then
  step "Creating GKE cluster: ${CLUSTER_NAME}"
  
  if gcloud container clusters list --zone="${ZONE}" --filter="name=${CLUSTER_NAME}" --format="value(name)" 2>/dev/null | grep -q "${CLUSTER_NAME}"; then
    warn "Cluster '${CLUSTER_NAME}' already exists – skipping creation"
  else
    gcloud container clusters create "${CLUSTER_NAME}" \
      --project="${PROJECT_ID}" \
      --zone="${ZONE}" \
      --num-nodes=3 \
      --machine-type="e2-standard-2" \
      --spot \
      --enable-autoscaling \
      --min-nodes=1 \
      --max-nodes=5 \
      --disk-size=20GB \
      --disk-type=pd-standard \
      --no-enable-basic-auth \
      --release-channel=regular \
      --workload-pool="${PROJECT_ID}.svc.id.goog" \
      --quiet
    success "GKE cluster created: ${CLUSTER_NAME}"
  fi
else
  warn "Skipping cluster creation (--skip-cluster)"
fi

# ── Step 5: Get cluster credentials ──────────────────────────────────────────
step "Fetching cluster credentials"
gcloud container clusters get-credentials "${CLUSTER_NAME}" \
  --zone="${ZONE}" \
  --project="${PROJECT_ID}"
success "kubectl configured for cluster: ${CLUSTER_NAME}"

# Verify connection
kubectl cluster-info --request-timeout=10s
success "kubectl connected to cluster"

# ── Step 6: Apply Kubernetes manifests ───────────────────────────────────────
step "Applying Kubernetes manifests"

# Substitute PROJECT_ID placeholder in manifests and apply
for manifest in \
  backend-deployment.yaml \
  backend-service.yaml \
  grpcweb-proxy.yaml \
  frontend-deployment.yaml \
  frontend-service.yaml \
  hpa.yaml; do
  
  manifest_path="${K8S_DIR}/${manifest}"
  [[ -f "$manifest_path" ]] || { warn "Missing manifest: ${manifest}"; continue; }
  
  info "Applying ${manifest}…"
  sed "s/PROJECT_ID/${PROJECT_ID}/g" "${manifest_path}" | kubectl apply -f -
done

success "All manifests applied"

# ── Step 7: Wait for deployments ─────────────────────────────────────────────
step "Waiting for deployments to be ready"

deployments=("tempconv-backend" "grpcweb-proxy" "tempconv-frontend")
for deploy in "${deployments[@]}"; do
  info "Waiting for ${deploy}…"
  kubectl rollout status deployment/"${deploy}" --timeout=300s
  success "${deploy} is ready"
done

# ── Step 8: Get external IP ───────────────────────────────────────────────────
step "Getting frontend external IP"

echo -n "Waiting for LoadBalancer IP"
EXTERNAL_IP=""
for i in $(seq 1 60); do
  EXTERNAL_IP=$(kubectl get svc tempconv-frontend \
    -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)
  [[ -n "$EXTERNAL_IP" ]] && break
  echo -n "."
  sleep 5
done
echo ""

if [[ -z "$EXTERNAL_IP" ]]; then
  warn "External IP not yet assigned. Run: kubectl get svc tempconv-frontend"
else
  success "Frontend available at: http://${EXTERNAL_IP}"
fi

# ── Step 9: Print pod status ──────────────────────────────────────────────────
step "Cluster status"
kubectl get pods -o wide
echo ""
kubectl get services
echo ""
kubectl get hpa

# ── Step 10: Optional load test ──────────────────────────────────────────────
if $RUN_LOAD_TEST && command -v k6 &>/dev/null && [[ -n "$EXTERNAL_IP" ]]; then
  step "Running k6 load test against ${EXTERNAL_IP}:50051"
  # The backend gets a ClusterIP service for internal access.
  # For the load test, we use the backend via the grpcweb-proxy for external access.
  # NOTE: Direct gRPC load test needs NodePort or port-forward.
  warn "Load test requires direct gRPC access to the backend."
  warn "Setting up port-forward to backend for load test…"
  
  BACKEND_POD=$(kubectl get pod -l app=tempconv-backend -o name | head -1)
  kubectl port-forward "${BACKEND_POD}" 50051:50051 &
  PF_PID=$!
  sleep 3
  
  k6 run \
    --env BACKEND_IP=localhost \
    --env BACKEND_PORT=50051 \
    "${SCRIPT_DIR}/load-tests/k6-script.js" || true
  
  kill $PF_PID 2>/dev/null || true
fi

# ── Summary ───────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}${GREEN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}${GREEN}║           🎉 DEPLOYMENT COMPLETE! 🎉                    ║${NC}"
echo -e "${BOLD}${GREEN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "  ${CYAN}Frontend URL:${NC}  http://${EXTERNAL_IP:-<pending>}"
echo ""
echo -e "  ${CYAN}Useful commands:${NC}"
echo -e "    kubectl get pods -w                    # watch pod status"
echo -e "    kubectl get hpa -w                     # watch autoscaler"
echo -e "    kubectl logs -l app=tempconv-backend   # backend logs"
echo -e "    kubectl logs -l app=grpcweb-proxy      # Envoy proxy logs"
echo ""
echo -e "  ${CYAN}Load test:${NC}"
echo -e "    k6 run --env BACKEND_IP=${EXTERNAL_IP:-<EXTERNAL_IP>} load-tests/k6-script.js"
echo ""
echo -e "  ${CYAN}Teardown (to avoid charges):${NC}"
echo -e "    gcloud container clusters delete ${CLUSTER_NAME} --zone=${ZONE} --project=${PROJECT_ID}"
echo ""

# TempConv — Temperature Conversion Service with gRPC + Kubernetes

> **Homework assignment:** Cloud-native, scalable gRPC microservice deployed on GKE.

---

## 📐 Architecture

```
Internet
   │
   ▼
[GCP LoadBalancer]  ←── frontend-service (LoadBalancer)
   │
   ▼
[tempconv-frontend Pods]  (nginx, 2 replicas)
   │    (Flutter web app, compiled with BACKEND_HOST baked in)
   │    (communicates via gRPC-web → grpc-web proxy → backend)
   │
   ▼ (ClusterIP: tempconv-backend:50051)
[tempconv-backend Pods]  (Go gRPC server, 3–20 replicas via HPA)
   │
   ▼
[HPA]  (scales based on CPU > 70% or memory > 80%)
```

## 🛠️ Tech Stack

| Layer | Technology |
|---|---|
| Backend | Go 1.22 + gRPC + Protocol Buffers |
| Frontend | Flutter 3.x Web (compiled to WebAssembly/JS) |
| Container | Docker (multi-stage, linux/amd64) |
| Orchestration | Kubernetes (GKE) |
| Load Testing | k6 with gRPC support |
| Protocol | Protocol Buffers 3 (protoc 3.21) |

## 📁 Project Structure

```
tempconv-grpc/
├── proto/
│   └── tempconv.proto          # Service contract (source of truth)
├── backend/
│   ├── main.go                 # gRPC server, graceful shutdown
│   ├── handlers.go             # 6 conversion methods + health check
│   ├── proto/                  # Generated Go protobuf code
│   ├── go.mod / go.sum
│   └── Dockerfile
├── frontend/
│   ├── lib/
│   │   ├── main.dart           # App entry point, theme
│   │   ├── generated/          # Generated Dart protobuf code
│   │   ├── services/
│   │   │   └── grpc_service.dart   # Singleton gRPC-web client
│   │   └── screens/
│   │       └── conversion_screen.dart  # Main UI
│   ├── nginx.conf              # nginx for serving Flutter web
│   ├── pubspec.yaml
│   └── Dockerfile
├── k8s/
│   ├── backend-deployment.yaml
│   ├── backend-service.yaml    # ClusterIP (internal only)
│   ├── frontend-deployment.yaml
│   ├── frontend-service.yaml   # LoadBalancer (public)
│   ├── hpa.yaml                # Auto-scale: 3–20 backend pods
│   └── ingress.yaml            # Optional: custom domain + HTTPS
├── load-tests/
│   └── k6-script.js            # 200-VU gRPC load test
└── docker-compose.yml          # Local dev
```

## 🚀 Quick Start (Local)

### Prerequisites
- Go 1.22+, Flutter 3.x, Docker, protoc, grpcurl

### 1. Generate protobuf code

```bash
# Go
export PATH=$PATH:$(go env GOPATH)/bin
cd tempconv-grpc
protoc --go_out=./backend/proto --go_opt=paths=source_relative \
       --go-grpc_out=./backend/proto --go-grpc_opt=paths=source_relative \
       --proto_path=./proto proto/tempconv.proto

# Dart (needs protoc_plugin 21.1.2)
dart pub global activate protoc_plugin 21.1.2
export PATH=$PATH:$HOME/.pub-cache/bin
protoc --dart_out=grpc:./frontend/lib/generated \
       --proto_path=./proto proto/tempconv.proto
```

### 2. Run with Docker Compose

```bash
docker-compose up --build
# Frontend: http://localhost:8082
# Backend health: http://localhost:8081/health
# gRPC: localhost:50051
```

### 3. Test the backend

```bash
# Check service health
curl http://localhost:8081/health

# Convert 100°C to Fahrenheit (expect 212°F)
grpcurl -plaintext -d '{"temperature": 100}' \
  localhost:50051 tempconv.TempConverter/CelsiusToFahrenheit

# Convert 32°F to Celsius (expect 0°C)
grpcurl -plaintext -d '{"temperature": 32}' \
  localhost:50051 tempconv.TempConverter/FahrenheitToCelsius

# Try negative Kelvin (expect error)
grpcurl -plaintext -d '{"temperature": -1}' \
  localhost:50051 tempconv.TempConverter/KelvinToCelsius
```

## ☁️ Deploy to GKE

### 1. Set environment variables

```bash
export PROJECT_ID=your-gcp-project-id
export REGION=us-central1
export ZONE=$REGION-a
```

### 2. Build and push images

```bash
gcloud auth configure-docker

# Backend
docker build --platform linux/amd64 -t gcr.io/$PROJECT_ID/tempconv-backend:v1 ./backend
docker push gcr.io/$PROJECT_ID/tempconv-backend:v1

# Frontend (bake backend URL for gRPC-web proxy)
docker build --platform linux/amd64 \
  --build-arg BACKEND_HOST=<grpcweb-proxy-ip> \
  --build-arg BACKEND_PORT=8080 \
  -t gcr.io/$PROJECT_ID/tempconv-frontend:v1 ./frontend
docker push gcr.io/$PROJECT_ID/tempconv-frontend:v1
```

### 3. Create GKE cluster

```bash
gcloud container clusters create tempconv-cluster \
  --zone=$ZONE \
  --num-nodes=3 \
  --machine-type=e2-medium \
  --enable-autoscaling --min-nodes=2 --max-nodes=10 \
  --enable-autorepair --enable-autoupgrade \
  --disk-size=20

gcloud container clusters get-credentials tempconv-cluster --zone=$ZONE
kubectl cluster-info
```

### 4. Deploy Kubernetes manifests

```bash
# Replace PROJECT_ID placeholder
sed -i "s/PROJECT_ID/$PROJECT_ID/g" k8s/*.yaml

# Apply all manifests
kubectl apply -f k8s/

# Watch rollout
kubectl rollout status deployment/tempconv-backend
kubectl rollout status deployment/tempconv-frontend

# Get public IP (takes ~2 min)
kubectl get service tempconv-frontend
```

### 5. Verify

```bash
export FRONTEND_URL=$(kubectl get svc tempconv-frontend \
  -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
curl http://$FRONTEND_URL/health
# Open http://$FRONTEND_URL in browser
```

## 📊 Load Testing

```bash
export BACKEND_IP=$(kubectl get svc tempconv-backend \
  -o jsonpath='{.spec.clusterIP}')
# (or use kubectl port-forward for external access)
kubectl port-forward svc/tempconv-backend 50051:50051 &

k6 run --env BACKEND_IP=localhost load-tests/k6-script.js

# Watch HPA in another terminal
watch kubectl get hpa
watch kubectl get pods -l app=tempconv-backend
```

### Expected results

| Metric | Target | Description |
|---|---|---|
| p95 latency | < 500 ms | 95th percentile gRPC response |
| p99 latency | < 1000 ms | 99th percentile gRPC response |
| Error rate | < 1% | gRPC status != OK |
| Pod scale | 3 → 20 | HPA response to 200 VU load |

## 🐛 Troubleshooting

| Symptom | Fix |
|---|---|
| `ImagePullBackOff` | `gcloud auth configure-docker` and re-push |
| Pods pending | `kubectl describe pod <name>` → check resource limits |
| Frontend can't reach backend | Check grpc-web proxy configuration |
| HPA not scaling | `kubectl get deployment metrics-server -n kube-system` |
| 0 endpoints on backend | Wait for readinessProbe to pass (~10s) |

## 🗑️ Cleanup

```bash
kubectl delete -f k8s/
# Wait for LB to release (important – orphaned LBs cost money!)
kubectl get services

gcloud container clusters delete tempconv-cluster --zone=$ZONE
gcloud container images delete gcr.io/$PROJECT_ID/tempconv-backend:v1
gcloud container images delete gcr.io/$PROJECT_ID/tempconv-frontend:v1
```

## 💰 Cost Estimate

| Resource | Monthly cost |
|---|---|
| 3× e2-medium nodes | ~$75 |
| LoadBalancer | ~$18 |
| Container Registry | ~$0.10/GB |
| Network egress | Varies |
| **Total (approx.)** | **~$95–120/month** |

> **Tip for homework/testing:** Use `e2-micro` preemptible nodes to cut costs by ~70%.

## 🔄 Conversion Formulas

| Conversion | Formula |
|---|---|
| Celsius → Fahrenheit | `(C × 9/5) + 32` |
| Fahrenheit → Celsius | `(F − 32) × 5/9` |
| Celsius → Kelvin | `C + 273.15` |
| Kelvin → Celsius | `K − 273.15` |
| Fahrenheit → Kelvin | `(F − 32) × 5/9 + 273.15` |
| Kelvin → Fahrenheit | `(K − 273.15) × 9/5 + 32` |

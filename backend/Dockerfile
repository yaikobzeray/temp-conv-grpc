# ---------------------------------------------------------------
# Stage 1: Build
# Use the full Go image so we have build tools.
# We target linux/amd64 to match GKE node architecture.
# ---------------------------------------------------------------
FROM --platform=linux/amd64 golang:1.22-alpine AS builder

# Install git (needed for go mod download of some deps)
RUN apk add --no-cache git

WORKDIR /build

# Copy dependency manifests first so Docker can cache this layer
# separately from source changes (speeds up iterative builds).
COPY go.mod go.sum ./
RUN go mod download

# Copy the rest of the source
COPY . .

# Build a statically-linked binary with:
#   CGO_ENABLED=0    → no C runtime dependency (works in scratch/alpine)
#   -ldflags "-s -w" → strip debug symbols (smaller binary)
#   -trimpath        → remove local FS paths from binary (security)
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
    go build -ldflags="-s -w" -trimpath -o /tempconv-server .

# ---------------------------------------------------------------
# Stage 2: Runtime (minimal Alpine)
# Alpine gives us:
#   • A shell for debugging (easier for homework than scratch)
#   • ca-certificates (needed for TLS in production)
#   • Non-root user for security
# Final image size: ~15 MB vs ~300+ MB for the Go build image.
# ---------------------------------------------------------------
FROM --platform=linux/amd64 alpine:3.20

# ca-certificates lets the server make outbound TLS calls if ever needed
RUN apk add --no-cache ca-certificates tzdata && \
    addgroup -S appgroup && adduser -S appuser -G appgroup

WORKDIR /app
COPY --from=builder /tempconv-server .

# Run as non-root user (security best practice)
USER appuser

# gRPC port
EXPOSE 50051
# HTTP health-check port
EXPOSE 8080

# SIGTERM is sent by Kubernetes during rolling updates.
# Our main.go handles it for graceful shutdown.
ENTRYPOINT ["/app/tempconv-server"]

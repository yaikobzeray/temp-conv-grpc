// main.go – gRPC server entry point for TempConv.
//
// Architecture decisions:
//   - Port 50051: gRPC convention (industry standard)
//   - Port 8080:  HTTP health-check endpoint for Kubernetes probes.
//     K8s kubelet cannot speak gRPC natively (without extra config),
//     so we expose a plain HTTP /health route alongside our gRPC port.
//   - Graceful shutdown: we wait for in-flight RPCs to finish before
//     exiting so no request is abruptly dropped during pod termination.
package main

import (
	"context"
	"log"
	"net"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	pb "tempconv-backend/proto"

	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/reflection"
	"google.golang.org/grpc/status"
)

const (
	grpcPort = ":50051"
	httpPort = ":8080"
)

func main() {
	// ----------------------------------------------------------------
	// 1. Start gRPC server
	// ----------------------------------------------------------------
	lis, err := net.Listen("tcp", grpcPort)
	if err != nil {
		log.Fatalf("failed to listen on %s: %v", grpcPort, err)
	}

	// Recovery interceptor: catches panics in any RPC handler and
	// returns a gRPC INTERNAL error instead of crashing the process.
	grpcServer := grpc.NewServer(
		grpc.ChainUnaryInterceptor(recoveryInterceptor),
	)

	// Register our temperature conversion service.
	pb.RegisterTempConverterServer(grpcServer, &server{})

	// Register reflection so tools like grpcurl can discover our API
	// without needing the .proto file at hand.
	reflection.Register(grpcServer)

	go func() {
		log.Printf("gRPC server listening on %s", grpcPort)
		if err := grpcServer.Serve(lis); err != nil {
			log.Fatalf("gRPC server error: %v", err)
		}
	}()

	// ----------------------------------------------------------------
	// 2. Start HTTP server for health checks
	// ----------------------------------------------------------------
	mux := http.NewServeMux()

	// /health – checked by K8s readiness and liveness probes.
	// Returns 200 + JSON body when the service is ready.
	mux.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte(`{"status":"SERVING","version":"1.0.0"}`))
	})

	// /ready – separate readiness probe (same logic here, but could
	// check downstream dependencies in a real-world scenario).
	mux.HandleFunc("/ready", func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("OK"))
	})

	httpServer := &http.Server{
		Addr:         httpPort,
		Handler:      mux,
		ReadTimeout:  5 * time.Second,
		WriteTimeout: 10 * time.Second,
	}

	go func() {
		log.Printf("HTTP health server listening on %s", httpPort)
		if err := httpServer.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			log.Fatalf("HTTP server error: %v", err)
		}
	}()

	// ----------------------------------------------------------------
	// 3. Graceful shutdown on SIGTERM / SIGINT
	// ----------------------------------------------------------------
	// SIGTERM is sent by Kubernetes during pod termination.
	// SIGINT  is sent when you press Ctrl+C locally.
	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGTERM, syscall.SIGINT)
	sig := <-quit
	log.Printf("received signal %s – starting graceful shutdown", sig)

	// Give the HTTP server up to 10 s to finish ongoing requests.
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := httpServer.Shutdown(ctx); err != nil {
		log.Printf("HTTP server shutdown error: %v", err)
	}

	// GracefulStop waits until all current RPCs have finished.
	// K8s gives the pod 30 s by default (terminationGracePeriodSeconds)
	// before sending SIGKILL, so this is safe for short-lived RPCs.
	grpcServer.GracefulStop()
	log.Println("server shut down cleanly")
}

// recoveryInterceptor catches panics in gRPC handlers and converts
// them to an INTERNAL gRPC status error so the server keeps running.
func recoveryInterceptor(
	ctx context.Context,
	req interface{},
	info *grpc.UnaryServerInfo,
	handler grpc.UnaryHandler,
) (resp interface{}, err error) {
	defer func() {
		if r := recover(); r != nil {
			log.Printf("PANIC recovered in %s: %v", info.FullMethod, r)
			err = status.Errorf(codes.Internal, "internal server error")
		}
	}()
	return handler(ctx, req)
}

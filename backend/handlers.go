// handlers.go – gRPC service implementation for TempConv.
// This file contains all business logic: conversion formulas,
// input validation, error handling, and health-check responses.
package main

import (
	"context"
	"fmt"
	"log"
	"math"

	pb "tempconv-backend/proto"

	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/status"
)

// server implements the pb.TempConverterServer interface generated
// from tempconv.proto.
type server struct {
	pb.UnimplementedTempConverterServer
}

// ---------------------------------------------------------------
// Validation helpers
// ---------------------------------------------------------------

const (
	// Absolute zero in Kelvin – no temperature can go below this.
	absoluteZeroK = 0.0

	// Practical upper bound to catch obviously wrong inputs.
	// The surface of the Sun is ~5778 K; 1e9 K is more than enough.
	maxTempK = 1e9
)

// validateKelvin returns a gRPC error if k is physically impossible.
func validateKelvin(k float64) error {
	if k < absoluteZeroK {
		return status.Errorf(
			codes.InvalidArgument,
			"temperature %.4f K is below absolute zero (0 K)",
			k,
		)
	}
	if math.IsNaN(k) || math.IsInf(k, 0) {
		return status.Errorf(codes.InvalidArgument, "temperature must be a finite number")
	}
	if k > maxTempK {
		return status.Errorf(
			codes.InvalidArgument,
			"temperature %.4f K exceeds reasonable upper bound (%.0e K)",
			k, maxTempK,
		)
	}
	return nil
}

// validateInput checks a raw input value for NaN / Inf before any
// unit conversion has taken place.
func validateInput(t float64, unit string) error {
	if math.IsNaN(t) || math.IsInf(t, 0) {
		return status.Errorf(
			codes.InvalidArgument,
			"input temperature in %s must be a finite number", unit,
		)
	}
	return nil
}

// ---------------------------------------------------------------
// Celsius → Fahrenheit
// Formula: (C × 9/5) + 32
// ---------------------------------------------------------------

func (s *server) CelsiusToFahrenheit(
	ctx context.Context, req *pb.ConversionRequest,
) (*pb.ConversionResponse, error) {
	c := req.Temperature
	if err := validateInput(c, "Celsius"); err != nil {
		return nil, err
	}
	// Validate the equivalent Kelvin so absolute-zero is checked.
	if err := validateKelvin(c + 273.15); err != nil {
		return nil, err
	}

	f := (c * 9.0 / 5.0) + 32.0
	log.Printf("CtoF: %.4f°C → %.4f°F", c, f)
	return &pb.ConversionResponse{
		Temperature: f,
		FromUnit:    "Celsius",
		ToUnit:      "Fahrenheit",
		Formula:     fmt.Sprintf("(%.4f × 9/5) + 32 = %.4f °F", c, f),
	}, nil
}

// ---------------------------------------------------------------
// Celsius → Kelvin
// Formula: C + 273.15
// ---------------------------------------------------------------

func (s *server) CelsiusToKelvin(
	ctx context.Context, req *pb.ConversionRequest,
) (*pb.ConversionResponse, error) {
	c := req.Temperature
	if err := validateInput(c, "Celsius"); err != nil {
		return nil, err
	}
	k := c + 273.15
	if err := validateKelvin(k); err != nil {
		return nil, err
	}

	log.Printf("CtoK: %.4f°C → %.4f K", c, k)
	return &pb.ConversionResponse{
		Temperature: k,
		FromUnit:    "Celsius",
		ToUnit:      "Kelvin",
		Formula:     fmt.Sprintf("%.4f + 273.15 = %.4f K", c, k),
	}, nil
}

// ---------------------------------------------------------------
// Fahrenheit → Celsius
// Formula: (F − 32) × 5/9
// ---------------------------------------------------------------

func (s *server) FahrenheitToCelsius(
	ctx context.Context, req *pb.ConversionRequest,
) (*pb.ConversionResponse, error) {
	f := req.Temperature
	if err := validateInput(f, "Fahrenheit"); err != nil {
		return nil, err
	}
	// Absolute zero in Fahrenheit = −459.67 °F
	if f < -459.67 {
		return nil, status.Errorf(
			codes.InvalidArgument,
			"%.4f °F is below absolute zero (−459.67 °F)", f,
		)
	}

	c := (f - 32.0) * 5.0 / 9.0
	log.Printf("FtoC: %.4f°F → %.4f°C", f, c)
	return &pb.ConversionResponse{
		Temperature: c,
		FromUnit:    "Fahrenheit",
		ToUnit:      "Celsius",
		Formula:     fmt.Sprintf("(%.4f − 32) × 5/9 = %.4f °C", f, c),
	}, nil
}

// ---------------------------------------------------------------
// Fahrenheit → Kelvin
// Formula: (F − 32) × 5/9 + 273.15
// ---------------------------------------------------------------

func (s *server) FahrenheitToKelvin(
	ctx context.Context, req *pb.ConversionRequest,
) (*pb.ConversionResponse, error) {
	f := req.Temperature
	if err := validateInput(f, "Fahrenheit"); err != nil {
		return nil, err
	}
	if f < -459.67 {
		return nil, status.Errorf(
			codes.InvalidArgument,
			"%.4f °F is below absolute zero (−459.67 °F)", f,
		)
	}

	k := (f-32.0)*5.0/9.0 + 273.15
	log.Printf("FtoK: %.4f°F → %.4f K", f, k)
	return &pb.ConversionResponse{
		Temperature: k,
		FromUnit:    "Fahrenheit",
		ToUnit:      "Kelvin",
		Formula:     fmt.Sprintf("(%.4f − 32) × 5/9 + 273.15 = %.4f K", f, k),
	}, nil
}

// ---------------------------------------------------------------
// Kelvin → Celsius
// Formula: K − 273.15
// ---------------------------------------------------------------

func (s *server) KelvinToCelsius(
	ctx context.Context, req *pb.ConversionRequest,
) (*pb.ConversionResponse, error) {
	k := req.Temperature
	if err := validateInput(k, "Kelvin"); err != nil {
		return nil, err
	}
	if err := validateKelvin(k); err != nil {
		return nil, err
	}

	c := k - 273.15
	log.Printf("KtoC: %.4f K → %.4f°C", k, c)
	return &pb.ConversionResponse{
		Temperature: c,
		FromUnit:    "Kelvin",
		ToUnit:      "Celsius",
		Formula:     fmt.Sprintf("%.4f − 273.15 = %.4f °C", k, c),
	}, nil
}

// ---------------------------------------------------------------
// Kelvin → Fahrenheit
// Formula: (K − 273.15) × 9/5 + 32
// ---------------------------------------------------------------

func (s *server) KelvinToFahrenheit(
	ctx context.Context, req *pb.ConversionRequest,
) (*pb.ConversionResponse, error) {
	k := req.Temperature
	if err := validateInput(k, "Kelvin"); err != nil {
		return nil, err
	}
	if err := validateKelvin(k); err != nil {
		return nil, err
	}

	f := (k-273.15)*9.0/5.0 + 32.0
	log.Printf("KtoF: %.4f K → %.4f°F", k, f)
	return &pb.ConversionResponse{
		Temperature: f,
		FromUnit:    "Kelvin",
		ToUnit:      "Fahrenheit",
		Formula:     fmt.Sprintf("(%.4f − 273.15) × 9/5 + 32 = %.4f °F", k, f),
	}, nil
}

// ---------------------------------------------------------------
// Health check – used by Kubernetes liveness and readiness probes
// ---------------------------------------------------------------

func (s *server) Check(
	ctx context.Context, req *pb.HealthCheckRequest,
) (*pb.HealthCheckResponse, error) {
	return &pb.HealthCheckResponse{
		Status:  "SERVING",
		Version: "1.0.0",
	}, nil
}

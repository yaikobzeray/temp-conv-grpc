//
//  Generated code. Do not modify.
//  source: tempconv.proto
//
// @dart = 2.12

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_final_fields
// ignore_for_file: unnecessary_import, unnecessary_this, unused_import

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:grpc/service_api.dart' as $grpc;
import 'package:protobuf/protobuf.dart' as $pb;

import 'tempconv.pb.dart' as $0;

export 'tempconv.pb.dart';

@$pb.GrpcServiceName('tempconv.TempConverter')
class TempConverterClient extends $grpc.Client {
  static final _$celsiusToFahrenheit = $grpc.ClientMethod<$0.ConversionRequest, $0.ConversionResponse>(
      '/tempconv.TempConverter/CelsiusToFahrenheit',
      ($0.ConversionRequest value) => value.writeToBuffer(),
      ($core.List<$core.int> value) => $0.ConversionResponse.fromBuffer(value));
  static final _$celsiusToKelvin = $grpc.ClientMethod<$0.ConversionRequest, $0.ConversionResponse>(
      '/tempconv.TempConverter/CelsiusToKelvin',
      ($0.ConversionRequest value) => value.writeToBuffer(),
      ($core.List<$core.int> value) => $0.ConversionResponse.fromBuffer(value));
  static final _$fahrenheitToCelsius = $grpc.ClientMethod<$0.ConversionRequest, $0.ConversionResponse>(
      '/tempconv.TempConverter/FahrenheitToCelsius',
      ($0.ConversionRequest value) => value.writeToBuffer(),
      ($core.List<$core.int> value) => $0.ConversionResponse.fromBuffer(value));
  static final _$fahrenheitToKelvin = $grpc.ClientMethod<$0.ConversionRequest, $0.ConversionResponse>(
      '/tempconv.TempConverter/FahrenheitToKelvin',
      ($0.ConversionRequest value) => value.writeToBuffer(),
      ($core.List<$core.int> value) => $0.ConversionResponse.fromBuffer(value));
  static final _$kelvinToCelsius = $grpc.ClientMethod<$0.ConversionRequest, $0.ConversionResponse>(
      '/tempconv.TempConverter/KelvinToCelsius',
      ($0.ConversionRequest value) => value.writeToBuffer(),
      ($core.List<$core.int> value) => $0.ConversionResponse.fromBuffer(value));
  static final _$kelvinToFahrenheit = $grpc.ClientMethod<$0.ConversionRequest, $0.ConversionResponse>(
      '/tempconv.TempConverter/KelvinToFahrenheit',
      ($0.ConversionRequest value) => value.writeToBuffer(),
      ($core.List<$core.int> value) => $0.ConversionResponse.fromBuffer(value));
  static final _$check = $grpc.ClientMethod<$0.HealthCheckRequest, $0.HealthCheckResponse>(
      '/tempconv.TempConverter/Check',
      ($0.HealthCheckRequest value) => value.writeToBuffer(),
      ($core.List<$core.int> value) => $0.HealthCheckResponse.fromBuffer(value));

  TempConverterClient($grpc.ClientChannel channel,
      {$grpc.CallOptions? options,
      $core.Iterable<$grpc.ClientInterceptor>? interceptors})
      : super(channel, options: options,
        interceptors: interceptors);

  $grpc.ResponseFuture<$0.ConversionResponse> celsiusToFahrenheit($0.ConversionRequest request, {$grpc.CallOptions? options}) {
    return $createUnaryCall(_$celsiusToFahrenheit, request, options: options);
  }

  $grpc.ResponseFuture<$0.ConversionResponse> celsiusToKelvin($0.ConversionRequest request, {$grpc.CallOptions? options}) {
    return $createUnaryCall(_$celsiusToKelvin, request, options: options);
  }

  $grpc.ResponseFuture<$0.ConversionResponse> fahrenheitToCelsius($0.ConversionRequest request, {$grpc.CallOptions? options}) {
    return $createUnaryCall(_$fahrenheitToCelsius, request, options: options);
  }

  $grpc.ResponseFuture<$0.ConversionResponse> fahrenheitToKelvin($0.ConversionRequest request, {$grpc.CallOptions? options}) {
    return $createUnaryCall(_$fahrenheitToKelvin, request, options: options);
  }

  $grpc.ResponseFuture<$0.ConversionResponse> kelvinToCelsius($0.ConversionRequest request, {$grpc.CallOptions? options}) {
    return $createUnaryCall(_$kelvinToCelsius, request, options: options);
  }

  $grpc.ResponseFuture<$0.ConversionResponse> kelvinToFahrenheit($0.ConversionRequest request, {$grpc.CallOptions? options}) {
    return $createUnaryCall(_$kelvinToFahrenheit, request, options: options);
  }

  $grpc.ResponseFuture<$0.HealthCheckResponse> check($0.HealthCheckRequest request, {$grpc.CallOptions? options}) {
    return $createUnaryCall(_$check, request, options: options);
  }
}

@$pb.GrpcServiceName('tempconv.TempConverter')
abstract class TempConverterServiceBase extends $grpc.Service {
  $core.String get $name => 'tempconv.TempConverter';

  TempConverterServiceBase() {
    $addMethod($grpc.ServiceMethod<$0.ConversionRequest, $0.ConversionResponse>(
        'CelsiusToFahrenheit',
        celsiusToFahrenheit_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ConversionRequest.fromBuffer(value),
        ($0.ConversionResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ConversionRequest, $0.ConversionResponse>(
        'CelsiusToKelvin',
        celsiusToKelvin_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ConversionRequest.fromBuffer(value),
        ($0.ConversionResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ConversionRequest, $0.ConversionResponse>(
        'FahrenheitToCelsius',
        fahrenheitToCelsius_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ConversionRequest.fromBuffer(value),
        ($0.ConversionResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ConversionRequest, $0.ConversionResponse>(
        'FahrenheitToKelvin',
        fahrenheitToKelvin_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ConversionRequest.fromBuffer(value),
        ($0.ConversionResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ConversionRequest, $0.ConversionResponse>(
        'KelvinToCelsius',
        kelvinToCelsius_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ConversionRequest.fromBuffer(value),
        ($0.ConversionResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ConversionRequest, $0.ConversionResponse>(
        'KelvinToFahrenheit',
        kelvinToFahrenheit_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ConversionRequest.fromBuffer(value),
        ($0.ConversionResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.HealthCheckRequest, $0.HealthCheckResponse>(
        'Check',
        check_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.HealthCheckRequest.fromBuffer(value),
        ($0.HealthCheckResponse value) => value.writeToBuffer()));
  }

  $async.Future<$0.ConversionResponse> celsiusToFahrenheit_Pre($grpc.ServiceCall call, $async.Future<$0.ConversionRequest> request) async {
    return celsiusToFahrenheit(call, await request);
  }

  $async.Future<$0.ConversionResponse> celsiusToKelvin_Pre($grpc.ServiceCall call, $async.Future<$0.ConversionRequest> request) async {
    return celsiusToKelvin(call, await request);
  }

  $async.Future<$0.ConversionResponse> fahrenheitToCelsius_Pre($grpc.ServiceCall call, $async.Future<$0.ConversionRequest> request) async {
    return fahrenheitToCelsius(call, await request);
  }

  $async.Future<$0.ConversionResponse> fahrenheitToKelvin_Pre($grpc.ServiceCall call, $async.Future<$0.ConversionRequest> request) async {
    return fahrenheitToKelvin(call, await request);
  }

  $async.Future<$0.ConversionResponse> kelvinToCelsius_Pre($grpc.ServiceCall call, $async.Future<$0.ConversionRequest> request) async {
    return kelvinToCelsius(call, await request);
  }

  $async.Future<$0.ConversionResponse> kelvinToFahrenheit_Pre($grpc.ServiceCall call, $async.Future<$0.ConversionRequest> request) async {
    return kelvinToFahrenheit(call, await request);
  }

  $async.Future<$0.HealthCheckResponse> check_Pre($grpc.ServiceCall call, $async.Future<$0.HealthCheckRequest> request) async {
    return check(call, await request);
  }

  $async.Future<$0.ConversionResponse> celsiusToFahrenheit($grpc.ServiceCall call, $0.ConversionRequest request);
  $async.Future<$0.ConversionResponse> celsiusToKelvin($grpc.ServiceCall call, $0.ConversionRequest request);
  $async.Future<$0.ConversionResponse> fahrenheitToCelsius($grpc.ServiceCall call, $0.ConversionRequest request);
  $async.Future<$0.ConversionResponse> fahrenheitToKelvin($grpc.ServiceCall call, $0.ConversionRequest request);
  $async.Future<$0.ConversionResponse> kelvinToCelsius($grpc.ServiceCall call, $0.ConversionRequest request);
  $async.Future<$0.ConversionResponse> kelvinToFahrenheit($grpc.ServiceCall call, $0.ConversionRequest request);
  $async.Future<$0.HealthCheckResponse> check($grpc.ServiceCall call, $0.HealthCheckRequest request);
}

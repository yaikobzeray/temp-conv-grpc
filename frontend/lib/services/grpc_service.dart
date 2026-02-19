// grpc_service.dart – Singleton gRPC client for TempConv backend.
//
// Design decisions:
//   • Singleton: We create one gRPC channel per session. Creating a
//     new channel on every call would be expensive (TLS handshake,
//     connection setup). The singleton is constructed once and reused.
//   • Web transport: Flutter Web cannot use raw TCP sockets, so the
//     grpc package automatically uses grpc-web (HTTP/1.1) when compiled
//     for web. This requires a grpc-web proxy (Envoy / nginx) in front
//     of the Go backend. For local dev we run grpcwebproxy.
//   • Backend URL: Supplied as an environment variable so the same
//     Docker image works in dev, staging, and production without rebuild.

import 'package:grpc/grpc_web.dart';
import '../generated/tempconv.pbgrpc.dart';

class GrpcService {
  // ── Singleton boilerplate ─────────────────────────────────────────
  static final GrpcService _instance = GrpcService._internal();
  factory GrpcService() => _instance;
  GrpcService._internal() {
    _init();
  }

  // ── Channel & stub ───────────────────────────────────────────────
  late GrpcWebClientChannel _channel;
  late TempConverterClient _client;

  /// Backend host/port injected at build time via --dart-define.
  /// Defaults to localhost:8090 (the grpc-web proxy port for local dev).
  static const String _backendHost =
      String.fromEnvironment('BACKEND_HOST', defaultValue: 'localhost');
  static const int _backendPort =
      int.fromEnvironment('BACKEND_PORT', defaultValue: 8090);

  void _init() {
    // If _backendHost is empty, we use a relative URL '/grpc'.
    // The frontend nginx is configured to proxy /grpc/* to the Envoy proxy.
    // This allows the app to work on any domain/IP without re-compilation.
    final uri = _backendHost.isEmpty
        ? Uri.parse('/grpc')
        : Uri(
            scheme: 'http',
            host: _backendHost,
            port: _backendPort,
          );

    _channel = GrpcWebClientChannel.xhr(uri);
    _client = TempConverterClient(
      _channel,
      options: CallOptions(timeout: const Duration(seconds: 5)),
    );
  }

  // ── Helper – wraps a gRPC call and surfaces a friendly error ─────
  Future<ConversionResponse> _call(
    Future<ConversionResponse> Function() fn,
  ) async {
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        return await fn();
      } on GrpcError catch (e) {
        if (attempt == 3 || e.code == StatusCode.invalidArgument) {
          rethrow;
        }
        await Future.delayed(Duration(milliseconds: 300 * attempt));
      }
    }
    // ignore: prefer_const_constructors
    throw GrpcError.internal('Max retries exceeded');
  }

  // ── 6 conversion methods ─────────────────────────────────────────

  Future<ConversionResponse> celsiusToFahrenheit(double temp) =>
      _call(() => _client.celsiusToFahrenheit(
            ConversionRequest()..temperature = temp,
          ));

  Future<ConversionResponse> celsiusToKelvin(double temp) =>
      _call(() => _client.celsiusToKelvin(
            ConversionRequest()..temperature = temp,
          ));

  Future<ConversionResponse> fahrenheitToCelsius(double temp) =>
      _call(() => _client.fahrenheitToCelsius(
            ConversionRequest()..temperature = temp,
          ));

  Future<ConversionResponse> fahrenheitToKelvin(double temp) =>
      _call(() => _client.fahrenheitToKelvin(
            ConversionRequest()..temperature = temp,
          ));

  Future<ConversionResponse> kelvinToCelsius(double temp) =>
      _call(() => _client.kelvinToCelsius(
            ConversionRequest()..temperature = temp,
          ));

  Future<ConversionResponse> kelvinToFahrenheit(double temp) =>
      _call(() => _client.kelvinToFahrenheit(
            ConversionRequest()..temperature = temp,
          ));

  /// Health check – can be polled to detect backend connectivity.
  Future<bool> isHealthy() async {
    try {
      final resp = await _client.check(HealthCheckRequest());
      return resp.status == 'SERVING';
    } catch (_) {
      return false;
    }
  }
}

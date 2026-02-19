/**
 * k6-script.js – TempConv gRPC Load Test
 *
 * PURPOSE: Simulate up to 200 concurrent frontend users hitting the
 * gRPC backend to validate:
 *   1. The backend handles sustained load within SLA thresholds.
 *   2. The HPA correctly triggers scale-out above 70% CPU.
 *   3. Scale-down happens cleanly after load drops.
 *
 * RUN:
 *   k6 run --env BACKEND_IP=<EXTERNAL_IP> load-tests/k6-script.js
 *
 * WATCH IN PARALLEL:
 *   watch kubectl get hpa
 *   watch kubectl top pods -l app=tempconv-backend
 */

import grpc from 'k6/net/grpc';
import { check, sleep } from 'k6';
import { Counter, Rate, Trend } from 'k6/metrics';

// ── Custom metrics ──────────────────────────────────────────────────
const conversionErrors = new Counter('conversion_errors');
const conversionSuccessRate = new Rate('conversion_success_rate');
const conversionLatency = new Trend('conversion_latency_ms', true);

// ── Test stages ─────────────────────────────────────────────────────
// Each stage defines a duration and a target virtual user (VU) count.
// k6 linearly ramps VUs between stages.
export const options = {
    stages: [
        { duration: '1m', target: 20 },  // Warm-up: ramp to 20 VUs
        { duration: '2m', target: 50 },  // Ramp to 50 VUs
        { duration: '3m', target: 50 },  // Hold at 50 VUs (baseline)
        { duration: '2m', target: 100 },  // Ramp to 100 VUs
        { duration: '3m', target: 100 },  // Hold at 100 VUs
        { duration: '2m', target: 200 },  // Ramp to 200 VUs (peak load)
        { duration: '3m', target: 200 },  // Hold at 200 VUs
        { duration: '2m', target: 0 },  // Cool-down: ramp to 0
    ],

    // ── SLA thresholds ──────────────────────────────────────────────
    // The test FAILS if any threshold is breached.
    thresholds: {
        // 95% of gRPC requests must complete in under 500 ms.
        'grpc_req_duration': ['p(95)<500', 'p(99)<1000'],
        // Our custom success rate must stay above 99%.
        'conversion_success_rate': ['rate>0.99'],
        // Less than 1% of custom conversion calls may error.
        'conversion_errors': ['count<100'],
    },
};

// ── gRPC client setup ───────────────────────────────────────────────
const client = new grpc.Client();
// Load the proto file so k6 knows the service schema.
client.load(['../proto'], 'tempconv.proto');

// Backend IP injected via environment variable.
// Example: k6 run --env BACKEND_IP=34.123.45.67 k6-script.js
const BACKEND_IP = __ENV.BACKEND_IP || 'localhost';
const BACKEND_PORT = __ENV.BACKEND_PORT || '50051';
const TARGET = `${BACKEND_IP}:${BACKEND_PORT}`;

// ── Default function (runs once per VU per iteration) ───────────────
export default function () {
    // Each VU opens a connection, runs conversions, then closes.
    client.connect(TARGET, { plaintext: true, timeout: '5s' });

    // Define a mix of conversion calls to simulate real user behaviour.
    const conversions = [
        {
            method: 'tempconv.TempConverter/CelsiusToFahrenheit',
            data: { temperature: 100.0 },
            expect: 212.0,
        },
        {
            method: 'tempconv.TempConverter/FahrenheitToCelsius',
            data: { temperature: 32.0 },
            expect: 0.0,
        },
        {
            method: 'tempconv.TempConverter/CelsiusToKelvin',
            data: { temperature: 0.0 },
            expect: 273.15,
        },
        {
            method: 'tempconv.TempConverter/KelvinToCelsius',
            data: { temperature: 273.15 },
            expect: 0.0,
        },
        {
            method: 'tempconv.TempConverter/FahrenheitToKelvin',
            data: { temperature: 32.0 },
            expect: 273.15,
        },
        {
            method: 'tempconv.TempConverter/KelvinToFahrenheit',
            data: { temperature: 373.15 },
            expect: 212.0,
        },
    ];

    // Pick a random conversion each iteration to distribute load evenly.
    const conv = conversions[Math.floor(Math.random() * conversions.length)];

    const start = Date.now();
    const response = client.invoke(conv.method, conv.data);
    const duration = Date.now() - start;

    conversionLatency.add(duration);

    const ok = check(response, {
        // gRPC status code must be 0 (OK).
        'gRPC status is OK': (r) => r && r.status === grpc.StatusOK,
        // Response must contain a temperature field.
        'has temperature in response': (r) =>
            r && r.message && typeof r.message.temperature === 'number',
        // Validate accuracy: result must be within 0.1 of expected.
        'conversion is accurate': (r) =>
            r &&
            r.message &&
            Math.abs(r.message.temperature - conv.expect) < 0.1,
    });

    if (!ok) {
        conversionErrors.add(1);
        conversionSuccessRate.add(0);
    } else {
        conversionSuccessRate.add(1);
    }

    client.close();

    // Brief sleep between iterations to simulate user "think time".
    // At 200 VUs with 1s sleep, this generates ~200 RPS throughput.
    sleep(1);
}

// ── Setup: runs once before load test starts ─────────────────────────
export function setup() {
    // Verify the backend is reachable before starting the flood.
    client.connect(TARGET, { plaintext: true });
    const resp = client.invoke('tempconv.TempConverter/Check', {});
    client.close();

    if (!resp || resp.status !== grpc.StatusOK) {
        throw new Error(`Backend health check failed: ${JSON.stringify(resp)}`);
    }
    console.log(`✅ Backend is SERVING at ${TARGET}. Starting load test…`);
}

# Load testing methodology — Care Pulse

Everything in `load/` defines **targets and methodology**. Result files are committed only after being measured in a real environment — nothing here is fabricated.

## How to run

```bash
# 1. Boot the seeded stack
docker compose up -d postgres redpanda api

# 2. Smoke (1 VU, correctness)
BASE_URL=http://localhost:4000/api/graphql k6 run load/k6-smoke.js

# 3. Read-heavy dashboard scenario (ramp to 50 VUs)
BASE_URL=http://localhost:4000/api/graphql k6 run load/k6-appointments.js

# 4. Subscription latency (websocket) — use the k6 experimental ws API
#    against /socket with an Absinthe subscription document and measure
#    time-to-message after a vitals mutation. Scripted per environment.
```

## SLO targets (to be verified per environment)

| Scenario | Metric | Target |
| --- | --- | --- |
| GraphQL reads (dashboard mix) | p95 latency | < 300 ms @ 50 VUs |
| GraphQL reads | p99 latency | < 750 ms @ 50 VUs |
| Ingest pipeline (Kafka → alert broadcast) | end-to-end latency | < 1 s p95 |
| Error rate | HTTP + GraphQL errors | < 0.5% under target load |
| API pods | saturation | < 70% CPU at target load (HPA headroom) |

## What to watch

- `http_req_duration{expected_response:true}` percentiles in the k6 summary.
- Phoenix telemetry (`phoenix.endpoint.stop.duration`) on the API pods.
- Consumer group lag on `vitals.raw` during the run.

Passing the targets is a deployment exercise: this repo ships the harness so the measurement is one command, not a project.

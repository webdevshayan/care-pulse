# Care Pulse

> Real-time care coordination platform — Kafka vitals ingestion, live clinical alerts over GraphQL subscriptions, and async care reports for clinic operations teams.

![CI](https://github.com/webdevshayan/care-pulse/actions/workflows/ci.yml/badge.svg)
![Deploy dashboard](https://github.com/webdevshayan/care-pulse/actions/workflows/deploy-pages.yml/badge.svg)

**Built for the 10Pearls Staff/Senior Software Engineer (Elixir + Frontend) role by Shayan — [github.com/webdevshayan](https://github.com/webdevshayan).**

**Live demo (mock data, no backend required):** https://webdevshayan.github.io/care-pulse/

10Pearls builds digital products for healthcare, fintech, energy, education, real estate, retail and hi-tech clients, so this portfolio project is deliberately a **healthcare platform**: a clinic operations cockpit where monitored patients stream vitals, threshold breaches raise live alerts, and ward staff can acknowledge them, schedule appointments, and generate care reports without leaving the dashboard.

---

## Architecture

```mermaid
flowchart LR
  subgraph Clinic["Clinic devices & staff"]
    MON["Vitals monitors"]
    UI["React 18 dashboard (web/)"]
  end

  MON -->|"vitals.raw (JSON)"| K[(Kafka / Redpanda)]
  K --> C["CarePulse.Kafka.Consumer<br/>(brod group subscriber)"]
  C --> V["CarePulse.Vitals<br/>(pure threshold logic)"]
  V --> DB[(PostgreSQL)]
  V -->|"alert_created"| ABS["Absinthe subscriptions<br/>(Phoenix.PubSub fan-out)"]
  ABS -->|"websocket /socket"| UI
  UI -->|"GraphQL /api/graphql"| API["Phoenix API<br/>(lib/care_pulse_web)"]
  API --> DB
  API -->|"care report request"| Q[(AWS SQS)]
  Q --> W["CarePulse.Reports.Worker<br/>(GenServer long-poll)"]
  W -->|"JSON + HTML summary"| S3[(AWS S3)]
```

The stack: **Elixir + Phoenix + Absinthe (GraphQL)** on the backend, **Kafka** (via `brod`) for vitals ingestion, **AWS SQS + S3** (via `ExAws`) for the async report pipeline, **React 18.3 + TypeScript + Apollo Client + Emotion** on the frontend, packaged with **Docker**, deployed through **Rancher-compatible Kubernetes manifests** and **GitHub Actions CI/CD**.

## Features

- **Real-time vitals ingestion** — `vitals.raw` Kafka topic consumed by a supervised `brod` group subscriber; a pure, unit-tested threshold engine turns readings into clinical alerts (`lib/care_pulse/vitals/thresholds.ex`).
- **Live GraphQL subscriptions** — `alertCreated`, `vitalsRecorded`, `appointmentChanged` fanned out through `Absinthe.Phoenix` (topics `alerts:lobby`, `alerts:patient:<id>`, …). Try them in the dev GraphiQL sandbox.
- **Async care reports** — `requestCareReport` mutation enqueues a message; a long-poll GenServer worker builds a summary (pure function), uploads JSON + HTML to S3, and marks the report ready. Swap-in SQS/S3 adapters via config; memory adapters run locally with zero AWS dependencies.
- **Token auth** — `Phoenix.Token` bearer tokens (24h) enforced on the whole `/api` scope by a Plug (`AUTH_REQUIRED`); off in dev/test so GraphiQL works out of the box.
- **React dashboard** — Emotion-styled components driven by a single design-token source (`web/src/theme/tokens.ts`, Trinity-style token conventions), Apollo Client queries/mutations, and a mock GraphQL link that makes the GitHub Pages demo look live without a backend.
- **Ops-ready** — `/healthz` liveness endpoint, k6 load scripts, multi-stage Dockerfiles, ECR push script, Rancher-friendly plain-Kubernetes manifests with HPA.

## Quickstart (full stack)

```bash
docker compose up --build
```

That boots **PostgreSQL 16**, **Redpanda** (Kafka API), the **Phoenix API** (migrates + seeds demo data on start), and the **React dashboard** (nginx, wired in *live* mode against the API):

- Dashboard: http://localhost:8080/care-pulse/
- API health: http://localhost:4000/healthz
- GraphiQL: run the API locally (`mix setup && mix phx.server`) and open http://localhost:4000/api/graphiql (dev routes only)

Optional AWS-shaped pipeline (LocalStack for SQS/S3, same code path as production):

```bash
docker compose --profile aws up
```

## Quickstart (local development)

```bash
# API (requires a local PostgreSQL; see config/dev.exs defaults)
mix setup          # deps.get, ecto.create, ecto.migrate, seeds
mix phx.server

# Dashboard (Vite dev server proxies /api and /socket to :4000)
cd web && npm install && npm run dev

# Web in mock mode against static fixtures (what the Pages demo runs)
VITE_API_MODE=mock npm run dev
```

Environment knobs (all optional): `DATABASE_URL`, `KAFKA_ENABLED`, `KAFKA_BROKERS`, `REPORTS_ENABLED`, `SQS_REGION`, `SQS_QUEUE_URL`, `S3_BUCKET`, `SQS_ENDPOINT_URL`/`S3_ENDPOINT_URL` (LocalStack), `SECRET_KEY_BASE`, `DEMO_MODE`, `PHX_HOST`, `PHX_CHECK_ORIGIN`. See `config/runtime.exs`.

## Testing

```bash
mix test                              # Elixir: thresholds, ingest pipeline, GraphQL schema, auth, reports
cd web && npm test                    # Vitest + Testing Library: components, mock link, simulated live feed
npx tsc --noEmit                      # strict TypeScript check (also runs in CI)
```

The test suite **never** requires Kafka, SQS, or S3: threshold logic is pure, and the report pipeline is behaviour-driven with memory adapters (`CarePulse.Reports.Queue.Memory`, `CarePulse.Reports.Storage.Memory`).

## Repository map

| Path | What lives there |
| --- | --- |
| `lib/care_pulse/` | Domain contexts: patients, appointments, vitals (threshold engine), alerts, reports (queue/worker/storage), Kafka publisher + consumer |
| `lib/care_pulse_web/` | Phoenix endpoint/router, auth plug, Absinthe schema, types, resolvers, health endpoint |
| `config/` | Compile-time + runtime configuration; every secret comes from the environment |
| `priv/repo/` | Migrations and deterministic demo seeds |
| `test/` | ExUnit suites (thresholds, ingestion, schema queries/mutations, token, auth plug, reports) |
| `web/` | React 18.3 + TypeScript + Apollo Client + Emotion dashboard (Vite, Vitest) |
| `docker/` | Multi-stage API and web Dockerfiles + nginx config |
| `deploy/` | ECR push script, Rancher-oriented Kubernetes manifests (HPA, probes, secrets guidance) |
| `load/` | k6 smoke + appointments scenarios with SLO targets |
| `docs/` | **HLD**, 5 ADRs, **JD traceability matrix**, interview walkthrough, project rationale |

## Job-description traceability

Every requirement in the 10Pearls Staff/Senior (Elixir + Frontend) job description is mapped to concrete files and tests in **[docs/jd-traceability.md](docs/jd-traceability.md)** — including Ember (roadmap), Node/vanilla JS, Skylab/Trinity-style design tokens, HLD, and load testing.

## License

MIT — see [LICENSE](LICENSE).

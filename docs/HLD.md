# High-Level Design — Care Pulse

Status: Living document · Author: Shayan · Scope: v1.0 real-time care coordination platform

## 1. Purpose

Care Pulse is a clinic operations platform: monitored patients stream vitals, a pure threshold engine turns readings into clinical alerts, ward staff acknowledge alerts and manage appointments in a live dashboard, and care reports render asynchronously to S3. It is a portfolio demonstration of the practices the 10Pearls Staff/Senior (Elixir + Frontend) role demands — built deliberately in healthcare, one of 10Pearls' core industries.

### Goals

- **Sub-second clinical alerting**: vitals breach → alert on screen without refresh.
- **One ingestion pipeline, two front doors**: Kafka (`vitals.raw`) and the GraphQL mutation feed the same pure `ingest_event/1` pipeline — identical semantics regardless of source.
- **Zero-infrastructure test suite**: threshold logic pure; Kafka/SQS/S3 behind behaviours with memory adapters.
- **Honest async reports**: queue-driven, never blocking the request path.

### Non-goals (v1)

- HIPAA-grade tenancy, audit trails, and PHI encryption-at-rest policies (documented as roadmap; demo data is synthetic).
- Device firmware/integration protocols — Kafka JSON events are the boundary.
- Multi-clinic federation.

## 2. Context (C4 level 1)

```mermaid
flowchart LR
  MON[Bedside vitals monitors] -->|vitals.raw JSON| K[(Kafka / Redpanda)]
  STAFF[Ward staff] --> UI[React dashboard]
  UI -->|GraphQL + subscriptions| API[Phoenix API]
  API --> DB[(PostgreSQL 16)]
  API --> SQS[(AWS SQS care-reports)]
  WORKER[Report worker] --> SQS
  WORKER --> S3[(AWS S3 reports bucket)]
```

## 3. Containers (C4 level 2)

```mermaid
flowchart TB
  subgraph care_pulse [Elixir · Phoenix 1.7]
    EP[Endpoint /router]
    SCHEMA[Absinthe schema<br/>queries · mutations · subscriptions]
    PUB[Phoenix.PubSub +<br/>Absinthe.Subscription]
    KCON[brod group consumer]
    KPUB[brod publisher]
    VIT[Vitals.ingest_event/1<br/>pure pipeline]
    RULES[Rules.evaluate/1<br/>pure thresholds]
    REP[Reports.process/1]
    W[Reports.Worker GenServer<br/>long-poll SQS]
  end

  MON --> K[(Kafka)]
  K --> KCON --> VIT --> RULES
  VIT --> DB[(Postgres)]
  VIT --> KPUB --> K
  VIT -->|broadcast| PUB --> SCHEMA
  UI[React 18 + Apollo] -->|HTTPS| EP --> SCHEMA --> DB
  SCHEMA -->|requestCareReport| Q[(SQS)]
  Q --> W --> REP --> S3[(S3)]
```

## 4. Data model

```mermaid
erDiagram
  PATIENT ||--o{ APPOINTMENT : schedules
  PATIENT ||--o{ VITAL : streams
  PATIENT ||--o{ ALERT : triggers
  PATIENT ||--o{ CARE_REPORT : summarises
  PATIENT { string mrn UK }
  APPOINTMENT { datetime scheduled_at string status }
  VITAL { datetime recorded_at int heart_rate int spo2 float temperature }
  ALERT { string severity string message datetime acknowledged_at }
  CARE_REPORT { string status map payload }
```

Indexes: `appointments(patient_id, scheduled_at)`, `vitals(patient_id, recorded_at)`, `alerts(patient_id, acknowledged_at)`, `care_reports(status)`.

## 5. Key sequences

### Vitals → alert → live dashboard

```mermaid
sequenceDiagram
  participant MON as Monitor
  participant K as Kafka (vitals.raw)
  participant C as brod consumer
  participant V as Vitals.ingest_event
  participant DB as Postgres
  participant PS as PubSub + Absinthe
  participant UI as React dashboard
  MON->>K: reading
  K->>C: message
  C->>V: ingest_event(event)
  V->>DB: insert vitals
  V->>V: Rules.evaluate
  alt breach
    V->>DB: insert alert
    V->>PS: alert_created on alerts:lobby + alerts:patient:id
    PS->>UI: subscription push (websocket /socket)
  end
  V->>K: republish normalized reading (vitals.ingested)
```

### Async care report

```mermaid
sequenceDiagram
  participant UI as Dashboard
  participant API as GraphQL mutation
  participant Q as SQS
  participant W as Worker GenServer
  participant S3 as S3
  UI->>API: requestCareReport(patientId)
  API->>DB: insert care_report(status: requested)
  API->>Q: send {report_id}
  API-->>UI: CareReport(status: requested)
  Q->>W: long-poll picks message
  W->>W: build_summary/2 (pure)
  W->>S3: putObject reports/<id>.json
  W->>DB: status: ready + payload
```

## 6. API surface

GraphQL at `/api/graphql` (GraphiQL in dev at `/api/graphiql`), websocket subscriptions at `/socket`, liveness at `/healthz`. Queries: `patients`, `patient(id)`, `appointmentsByDay(date)`, `alerts(activeOnly)`, `dashboardStats`. Mutations: `createPatient`, `scheduleAppointment`, `cancelAppointment`, `completeAppointment`, `recordVitals`, `acknowledgeAlert`, `requestCareReport`. Changeset failures translate into structured GraphQL errors (`field` + `message` details) so the dashboard can render form errors without parsing text.

## 7. Security

- **AuthN**: `Phoenix.Token` bearer tokens (24h) via `CarePulse.Token`; `CarePulseWeb.Plugs.Auth` enforces `Authorization: Bearer` on the whole `/api` scope when `AUTH_REQUIRED=true` (off in dev/test for local evaluation; on by default in prod).
- **Roadmap**: OIDC integration + role-based authorization per ward; tokens for device streams via mTLS.
- **Data**: synthetic demo data only; PHI handling policies are a deployment concern documented but not claimed solved.
- **Secrets**: all from environment (`config/runtime.exs`); no hard-coded credentials anywhere; the dev fallback secret is explicitly marked for rotation.

## 8. Observability

- `/healthz` for k8s probes; `Plug.RequestId` + `Plug.Telemetry` on every request.
- Structured logging in the Kafka consumer (poison messages logged + acknowledged, group never stalls) and the report worker (failed reports marked, never crash-looping).
- Roadmap: `Telemetry.Metrics` + Prometheus export; alert-acknowledgement SLA dashboards.

## 9. Capacity & scaling

| Dimension | Assumption | Plan |
| --- | --- | --- |
| Vitals events | 200 beds × 1 reading/min | one consumer group; scale partitions + group members linearly |
| Subscription fan-out | ≤ 200 concurrent dashboards | Phoenix PubSub on one node; Redis/Gossip pubsub adapter for multi-node |
| GraphQL reads | dashboard bursts | p95 target **< 300 ms** at 50 VUs (`load/README.md` — target, measured per environment) |
| Reports | minutes-later is fine | SQS buffer + worker GenServer; raise poll frequency or run multiple workers |

## 10. Failure modes

| Failure | Detection | Response |
| --- | --- | --- |
| Kafka down | brod errors logged | API keeps serving; readings buffered at source; consumer resumes at committed offset |
| Invalid/poison message | JSON decode error | logged, acknowledged, group continues (no stall) |
| SQS/S3 unavailable | worker error logs | report marked `failed`; message left for redelivery; dashboard shows request state |
| DB down | probe fails | k8s restart; compose healthcheck gates boot |
| Threshold engine bug | property/boundary tests | pure function — fixed and versioned independently of infra |

## 11. Cost notes (AWS, rough)

- SQS + S3 for reports: single-digit dollars/month at clinic scale.
- Compute: 2× small tasks (API + web) behind an ALB; Kafka self-managed (Redpanda) or MSK Serverless when the clinic fleet grows.
- LocalStack profile in compose keeps the whole AWS-shaped pipeline at zero spend in dev.

## 12. ADRs

- [0001 — Absinthe GraphQL (subscriptions over REST polling)](adr/0001-absinthe-graphql.md)
- [0002 — Kafka via brod](adr/0002-kafka-brod.md)
- [0003 — SQS fan-out for care reports](adr/0003-sqs-report-fanout.md)
- [0004 — React 18 + Apollo + Emotion (tokenized)](adr/0004-react18-apollo-emotion.md)
- [0005 — Phoenix.Token auth (phase 1)](adr/0005-phoenix-token-auth-phase1.md)

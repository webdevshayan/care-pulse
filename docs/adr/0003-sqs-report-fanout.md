# ADR 0003 — SQS fan-out for care reports

Status: Accepted · Date: 2026-12

## Context

Care summaries collect 100 appointments + 100 vitals readings per patient and write a JSON/HTML bundle — work measured in seconds. The JD asks for AWS SQS; the request must never block the GraphQL response.

## Decision

- `requestCareReport` inserts a `care_reports` row (`requested`) and enqueues `{"report_id": id}` on SQS (`ExAws.SQS`), returning immediately.
- `CarePulse.Reports.Worker` is a GenServer that long-polls SQS every 5s, calls `Reports.process/1` (pure `build_summary/2` → S3 upload → status `ready`), and deletes the message on success. Failures mark the row `failed` and leave the message for redelivery; malformed messages are logged and discarded.
- Queue and storage are **behaviours** (`Queue`/`Storage`) with SQS/S3 adapters and GenServer-backed memory adapters for tests. `reports_enabled: false` (dev/test) marks rows `queued` without any AWS dependency.

## Consequences

- The request path stays p95-clean regardless of report cost; scaling = more workers or faster polling.
- The pipeline is honest about state: `requested → ready | failed`, visible in the dashboard.
- Rejected: synchronous generation (request-path risk), Oblique job libs (the JD target is explicit SQS competence).

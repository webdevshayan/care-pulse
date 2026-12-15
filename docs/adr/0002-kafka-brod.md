# ADR 0002 — Kafka ingestion via brod, with the consumer feeding the same pure pipeline as the API

Status: Accepted · Date: 2026-12

## Context

Vitals arrive continuously from bedside devices. The JD asks for Kafka experience; the architecture needs durable, replayable ingestion that survives API restarts.

## Decision

- **brod** as the Erlang Kafka client (battle-tested, supervision-friendly) with a `brod_group_subscriber` (v1 callbacks) in `CarePulse.Kafka.Consumer`.
- The consumer does **no business logic**: each JSON message is handed to `CarePulse.Vitals.ingest_event/1` — the exact function the GraphQL mutation uses. One pipeline, two front doors, identical semantics.
- Normalized readings are republished to `vitals.ingested` through `CarePulse.Kafka.Publisher` so downstream consumers (analytics, alerting history) see one canonical topic.
- Invalid or malformed messages are logged and **acknowledged** — a poison message never stalls the consumer group.
- The whole integration is gated by `kafka_enabled` (off in dev/test): the supervision tree simply omits the consumer, and the publisher returns `{:ok, :disabled}`.

## Consequences

- Tests exercise ingest semantics without Kafka; the docker-compose stack exercises the real broker with Redpanda.
- Partition strategy is fixed at 0 in v1 (per-clinic ordering is preserved at the source); scaling adds partitions + group members — the group protocol already handles rebalancing.
- Rejected: KafkaEx (older API surface), Broadway (great, but the JD target is direct Kafka competence and Broadway hides the group mechanics this repo demonstrates).

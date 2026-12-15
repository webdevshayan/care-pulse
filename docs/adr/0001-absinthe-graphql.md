# ADR 0001 — Absinthe GraphQL with live subscriptions (over REST + polling)

Status: Accepted · Date: 2026-12

## Context

Clinical alerting is latency-sensitive: a desaturation alert must reach the ward dashboard without a refresh. The JD lists Absinthe as *essential*. A REST API would force polling or a separate websocket protocol.

## Decision

- **Phoenix 1.7 + Absinthe 1.7** as the API style: one `/api/graphql` endpoint for queries and mutations, and `Absinthe.Phoenix` subscriptions over the Phoenix socket for live events (`alertCreated`, `vitalsRecorded`, `appointmentChanged`).
- Events fan out through a single `CarePulse.Events` module: a `Phoenix.PubSub` broadcast (consumed internally, asserted in tests) plus an `Absinthe.Subscription.publish` keyed by topic (`alerts:lobby`, `alerts:patient:<id>`).
- Subscription topics are selected by a `config` function — clients subscribe to the lobby or scope themselves to one patient.

## Consequences

- One transport for reads, writes and live updates; the React client stays on Apollo the whole way.
- Changeset failures are translated once (`Resolvers.Patients.changeset_errors/1`) into structured errors with field details.
- Rejected: REST + polling (stale alerts, more moving parts), GraphQL without subscriptions (defeats the core product promise).

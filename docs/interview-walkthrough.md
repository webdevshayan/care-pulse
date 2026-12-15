# Interview walkthrough — Care Pulse (30 minutes)

A script for presenting this project in an interview, tuned to the 10Pearls Staff/Senior (Elixir + Frontend) role. Open the live demo and the repo side by side.

## 0–3 min · Frame it

- Two companion repos: care-pulse (this one: Elixir/Phoenix/Absinthe/Kafka/SQS + React/Apollo) and ledgerline (Ember/Node/design system/double-entry ledger). "Together they cover every JD line."
- Open `docs/jd-traceability.md`: requirement → file → tests.

## 3–8 min · The Elixir core

- `lib/care_pulse/vitals/rules.ex`: pure threshold engine, boundary-tested (130 bpm does not alert; 131 does; SpO2 92/91/85/84). "Money and medicine: boundaries get tests, not vibes."
- `lib/care_pulse/vitals/vitals.ex`: `ingest_event/1` — the same function behind the Kafka consumer and the GraphQL mutation. "One pipeline, two front doors: semantics cannot drift."

## 8–14 min · Live events (Absinthe)

- `lib/care_pulse_web/schema.ex`: subscriptions `alertCreated`, `vitalsRecorded`, `appointmentChanged` with topic `config` functions (lobby or per-patient).
- Demo: open GraphiQL (dev), start a subscription; POST a vitals mutation at 143 bpm → alert arrives live. Show `Events.broadcast` doing PubSub + `Absinthe.Subscription.publish` in one call.
- React side: `web/src/` — Apollo subscription hook updates AlertFeed without refresh.

## 14–19 min · Event-driven + async (Kafka/SQS)

- `kafka/consumer.ex`: brod group subscriber → `ingest_event/1`; poison messages logged + acknowledged, group never stalls. ADR 0002.
- `reports/worker.ex`: GenServer long-poll SQS → pure `build_summary/2` → S3 → status `ready`. ADR 0003. Emphasise the behaviour adapters: "tests run with zero AWS; the docker-compose LocalStack profile exercises the real clients at zero spend."

## 19–25 min · Frontend craft

- `web/src/theme/tokens.ts` + Emotion: one token source, Trinity-style conventions (honestly framed; the deep design-system work is in ledgerline).
- Mock link (`web/src/api/mockLink.ts`): the Pages demo is genuinely interactive — fixtures + a cache-writing interval; "UI code path is identical in mock and live mode."
- Testing: vitest + Testing Library against the real components.

## 25–30 min · Ops + culture

- CI: Elixir job (Postgres service, mix test) + web job (tsc, vitest, build) + Pages deploy.
- HLD: failure-modes table, capacity plan, security section (Phoenix.Token now, OIDC roadmap).
- Close: "What I'd build next with the team: multi-node PubSub adapter, telemetry metrics export, device-token auth for monitor streams."

## Hard questions I expect (and honest answers)

- "Absinthe subscriptions at scale?" — one node today; Redis/Gossip pubsub adapter is the documented multi-node path; fan-out math in the HLD capacity section.
- "Why brod and not Broadway?" — ADR 0002; direct group-subscriber competence is the JD signal, and the poison-message policy is explicit.
- "Are those load numbers real?" — No, targets only; `load/README.md` methodology, measured per environment.
- "Auth?" — Phoenix.Token phase 1 with tests; roles/OIDC are labeled roadmap, not claimed.

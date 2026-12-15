# Why this project — and why healthcare for 10Pearls

## The honest framing

Care Pulse is a portfolio platform built as a targeted demonstration for the **10Pearls Staff/Senior Software Engineer (Elixir + Frontend)** role. It is not a product, not affiliated with 10Pearls, and ships only synthetic demo data. What it does claim: every JD requirement is mapped to runnable evidence in [docs/jd-traceability.md](jd-traceability.md).

## Why healthcare

10Pearls builds digital products for healthcare, fintech, energy, education, real estate, retail and hi-tech clients — healthcare is their most established vertical. It is also the domain where latency and correctness have human stakes: a desaturation alert that arrives 30 seconds late, or a threshold bug that never fires, is not a style issue. That pressure produces exactly the engineering the JD asks for: pure, boundary-tested logic; event-driven ingestion; live subscriptions; and honest failure modes.

## What this repo says about how I work

1. **One pipeline, two front doors.** Kafka messages and GraphQL mutations funnel into the same `Vitals.ingest_event/1` — semantics cannot drift between sources.
2. **Pure where it matters.** The threshold engine (`vitals/rules.ex`) and the report summariser (`build_summary/2`) are plain functions with boundary tests; Kafka, SQS and S3 sit behind behaviours so tests need zero infrastructure.
3. **Honest demos.** The GitHub Pages dashboard runs on a mock ApolloLink with simulated live alerts — the README says exactly that.
4. **Measured, not invented.** `load/README.md` defines SLO *targets* and methodology; no fabricated benchmark numbers anywhere.

## Companion

[ledgerline](https://github.com/webdevshayan/ledgerline) proves the other half of the role: Ember (ZipBooks signal), Node/Fastify, a Trinity-style design system in React+Emotion and vanilla web components, and a double-entry ledger.

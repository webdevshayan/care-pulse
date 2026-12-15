# JD traceability — 10Pearls Staff/Senior Software Engineer (Elixir + Frontend)

Every line of the published job description (Karachi, iwork4sindh + 10pearls.applytojob.com) is mapped to concrete evidence in this repository. Items covered by the companion repo [ledgerline](https://github.com/webdevshayan/ledgerline) (Ember, Node, design-system engineering) are marked as such.

| # | Requirement | Evidence in care-pulse | Status |
| --- | --- | --- | --- |
| 1 | 5+ years full-stack, backend + frontend | `lib/care_pulse_web` (API) + `web/` (React dashboard) in one repo, with integration through GraphQL subscriptions | Proven |
| 2 | **Elixir + Phoenix** (primary) | Phoenix 1.7 app: `lib/care_pulse/application.ex` supervision tree, `lib/care_pulse_web/endpoint.ex`, `router.ex`; domain contexts in `lib/care_pulse/` | Proven |
| 3 | **Absinthe** (essential) | `lib/care_pulse_web/schema.ex` — queries, mutations and **subscriptions** (`alertCreated`, `vitalsRecorded`, `appointmentChanged`) over `Absinthe.Phoenix`; document tests in `test/schema/` | Proven |
| 4 | **Kafka + AWS SQS** (async/event-driven) | Kafka: `lib/care_pulse/kafka/publisher.ex` + `consumer.ex` (brod group subscriber → shared ingest pipeline). SQS: `lib/care_pulse/reports/queue/sqs.ex` + long-poll `worker.ex`. Both adapter-gated so tests need zero infra | Proven |
| 5 | AWS S3 | `lib/care_pulse/reports/storage/s3.ex` (upload + read via ExAws), memory adapter for tests | Proven |
| 6 | **React v18.3 + TypeScript + Apollo Client** | `web/` — React 18.3.1, strict TS, `@apollo/client` queries/mutations/subscription-aware dashboard; vitest + Testing Library suite (33 tests) | Proven |
| 7 | Node.js & vanilla JS | `web/src/lib/format.js` (plain JS helpers with JSDoc), `web/src/api/mockLink.ts` (hand-rolled ApolloLink fixture engine) | Proven |
| 8 | Skylab/Trinity Design System + **Emotion** | `web/src/theme/tokens.ts` single token source consumed by Emotion-styled components (`web/src/components/*`) — Trinity-style conventions, honestly framed | Proven |
| 9 | Docker, Rancher, CI/CD | `docker/Dockerfile.api` + `Dockerfile.web` + `docker-compose.yml` (Postgres + Redpanda + LocalStack profile); `deploy/k8s/` plain manifests for Rancher; GitHub Actions CI + Pages deploy | Proven |
| 10 | HLD documents | `docs/HLD.md` — goals/non-goals, C4 context/containers, ERD, sequence diagrams, failure modes, capacity, security, observability, cost notes | Proven |
| 11 | Feature planning through **load testing** | `load/k6-smoke.js`, `load/k6-appointments.js` (GraphQL HTTP scenarios) + `load/README.md` methodology with SLO **targets** (no fabricated results) | Proven |
| 12 | Best practices, testing, maintainability | Pure threshold engine (`vitals/rules.ex`) with boundary tests; sandboxed ExUnit suite; changeset→GraphQL error translation; behaviour-based adapters | Proven |
| 13 | Mentoring / engineering culture | `CONTRIBUTING.md` review checklist + onboarding notes; 5 ADRs; `docs/interview-walkthrough.md` | Proven |

## Deliberately in the companion repo (ledgerline)

| Requirement | Where |
| --- | --- |
| **Ember JS** ("plus", for Zipbooks) | Ember Octane dashboard + demo store mirroring API rules |
| Node.js (deep) | Fastify + Apollo Server 4 + Prisma |
| Vanilla JS (design-system web components) | `packages/trinity-ds/src/vanilla/` |
| Emotion + Skylab/Trinity at design-system depth | `packages/trinity-ds` |

## Not claimed

- Production experience with the trademarked Skylab/Trinity systems — Trinity-*style* token conventions demonstrated end to end instead.
- Fabricated performance numbers: `load/README.md` defines targets and methodology only; result files get committed only when measured in a real environment.

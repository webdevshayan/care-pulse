# Contributing to Care Pulse

Thanks for your interest. This repository doubles as a portfolio project, so the
contribution process below is written the way I would onboard a new engineer onto a
small product team — including the mentoring habits I try to practice.

## Getting set up (Day 1 onboarding path)

1. Install Erlang/Elixir 1.17.x + OTP 27 (or use the `hexpm/elixir` image from
   `docker/Dockerfile.api`), Node 20+, Docker, and a running PostgreSQL 16.
2. `mix setup` — fetches dependencies, creates/migrates the database, and seeds
   deterministic demo data.
3. `mix test` — everything must be green before you touch anything.
4. `cd web && npm install && npm test && npm run build` — same expectation on the
   frontend.
5. `docker compose up --build` once you want to see the whole system breathe
   (Postgres + Redpanda + API + dashboard).

New engineers should pair on their first two pull requests. The reviewer's job in
those PRs is to explain *why*, not just *what* — see the review checklist below.

## Branching and commits

- Branches: `feat/<short-name>`, `fix/<short-name>`, `docs/<short-name>`.
- Commits: imperative mood, focused. One logical change per commit.

## Pull request checklist (author)

- [ ] `mix test` passes locally (CI runs Postgres; you need it running locally too).
- [ ] `mix format` applied.
- [ ] No compiler warnings introduced. We do not gate on `--warnings-as-errors` yet,
      but a warning-free build is the norm and reviewers will call it out.
- [ ] New domain logic has ExUnit coverage, especially anything pure — pure functions
      get exhaustive case tests, not happy-path-only.
- [ ] Web changes: `npx tsc --noEmit`, `npx vitest run`, and `npm run build` pass.
- [ ] New environment variables are documented in `config/runtime.exs` comments and,
      if deployment-relevant, in `deploy/README.md`.
- [ ] Schema-facing changes (new fields/mutations/subscriptions) include `@desc`
      documentation — the GraphQL API is user-facing.
- [ ] No secrets in code, config, fixtures, or logs. Tokens are signed via
      `CarePulse.Token`; secrets come from the environment only.

## Review checklist (reviewer)

1. **Correctness first, style second.** Does the change do what it claims? Are edge
   cases (nil metrics, unknown patients, empty queues) handled?
2. **Explain the why.** Every blocking comment should teach something: link the ADR,
   the HLD section, or the bug class that motivates the rule.
3. **Non-blocking comments are suggestions**, never orders. If you mark a comment
   `nit:`, the author decides.
4. **Tests are part of the change.** A bug fix ships with a regression test; a new
   pure function ships with boundary cases.
5. **Mentoring pass.** If the author is new to Elixir or the codebase, reviewers walk
   through the PR live (15 minutes) instead of leaving 20 inline comments. Reading
   code together scales better than writing essays.
6. **Security pass** for anything touching auth, S3/SQS, or user input — refer to the
   threat model in `docs/HLD.md` (Security section).

## Code style conventions

- Elixir: plain, boring, obviously-correct code. Explicit `fn parent, args, info`
  resolvers in the Absinthe schema so reviewers can trace resolution at a glance.
- Domain logic stays in `lib/care_pulse/*` contexts; the web layer (`resolvers`,
  plugs) stays thin and delegates.
- Pure functions where money/clinical decisions are computed (`Vitals.Thresholds`,
  `Reports.build_summary`) — they get the heaviest tests.
- Frontend: TypeScript strict mode, Emotion styling only through
  `web/src/theme/tokens.ts` tokens (Trinity-style token conventions — no raw hex in
  components), vanilla-JS helpers live in `web/src/lib/` with JSDoc.

## Reporting issues

Open a GitHub issue with reproduction steps and expected/actual behavior. Security
issues follow the disclosure policy in [SECURITY.md](SECURITY.md).

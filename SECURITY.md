# Security Policy

## Supported versions

| Version | Support |
| --- | --- |
| `main` | Security fixes are applied to `main` only. |

## Reporting a vulnerability

**Please do not open a public issue for a security problem.**

1. Use GitHub's **Private vulnerability reporting** on
   `webdevshayan/care-pulse` (Repository → Security → Report a vulnerability), or
2. Contact the maintainer through the GitHub profile
   [github.com/webdevshayan](https://github.com/webdevshayan) to arrange a private
   channel.

You will receive an acknowledgment within 3 business days and a status update at
least every 5 business days until resolution. Once fixed, we publish an advisory
and credit reporters who want credit.

## Scope

In scope: the Phoenix API (`lib/`), the Absinthe schema and resolvers, the auth plug
and token handling (`lib/care_pulse/token.ex`, `lib/care_pulse_web/plugs/`), the
Kafka consumer/producer (`lib/care_pulse/kafka/`), the report pipeline
(`lib/care_pulse/reports/`), the React dashboard (`web/`), and the deployment
manifests (`docker/`, `deploy/`).

Out of scope: the intentionally static GitHub Pages demo (it runs against in-memory
mock fixtures and holds no data), and anything requiring access to infrastructure we
do not control.

## Threat model

The system-level threat model — assets, trust boundaries, attack surfaces, and the
security roadmap (OIDC replacing demo mode, least-privilege SQS/S3, secret management
via Rancher secrets) — lives in **[docs/HLD.md](docs/HLD.md)**, section *Security*.

## Important configuration warnings

- `DEMO_MODE=true` assigns a demo clinician to every unauthenticated request so the
  local stack is explorable without tokens. It is **strictly for local evaluation**;
  set it to `false` (the default) in any shared or production environment.
- GraphiQL is mounted only when `config :care_pulse, :dev_routes, true` — dev
  environment only, never compiled into release-configure production routing.
- Report summaries in S3 are written to a bucket you control; restrict bucket
  policies to the worker's IAM role (least privilege) — see `docs/adr/0003-sqs-report-fanout.md`.

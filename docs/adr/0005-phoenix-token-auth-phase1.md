# ADR 0005 — Phoenix.Token bearer auth (phase 1)

Status: Accepted · Date: 2026-12

## Context

The API needs authentication without inventing a user-management product in a portfolio repo. Tokens must work for both HTTP requests and websocket joins, and production must be secure by default.

## Decision

- `CarePulse.Token` wraps `Phoenix.Token` (endpoint `secret_key_base` + dedicated salt, 24h max age) — stateless, signed, no session table.
- `CarePulseWeb.Plugs.Auth` enforces `Authorization: Bearer <token>` on the whole `/api` scope **when `auth_required` is on**; `config/runtime.exs` derives it from `AUTH_REQUIRED` / `DEMO_MODE` and defaults it **on in production, off in dev/test** so local GraphiQL and the dashboard work out of the box.
- Claims land in `conn.assigns.current_user` and flow into the Absinthe context; the roadmap (OIDC + per-ward roles) builds on the same plug seam.

## Consequences

- Phase-1 scope is honest: authentication is real and tested (roundtrip, tamper, expiry, missing-claim cases); authorization roles are explicitly roadmap, not claimed.
- Rejected: Guardian/JWT (extra dep for the same property set), no-auth (fails the "secure by default in prod" bar).

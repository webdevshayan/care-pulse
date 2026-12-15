# ADR 0004 — React 18.3 + TypeScript + Apollo Client, styled by tokenized Emotion

Status: Accepted · Date: 2026-12

## Context

The JD pins **React v18.3 + TypeScript + Apollo Client** explicitly, plus Emotion for styling and Trinity-style design-system conventions. The dashboard's core interaction is *live data*: subscriptions push alerts; the UI must reflect them without a refresh.

## Decision

- **React 18.3.1** (exact) with **strict TypeScript** and Vite 5.
- **Apollo Client 3.11** for queries/mutations; subscriptions wired through `graphql-ws` when running against the live API.
- A hand-rolled **mock ApolloLink** (`web/src/api/mockLink.ts`) + fixture store powers the GitHub Pages demo (no backend) and a `simulateLiveAlerts` interval writes new alerts into the cache — the demo is genuinely interactive and the UI code path is identical to live mode.
- **Emotion** styled-components driven exclusively by `web/src/theme/tokens.ts` (single token source, Trinity-style conventions, honestly framed).
- Plain-JS helpers (`web/src/lib/format.js`) for date/currency/relative-time formatting — vanilla JS evidence with JSDoc types, unit-tested.

## Consequences

- The dashboard proves the JD's exact frontend stack, not a lookalike.
- Mock mode doubles as a test harness: the vitest suite renders the real dashboard against the same fixtures.
- Rejected: Redux/RTK (Apollo cache already owns server state), Material UI (the tokenized design-system story is the point).

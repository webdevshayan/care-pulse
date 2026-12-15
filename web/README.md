# Care Pulse — Web Dashboard

React 18 + TypeScript single-page dashboard for the Care Pulse care-coordination
platform. It renders the patient panel, the day sheet of appointments, the live
clinical alert feed and generated care reports, talking to a Phoenix + Absinthe
GraphQL backend.

Stack: Vite 5, React 18.3, TypeScript (strict), Apollo Client 3 (queries,
mutations, subscriptions), Emotion for styling, and a tokenized design system
(`src/theme/tokens.ts`) that also emits CSS custom properties for global styles.
Plain-JS formatting helpers live in `src/lib/format.js` (JSDoc-typed, unit-tested).

## Commands

| Command             | What it does                                  |
| ------------------- | --------------------------------------------- |
| `npm install`       | Install dependencies                          |
| `npm run dev`       | Start the Vite dev server                     |
| `npm test`          | Run the Vitest suite once                     |
| `npm run typecheck` | `tsc --noEmit` over the strict TypeScript app |
| `npm run build`     | Production build into `dist/`                 |
| `npm run preview`   | Serve the production build locally            |

## Mock mode vs live mode

The app selects its Apollo link at boot based on `VITE_API_MODE`:

- **Mock (static demo):** `VITE_API_MODE=mock` swaps the HTTP link for a custom
  `ApolloLink` (`src/api/mockLink.ts`) that serves deterministic fixtures from
  `src/api/fixtures.ts`. Mutations mutate the in-memory fixture store, and
  `simulateLiveAlerts(client, 5000)` writes a new breach alert into the Apollo
  cache every 5 seconds (and bumps the active-alert stat) so the static demo
  looks genuinely live. The header shows a pulsing "Live demo feed" badge.
- **Live (full-stack):** any other value uses `createHttpLink({ uri: '/api/graphql' })`
  against the Phoenix + Absinthe backend. If `VITE_WS_URL` is also set
  (e.g. `wss://api.example.com/graphql/websocket`), subscriptions — including
  `alertCreated` — run over `graphql-ws` via `GraphQLWsLink` and are attached to
  the alert feed with `subscribeToMore`.

## Deployment

The static production build is deployed to GitHub Pages at
https://webdevshayan.github.io/care-pulse/ and is always served in mock mode
(`VITE_API_MODE=mock npm run build`) because Pages has no backend. The Vite
`base: '/care-pulse/'` keeps asset URLs correct for the project page.

## GraphQL surface

All queries, mutations and the `alertCreated` subscription are declared in
`src/api/operations.ts` and mirror the backend schema exactly (patients,
appointments, vitals, alerts, care reports, dashboard stats).

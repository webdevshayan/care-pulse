// k6 smoke scenario — 1 VU, verifies the GraphQL surface answers.
// Run: BASE_URL=http://localhost:4000/api/graphql k6 run load/k6-smoke.js
// (install k6: https://k6.io/docs/get-started/installing/)

import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  vus: 1,
  duration: '30s',
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:4000/api/graphql';

export default function () {
  const payload = JSON.stringify({
    query: `query HealthQuery { health { status } }`,
  });

  const res = http.post(BASE_URL, payload, {
    headers: { 'Content-Type': 'application/json' },
  });

  check(res, {
    'status is 200': (r) => r.status === 200,
    'health ok': (r) => (r.json('data.health.status') || '') === 'ok',
  });

  sleep(1);
}

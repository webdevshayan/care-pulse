// k6 read-heavy scenario against the seeded dashboard queries.
// Run: BASE_URL=http://localhost:4000/api/graphql k6 run load/k6-appointments.js

import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  scenarios: {
    dashboard_reads: {
      executor: 'ramping-vus',
      startVUs: 1,
      stages: [
        { duration: '30s', target: 20 },
        { duration: '1m', target: 50 },
        { duration: '30s', target: 0 },
      ],
    },
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:4000/api/graphql';

const QUERIES = [
  {
    name: 'dashboard stats',
    query: `query DashboardStatsQuery { dashboardStats { patientsCount appointmentsToday activeAlerts reportsReady } }`,
  },
  {
    name: 'patients page 1',
    query: `query PatientsQuery { patients(limit: 20, offset: 0) { id name mrn } }`,
  },
  {
    name: 'alerts active',
    query: `query AlertsQuery { alerts(activeOnly: true) { id severity message } }`,
  },
  {
    name: 'appointments today',
    query: `query DayQuery($date: Date!) { appointmentsByDay(date: $date) { id status } }`,
    vars: () => ({ date: new Date().toISOString().slice(0, 10) }),
  },
];

export default function () {
  const q = QUERIES[Math.floor(Math.random() * QUERIES.length)];
  const payload = JSON.stringify({ query: q.query, variables: q.vars ? q.vars() : {} });

  const res = http.post(BASE_URL, payload, {
    headers: { 'Content-Type': 'application/json' },
  });

  check(res, {
    'status is 200': (r) => r.status === 200,
    'no graphql errors': (r) => r.json('errors') === undefined,
    [`[${q.name}] answered`]: (r) => r.json('data') !== undefined,
  });

  sleep(Math.random() * 2 + 0.5);
}

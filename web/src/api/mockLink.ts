import { ApolloClient, ApolloLink, NormalizedCacheObject, Observable } from '@apollo/client';
import { ALERTS_QUERY, DASHBOARD_STATS_QUERY } from './operations';
import type {
  Alert,
  AlertsQueryData,
  Appointment,
  CareReport,
  DashboardStatsQueryData,
  Patient,
} from './operations';
import { buildInitialStore, buildLiveAlert, patientRef, todayIso } from './fixtures';
import type { MockStore } from './fixtures';

/**
 * Custom ApolloLink that serves the deterministic fixture store described in
 * src/api/fixtures.ts. No HTTP, no setContext: the link dispatches purely on
 * `operation.operationName` and returns Observable results that match each
 * operation's selection set. Mutations mutate the in-memory store:
 *
 * - createPatient appends a new patient and bumps patientsCount;
 * - acknowledgeAlert stamps acknowledgedAt and decrements activeAlerts;
 * - recordVitals appends a breach alert (or returns null when in range);
 * - cancel/completeAppointment flip the appointment status;
 * - requestCareReport appends a ready report and bumps reportsReady.
 *
 * simulateLiveAlerts additionally writes new alerts straight into the Apollo
 * cache on an interval so the static GitHub Pages demo looks live.
 */

const store: MockStore = buildInitialStore();

let patientSeq = store.patients.length;
let appointmentSeq = store.appointments.length;
let reportSeq = store.reports.length;
let vitalsAlertSeq = 0;
let liveAlertSeq = 0;

export function getMockStore(): MockStore {
  return store;
}

export function resetMockStore(): void {
  const fresh = buildInitialStore();
  store.patients = fresh.patients;
  store.appointments = fresh.appointments;
  store.alerts = fresh.alerts;
  store.reports = fresh.reports;
  store.stats = fresh.stats;
  patientSeq = store.patients.length;
  appointmentSeq = store.appointments.length;
  reportSeq = store.reports.length;
  vitalsAlertSeq = 0;
  liveAlertSeq = 0;
}

function pad3(value: number): string {
  return String(value).padStart(3, '0');
}

function withStats(patch: Partial<MockStore['stats']>): void {
  store.stats = { ...store.stats, ...patch };
}

function numOrNull(value: unknown): number | null {
  return typeof value === 'number' && Number.isFinite(value) ? value : null;
}

function setAppointmentStatus(id: string, status: string): Appointment | null {
  const target = store.appointments.find((appointment) => appointment.id === id);
  if (!target) return null;
  const updated: Appointment = { ...target, status };
  store.appointments = store.appointments.map((appointment) => (appointment.id === id ? updated : appointment));
  return updated;
}

interface VitalsBreach {
  severity: string;
  message: string;
}

function describeVitalsBreach(
  heartRate: number | null,
  spo2: number | null,
  temperature: number | null,
): VitalsBreach | null {
  if (heartRate !== null && (heartRate > 120 || heartRate < 50)) {
    return { severity: 'critical', message: `Heart rate ${heartRate} bpm is outside the safe range (50-120).` };
  }
  if (spo2 !== null && spo2 < 92) {
    return { severity: 'critical', message: `SpO2 ${spo2}% is below the 92% threshold.` };
  }
  if (temperature !== null && temperature >= 38) {
    return { severity: 'high', message: `Temperature ${temperature.toFixed(1)}°C indicates a fever.` };
  }
  return null;
}

function byScheduledAtAsc(a: Appointment, b: Appointment): number {
  return a.scheduledAt.localeCompare(b.scheduledAt);
}

function handleOperation(operationName: string, variables: Record<string, unknown>): Record<string, unknown> {
  switch (operationName) {
    case 'DashboardStatsQuery':
      return { dashboardStats: { ...store.stats } };

    case 'PatientsQuery': {
      const offset = typeof variables.offset === 'number' ? variables.offset : 0;
      const limit = typeof variables.limit === 'number' ? variables.limit : null;
      const patients = store.patients.slice(offset, limit === null ? undefined : offset + limit);
      return { patients };
    }

    case 'PatientQuery': {
      const id = typeof variables.id === 'string' ? variables.id : '';
      return { patient: store.patients.find((patient) => patient.id === id) ?? null };
    }

    case 'AppointmentsByDayQuery': {
      const date = typeof variables.date === 'string' && variables.date ? variables.date : todayIso();
      const appointments = store.appointments
        .filter((appointment) => appointment.scheduledAt.slice(0, 10) === date)
        .slice()
        .sort(byScheduledAtAsc);
      return { appointmentsByDay: appointments };
    }

    case 'AlertsQuery': {
      const alerts = store.alerts.slice().sort((a, b) => b.createdAt.localeCompare(a.createdAt));
      return { alerts };
    }

    case 'CreatePatientMutation': {
      patientSeq += 1;
      const patient: Patient = {
        __typename: 'Patient',
        id: `p-${pad3(patientSeq)}`,
        name: String(variables.name),
        mrn: String(variables.mrn),
        dateOfBirth: typeof variables.dateOfBirth === 'string' ? variables.dateOfBirth : null,
        phone: typeof variables.phone === 'string' ? variables.phone : null,
        notes: typeof variables.notes === 'string' ? variables.notes : null,
      };
      store.patients = [...store.patients, patient];
      withStats({ patientsCount: store.patients.length });
      return { createPatient: patient };
    }

    case 'ScheduleAppointmentMutation': {
      appointmentSeq += 1;
      const patientId = String(variables.patientId);
      const scheduledAt = String(variables.scheduledAt);
      const appointment: Appointment = {
        __typename: 'Appointment',
        id: `apt-${pad3(appointmentSeq)}`,
        patientId,
        patient: patientRef(patientId),
        scheduledAt,
        status: 'scheduled',
        reason: typeof variables.reason === 'string' ? variables.reason : null,
      };
      store.appointments = [...store.appointments, appointment];
      if (scheduledAt.slice(0, 10) === todayIso()) {
        withStats({ appointmentsToday: store.stats.appointmentsToday + 1 });
      }
      return { scheduleAppointment: appointment };
    }

    case 'CancelAppointmentMutation':
      return { cancelAppointment: setAppointmentStatus(String(variables.id), 'cancelled') };

    case 'CompleteAppointmentMutation':
      return { completeAppointment: setAppointmentStatus(String(variables.id), 'completed') };

    case 'RecordVitalsMutation': {
      const patientId = String(variables.patientId);
      const recordedAt = String(variables.recordedAt);
      const heartRate = numOrNull(variables.heartRate);
      const spo2 = numOrNull(variables.spo2);
      const temperature = numOrNull(variables.temperature);
      const breach = describeVitalsBreach(heartRate, spo2, temperature);
      if (!breach) return { recordVitals: null };
      vitalsAlertSeq += 1;
      const alert: Alert = {
        __typename: 'Alert',
        id: `al-vitals-${pad3(vitalsAlertSeq)}`,
        patientId,
        patient: patientRef(patientId),
        severity: breach.severity,
        message: breach.message,
        acknowledgedAt: null,
        createdAt: recordedAt,
      };
      store.alerts = [...store.alerts, alert];
      withStats({ activeAlerts: store.stats.activeAlerts + 1 });
      return { recordVitals: alert };
    }

    case 'AcknowledgeAlertMutation': {
      const id = String(variables.id);
      const target = store.alerts.find((alert) => alert.id === id);
      if (!target) return { acknowledgeAlert: null };
      if (target.acknowledgedAt) return { acknowledgeAlert: target };
      const updated: Alert = { ...target, acknowledgedAt: new Date().toISOString() };
      store.alerts = store.alerts.map((alert) => (alert.id === id ? updated : alert));
      withStats({ activeAlerts: Math.max(0, store.stats.activeAlerts - 1) });
      return { acknowledgeAlert: updated };
    }

    case 'RequestCareReportMutation': {
      reportSeq += 1;
      const patientId = String(variables.patientId);
      const patient = patientRef(patientId);
      const report: CareReport = {
        __typename: 'CareReport',
        id: `rep-${pad3(reportSeq)}`,
        patientId,
        status: 'ready',
        payload: {
          summary: `${patient ? patient.name : 'Patient'} — automated care summary generated by the mock store.`,
          estimatedCostCents: 36000 + reportSeq * 2500,
          durationDays: 14,
        },
        createdAt: new Date().toISOString(),
      };
      store.reports = [...store.reports, report];
      withStats({ reportsReady: store.stats.reportsReady + 1 });
      return { requestCareReport: report };
    }

    default:
      throw new Error(`[mockLink] No fixture handler registered for operation "${operationName}".`);
  }
}

export interface MockLinkOptions {
  /** Simulated network latency per operation, in milliseconds. */
  delayMs?: number;
}

export function createMockLink(options: MockLinkOptions = {}): ApolloLink {
  const delayMs = options.delayMs ?? 40;
  return new ApolloLink((operation, _forward) => {
    return new Observable<Record<string, unknown>>((observer) => {
      const timer = setTimeout(() => {
        try {
          const data = handleOperation(operation.operationName, operation.variables);
          observer.next({ data });
          observer.complete();
        } catch (error) {
          observer.error(error instanceof Error ? error : new Error(String(error)));
        }
      }, delayMs);
      return () => {
        clearTimeout(timer);
      };
    });
  });
}

/**
 * Push a new fixture alert into the Apollo cache on an interval so the static
 * demo looks live: the alert list query gains an entry and the
 * dashboardStats.activeAlerts counter is incremented. Returns a cleanup
 * function that stops the simulation.
 */
export function simulateLiveAlerts(client: ApolloClient<NormalizedCacheObject>, intervalMs = 5000): () => void {
  const timer = setInterval(() => {
    liveAlertSeq += 1;
    const alert = buildLiveAlert(liveAlertSeq);

    const existing = client.cache.readQuery<AlertsQueryData>({ query: ALERTS_QUERY });
    const alerts = [alert, ...(existing?.alerts ?? [])];
    client.cache.writeQuery<AlertsQueryData>({ query: ALERTS_QUERY, data: { alerts } });

    const stats = client.cache.readQuery<DashboardStatsQueryData>({ query: DASHBOARD_STATS_QUERY });
    if (stats?.dashboardStats) {
      client.cache.writeQuery<DashboardStatsQueryData>({
        query: DASHBOARD_STATS_QUERY,
        data: {
          dashboardStats: { ...stats.dashboardStats, activeAlerts: stats.dashboardStats.activeAlerts + 1 },
        },
      });
    }
  }, intervalMs);
  return () => {
    clearInterval(timer);
  };
}

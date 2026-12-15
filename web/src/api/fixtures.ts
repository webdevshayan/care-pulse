import { formatDateInput } from '../lib/format.js';
import type { Alert, Appointment, CareReport, DashboardStats, Patient } from './operations';

/**
 * Deterministic fixtures backing the mock Apollo link. Timestamps are pinned
 * relative to "now" at store creation (minutes ago), and appointment dates are
 * derived from the current local calendar day, so the demo always shows a
 * coherent day sheet. Within a session the data never changes unless a
 * mutation mutates it.
 */

export interface MockStore {
  patients: Patient[];
  appointments: Appointment[];
  alerts: Alert[];
  reports: CareReport[];
  stats: DashboardStats;
}

const pad2 = (value: number): string => String(value).padStart(2, '0');
const pad3 = (value: number): string => String(value).padStart(3, '0');

export function todayIso(): string {
  return formatDateInput(new Date());
}

function atTime(dayOffset: number, hour: number, minute: number): string {
  const base = new Date();
  base.setDate(base.getDate() + dayOffset);
  return `${formatDateInput(base)}T${pad2(hour)}:${pad2(minute)}:00`;
}

function minutesAgoIso(minutes: number): string {
  return new Date(Date.now() - minutes * 60000).toISOString();
}

export const FIXTURE_PATIENTS: Patient[] = [
  {
    __typename: 'Patient',
    id: 'p-001',
    name: 'Amara Okafor',
    mrn: 'MRN-100482',
    dateOfBirth: '1954-03-12',
    phone: '+1 555-0142',
    notes: 'Type 2 diabetes; on metformin 1000 mg twice daily.',
  },
  {
    __typename: 'Patient',
    id: 'p-002',
    name: 'Daniel Reyes',
    mrn: 'MRN-100517',
    dateOfBirth: '1978-11-02',
    phone: '+1 555-0177',
    notes: 'Post-op knee replacement; follow-up imaging pending.',
  },
  {
    __typename: 'Patient',
    id: 'p-003',
    name: 'Grace Lindqvist',
    mrn: 'MRN-100563',
    dateOfBirth: '1941-06-27',
    phone: '+1 555-0189',
    notes: 'Congestive heart failure; daily weight log required.',
  },
  {
    __typename: 'Patient',
    id: 'p-004',
    name: 'Marcus Bell',
    mrn: 'MRN-100629',
    dateOfBirth: '1989-01-19',
    phone: '+1 555-0213',
    notes: 'Asthma; rescue inhaler refilled last month.',
  },
  {
    __typename: 'Patient',
    id: 'p-005',
    name: 'Priya Raman',
    mrn: 'MRN-100674',
    dateOfBirth: '1966-09-08',
    phone: '+1 555-0236',
    notes: 'Hypertension; home blood pressure monitoring twice daily.',
  },
  {
    __typename: 'Patient',
    id: 'p-006',
    name: 'Samuel Adeyemi',
    mrn: 'MRN-100711',
    dateOfBirth: '1995-04-30',
    phone: '+1 555-0258',
    notes: 'Recovering from laparoscopic appendectomy.',
  },
  {
    __typename: 'Patient',
    id: 'p-007',
    name: 'Teresa Nguyen',
    mrn: 'MRN-100758',
    dateOfBirth: '1959-12-15',
    phone: '+1 555-0281',
    notes: 'COPD; overnight oxygen at 2 L via nasal cannula.',
  },
  {
    __typename: 'Patient',
    id: 'p-008',
    name: 'Walter Simmons',
    mrn: 'MRN-100803',
    dateOfBirth: '1948-08-21',
    phone: '+1 555-0304',
    notes: 'Chronic kidney disease stage 3; nephrology review monthly.',
  },
];

export function patientRef(patientId: string): Patient | null {
  const patient = FIXTURE_PATIENTS.find((candidate) => candidate.id === patientId);
  return patient ? { ...patient } : null;
}

interface AppointmentSeed {
  patientId: string;
  dayOffset: number;
  hour: number;
  minute: number;
  status: string;
  reason: string;
}

const APPOINTMENT_SEEDS: AppointmentSeed[] = [
  { patientId: 'p-002', dayOffset: 0, hour: 8, minute: 0, status: 'completed', reason: 'Annual wellness visit' },
  { patientId: 'p-005', dayOffset: 0, hour: 8, minute: 30, status: 'scheduled', reason: 'Medication review' },
  { patientId: 'p-001', dayOffset: 0, hour: 9, minute: 0, status: 'scheduled', reason: 'Post-op knee evaluation' },
  { patientId: 'p-006', dayOffset: 0, hour: 9, minute: 30, status: 'cancelled', reason: 'Blood pressure follow-up' },
  { patientId: 'p-003', dayOffset: 0, hour: 10, minute: 0, status: 'completed', reason: 'Diabetes management check-in' },
  { patientId: 'p-008', dayOffset: 0, hour: 10, minute: 30, status: 'scheduled', reason: 'Pulmonary function re-test' },
  { patientId: 'p-004', dayOffset: 0, hour: 11, minute: 0, status: 'scheduled', reason: 'Wound dressing change' },
  { patientId: 'p-007', dayOffset: 0, hour: 13, minute: 0, status: 'scheduled', reason: 'Cardiology consult' },
  { patientId: 'p-001', dayOffset: 0, hour: 14, minute: 0, status: 'scheduled', reason: 'Nutrition counseling' },
  { patientId: 'p-002', dayOffset: 0, hour: 14, minute: 45, status: 'scheduled', reason: 'Physical therapy session' },
  { patientId: 'p-005', dayOffset: 0, hour: 16, minute: 0, status: 'scheduled', reason: 'Pre-operative screening' },
  { patientId: 'p-006', dayOffset: 0, hour: 16, minute: 30, status: 'scheduled', reason: 'Lab results review' },
  { patientId: 'p-001', dayOffset: -1, hour: 15, minute: 0, status: 'completed', reason: 'Glucose trend review' },
  { patientId: 'p-007', dayOffset: -1, hour: 11, minute: 30, status: 'completed', reason: 'Oxygen saturation review' },
  { patientId: 'p-003', dayOffset: 1, hour: 9, minute: 15, status: 'scheduled', reason: 'Heart failure weight review' },
  { patientId: 'p-004', dayOffset: 1, hour: 11, minute: 0, status: 'scheduled', reason: 'Inhaler technique coaching' },
  { patientId: 'p-008', dayOffset: 1, hour: 15, minute: 45, status: 'scheduled', reason: 'Dialysis access check' },
];

export function buildFixtureAppointments(): Appointment[] {
  return APPOINTMENT_SEEDS.map((seed, index) => ({
    __typename: 'Appointment',
    id: `apt-${pad3(index + 1)}`,
    patientId: seed.patientId,
    patient: patientRef(seed.patientId),
    scheduledAt: atTime(seed.dayOffset, seed.hour, seed.minute),
    status: seed.status,
    reason: seed.reason,
  }));
}

export function buildFixtureAlerts(): Alert[] {
  return [
    {
      __typename: 'Alert',
      id: 'al-001',
      patientId: 'p-003',
      patient: patientRef('p-003'),
      severity: 'critical',
      message: 'SpO2 dropped to 88% — below threshold.',
      acknowledgedAt: null,
      createdAt: minutesAgoIso(7),
    },
    {
      __typename: 'Alert',
      id: 'al-002',
      patientId: 'p-008',
      patient: patientRef('p-008'),
      severity: 'critical',
      message: 'Heart rate 138 bpm sustained for 5 minutes.',
      acknowledgedAt: null,
      createdAt: minutesAgoIso(21),
    },
    {
      __typename: 'Alert',
      id: 'al-003',
      patientId: 'p-005',
      patient: patientRef('p-005'),
      severity: 'high',
      message: 'Home blood pressure reading 178/104 reported.',
      acknowledgedAt: null,
      createdAt: minutesAgoIso(48),
    },
    {
      __typename: 'Alert',
      id: 'al-004',
      patientId: 'p-007',
      patient: patientRef('p-007'),
      severity: 'high',
      message: 'Overnight oxygen concentrator disconnected.',
      acknowledgedAt: null,
      createdAt: minutesAgoIso(122),
    },
    {
      __typename: 'Alert',
      id: 'al-005',
      patientId: 'p-001',
      patient: patientRef('p-001'),
      severity: 'high',
      message: 'Glucose reading 41 mg/dL — hypoglycemia risk.',
      acknowledgedAt: minutesAgoIso(238),
      createdAt: minutesAgoIso(297),
    },
    {
      __typename: 'Alert',
      id: 'al-006',
      patientId: 'p-006',
      patient: patientRef('p-006'),
      severity: 'medium',
      message: 'Missed the scheduled vitals check-in.',
      acknowledgedAt: minutesAgoIso(302),
      createdAt: minutesAgoIso(361),
    },
  ];
}

export function buildFixtureReports(): CareReport[] {
  return [
    {
      __typename: 'CareReport',
      id: 'rep-001',
      patientId: 'p-001',
      status: 'ready',
      payload: {
        summary: 'Weekly glucose trend — stable across all seven days.',
        estimatedCostCents: 42500,
        durationDays: 7,
      },
      createdAt: minutesAgoIso(1580),
    },
    {
      __typename: 'CareReport',
      id: 'rep-002',
      patientId: 'p-005',
      status: 'ready',
      payload: {
        summary: 'Hypertension month in review — two readings above target.',
        estimatedCostCents: 38000,
        durationDays: 30,
      },
      createdAt: minutesAgoIso(187),
    },
  ];
}

export const FIXTURE_STATS: DashboardStats = {
  __typename: 'DashboardStats',
  patientsCount: 8,
  appointmentsToday: 12,
  activeAlerts: 4,
  reportsReady: 2,
};

/** Script cycled through by simulateLiveAlerts so the demo feed keeps moving. */
export interface LiveAlertSeed {
  patientId: string;
  severity: string;
  message: string;
}

export const LIVE_ALERT_SCRIPT: LiveAlertSeed[] = [
  { patientId: 'p-003', severity: 'critical', message: 'SpO2 dipped to 86% during sleep monitoring.' },
  { patientId: 'p-005', severity: 'high', message: 'Kiosk blood pressure captured 182/109.' },
  { patientId: 'p-002', severity: 'medium', message: 'Reported increased knee pain after physical therapy.' },
  { patientId: 'p-008', severity: 'high', message: 'Wearable ECG flagged heart rate 132 bpm.' },
];

export function buildLiveAlert(seq: number): Alert {
  const seed = LIVE_ALERT_SCRIPT[(seq - 1) % LIVE_ALERT_SCRIPT.length];
  return {
    __typename: 'Alert',
    id: `al-live-${pad3(seq)}-${Date.now()}`,
    patientId: seed.patientId,
    patient: patientRef(seed.patientId),
    severity: seed.severity,
    message: seed.message,
    acknowledgedAt: null,
    createdAt: new Date().toISOString(),
  };
}

export function buildInitialStore(): MockStore {
  const patients = FIXTURE_PATIENTS.map((patient) => ({ ...patient }));
  const appointments = buildFixtureAppointments();
  const alerts = buildFixtureAlerts();
  const reports = buildFixtureReports();
  const today = todayIso();
  return {
    patients,
    appointments,
    alerts,
    reports,
    stats: {
      __typename: 'DashboardStats',
      patientsCount: patients.length,
      appointmentsToday: appointments.filter((appointment) => appointment.scheduledAt.slice(0, 10) === today).length,
      activeAlerts: alerts.filter((alert) => !alert.acknowledgedAt).length,
      reportsReady: reports.filter((report) => report.status === 'ready').length,
    },
  };
}

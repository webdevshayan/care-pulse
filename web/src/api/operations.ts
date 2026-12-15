import { gql } from '@apollo/client';
import type { TypedDocumentNode } from '@graphql-typed-document-node/core';

/**
 * GraphQL surface of the Care Pulse backend (Phoenix + Absinthe).
 * Every document below mirrors the backend schema one-to-one; the mock link
 * in src/api/mockLink.ts dispatches on these operation names.
 */

/* ---------------------------------- Types --------------------------------- */

export interface Patient {
  __typename: 'Patient';
  id: string;
  name: string;
  mrn: string;
  dateOfBirth: string | null;
  phone: string | null;
  notes: string | null;
}

/** Patient reference embedded in appointment and alert payloads. */
export interface PatientRef {
  __typename: 'Patient';
  id: string;
  name: string;
  mrn: string;
}

export interface Appointment {
  __typename: 'Appointment';
  id: string;
  patientId: string;
  patient: PatientRef | null;
  scheduledAt: string;
  status: string;
  reason: string | null;
}

export interface Vitals {
  __typename: 'Vitals';
  id: string;
  patientId: string;
  recordedAt: string;
  heartRate: number | null;
  spo2: number | null;
  temperature: number | null;
}

export interface Alert {
  __typename: 'Alert';
  id: string;
  patientId: string;
  patient: PatientRef | null;
  severity: string;
  message: string;
  acknowledgedAt: string | null;
  createdAt: string;
}

export interface CareReportPayload {
  summary?: string;
  estimatedCostCents?: number;
  durationDays?: number;
  [key: string]: unknown;
}

export interface CareReport {
  __typename: 'CareReport';
  id: string;
  patientId: string;
  status: string;
  payload: CareReportPayload | null;
  createdAt: string;
}

export interface DashboardStats {
  __typename: 'DashboardStats';
  patientsCount: number;
  appointmentsToday: number;
  activeAlerts: number;
  reportsReady: number;
}

/* ----------------------------- Operation shapes ---------------------------- */

export interface PatientsQueryVariables {
  limit?: number | null;
  offset?: number | null;
}
export interface PatientsQueryData {
  patients: Patient[];
}

export interface PatientQueryVariables {
  id: string;
}
export interface PatientQueryData {
  patient: Patient | null;
}

export interface AppointmentsByDayQueryVariables {
  date: string;
}
export interface AppointmentsByDayQueryData {
  appointmentsByDay: Appointment[];
}

export interface AlertsQueryData {
  alerts: Alert[];
}

export interface DashboardStatsQueryData {
  dashboardStats: DashboardStats;
}

export interface CreatePatientMutationVariables {
  name: string;
  mrn: string;
  dateOfBirth?: string | null;
  phone?: string | null;
  notes?: string | null;
}
export interface CreatePatientMutationData {
  createPatient: Patient;
}

export interface ScheduleAppointmentMutationVariables {
  patientId: string;
  scheduledAt: string;
  reason?: string | null;
}
export interface ScheduleAppointmentMutationData {
  scheduleAppointment: Appointment;
}

export interface AppointmentByIdMutationVariables {
  id: string;
}
export interface CancelAppointmentMutationData {
  cancelAppointment: Appointment | null;
}
export interface CompleteAppointmentMutationData {
  completeAppointment: Appointment | null;
}

export interface RecordVitalsMutationVariables {
  patientId: string;
  recordedAt: string;
  heartRate?: number | null;
  spo2?: number | null;
  temperature?: number | null;
}
export interface RecordVitalsMutationData {
  recordVitals: Alert | null;
}

export interface AcknowledgeAlertMutationVariables {
  id: string;
}
export interface AcknowledgeAlertMutationData {
  acknowledgeAlert: Alert | null;
}

export interface RequestCareReportMutationVariables {
  patientId: string;
}
export interface RequestCareReportMutationData {
  requestCareReport: CareReport;
}

export interface AlertCreatedSubscriptionVariables {
  patientId?: string | null;
}
export interface AlertCreatedSubscriptionData {
  alertCreated: Alert;
}

/* --------------------------------- Queries -------------------------------- */

export const PATIENTS_QUERY: TypedDocumentNode<PatientsQueryData, PatientsQueryVariables> = gql`
  query PatientsQuery($limit: Int, $offset: Int) {
    patients(limit: $limit, offset: $offset) {
      id
      name
      mrn
      dateOfBirth
      phone
      notes
    }
  }
`;

export const PATIENT_QUERY: TypedDocumentNode<PatientQueryData, PatientQueryVariables> = gql`
  query PatientQuery($id: ID!) {
    patient(id: $id) {
      id
      name
      mrn
      dateOfBirth
      phone
      notes
    }
  }
`;

export const APPOINTMENTS_BY_DAY_QUERY: TypedDocumentNode<
  AppointmentsByDayQueryData,
  AppointmentsByDayQueryVariables
> = gql`
  query AppointmentsByDayQuery($date: Date!) {
    appointmentsByDay(date: $date) {
      id
      patientId
      patient {
        id
        name
        mrn
      }
      scheduledAt
      status
      reason
    }
  }
`;

export const ALERTS_QUERY: TypedDocumentNode<AlertsQueryData, Record<string, never>> = gql`
  query AlertsQuery {
    alerts {
      id
      patientId
      patient {
        id
        name
        mrn
      }
      severity
      message
      acknowledgedAt
      createdAt
    }
  }
`;

export const DASHBOARD_STATS_QUERY: TypedDocumentNode<DashboardStatsQueryData, Record<string, never>> = gql`
  query DashboardStatsQuery {
    dashboardStats {
      patientsCount
      appointmentsToday
      activeAlerts
      reportsReady
    }
  }
`;

/* -------------------------------- Mutations ------------------------------- */

export const CREATE_PATIENT_MUTATION: TypedDocumentNode<
  CreatePatientMutationData,
  CreatePatientMutationVariables
> = gql`
  mutation CreatePatientMutation($name: String!, $mrn: String!, $dateOfBirth: Date, $phone: String, $notes: String) {
    createPatient(name: $name, mrn: $mrn, dateOfBirth: $dateOfBirth, phone: $phone, notes: $notes) {
      id
      name
      mrn
      dateOfBirth
      phone
      notes
    }
  }
`;

export const SCHEDULE_APPOINTMENT_MUTATION: TypedDocumentNode<
  ScheduleAppointmentMutationData,
  ScheduleAppointmentMutationVariables
> = gql`
  mutation ScheduleAppointmentMutation($patientId: ID!, $scheduledAt: DateTime!, $reason: String) {
    scheduleAppointment(patientId: $patientId, scheduledAt: $scheduledAt, reason: $reason) {
      id
      patientId
      patient {
        id
        name
        mrn
      }
      scheduledAt
      status
      reason
    }
  }
`;

export const CANCEL_APPOINTMENT_MUTATION: TypedDocumentNode<
  CancelAppointmentMutationData,
  AppointmentByIdMutationVariables
> = gql`
  mutation CancelAppointmentMutation($id: ID!) {
    cancelAppointment(id: $id) {
      id
      patientId
      patient {
        id
        name
        mrn
      }
      scheduledAt
      status
      reason
    }
  }
`;

export const COMPLETE_APPOINTMENT_MUTATION: TypedDocumentNode<
  CompleteAppointmentMutationData,
  AppointmentByIdMutationVariables
> = gql`
  mutation CompleteAppointmentMutation($id: ID!) {
    completeAppointment(id: $id) {
      id
      patientId
      patient {
        id
        name
        mrn
      }
      scheduledAt
      status
      reason
    }
  }
`;

export const RECORD_VITALS_MUTATION: TypedDocumentNode<
  RecordVitalsMutationData,
  RecordVitalsMutationVariables
> = gql`
  mutation RecordVitalsMutation($patientId: ID!, $recordedAt: DateTime!, $heartRate: Int, $spo2: Int, $temperature: Float) {
    recordVitals(patientId: $patientId, recordedAt: $recordedAt, heartRate: $heartRate, spo2: $spo2, temperature: $temperature) {
      id
      patientId
      patient {
        id
        name
        mrn
      }
      severity
      message
      acknowledgedAt
      createdAt
    }
  }
`;

export const ACKNOWLEDGE_ALERT_MUTATION: TypedDocumentNode<
  AcknowledgeAlertMutationData,
  AcknowledgeAlertMutationVariables
> = gql`
  mutation AcknowledgeAlertMutation($id: ID!) {
    acknowledgeAlert(id: $id) {
      id
      patientId
      patient {
        id
        name
        mrn
      }
      severity
      message
      acknowledgedAt
      createdAt
    }
  }
`;

export const REQUEST_CARE_REPORT_MUTATION: TypedDocumentNode<
  RequestCareReportMutationData,
  RequestCareReportMutationVariables
> = gql`
  mutation RequestCareReportMutation($patientId: ID!) {
    requestCareReport(patientId: $patientId) {
      id
      patientId
      status
      payload
      createdAt
    }
  }
`;

/* ------------------------------- Subscription ------------------------------ */

export const ALERT_CREATED_SUBSCRIPTION: TypedDocumentNode<
  AlertCreatedSubscriptionData,
  AlertCreatedSubscriptionVariables
> = gql`
  subscription AlertCreatedSubscription($patientId: ID) {
    alertCreated(patientId: $patientId) {
      id
      patientId
      patient {
        id
        name
        mrn
      }
      severity
      message
      acknowledgedAt
      createdAt
    }
  }
`;

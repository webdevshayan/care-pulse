import { useCallback, useState } from 'react';
import { useMutation, useQuery } from '@apollo/client';
import styled from '@emotion/styled';
import {
  APPOINTMENTS_BY_DAY_QUERY,
  CANCEL_APPOINTMENT_MUTATION,
  COMPLETE_APPOINTMENT_MUTATION,
} from '../api/operations';
import type { Appointment } from '../api/operations';
import { AppointmentTable } from '../components/AppointmentTable';
import { EmptyState } from '../components/EmptyState';
import { PageHeader } from '../components/PageHeader';
import { Toast, type ToastMessage } from '../components/Toast';
import { formatDate, formatDateInput, formatTime } from '../lib/format.js';
import { tokens } from '../theme/tokens';

const Stack = styled.div`
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.xl}px;
  max-width: 1240px;
  margin: 0 auto;
  width: 100%;
`;

const Panel = styled.section`
  background: ${tokens.color.card};
  border: 1px solid ${tokens.color.border};
  border-radius: ${tokens.radius.lg}px;
  box-shadow: ${tokens.shadow.card};
  padding: ${tokens.space.lg}px;
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.md}px;
`;

const DateRow = styled.div`
  display: flex;
  align-items: center;
  gap: ${tokens.space.md}px;
  flex-wrap: wrap;

  label {
    font-size: ${tokens.type.size.sm}px;
    font-weight: ${tokens.type.weight.semibold};
    color: ${tokens.color.inkSoft};
  }

  input {
    border: 1px solid ${tokens.color.border};
    border-radius: ${tokens.radius.md}px;
    padding: ${tokens.space.xs}px ${tokens.space.md}px;
    font-size: ${tokens.type.size.md}px;
    background: ${tokens.color.surface};
    color: ${tokens.color.ink};
  }

  span {
    font-size: ${tokens.type.size.sm}px;
    color: ${tokens.color.muted};
  }
`;

const Muted = styled.p`
  color: ${tokens.color.muted};
  font-size: ${tokens.type.size.sm}px;
`;

export function Appointments() {
  const [date, setDate] = useState(formatDateInput());
  const appointmentsQuery = useQuery(APPOINTMENTS_BY_DAY_QUERY, { variables: { date } });
  const [cancelAppointment] = useMutation(CANCEL_APPOINTMENT_MUTATION, {
    refetchQueries: ['AppointmentsByDayQuery'],
  });
  const [completeAppointment] = useMutation(COMPLETE_APPOINTMENT_MUTATION, {
    refetchQueries: ['AppointmentsByDayQuery'],
  });
  const [toast, setToast] = useState<ToastMessage | null>(null);
  const dismissToast = useCallback(() => setToast(null), []);

  const handleCancel = async (appointment: Appointment) => {
    try {
      await cancelAppointment({ variables: { id: appointment.id } });
      setToast({
        id: Date.now(),
        tone: 'info',
        text: `Cancelled the ${formatTime(appointment.scheduledAt)} slot for ${
          appointment.patient?.name ?? 'the patient'
        }.`,
      });
    } catch {
      setToast({ id: Date.now(), tone: 'danger', text: 'Could not cancel the appointment.' });
    }
  };

  const handleComplete = async (appointment: Appointment) => {
    try {
      await completeAppointment({ variables: { id: appointment.id } });
      setToast({
        id: Date.now(),
        tone: 'success',
        text: `Marked the ${formatTime(appointment.scheduledAt)} visit for ${
          appointment.patient?.name ?? 'the patient'
        } as completed.`,
      });
    } catch {
      setToast({ id: Date.now(), tone: 'danger', text: 'Could not complete the appointment.' });
    }
  };

  const appointments = appointmentsQuery.data?.appointmentsByDay ?? [];

  return (
    <Stack>
      <PageHeader
        title="Appointments"
        subtitle="Review the day sheet and keep appointment statuses current."
      />
      <Panel>
        <DateRow>
          <label htmlFor="appt-date">Day sheet date</label>
          <input
            id="appt-date"
            type="date"
            value={date}
            onChange={(event) => setDate(event.target.value || formatDateInput())}
          />
          <span>
            {appointmentsQuery.loading && !appointmentsQuery.data
              ? 'Loading day sheet…'
              : `${appointments.length} appointments on ${formatDate(`${date}T12:00:00`)}`}
          </span>
        </DateRow>
        {appointmentsQuery.error ? (
          <Muted role="alert">Failed to load appointments: {appointmentsQuery.error.message}</Muted>
        ) : null}
        <AppointmentTable
          appointments={appointments}
          onCancel={handleCancel}
          onComplete={handleComplete}
          emptyState={
            <EmptyState
              title="No appointments"
              description={`Nothing is scheduled for ${formatDate(`${date}T12:00:00`)}.`}
            />
          }
        />
      </Panel>
      <Toast toast={toast} onDismiss={dismissToast} />
    </Stack>
  );
}

import type { ReactNode } from 'react';
import styled from '@emotion/styled';
import type { Appointment } from '../api/operations';
import { formatTime } from '../lib/format.js';
import { tokens } from '../theme/tokens';
import { Badge, type BadgeVariant } from './Badge';
import { Button } from './Button';
import { DataTable, type Column } from './DataTable';

const statusVariant = (status: string): BadgeVariant =>
  status === 'completed' ? 'success' : status === 'cancelled' ? 'danger' : 'neutral';

const ActionsCell = styled.div`
  display: inline-flex;
  gap: ${tokens.space.xs}px;
  justify-content: flex-end;
`;

export interface AppointmentTableProps {
  appointments: Appointment[];
  onCancel?: (appointment: Appointment) => void;
  onComplete?: (appointment: Appointment) => void;
  emptyState?: ReactNode;
  caption?: string;
}

export function AppointmentTable({ appointments, onCancel, onComplete, emptyState, caption }: AppointmentTableProps) {
  const columns: Column<Appointment>[] = [
    { key: 'scheduledAt', header: 'Time', render: (appointment) => formatTime(appointment.scheduledAt), width: '96px' },
    { key: 'patient', header: 'Patient', render: (appointment) => appointment.patient?.name ?? 'Unknown patient' },
    { key: 'reason', header: 'Reason', render: (appointment) => appointment.reason ?? '—' },
    {
      key: 'status',
      header: 'Status',
      render: (appointment) => <Badge variant={statusVariant(appointment.status)}>{appointment.status}</Badge>,
      width: '120px',
    },
  ];

  if (onCancel || onComplete) {
    columns.push({
      key: 'actions',
      header: 'Actions',
      align: 'right',
      render: (appointment) => (
        <ActionsCell>
          <Button
            variant="ghost"
            size="sm"
            disabled={appointment.status !== 'scheduled'}
            onClick={() => onCancel?.(appointment)}
          >
            Cancel
          </Button>
          <Button
            variant="primary"
            size="sm"
            disabled={appointment.status !== 'scheduled'}
            onClick={() => onComplete?.(appointment)}
          >
            Complete
          </Button>
        </ActionsCell>
      ),
    });
  }

  return (
    <DataTable
      columns={columns}
      rows={appointments}
      rowKey={(appointment) => appointment.id}
      emptyState={emptyState}
      caption={caption}
    />
  );
}

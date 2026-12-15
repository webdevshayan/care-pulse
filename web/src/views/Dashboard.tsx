import { useMemo } from 'react';
import { useQuery } from '@apollo/client';
import styled from '@emotion/styled';
import { APPOINTMENTS_BY_DAY_QUERY, DASHBOARD_STATS_QUERY } from '../api/operations';
import { AlertFeed } from '../components/AlertFeed';
import { AppointmentTable } from '../components/AppointmentTable';
import { EmptyState } from '../components/EmptyState';
import { PageHeader } from '../components/PageHeader';
import { StatCard } from '../components/StatCard';
import { formatDate, formatDateInput } from '../lib/format.js';
import { tokens } from '../theme/tokens';

const Stack = styled.div`
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.xl}px;
  max-width: 1240px;
  margin: 0 auto;
  width: 100%;
`;

const StatGrid = styled.div`
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: ${tokens.space.lg}px;

  @media (max-width: 1100px) {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
`;

const Panels = styled.div`
  display: grid;
  grid-template-columns: minmax(0, 1.25fr) minmax(0, 1fr);
  gap: ${tokens.space.lg}px;
  align-items: start;

  @media (max-width: 1100px) {
    grid-template-columns: minmax(0, 1fr);
  }
`;

const Panel = styled.section`
  background: ${tokens.color.card};
  border: 1px solid ${tokens.color.border};
  border-radius: ${tokens.radius.lg}px;
  box-shadow: ${tokens.shadow.card};
  padding: ${tokens.space.lg}px;
`;

const PanelTitle = styled.h2`
  font-size: ${tokens.type.size.lg}px;
  margin-bottom: ${tokens.space.md}px;
`;

const Muted = styled.p`
  color: ${tokens.color.muted};
  font-size: ${tokens.type.size.sm}px;
`;

export function Dashboard() {
  const stats = useQuery(DASHBOARD_STATS_QUERY);
  const schedule = useQuery(APPOINTMENTS_BY_DAY_QUERY, { variables: { date: formatDateInput() } });

  const upcoming = useMemo(() => {
    const appointments = schedule.data?.appointmentsByDay ?? [];
    return appointments.filter((appointment) => appointment.status === 'scheduled').slice(0, 6);
  }, [schedule.data]);

  const summary = stats.data?.dashboardStats;

  return (
    <Stack>
      <PageHeader
        title="Care team overview"
        subtitle={`Live snapshot for ${formatDate(new Date().toISOString())}`}
      />
      <StatGrid>
        <StatCard
          label="Patients in care"
          value={summary ? summary.patientsCount : '—'}
          hint="Charts under active management"
        />
        <StatCard
          label="Appointments today"
          value={summary ? summary.appointmentsToday : '—'}
          hint="Scheduled, completed and cancelled"
        />
        <StatCard
          label="Active alerts"
          value={summary ? summary.activeAlerts : '—'}
          hint="Unacknowledged clinical breaches"
          tone="danger"
        />
        <StatCard
          label="Reports ready"
          value={summary ? summary.reportsReady : '—'}
          hint="Generated care summaries"
          tone="success"
        />
      </StatGrid>
      <Panels>
        <AlertFeed title="Alert feed" />
        <Panel>
          <PanelTitle>Today's schedule</PanelTitle>
          {schedule.loading && !schedule.data ? (
            <Muted>Loading schedule…</Muted>
          ) : (
            <AppointmentTable
              appointments={upcoming}
              emptyState={
                <EmptyState
                  title="Nothing upcoming"
                  description="No scheduled appointments remain on today's day sheet."
                />
              }
            />
          )}
        </Panel>
      </Panels>
      {stats.error ? (
        <Muted role="alert">Failed to load dashboard stats: {stats.error.message}</Muted>
      ) : null}
    </Stack>
  );
}

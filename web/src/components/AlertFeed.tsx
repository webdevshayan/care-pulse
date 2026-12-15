import { useEffect } from 'react';
import { useMutation, useQuery } from '@apollo/client';
import styled from '@emotion/styled';
import { ALERT_CREATED_SUBSCRIPTION, ALERTS_QUERY, ACKNOWLEDGE_ALERT_MUTATION } from '../api/operations';
import type { Alert } from '../api/operations';
import { SUBSCRIPTIONS_ENABLED } from '../lib/env';
import { relativeTime } from '../lib/format.js';
import { tokens } from '../theme/tokens';
import { Badge, type BadgeVariant } from './Badge';
import { EmptyState } from './EmptyState';

const severityVariant = (severity: string): BadgeVariant =>
  severity === 'critical' ? 'danger' : severity === 'high' ? 'warn' : 'neutral';

const FeedCard = styled.section`
  background: ${tokens.color.card};
  border: 1px solid ${tokens.color.border};
  border-radius: ${tokens.radius.lg}px;
  box-shadow: ${tokens.shadow.card};
  padding: ${tokens.space.lg}px;
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.md}px;
`;

const FeedHeader = styled.div`
  display: flex;
  align-items: baseline;
  justify-content: space-between;

  h2 {
    font-size: ${tokens.type.size.lg}px;
  }

  span {
    font-size: ${tokens.type.size.sm}px;
    color: ${tokens.color.muted};
  }
`;

const FeedList = styled.ul`
  list-style: none;
  margin: 0;
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.sm}px;
  max-height: 430px;
  overflow-y: auto;
`;

const FeedItem = styled.li<{ acknowledged: boolean }>`
  border: 1px solid ${tokens.color.border};
  border-radius: ${tokens.radius.md}px;
  padding: ${tokens.space.md}px;
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.xs}px;
  background: ${(props) => (props.acknowledged ? tokens.color.surface : tokens.color.card)};
  opacity: ${(props) => (props.acknowledged ? 0.72 : 1)};

  p {
    font-size: ${tokens.type.size.md}px;
    color: ${tokens.color.ink};
    font-weight: ${tokens.type.weight.medium};
  }
`;

const BadgeRow = styled.div`
  display: flex;
  align-items: center;
  gap: ${tokens.space.xs}px;
  flex-wrap: wrap;
`;

const FeedMeta = styled.div`
  display: flex;
  justify-content: space-between;
  gap: ${tokens.space.sm}px;
  font-size: ${tokens.type.size.sm}px;
  color: ${tokens.color.muted};
`;

const Muted = styled.p`
  color: ${tokens.color.muted};
  font-size: ${tokens.type.size.sm}px;
`;

const AlertError = styled.p`
  color: ${tokens.color.danger.fg};
  font-size: ${tokens.type.size.sm}px;
`;

const AckButton = styled.button`
  align-self: flex-start;
  border: 1px solid ${tokens.color.border};
  background: transparent;
  border-radius: ${tokens.radius.md}px;
  padding: 4px 10px;
  font-size: ${tokens.type.size.sm}px;
  font-weight: ${tokens.type.weight.semibold};
  color: ${tokens.color.primary[600]};
  cursor: pointer;

  &:hover:not(:disabled) {
    background: ${tokens.color.surface};
  }

  &:disabled {
    opacity: 0.5;
    cursor: not-allowed;
  }
`;

export function AlertFeed({ title = 'Alert feed' }: { title?: string }) {
  const { data, loading, error, subscribeToMore } = useQuery(ALERTS_QUERY);
  const [acknowledgeAlert] = useMutation(ACKNOWLEDGE_ALERT_MUTATION, {
    refetchQueries: ['AlertsQuery', 'DashboardStatsQuery'],
  });

  // In live mode (VITE_WS_URL set), attach the alertCreated subscription so
  // newly published backend alerts land in the cached list automatically.
  // In mock mode the simulation writes into the cache directly, so no
  // subscription is attempted.
  useEffect(() => {
    if (!SUBSCRIPTIONS_ENABLED) return undefined;
    const unsubscribe = subscribeToMore({
      document: ALERT_CREATED_SUBSCRIPTION,
      updateQuery: (previous, { subscriptionData }) => {
        const incoming: Alert | undefined = subscriptionData.data?.alertCreated;
        if (!incoming || previous.alerts.some((alert) => alert.id === incoming.id)) return previous;
        return { alerts: [incoming, ...previous.alerts] };
      },
    });
    return () => unsubscribe();
  }, [subscribeToMore]);

  const alerts = data?.alerts ?? [];

  return (
    <FeedCard>
      <FeedHeader>
        <h2>{title}</h2>
        <span>{alerts.length} total</span>
      </FeedHeader>
      {loading && !data ? <Muted>Loading alerts…</Muted> : null}
      {error ? <AlertError role="alert">Could not load alerts: {error.message}</AlertError> : null}
      {!loading && !error && alerts.length === 0 ? (
        <EmptyState title="No alerts" description="The alert feed is clear right now." />
      ) : null}
      <FeedList>
        {alerts.map((alert) => (
          <FeedItem key={alert.id} acknowledged={Boolean(alert.acknowledgedAt)}>
            <BadgeRow>
              <Badge variant={severityVariant(alert.severity)}>{alert.severity}</Badge>
              {alert.acknowledgedAt ? <Badge variant="neutral">Acknowledged</Badge> : null}
            </BadgeRow>
            <p>{alert.message}</p>
            <FeedMeta>
              <span>{alert.patient?.name ?? 'Unknown patient'}</span>
              <span>{relativeTime(alert.createdAt)}</span>
            </FeedMeta>
            {alert.acknowledgedAt ? null : (
              <AckButton type="button" onClick={() => acknowledgeAlert({ variables: { id: alert.id } })}>
                Acknowledge
              </AckButton>
            )}
          </FeedItem>
        ))}
      </FeedList>
    </FeedCard>
  );
}

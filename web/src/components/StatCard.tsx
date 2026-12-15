import type { ReactNode } from 'react';
import styled from '@emotion/styled';
import { tokens } from '../theme/tokens';

export type StatTone = 'default' | 'success' | 'warning' | 'danger';

const toneAccent: Record<StatTone, string> = {
  default: tokens.color.primary[600],
  success: tokens.color.success.solid,
  warning: tokens.color.warning.solid,
  danger: tokens.color.danger.solid,
};

const Card = styled.section<{ tone: StatTone }>`
  background: ${tokens.color.card};
  border: 1px solid ${tokens.color.border};
  border-left: 4px solid ${(props) => toneAccent[props.tone]};
  border-radius: ${tokens.radius.lg}px;
  box-shadow: ${tokens.shadow.card};
  padding: ${tokens.space.lg}px;
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.xs}px;
`;

const Value = styled.div`
  font-size: ${tokens.type.size.xxl}px;
  font-weight: ${tokens.type.weight.bold};
  color: ${tokens.color.ink};
  line-height: 1.1;
`;

const Label = styled.div`
  font-size: ${tokens.type.size.xs}px;
  font-weight: ${tokens.type.weight.semibold};
  text-transform: uppercase;
  letter-spacing: 0.06em;
  color: ${tokens.color.muted};
`;

const Hint = styled.div`
  font-size: ${tokens.type.size.sm}px;
  color: ${tokens.color.inkSoft};
`;

export function StatCard({
  label,
  value,
  hint,
  tone = 'default',
}: {
  label: string;
  value: ReactNode;
  hint?: string;
  tone?: StatTone;
}) {
  return (
    <Card tone={tone} data-stat-card={label}>
      <Value>{value}</Value>
      <Label>{label}</Label>
      {hint ? <Hint>{hint}</Hint> : null}
    </Card>
  );
}

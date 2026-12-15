import type { ReactNode } from 'react';
import { keyframes } from '@emotion/react';
import styled from '@emotion/styled';
import { tokens } from '../theme/tokens';

export type BadgeVariant = 'success' | 'warn' | 'danger' | 'neutral';

const pulseRing = keyframes`
  0% { box-shadow: 0 0 0 0 rgba(21, 128, 61, 0.45); }
  70% { box-shadow: 0 0 0 7px rgba(21, 128, 61, 0); }
  100% { box-shadow: 0 0 0 0 rgba(21, 128, 61, 0); }
`;

const variantCss: Record<BadgeVariant, string> = {
  success: `background: ${tokens.color.success.bg}; color: ${tokens.color.success.fg};`,
  warn: `background: ${tokens.color.warning.bg}; color: ${tokens.color.warning.fg};`,
  danger: `background: ${tokens.color.danger.bg}; color: ${tokens.color.danger.fg};`,
  neutral: `background: ${tokens.color.neutral.bg}; color: ${tokens.color.neutral.fg};`,
};

const BadgeEl = styled.span<{ variant: BadgeVariant; pulse: boolean }>`
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 2px ${tokens.space.sm}px;
  border-radius: ${tokens.radius.pill}px;
  font-size: ${tokens.type.size.xs}px;
  font-weight: ${tokens.type.weight.semibold};
  letter-spacing: 0.04em;
  text-transform: uppercase;
  white-space: nowrap;
  ${(props) => variantCss[props.variant]}
  ${(props) => (props.pulse ? `animation: ${pulseRing} 1.8s ease-out infinite;` : '')}
`;

const PulseDot = styled.span`
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: currentColor;
  flex-shrink: 0;
`;

export function Badge({
  variant = 'neutral',
  pulse = false,
  children,
}: {
  variant?: BadgeVariant;
  pulse?: boolean;
  children: ReactNode;
}) {
  return (
    <BadgeEl variant={variant} pulse={pulse} data-variant={variant} data-pulse={pulse ? 'true' : undefined}>
      {pulse ? <PulseDot /> : null}
      {children}
    </BadgeEl>
  );
}

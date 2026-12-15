import type { ReactNode } from 'react';
import styled from '@emotion/styled';
import { tokens } from '../theme/tokens';

const Wrap = styled.div`
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: ${tokens.space.sm}px;
  text-align: center;
  padding: ${tokens.space.xl}px ${tokens.space.lg}px;
  border: 1px dashed ${tokens.color.border};
  border-radius: ${tokens.radius.md}px;
  background: ${tokens.color.surface};

  h3 {
    color: ${tokens.color.ink};
    font-size: ${tokens.type.size.md}px;
    font-weight: ${tokens.type.weight.semibold};
  }

  p {
    font-size: ${tokens.type.size.sm}px;
    color: ${tokens.color.muted};
    max-width: 380px;
  }
`;

export function EmptyState({
  title,
  description,
  icon,
}: {
  title: string;
  description?: string;
  icon?: ReactNode;
}) {
  return (
    <Wrap role="status">
      {icon ?? (
        <svg width="34" height="34" viewBox="0 0 34 34" fill="none" aria-hidden="true">
          <circle cx="17" cy="17" r="15" stroke={tokens.color.border} strokeWidth="2" />
          <path d="M11 17h12M17 11v12" stroke={tokens.color.muted} strokeWidth="2" strokeLinecap="round" />
        </svg>
      )}
      <h3>{title}</h3>
      {description ? <p>{description}</p> : null}
    </Wrap>
  );
}

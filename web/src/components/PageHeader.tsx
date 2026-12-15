import type { ReactNode } from 'react';
import styled from '@emotion/styled';
import { tokens } from '../theme/tokens';

const Row = styled.header`
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: ${tokens.space.lg}px;
  flex-wrap: wrap;
`;

const Titles = styled.div`
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.xs}px;
`;

const Subtitle = styled.p`
  color: ${tokens.color.muted};
  font-size: ${tokens.type.size.md}px;
`;

const Actions = styled.div`
  display: flex;
  align-items: center;
  gap: ${tokens.space.sm}px;
`;

export function PageHeader({
  title,
  subtitle,
  actions,
}: {
  title: string;
  subtitle?: ReactNode;
  actions?: ReactNode;
}) {
  return (
    <Row>
      <Titles>
        <h1>{title}</h1>
        {subtitle ? <Subtitle>{subtitle}</Subtitle> : null}
      </Titles>
      {actions ? <Actions>{actions}</Actions> : null}
    </Row>
  );
}

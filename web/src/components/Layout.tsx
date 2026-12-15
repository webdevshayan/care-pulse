import type { ReactNode } from 'react';
import { NavLink } from 'react-router-dom';
import styled from '@emotion/styled';
import { tokens } from '../theme/tokens';
import { IS_MOCK_MODE } from '../lib/env';
import { formatDate } from '../lib/format.js';
import { Badge } from './Badge';

const NAV_ITEMS = [
  { to: '/', label: 'Dashboard', end: true },
  { to: '/patients', label: 'Patients', end: false },
  { to: '/appointments', label: 'Appointments', end: false },
] as const;

const Shell = styled.div`
  display: flex;
  min-height: 100vh;
  background: ${tokens.color.surface};
`;

const Sidebar = styled.aside`
  width: 240px;
  flex-shrink: 0;
  background: ${tokens.color.primary[900]};
  color: #ffffff;
  display: flex;
  flex-direction: column;

  @media (max-width: 860px) {
    width: 72px;
  }
`;

const Brand = styled.div`
  display: flex;
  align-items: center;
  gap: ${tokens.space.md}px;
  padding: ${tokens.space.xl}px ${tokens.space.lg}px;
  border-bottom: 1px solid rgba(255, 255, 255, 0.08);

  @media (max-width: 860px) {
    justify-content: center;
    padding: ${tokens.space.lg}px ${tokens.space.xs}px;
  }
`;

const BrandName = styled.div`
  font-size: ${tokens.type.size.lg}px;
  font-weight: ${tokens.type.weight.bold};

  @media (max-width: 860px) {
    display: none;
  }
`;

const BrandTag = styled.div`
  font-size: ${tokens.type.size.xs}px;
  color: rgba(255, 255, 255, 0.6);

  @media (max-width: 860px) {
    display: none;
  }
`;

const Nav = styled.nav`
  display: flex;
  flex-direction: column;
  padding: ${tokens.space.md}px 0;
  flex: 1;
`;

const NavItem = styled(NavLink)`
  display: block;
  margin: 2px ${tokens.space.sm}px;
  padding: ${tokens.space.sm}px ${tokens.space.md}px;
  border-radius: ${tokens.radius.md}px;
  color: rgba(255, 255, 255, 0.72);
  font-size: ${tokens.type.size.md}px;
  font-weight: ${tokens.type.weight.medium};
  text-decoration: none;

  &:hover {
    background: rgba(255, 255, 255, 0.08);
    color: #ffffff;
    text-decoration: none;
  }

  &.active {
    background: rgba(255, 255, 255, 0.12);
    color: #ffffff;
  }
`;

const SidebarFooter = styled.div`
  padding: ${tokens.space.lg}px;
  font-size: ${tokens.type.size.xs}px;
  color: rgba(255, 255, 255, 0.5);

  @media (max-width: 860px) {
    display: none;
  }
`;

const MainArea = styled.div`
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
`;

const TopBar = styled.header`
  height: 64px;
  flex-shrink: 0;
  background: ${tokens.color.card};
  border-bottom: 1px solid ${tokens.color.border};
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 0 ${tokens.space.xl}px;
`;

const TodayLabel = styled.span`
  font-size: ${tokens.type.size.sm}px;
  color: ${tokens.color.muted};
  font-weight: ${tokens.type.weight.medium};
`;

const Content = styled.main`
  flex: 1;
  padding: ${tokens.space.xl}px;
`;

export function Layout({ children }: { children: ReactNode }) {
  return (
    <Shell>
      <Sidebar>
        <Brand>
          <svg width="28" height="28" viewBox="0 0 28 28" fill="none" aria-hidden="true">
            <rect width="28" height="28" rx="8" fill={tokens.color.primary[500]} />
            <polyline
              points="4,15 9,15 11,8 14,20 16,12 18,15 24,15"
              stroke="#FFFFFF"
              strokeWidth="1.8"
              strokeLinecap="round"
              strokeLinejoin="round"
              fill="none"
            />
          </svg>
          <div>
            <BrandName>Care Pulse</BrandName>
            <BrandTag>Care coordination console</BrandTag>
          </div>
        </Brand>
        <Nav aria-label="Primary navigation">
          {NAV_ITEMS.map((item) => (
            <NavItem key={item.to} to={item.to} end={item.end}>
              {item.label}
            </NavItem>
          ))}
        </Nav>
        <SidebarFooter>Care Pulse v0.1.0</SidebarFooter>
      </Sidebar>
      <MainArea>
        <TopBar>
          <TodayLabel>Care team view for {formatDate(new Date().toISOString())}</TodayLabel>
          {IS_MOCK_MODE ? (
            <Badge variant="success" pulse>
              Live demo feed
            </Badge>
          ) : (
            <Badge variant="neutral">Backend connected</Badge>
          )}
        </TopBar>
        <Content>{children}</Content>
      </MainArea>
    </Shell>
  );
}

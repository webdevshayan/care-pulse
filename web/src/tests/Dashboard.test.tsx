import { ApolloClient, ApolloProvider, InMemoryCache } from '@apollo/client';
import { render, screen, waitFor, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { Dashboard } from '../views/Dashboard';
import { createMockLink } from '../api/mockLink';

function makeClient() {
  return new ApolloClient({ link: createMockLink({ delayMs: 0 }), cache: new InMemoryCache() });
}

function renderDashboard() {
  return render(
    <ApolloProvider client={makeClient()}>
      <MemoryRouter>
        <Dashboard />
      </MemoryRouter>
    </ApolloProvider>,
  );
}

describe('Dashboard', () => {
  it('renders the four stat cards with fixture-driven counts', async () => {
    renderDashboard();

    const patientsCard = await screen
      .findByText('Patients in care')
      .then((label) => label.closest('[data-stat-card]') as HTMLElement);
    expect(within(patientsCard).getByText('8')).toBeInTheDocument();

    const appointmentsCard = screen
      .getByText('Appointments today')
      .closest('[data-stat-card]') as HTMLElement;
    expect(within(appointmentsCard).getByText('12')).toBeInTheDocument();

    const alertsCard = screen.getByText('Active alerts').closest('[data-stat-card]') as HTMLElement;
    expect(within(alertsCard).getByText('4')).toBeInTheDocument();

    const reportsCard = screen.getByText('Reports ready').closest('[data-stat-card]') as HTMLElement;
    expect(within(reportsCard).getByText('2')).toBeInTheDocument();
  });

  it('renders the alert feed and today’s schedule from the fixtures', async () => {
    renderDashboard();

    expect(await screen.findByText('SpO2 dropped to 88% — below threshold.')).toBeInTheDocument();
    expect(await screen.findByText('Medication review')).toBeInTheDocument();
    expect(screen.getByText('6 total')).toBeInTheDocument();
    expect(screen.getByText("Today's schedule")).toBeInTheDocument();
  });

  it('labels the dashboard header and page title', async () => {
    renderDashboard();
    await waitFor(() => expect(screen.getByText('Care team overview')).toBeInTheDocument());
    expect(screen.getByRole('heading', { name: 'Care team overview' })).toBeInTheDocument();
  });
});

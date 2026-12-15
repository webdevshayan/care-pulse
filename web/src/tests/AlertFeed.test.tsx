import { ApolloClient, ApolloProvider, InMemoryCache } from '@apollo/client';
import { render, screen, waitFor } from '@testing-library/react';
import { AlertFeed } from '../components/AlertFeed';
import { createMockLink, simulateLiveAlerts } from '../api/mockLink';
import { ALERTS_QUERY } from '../api/operations';
import { LIVE_ALERT_SCRIPT } from '../api/fixtures';

function makeClient() {
  return new ApolloClient({ link: createMockLink({ delayMs: 0 }), cache: new InMemoryCache() });
}

function renderFeed(client = makeClient()) {
  return render(
    <ApolloProvider client={client}>
      <AlertFeed />
    </ApolloProvider>,
  );
}

describe('AlertFeed', () => {
  it('renders fixture alerts with severity badges and acknowledged markers', async () => {
    renderFeed();

    expect(await screen.findByText('Heart rate 138 bpm sustained for 5 minutes.')).toBeInTheDocument();
    expect(screen.getByText('SpO2 dropped to 88% — below threshold.')).toBeInTheDocument();
    expect(screen.getAllByText('Acknowledged')).toHaveLength(2);
    expect(screen.getByText('6 total')).toBeInTheDocument();
    expect(screen.getAllByRole('button', { name: 'Acknowledge' })).toHaveLength(4);
  });

  it('shows alerts written straight into the Apollo cache', async () => {
    const client = makeClient();
    renderFeed(client);

    await waitFor(() =>
      expect(screen.getByText('SpO2 dropped to 88% — below threshold.')).toBeInTheDocument(),
    );

    client.cache.writeQuery({
      query: ALERTS_QUERY,
      data: {
        alerts: [
          {
            __typename: 'Alert',
            id: 'al-test-cache-write',
            patientId: 'p-002',
            patient: { __typename: 'Patient', id: 'p-002', name: 'Daniel Reyes', mrn: 'MRN-100517' },
            severity: 'high',
            message: 'Cache-written alert from the vitals monitor.',
            acknowledgedAt: null,
            createdAt: new Date().toISOString(),
          },
        ],
      },
    });

    expect(await screen.findByText('Cache-written alert from the vitals monitor.')).toBeInTheDocument();
    expect(screen.getByText('1 total')).toBeInTheDocument();
  });

  it('streams simulated live alerts into the feed and stops on cleanup', async () => {
    const client = makeClient();
    renderFeed(client);

    await waitFor(() =>
      expect(screen.getByText('SpO2 dropped to 88% — below threshold.')).toBeInTheDocument(),
    );

    const stop = simulateLiveAlerts(client, 40);
    try {
      expect(await screen.findByText(LIVE_ALERT_SCRIPT[0].message, undefined, { timeout: 3000 })).toBeInTheDocument();
    } finally {
      stop();
    }

    await waitFor(() => {
      const remaining = screen.queryAllByText(
        (_content, element) =>
          element?.textContent?.includes('Kiosk blood pressure captured 182/109.') ?? false,
      );
      return expect(remaining).toHaveLength(0);
    });
  });
});

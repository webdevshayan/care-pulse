import { useCallback, useState } from 'react';
import type { FormEvent } from 'react';
import { Link, useParams } from 'react-router-dom';
import { useMutation, useQuery } from '@apollo/client';
import styled from '@emotion/styled';
import {
  ACKNOWLEDGE_ALERT_MUTATION,
  ALERTS_QUERY,
  PATIENT_QUERY,
  RECORD_VITALS_MUTATION,
  REQUEST_CARE_REPORT_MUTATION,
} from '../api/operations';
import type { CareReport } from '../api/operations';
import { Badge, type BadgeVariant } from '../components/Badge';
import { Button } from '../components/Button';
import { EmptyState } from '../components/EmptyState';
import { PageHeader } from '../components/PageHeader';
import { Toast, type ToastMessage } from '../components/Toast';
import { formatCurrency, formatDate, relativeTime } from '../lib/format.js';
import { tokens } from '../theme/tokens';

interface RecordedVitals {
  recordedAt: string;
  heartRate: number | null;
  spo2: number | null;
  temperature: number | null;
}

interface VitalsForm {
  heartRate: string;
  spo2: string;
  temperature: string;
}

const EMPTY_VITALS_FORM: VitalsForm = { heartRate: '', spo2: '', temperature: '' };

const severityVariant = (severity: string): BadgeVariant =>
  severity === 'critical' ? 'danger' : severity === 'high' ? 'warn' : 'neutral';

const Stack = styled.div`
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.lg}px;
  max-width: 1240px;
  margin: 0 auto;
  width: 100%;
`;

const BackLink = styled(Link)`
  font-size: ${tokens.type.size.sm}px;
  font-weight: ${tokens.type.weight.medium};
`;

const Columns = styled.div`
  display: grid;
  grid-template-columns: minmax(0, 1.3fr) minmax(0, 1fr);
  gap: ${tokens.space.lg}px;
  align-items: start;

  @media (max-width: 1100px) {
    grid-template-columns: minmax(0, 1fr);
  }
`;

const LeftColumn = styled.div`
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.lg}px;
`;

const Card = styled.section`
  background: ${tokens.color.card};
  border: 1px solid ${tokens.color.border};
  border-radius: ${tokens.radius.lg}px;
  box-shadow: ${tokens.shadow.card};
  padding: ${tokens.space.lg}px;
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.md}px;
`;

const CardTitle = styled.h2`
  font-size: ${tokens.type.size.lg}px;
`;

const DetailGrid = styled.div`
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: ${tokens.space.md}px ${tokens.space.lg}px;

  @media (max-width: 700px) {
    grid-template-columns: minmax(0, 1fr);
  }
`;

const DetailItem = styled.div`
  display: flex;
  flex-direction: column;
  gap: 2px;
`;

const DetailLabel = styled.span`
  font-size: ${tokens.type.size.xs}px;
  text-transform: uppercase;
  letter-spacing: 0.06em;
  font-weight: ${tokens.type.weight.semibold};
  color: ${tokens.color.muted};
`;

const DetailValue = styled.span`
  font-size: ${tokens.type.size.md}px;
  color: ${tokens.color.ink};
`;

const Muted = styled.p`
  color: ${tokens.color.muted};
  font-size: ${tokens.type.size.sm}px;
`;

const VitalsLine = styled.div`
  display: flex;
  flex-wrap: wrap;
  gap: ${tokens.space.sm}px ${tokens.space.lg}px;
  font-size: ${tokens.type.size.md}px;
  color: ${tokens.color.ink};
  font-weight: ${tokens.type.weight.medium};
`;

const VitalsFormGrid = styled.div`
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: ${tokens.space.md}px;
  margin-bottom: ${tokens.space.md}px;

  @media (max-width: 700px) {
    grid-template-columns: minmax(0, 1fr);
  }
`;

const Field = styled.div`
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.xs}px;

  label {
    font-size: ${tokens.type.size.sm}px;
    font-weight: ${tokens.type.weight.semibold};
    color: ${tokens.color.inkSoft};
  }

  input {
    border: 1px solid ${tokens.color.border};
    border-radius: ${tokens.radius.md}px;
    padding: ${tokens.space.sm}px ${tokens.space.md}px;
    font-size: ${tokens.type.size.md}px;
    background: ${tokens.color.surface};
    color: ${tokens.color.ink};
  }
`;

const AlertList = styled.ul`
  list-style: none;
  margin: 0;
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.sm}px;
`;

const AlertItem = styled.li`
  border: 1px solid ${tokens.color.border};
  border-radius: ${tokens.radius.md}px;
  padding: ${tokens.space.md}px;
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.xs}px;
  background: ${tokens.color.surface};

  p {
    font-size: ${tokens.type.size.md}px;
    color: ${tokens.color.ink};
    font-weight: ${tokens.type.weight.medium};
  }
`;

const ReportBody = styled.div`
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.xs}px;

  p {
    font-size: ${tokens.type.size.md}px;
    color: ${tokens.color.ink};
  }
`;

export function PatientDetail() {
  const params = useParams<{ id: string }>();
  const patientId = params.id ?? '';
  const patientQuery = useQuery(PATIENT_QUERY, { variables: { id: patientId } });
  const alertsQuery = useQuery(ALERTS_QUERY);
  const [acknowledgeAlert] = useMutation(ACKNOWLEDGE_ALERT_MUTATION, {
    refetchQueries: ['AlertsQuery', 'DashboardStatsQuery'],
  });
  const [recordVitals] = useMutation(RECORD_VITALS_MUTATION, {
    refetchQueries: ['AlertsQuery', 'DashboardStatsQuery'],
  });
  const [requestReport] = useMutation(REQUEST_CARE_REPORT_MUTATION, {
    refetchQueries: ['DashboardStatsQuery'],
  });
  const [latestVitals, setLatestVitals] = useState<RecordedVitals | null>(null);
  const [latestReport, setLatestReport] = useState<CareReport | null>(null);
  const [vitalsForm, setVitalsForm] = useState<VitalsForm>(EMPTY_VITALS_FORM);
  const [toast, setToast] = useState<ToastMessage | null>(null);
  const dismissToast = useCallback(() => setToast(null), []);

  const patient = patientQuery.data?.patient ?? null;
  const patientAlerts = (alertsQuery.data?.alerts ?? []).filter((alert) => alert.patientId === patientId);

  const submitVitals = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    const heartRate = vitalsForm.heartRate === '' ? null : Number(vitalsForm.heartRate);
    const spo2 = vitalsForm.spo2 === '' ? null : Number(vitalsForm.spo2);
    const temperature = vitalsForm.temperature === '' ? null : Number(vitalsForm.temperature);
    const recordedAt = new Date().toISOString();
    try {
      const result = await recordVitals({
        variables: { patientId, recordedAt, heartRate, spo2, temperature },
      });
      const breach = result.data?.recordVitals ?? null;
      setLatestVitals({ recordedAt, heartRate, spo2, temperature });
      setVitalsForm(EMPTY_VITALS_FORM);
      setToast(
        breach
          ? { id: Date.now(), tone: 'danger', text: `Breach alert raised: ${breach.message}` }
          : { id: Date.now(), tone: 'success', text: 'Vitals recorded. All readings are within range.' },
      );
    } catch {
      setToast({ id: Date.now(), tone: 'danger', text: 'Could not record vitals. Please try again.' });
    }
  };

  const submitReport = async () => {
    try {
      const result = await requestReport({ variables: { patientId } });
      const report = result.data?.requestCareReport ?? null;
      if (report) {
        setLatestReport(report);
        setToast({ id: Date.now(), tone: 'success', text: 'Care report is ready to review.' });
      }
    } catch {
      setToast({ id: Date.now(), tone: 'danger', text: 'Could not request the care report. Please try again.' });
    }
  };

  const acknowledge = async (alertId: string) => {
    try {
      await acknowledgeAlert({ variables: { id: alertId } });
    } catch {
      setToast({ id: Date.now(), tone: 'danger', text: 'Could not acknowledge the alert.' });
    }
  };

  if (patientQuery.loading && !patientQuery.data) {
    return (
      <Stack>
        <Muted>Loading patient chart…</Muted>
      </Stack>
    );
  }

  if (!patient) {
    return (
      <Stack>
        <EmptyState
          title="Patient not found"
          description="The requested chart does not exist in this environment."
        />
      </Stack>
    );
  }

  const payload = latestReport?.payload ?? null;

  return (
    <Stack>
      <BackLink to="/patients">Back to all patients</BackLink>
      <PageHeader title={patient.name} subtitle={`Chart ${patient.mrn}`} />
      <Columns>
        <LeftColumn>
          <Card>
            <CardTitle>Patient details</CardTitle>
            <DetailGrid>
              <DetailItem>
                <DetailLabel>Date of birth</DetailLabel>
                <DetailValue>{patient.dateOfBirth ? formatDate(patient.dateOfBirth) : 'Unknown'}</DetailValue>
              </DetailItem>
              <DetailItem>
                <DetailLabel>Phone</DetailLabel>
                <DetailValue>{patient.phone ?? 'Unknown'}</DetailValue>
              </DetailItem>
              <DetailItem>
                <DetailLabel>Patient ID</DetailLabel>
                <DetailValue>
                  <code>{patient.id}</code>
                </DetailValue>
              </DetailItem>
              <DetailItem>
                <DetailLabel>Care notes</DetailLabel>
                <DetailValue>{patient.notes ?? 'No notes on file.'}</DetailValue>
              </DetailItem>
            </DetailGrid>
          </Card>
          <Card>
            <CardTitle>Latest vitals</CardTitle>
            {latestVitals ? (
              <VitalsLine>
                <span>Heart rate {latestVitals.heartRate ?? '—'} bpm</span>
                <span>SpO2 {latestVitals.spo2 ?? '—'}%</span>
                <span>
                  Temperature{' '}
                  {latestVitals.temperature !== null ? `${latestVitals.temperature.toFixed(1)}°C` : '—'}
                </span>
                <span>{relativeTime(latestVitals.recordedAt)}</span>
              </VitalsLine>
            ) : (
              <Muted>No vitals recorded in this session yet. Use the form below to capture a reading.</Muted>
            )}
            <form onSubmit={submitVitals}>
              <VitalsFormGrid>
                <Field>
                  <label htmlFor="vitals-heart-rate">Heart rate (bpm)</label>
                  <input
                    id="vitals-heart-rate"
                    type="number"
                    min="0"
                    max="250"
                    value={vitalsForm.heartRate}
                    onChange={(event) => setVitalsForm({ ...vitalsForm, heartRate: event.target.value })}
                  />
                </Field>
                <Field>
                  <label htmlFor="vitals-spo2">SpO2 (%)</label>
                  <input
                    id="vitals-spo2"
                    type="number"
                    min="50"
                    max="100"
                    value={vitalsForm.spo2}
                    onChange={(event) => setVitalsForm({ ...vitalsForm, spo2: event.target.value })}
                  />
                </Field>
                <Field>
                  <label htmlFor="vitals-temperature">Temperature (°C)</label>
                  <input
                    id="vitals-temperature"
                    type="number"
                    step="0.1"
                    min="30"
                    max="45"
                    value={vitalsForm.temperature}
                    onChange={(event) => setVitalsForm({ ...vitalsForm, temperature: event.target.value })}
                  />
                </Field>
              </VitalsFormGrid>
              <Button type="submit">Record vitals</Button>
            </form>
          </Card>
          <Card>
            <CardTitle>Care report</CardTitle>
            {payload ? (
              <ReportBody>
                <div>
                  <Badge variant="success">{latestReport?.status ?? 'ready'}</Badge>
                </div>
                {typeof payload.summary === 'string' ? <p>{payload.summary}</p> : null}
                {typeof payload.estimatedCostCents === 'number' ? (
                  <p>Estimated cost: {formatCurrency(payload.estimatedCostCents)}</p>
                ) : null}
                {typeof payload.durationDays === 'number' ? (
                  <p>Coverage window: {payload.durationDays} days</p>
                ) : null}
              </ReportBody>
            ) : (
              <Muted>No care report requested in this session yet.</Muted>
            )}
            <div>
              <Button variant="ghost" onClick={() => void submitReport()}>
                Request care report
              </Button>
            </div>
          </Card>
        </LeftColumn>
        <Card>
          <CardTitle>Patient alerts</CardTitle>
          {patientAlerts.length === 0 ? (
            <EmptyState title="No alerts" description="No clinical alerts are on file for this patient." />
          ) : (
            <AlertList>
              {patientAlerts.map((alert) => (
                <AlertItem key={alert.id}>
                  <div>
                    <Badge variant={severityVariant(alert.severity)}>{alert.severity}</Badge>
                  </div>
                  <p>{alert.message}</p>
                  <Muted>{relativeTime(alert.createdAt)}</Muted>
                  {alert.acknowledgedAt ? (
                    <div>
                      <Badge variant="neutral">Acknowledged</Badge>
                    </div>
                  ) : (
                    <div>
                      <Button variant="ghost" size="sm" onClick={() => void acknowledge(alert.id)}>
                        Acknowledge
                      </Button>
                    </div>
                  )}
                </AlertItem>
              ))}
            </AlertList>
          )}
        </Card>
      </Columns>
      <Toast toast={toast} onDismiss={dismissToast} />
    </Stack>
  );
}

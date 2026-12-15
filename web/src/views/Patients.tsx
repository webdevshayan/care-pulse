import { useCallback, useState } from 'react';
import type { FormEvent } from 'react';
import { Link } from 'react-router-dom';
import { useMutation, useQuery } from '@apollo/client';
import styled from '@emotion/styled';
import { CREATE_PATIENT_MUTATION, PATIENTS_QUERY } from '../api/operations';
import type { Patient } from '../api/operations';
import { Button } from '../components/Button';
import { DataTable, type Column } from '../components/DataTable';
import { EmptyState } from '../components/EmptyState';
import { PageHeader } from '../components/PageHeader';
import { Toast, type ToastMessage } from '../components/Toast';
import { formatDate } from '../lib/format.js';
import { tokens } from '../theme/tokens';

interface PatientForm {
  name: string;
  mrn: string;
  dateOfBirth: string;
  phone: string;
  notes: string;
}

const EMPTY_FORM: PatientForm = { name: '', mrn: '', dateOfBirth: '', phone: '', notes: '' };

const Stack = styled.div`
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.xl}px;
  max-width: 1240px;
  margin: 0 auto;
  width: 100%;
`;

const Muted = styled.p`
  color: ${tokens.color.muted};
  font-size: ${tokens.type.size.sm}px;
`;

const Overlay = styled.div`
  position: fixed;
  inset: 0;
  background: rgba(15, 23, 42, 0.45);
  display: flex;
  align-items: flex-start;
  justify-content: center;
  padding: ${tokens.space.xxl}px ${tokens.space.lg}px;
  z-index: 20;
  overflow-y: auto;
`;

const Modal = styled.div`
  background: ${tokens.color.card};
  border-radius: ${tokens.radius.lg}px;
  box-shadow: ${tokens.shadow.raised};
  width: 520px;
  max-width: 100%;
  padding: ${tokens.space.xl}px;
`;

const FormBody = styled.div`
  display: flex;
  flex-direction: column;
  gap: ${tokens.space.lg}px;
  margin: ${tokens.space.lg}px 0 ${tokens.space.xl}px;
`;

const FormRow = styled.div`
  display: flex;
  gap: ${tokens.space.md}px;

  > * {
    flex: 1;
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

  input,
  textarea {
    border: 1px solid ${tokens.color.border};
    border-radius: ${tokens.radius.md}px;
    padding: ${tokens.space.sm}px ${tokens.space.md}px;
    font-size: ${tokens.type.size.md}px;
    background: ${tokens.color.surface};
    color: ${tokens.color.ink};
  }

  textarea {
    min-height: 84px;
    resize: vertical;
  }
`;

const FormActions = styled.div`
  display: flex;
  justify-content: flex-end;
  gap: ${tokens.space.sm}px;
`;

const NotesCell = styled.span`
  display: inline-block;
  max-width: 280px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  color: ${tokens.color.muted};
`;

const Mrn = styled.code`
  background: ${tokens.color.surface};
  border: 1px solid ${tokens.color.border};
  border-radius: ${tokens.radius.sm}px;
  padding: 1px 6px;
`;

export function Patients() {
  const patientsQuery = useQuery(PATIENTS_QUERY);
  const [createPatient, { loading: creating }] = useMutation(CREATE_PATIENT_MUTATION, {
    refetchQueries: ['PatientsQuery', 'DashboardStatsQuery'],
  });
  const [modalOpen, setModalOpen] = useState(false);
  const [form, setForm] = useState<PatientForm>(EMPTY_FORM);
  const [toast, setToast] = useState<ToastMessage | null>(null);
  const dismissToast = useCallback(() => setToast(null), []);

  const openModal = () => {
    setForm(EMPTY_FORM);
    setModalOpen(true);
  };

  const submit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    try {
      const result = await createPatient({
        variables: {
          name: form.name.trim(),
          mrn: form.mrn.trim(),
          dateOfBirth: form.dateOfBirth || null,
          phone: form.phone.trim() || null,
          notes: form.notes.trim() || null,
        },
      });
      const created = result.data?.createPatient;
      setModalOpen(false);
      setForm(EMPTY_FORM);
      setToast({
        id: Date.now(),
        tone: 'success',
        text: created ? `${created.name} was added to the panel.` : 'Patient was added to the panel.',
      });
    } catch {
      setToast({ id: Date.now(), tone: 'danger', text: 'Could not create the patient. Please try again.' });
    }
  };

  const columns: Column<Patient>[] = [
    {
      key: 'name',
      header: 'Patient',
      render: (patient) => <Link to={`/patients/${patient.id}`}>{patient.name}</Link>,
    },
    { key: 'mrn', header: 'MRN', render: (patient) => <Mrn>{patient.mrn}</Mrn> },
    {
      key: 'dateOfBirth',
      header: 'Date of birth',
      render: (patient) => (patient.dateOfBirth ? formatDate(patient.dateOfBirth) : '—'),
    },
    { key: 'phone', header: 'Phone', render: (patient) => patient.phone ?? '—' },
    {
      key: 'notes',
      header: 'Care notes',
      render: (patient) => (
        <NotesCell title={patient.notes ?? undefined}>{patient.notes ?? '—'}</NotesCell>
      ),
    },
    {
      key: 'open',
      header: '',
      align: 'right',
      render: (patient) => <Link to={`/patients/${patient.id}`}>Open chart</Link>,
    },
  ];

  return (
    <Stack>
      <PageHeader
        title="Patients"
        subtitle="Browse the panel, open a chart, or register a new patient."
        actions={<Button onClick={openModal}>New patient</Button>}
      />
      {patientsQuery.loading && !patientsQuery.data ? (
        <Muted>Loading patients…</Muted>
      ) : (
        <DataTable
          columns={columns}
          rows={patientsQuery.data?.patients ?? []}
          rowKey={(patient) => patient.id}
          caption="Patient panel"
          emptyState={
            <EmptyState
              title="No patients yet"
              description="Register the first patient to start building the panel."
            />
          }
        />
      )}
      {patientsQuery.error ? (
        <Muted role="alert">Failed to load patients: {patientsQuery.error.message}</Muted>
      ) : null}
      <Toast toast={toast} onDismiss={dismissToast} />
      {modalOpen ? (
        <Overlay onClick={() => setModalOpen(false)}>
          <Modal
            role="dialog"
            aria-modal="true"
            aria-labelledby="new-patient-title"
            onClick={(event) => event.stopPropagation()}
          >
            <h2 id="new-patient-title">New patient</h2>
            <form onSubmit={submit}>
              <FormBody>
                <Field>
                  <label htmlFor="np-name">Full name</label>
                  <input
                    id="np-name"
                    name="name"
                    required
                    value={form.name}
                    onChange={(event) => setForm({ ...form, name: event.target.value })}
                  />
                </Field>
                <FormRow>
                  <Field>
                    <label htmlFor="np-mrn">Medical record number</label>
                    <input
                      id="np-mrn"
                      name="mrn"
                      required
                      value={form.mrn}
                      onChange={(event) => setForm({ ...form, mrn: event.target.value })}
                    />
                  </Field>
                  <Field>
                    <label htmlFor="np-dob">Date of birth</label>
                    <input
                      id="np-dob"
                      name="dateOfBirth"
                      type="date"
                      value={form.dateOfBirth}
                      onChange={(event) => setForm({ ...form, dateOfBirth: event.target.value })}
                    />
                  </Field>
                </FormRow>
                <Field>
                  <label htmlFor="np-phone">Phone</label>
                  <input
                    id="np-phone"
                    name="phone"
                    type="tel"
                    value={form.phone}
                    onChange={(event) => setForm({ ...form, phone: event.target.value })}
                  />
                </Field>
                <Field>
                  <label htmlFor="np-notes">Care notes</label>
                  <textarea
                    id="np-notes"
                    name="notes"
                    value={form.notes}
                    onChange={(event) => setForm({ ...form, notes: event.target.value })}
                  />
                </Field>
              </FormBody>
              <FormActions>
                <Button variant="ghost" onClick={() => setModalOpen(false)}>
                  Cancel
                </Button>
                <Button type="submit" disabled={creating}>
                  {creating ? 'Adding…' : 'Add patient'}
                </Button>
              </FormActions>
            </form>
          </Modal>
        </Overlay>
      ) : null}
    </Stack>
  );
}

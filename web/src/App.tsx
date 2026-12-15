import { Route, Routes } from 'react-router-dom';
import { Layout } from './components/Layout';
import { EmptyState } from './components/EmptyState';
import { Dashboard } from './views/Dashboard';
import { Patients } from './views/Patients';
import { PatientDetail } from './views/PatientDetail';
import { Appointments } from './views/Appointments';

export function App() {
  return (
    <Layout>
      <Routes>
        <Route path="/" element={<Dashboard />} />
        <Route path="/patients" element={<Patients />} />
        <Route path="/patients/:id" element={<PatientDetail />} />
        <Route path="/appointments" element={<Appointments />} />
        <Route
          path="*"
          element={
            <EmptyState
              title="Page not found"
              description="The page you requested does not exist in Care Pulse."
            />
          }
        />
      </Routes>
    </Layout>
  );
}

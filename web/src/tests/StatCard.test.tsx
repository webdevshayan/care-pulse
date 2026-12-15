import { render, screen } from '@testing-library/react';
import { StatCard } from '../components/StatCard';

describe('StatCard', () => {
  it('renders the value, label and hint', () => {
    render(<StatCard label="Reports ready" value={2} hint="Generated care summaries" tone="success" />);
    expect(screen.getByText('Reports ready')).toBeInTheDocument();
    expect(screen.getByText('2')).toBeInTheDocument();
    expect(screen.getByText('Generated care summaries')).toBeInTheDocument();
  });

  it('renders numeric values as text', () => {
    render(<StatCard label="Patients in care" value={8} />);
    expect(screen.getByText('8')).toBeInTheDocument();
    expect(screen.getByText('Patients in care')).toBeInTheDocument();
  });

  it('exposes a data-stat-card attribute for scoping queries', () => {
    render(<StatCard label="Active alerts" value={4} tone="danger" />);
    const card = screen.getByText('Active alerts').closest('[data-stat-card]');
    expect(card).not.toBeNull();
    expect(card).toHaveAttribute('data-stat-card', 'Active alerts');
  });
});

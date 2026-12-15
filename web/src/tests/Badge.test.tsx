import { render, screen } from '@testing-library/react';
import { Badge } from '../components/Badge';

describe('Badge', () => {
  it('renders children with the requested variant', () => {
    render(<Badge variant="danger">Critical</Badge>);
    const badge = screen.getByText('Critical');
    expect(badge).toBeInTheDocument();
    expect(badge).toHaveAttribute('data-variant', 'danger');
    expect(badge).not.toHaveAttribute('data-pulse');
  });

  it('renders the success variant', () => {
    render(<Badge variant="success">Completed</Badge>);
    expect(screen.getByText('Completed')).toHaveAttribute('data-variant', 'success');
  });

  it('defaults to the neutral variant', () => {
    render(<Badge>Scheduled</Badge>);
    expect(screen.getByText('Scheduled')).toHaveAttribute('data-variant', 'neutral');
  });

  it('marks pulsing badges and renders the pulse dot', () => {
    render(
      <Badge variant="success" pulse>
        Live demo feed
      </Badge>,
    );
    const badge = screen.getByText('Live demo feed');
    expect(badge).toHaveAttribute('data-pulse', 'true');
    expect(badge.querySelector('span')).not.toBeNull();
  });
});

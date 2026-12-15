import { formatCurrency, formatDate, formatDateInput, formatTime, relativeTime } from '../lib/format.js';

describe('formatDate', () => {
  it('formats date-only strings as local calendar dates', () => {
    expect(formatDate('2025-03-14')).toBe('Mar 14, 2025');
  });

  it('formats datetimes by their local date part', () => {
    expect(formatDate('2025-03-14T08:30:00')).toBe('Mar 14, 2025');
  });
});

describe('formatTime', () => {
  it('renders morning times as 12-hour AM values', () => {
    expect(formatTime('2025-03-14T08:05:00')).toBe('8:05 AM');
  });

  it('renders afternoon times as 12-hour PM values', () => {
    expect(formatTime('2025-03-14T17:45:00')).toBe('5:45 PM');
  });

  it('maps midnight to 12 AM', () => {
    expect(formatTime('2025-03-14T00:15:00')).toBe('12:15 AM');
  });

  it('maps noon to 12 PM', () => {
    expect(formatTime('2025-03-14T12:00:00')).toBe('12:00 PM');
  });
});

describe('formatCurrency', () => {
  it('groups thousands and renders cents as dollars', () => {
    expect(formatCurrency(123456)).toBe('$1,234.56');
  });

  it('pads fractional cents below one dollar', () => {
    expect(formatCurrency(5)).toBe('$0.05');
  });

  it('prefixes negative amounts with a minus sign', () => {
    expect(formatCurrency(-2500)).toBe('-$25.00');
  });
});

describe('relativeTime', () => {
  const now = new Date('2025-03-14T10:00:00');

  it('returns "just now" inside the first minute', () => {
    expect(relativeTime('2025-03-14T09:59:30', now)).toBe('just now');
  });

  it('returns minute, hour and day strings', () => {
    expect(relativeTime('2025-03-14T09:57:00', now)).toBe('3m ago');
    expect(relativeTime('2025-03-14T08:00:00', now)).toBe('2h ago');
    expect(relativeTime('2025-03-11T10:00:00', now)).toBe('3d ago');
  });

  it('falls back to a formatted date beyond a week', () => {
    expect(relativeTime('2025-03-01T10:00:00', now)).toBe('Mar 1, 2025');
  });
});

describe('formatDateInput', () => {
  it('zero-pads the ISO date for date inputs', () => {
    expect(formatDateInput(new Date(2025, 2, 5))).toBe('2025-03-05');
  });
});

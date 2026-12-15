import { tokens, toCssVars } from '../theme/tokens';

describe('toCssVars', () => {
  const vars = toCssVars();

  it('maps the brand teal to a CSS custom property', () => {
    expect(vars['--cp-color-primary-600']).toBe('#0F766E');
  });

  it('appends px units to spacing tokens', () => {
    expect(vars['--cp-space-md']).toBe('12px');
    expect(vars['--cp-space-lg']).toBe('16px');
    expect(vars['--cp-space-xxl']).toBe('32px');
  });

  it('appends px units to radius and typography size tokens', () => {
    expect(vars['--cp-radius-md']).toBe('10px');
    expect(vars['--cp-type-size-lg']).toBe('16px');
  });

  it('passes string tokens such as font weights through verbatim', () => {
    expect(vars['--cp-type-weight-semibold']).toBe('600');
    expect(vars['--cp-color-ink']).toBe('#0F172A');
    expect(vars['--cp-color-surface']).toBe('#F8FAFC');
  });

  it('prefixes every generated variable with --cp-', () => {
    const keys = Object.keys(vars);
    expect(keys.length).toBeGreaterThan(30);
    for (const key of keys) {
      expect(key.startsWith('--cp-')).toBe(true);
    }
  });

  it('is deterministic across calls', () => {
    expect(JSON.stringify(toCssVars())).toBe(JSON.stringify(toCssVars()));
  });

  it('keeps the semantic color anchors stable', () => {
    expect(tokens.color.ink).toBe('#0F172A');
    expect(tokens.color.surface).toBe('#F8FAFC');
    expect(tokens.color.card).toBe('#FFFFFF');
    expect(tokens.color.danger.fg).toBe('#B91C1C');
  });
});

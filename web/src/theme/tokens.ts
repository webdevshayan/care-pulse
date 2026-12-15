/**
 * Design tokens — the single source of truth for every visual decision in the
 * Care Pulse dashboard.
 *
 * Trinity-style conventions:
 * - Every color, spacing, radius, type size and shadow is tokenized here;
 *   components never hard-code px or hex values.
 * - Tokens are exported both as a typed object (consumed directly by Emotion
 *   styled blocks) and as CSS custom properties via toCssVars() (consumed by
 *   global styles and any third-party CSS).
 * - CSS variable naming follows `--cp-<category>-<name>[-<variant>]` in
 *   kebab-case.
 *
 * "Trinity-style" describes our internal tokenization conventions only; it is
 * not the trademarked design system of any vendor.
 */

export const tokens = {
  color: {
    primary: {
      50: '#EFFAF8',
      100: '#D7F0EC',
      200: '#A9DFD9',
      300: '#7BCBC3',
      400: '#3FA396',
      500: '#17877B',
      600: '#0F766E',
      700: '#0C5A54',
      800: '#0A4742',
      900: '#073430',
    },
    ink: '#0F172A',
    inkSoft: '#334155',
    muted: '#64748B',
    surface: '#F8FAFC',
    card: '#FFFFFF',
    border: '#E2E8F0',
    success: { fg: '#15803D', bg: '#DCFCE7', solid: '#15803D' },
    warning: { fg: '#B45309', bg: '#FEF3C7', solid: '#D97706' },
    danger: { fg: '#B91C1C', bg: '#FEE2E2', solid: '#DC2626' },
    neutral: { fg: '#475569', bg: '#E2E8F0' },
  },
  space: { xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32 },
  radius: { sm: 6, md: 10, lg: 14, pill: 999 },
  type: {
    family: "'Inter', 'Segoe UI', system-ui, -apple-system, sans-serif",
    mono: "'SFMono-Regular', Consolas, 'Liberation Mono', monospace",
    size: { xs: 12, sm: 13, md: 14, lg: 16, xl: 20, xxl: 28 },
    weight: { regular: '400', medium: '500', semibold: '600', bold: '700' },
  },
  shadow: {
    card: '0 1px 3px rgba(15, 23, 42, 0.08), 0 1px 2px rgba(15, 23, 42, 0.04)',
    raised: '0 8px 24px rgba(15, 23, 42, 0.12)',
  },
} as const;

export type CssVarMap = Record<string, string>;

function toKebabCase(key: string): string {
  return key.replace(/[A-Z]/g, (match) => `-${match.toLowerCase()}`);
}

function flatten(prefix: string, value: unknown, out: CssVarMap): void {
  if (typeof value === 'number') {
    out[prefix] = `${value}px`;
    return;
  }
  if (typeof value === 'string') {
    out[prefix] = value;
    return;
  }
  if (value && typeof value === 'object') {
    for (const [key, child] of Object.entries(value as Record<string, unknown>)) {
      flatten(`${prefix}-${toKebabCase(key)}`, child, out);
    }
  }
}

/**
 * Flatten the token tree into CSS custom properties. Numeric leaves (spacing,
 * radii, type sizes) get a `px` unit; string leaves (colors, shadows, font
 * families) pass through verbatim. Output order follows the token tree, so
 * the result is deterministic.
 */
export function toCssVars(): CssVarMap {
  const out: CssVarMap = {};
  flatten('--cp', tokens, out);
  return out;
}

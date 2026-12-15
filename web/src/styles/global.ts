import { css } from '@emotion/react';
import { toCssVars, tokens } from '../theme/tokens';

const cssVarDeclarations = Object.entries(toCssVars())
  .map(([name, value]) => `${name}: ${value};`)
  .join('\n  ');

/**
 * Global stylesheet: injects the token-derived CSS custom properties on :root
 * and applies base element resets. Component styles are Emotion styled blocks
 * that read the tokens object directly.
 */
export const globalStyles = css`
  :root {
    ${cssVarDeclarations}
  }

  *,
  *::before,
  *::after {
    box-sizing: border-box;
  }

  html,
  body,
  #root {
    min-height: 100%;
  }

  body {
    margin: 0;
    background: ${tokens.color.surface};
    color: ${tokens.color.ink};
    font-family: ${tokens.type.family};
    font-size: ${tokens.type.size.md}px;
    line-height: 1.5;
    -webkit-font-smoothing: antialiased;
  }

  h1,
  h2,
  h3,
  h4,
  p {
    margin: 0;
  }

  h1 {
    font-size: ${tokens.type.size.xxl}px;
    font-weight: ${tokens.type.weight.bold};
    letter-spacing: -0.01em;
    line-height: 1.2;
  }

  h2 {
    font-size: ${tokens.type.size.xl}px;
    font-weight: ${tokens.type.weight.semibold};
    line-height: 1.3;
  }

  h3 {
    font-size: ${tokens.type.size.lg}px;
    font-weight: ${tokens.type.weight.semibold};
    line-height: 1.3;
  }

  a {
    color: ${tokens.color.primary[600]};
    text-decoration: none;
  }

  a:hover {
    text-decoration: underline;
  }

  button,
  input,
  select,
  textarea {
    font-family: inherit;
  }

  code {
    font-family: ${tokens.type.mono};
    font-size: ${tokens.type.size.sm}px;
  }
`;

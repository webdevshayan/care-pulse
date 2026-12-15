import type { ButtonHTMLAttributes } from 'react';
import styled from '@emotion/styled';
import { tokens } from '../theme/tokens';

export type ButtonVariant = 'primary' | 'ghost' | 'danger';

export interface ButtonOwnProps {
  variant?: ButtonVariant;
  size?: 'sm' | 'md';
}

export type ButtonProps = ButtonOwnProps & ButtonHTMLAttributes<HTMLButtonElement>;

const variantCss: Record<ButtonVariant, string> = {
  primary: `
    background: ${tokens.color.primary[600]};
    border: 1px solid ${tokens.color.primary[700]};
    color: #ffffff;
    &:hover:not(:disabled) { background: ${tokens.color.primary[700]}; }
  `,
  ghost: `
    background: transparent;
    border: 1px solid ${tokens.color.border};
    color: ${tokens.color.inkSoft};
    &:hover:not(:disabled) { background: ${tokens.color.surface}; }
  `,
  danger: `
    background: ${tokens.color.danger.solid};
    border: 1px solid ${tokens.color.danger.fg};
    color: #ffffff;
    &:hover:not(:disabled) { background: ${tokens.color.danger.fg}; }
  `,
};

const StyledButton = styled.button<ButtonOwnProps>`
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: ${tokens.space.xs}px;
  border-radius: ${tokens.radius.md}px;
  font-weight: ${tokens.type.weight.semibold};
  cursor: pointer;
  transition: background 120ms ease, border-color 120ms ease;

  ${(props) => variantCss[props.variant ?? 'primary']}

  ${(props) =>
    props.size === 'sm'
      ? `padding: 4px 10px; font-size: ${tokens.type.size.sm}px;`
      : `padding: 8px ${tokens.space.lg}px; font-size: ${tokens.type.size.md}px;`}

  &:disabled {
    opacity: 0.55;
    cursor: not-allowed;
  }
`;

export function Button({ variant = 'primary', size = 'md', type = 'button', ...rest }: ButtonProps) {
  return <StyledButton type={type} variant={variant} size={size} {...rest} />;
}

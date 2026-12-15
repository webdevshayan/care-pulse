import { useEffect } from 'react';
import styled from '@emotion/styled';
import { tokens } from '../theme/tokens';

export type ToastTone = 'success' | 'danger' | 'info';

export interface ToastMessage {
  id: number;
  tone: ToastTone;
  text: string;
}

const toneCss: Record<ToastTone, string> = {
  success: `background: ${tokens.color.success.bg}; color: ${tokens.color.success.fg}; border-color: ${tokens.color.success.fg};`,
  danger: `background: ${tokens.color.danger.bg}; color: ${tokens.color.danger.fg}; border-color: ${tokens.color.danger.fg};`,
  info: `background: ${tokens.color.neutral.bg}; color: ${tokens.color.neutral.fg}; border-color: ${tokens.color.neutral.fg};`,
};

const Wrap = styled.div<{ tone: ToastTone }>`
  position: fixed;
  right: ${tokens.space.xl}px;
  bottom: ${tokens.space.xl}px;
  z-index: 40;
  padding: ${tokens.space.md}px ${tokens.space.lg}px;
  border: 1px solid transparent;
  border-radius: ${tokens.radius.md}px;
  box-shadow: ${tokens.shadow.raised};
  font-size: ${tokens.type.size.sm}px;
  font-weight: ${tokens.type.weight.medium};
  max-width: 420px;
  ${(props) => toneCss[props.tone]}
`;

/**
 * Minimal inline toast driven by view-local state: pass the current message
 * (or null) and a dismiss callback; the component self-dismisses after 4s.
 */
export function Toast({ toast, onDismiss }: { toast: ToastMessage | null; onDismiss: () => void }) {
  useEffect(() => {
    if (!toast) return undefined;
    const timer = setTimeout(onDismiss, 4000);
    return () => clearTimeout(timer);
  }, [toast, onDismiss]);

  if (!toast) return null;
  return (
    <Wrap role="status" tone={toast.tone}>
      {toast.text}
    </Wrap>
  );
}

/**
 * Runtime environment flags derived from Vite env variables.
 * See README.md for the mock vs live mode matrix.
 */
export const API_MODE: 'mock' | 'live' =
  import.meta.env.VITE_API_MODE === 'mock' ? 'mock' : 'live';

export const IS_MOCK_MODE: boolean = API_MODE === 'mock';

export const WS_URL: string | undefined = import.meta.env.VITE_WS_URL;

/** Subscriptions only run in live mode with an explicit WebSocket endpoint. */
export const SUBSCRIPTIONS_ENABLED: boolean =
  !IS_MOCK_MODE && typeof WS_URL === 'string' && WS_URL.length > 0;

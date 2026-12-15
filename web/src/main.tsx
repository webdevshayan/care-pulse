import React from 'react';
import { createRoot } from 'react-dom/client';
import {
  ApolloClient,
  ApolloLink,
  ApolloProvider,
  InMemoryCache,
  createHttpLink,
  split,
} from '@apollo/client';
import { getMainDefinition } from '@apollo/client/utilities';
import { GraphQLWsLink } from '@apollo/client/link/subscriptions';
import { createClient } from 'graphql-ws';
import { BrowserRouter } from 'react-router-dom';
import { Global } from '@emotion/react';
import { App } from './App';
import { globalStyles } from './styles/global';
import { createMockLink, simulateLiveAlerts } from './api/mockLink';
import { IS_MOCK_MODE, WS_URL } from './lib/env';

/**
 * Apollo link selection:
 * - mock mode (VITE_API_MODE=mock): a custom ApolloLink over deterministic
 *   fixtures plus a cache-level live-alert simulation every 5 seconds.
 * - live mode: an HTTP link at /api/graphql. When VITE_WS_URL is provided,
 *   subscriptions (alertCreated) are routed to a graphql-ws WebSocket link;
 *   everything else stays on HTTP.
 */
function buildApolloLink(): ApolloLink {
  if (IS_MOCK_MODE) {
    return createMockLink();
  }
  const httpLink = createHttpLink({ uri: '/api/graphql' });
  if (WS_URL) {
    const wsLink = new GraphQLWsLink(createClient({ url: WS_URL }));
    return split(
      ({ query }) => {
        const definition = getMainDefinition(query);
        return definition.kind === 'OperationDefinition' && definition.operation === 'subscription';
      },
      wsLink,
      httpLink,
    );
  }
  return httpLink;
}

const client = new ApolloClient({
  link: buildApolloLink(),
  cache: new InMemoryCache(),
});

const stopLiveSimulation = IS_MOCK_MODE ? simulateLiveAlerts(client, 5000) : undefined;

const container = document.getElementById('root');
if (!container) {
  throw new Error('Root element #root was not found in index.html');
}

createRoot(container).render(
  <React.StrictMode>
    <ApolloProvider client={client}>
      <BrowserRouter>
        <Global styles={globalStyles} />
        <App />
      </BrowserRouter>
    </ApolloProvider>
  </React.StrictMode>,
);

if (import.meta.hot) {
  import.meta.hot.dispose(() => {
    stopLiveSimulation?.();
  });
}

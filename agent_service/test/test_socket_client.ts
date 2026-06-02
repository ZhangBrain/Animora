// Plain WebSocket connectivity smoke test for agent_service.
//
// This test does not require an LLM key. It verifies the service accepts a
// WebSocket connection, sends agent.ready, and responds to ping.
//
// Run with:
//   AGENT_URL=ws://localhost:30011 npx ts-node test/test_socket_client.ts

import WebSocket from 'ws';

const AGENT_URL = process.env.AGENT_URL || 'ws://localhost:30011';
const REQUEST_TIMEOUT = 10000;

interface AgentEnvelope {
  id: string;
  requestId: string;
  type: string;
  timestamp: number;
  payload: any | null;
  error: { code: string; message: string; retryable?: boolean } | null;
}

function toWebSocketUrl(url: string): string {
  if (url.startsWith('ws://') || url.startsWith('wss://')) return url;
  if (url.startsWith('https://')) return `wss://${url.slice(8)}`;
  if (url.startsWith('http://')) return `ws://${url.slice(7)}`;
  return url;
}

async function runSmokeTest(): Promise<string[]> {
  const messages: string[] = [];
  const requestId = `ping_${Date.now()}`;

  return new Promise((resolve, reject) => {
    console.log(`[TestClient] Connecting to ${AGENT_URL}...\n`);

    const socket = new WebSocket(toWebSocketUrl(AGENT_URL));
    let sawReady = false;
    let settled = false;

    const finish = (fn: () => void) => {
      if (settled) return;
      settled = true;
      clearTimeout(timeout);
      socket.close();
      fn();
    };

    const timeout = setTimeout(() => {
      finish(() => reject(new Error('Timed out waiting for agent.ready/ping response')));
    }, REQUEST_TIMEOUT);

    socket.on('open', () => {
      messages.push('WebSocket opened');
      console.log('[TestClient] WebSocket opened');
      socket.send(JSON.stringify({ type: 'ping', requestId }));
    });

    socket.on('message', (raw) => {
      let envelope: AgentEnvelope;
      try {
        envelope = JSON.parse(raw.toString()) as AgentEnvelope;
      } catch (error) {
        finish(() => reject(new Error(`Invalid JSON envelope: ${error}`)));
        return;
      }

      messages.push(`${envelope.type} (${envelope.requestId})`);
      console.log(`[TestClient] ${envelope.type} (${envelope.requestId})`);

      if (envelope.type === 'agent.ready' && envelope.requestId === 'system') {
        sawReady = true;
      }

      if (envelope.type === 'agent.ready' && envelope.requestId === requestId) {
        if (!sawReady) {
          finish(() => reject(new Error('Received ping response before initial agent.ready')));
          return;
        }
        if (typeof envelope.payload?.pong !== 'number') {
          finish(() => reject(new Error('Ping response missing payload.pong')));
          return;
        }
        finish(() => resolve(messages));
      }
    });

    socket.on('error', (error) => {
      finish(() => reject(error));
    });
  });
}

async function main() {
  console.log('Animora Agent Service - WebSocket Smoke Test\n');
  console.log(`Target: ${AGENT_URL}`);
  console.log(`Timeout: ${REQUEST_TIMEOUT / 1000}s\n`);

  const messages = await runSmokeTest();

  console.log('\nTest PASSED');
  console.log('\nMessages:');
  messages.forEach((msg) => console.log(`  - ${msg}`));
}

main().catch((error: Error) => {
  console.error('\nTest FAILED');
  console.error(error.message);
  process.exit(1);
});

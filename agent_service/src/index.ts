// Agent Service Entry Point
// Animora Project Spark MVP

import 'dotenv/config';
import { SocketServer } from './socket/socket_server';
import { AnimationGraph } from './graph/animation_graph';
import { llmClient } from './llm/llm_client';

async function main() {
  console.log('╔══════════════════════════════════════════════╗');
  console.log('║   Animora Agent Service v1.0.0             ║');
  console.log('║   Animation Plan Generation Service          ║');
  console.log('╚══════════════════════════════════════════════╝\n');

  // Configure LLM from environment
  if (llmClient.configureFromEnv()) {
    console.log('[Agent Service] LLM configured from environment');
  } else {
    console.log('[Agent Service] Warning: No LLM API key found in environment');
    console.log('[Agent Service] Set MINIMAX_API_KEY or ANTHROPIC_API_KEY to enable LLM calls\n');
  }

  const port = parseInt(process.env.AGENT_SERVICE_PORT || '30011', 10);

  console.log('[Agent Service] Initializing...');

  const graph = new AnimationGraph();
  const server = new SocketServer(graph, port);

  await server.start();

  console.log('\n[Agent Service] ════════════════════════════════');
  console.log('[Agent Service] ✓ Service ready');
  console.log(`[Agent Service] ✓ WebSocket listening on port ${port}`);
  console.log('[Agent Service] ✓ Accepting Studio connections');
  console.log('[Agent Service] ════════════════════════════════\n');

  // Graceful shutdown
  process.on('SIGINT', async () => {
    console.log('\n[Agent Service] Shutting down...');
    server.stop();
    process.exit(0);
  });

  process.on('SIGTERM', async () => {
    console.log('\n[Agent Service] Shutting down...');
    server.stop();
    process.exit(0);
  });
}

main().catch((error) => {
  console.error('[Agent Service] Fatal error:', error);
  process.exit(1);
});

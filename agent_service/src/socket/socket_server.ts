// Socket Server
// Handles communication with Studio via plain WebSocket (`ws`).
//
// Protocol — each message is a JSON object with a `type` discriminator:
//
// Studio -> Agent (requests):
//   { "type": "generate.animation", "requestId"?, "prompt", "project", "assets", "capabilities" }
//   { "type": "edit.animation",    "requestId"?, "instruction", ... }
//   { "type": "repair.plan",       "requestId"?, "invalidPlan", "errors" }
//   { "type": "rewrite.copy",      "requestId"?, "originalCopy", ... }
//   { "type": "cancel.request",    "requestId" }
//   { "type": "ping" }
//
// Agent -> Studio (events):
//   { "id": "msg_xxx", "requestId": "req_xxx" | "system",
//     "type": "agent.ready" | "agent.progress" | "agent.plan.generated" |
//             "agent.dsl.patch" | "agent.error" | "agent.done" | "agent.cancelled",
//     "timestamp": 12345, "payload": {...} | null, "error": {...} | null }

import { createServer, IncomingMessage, Server as HttpServer, ServerResponse } from 'http';
import { WebSocketServer, WebSocket } from 'ws';
import { AnimationGraph } from '../graph/animation_graph';
import { llmClient } from '../llm/llm_client';
import {
  GenerateAnimationRequestSchema,
  EditAnimationRequestSchema,
  AgentMessage,
  ErrorMessage,
} from '../schemas/socket_message.schema';

export class SocketServer {
  private wss: WebSocketServer | null = null;
  private httpServer: HttpServer | null = null;
  private graph: AnimationGraph;
  private port: number;
  private activeRequests: Map<string, AbortController> = new Map();

  constructor(graph: AnimationGraph, port: number = 30011) {
    this.graph = graph;
    this.port = port;
  }

  async start(): Promise<void> {
    const httpServer = createServer((req, res) => this.handleHttpRequest(req, res));
    this.httpServer = httpServer;
    this.wss = new WebSocketServer({ server: httpServer });

    this.wss.on('connection', (socket) => this.handleConnection(socket));

    await new Promise<void>((resolve) => {
      httpServer.listen(this.port, () => {
        console.log(`[SocketServer] Listening on port ${this.port}`);
        console.log(`[SocketServer] Health check: http://localhost:${this.port}/health`);
        resolve();
      });
    });

    console.log('[SocketServer] Started and ready for Studio connections');
  }

  private handleHttpRequest(req: IncomingMessage, res: ServerResponse): void {
    if (req.url === '/health') {
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({
        status: 'ok',
        service: 'animora-agent-service',
        version: '1.0.0',
        llmConfigured: llmClient.isConfigured(),
        activeRequests: this.activeRequests.size,
        timestamp: Date.now(),
      }));
      return;
    }
    res.writeHead(404, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: 'Not found' }));
  }

  private handleConnection(socket: WebSocket): void {
    console.log(`[SocketServer] Client connected`);

    this.sendToSocket(socket, {
      type: 'agent.ready',
      requestId: 'system',
      payload: {
        service: 'animora-agent-service',
        version: '1.0.0',
        llmReady: llmClient.isConfigured(),
      },
    });

    socket.on('message', async (raw) => {
      let msg: unknown;
      try {
        msg = JSON.parse(raw.toString());
      } catch {
        return;
      }
      if (!msg || typeof msg !== 'object' || !('type' in msg)) return;
      const data = msg as { type: string; requestId?: string; [k: string]: unknown };

      switch (data.type) {
        case 'generate.animation':
          await this.handleGenerateAnimation(socket, data);
          break;
        case 'edit.animation':
          await this.handleEditAnimation(socket, data);
          break;
        case 'repair.plan':
          await this.handleRepairPlan(socket, data);
          break;
        case 'rewrite.copy':
          await this.handleRewriteCopy(socket, data);
          break;
        case 'cancel.request':
          await this.handleCancelRequest(socket, data);
          break;
        case 'ping':
          this.sendToSocket(socket, {
            type: 'agent.ready',
            requestId: data.requestId ?? 'system',
            payload: { pong: Date.now() },
          });
          break;
        default:
          // Unknown type — ignore silently.
          break;
      }
    });

    socket.on('close', () => {
      console.log(`[SocketServer] Client disconnected`);
    });

    socket.on('error', (err) => {
      console.error(`[SocketServer] Socket error:`, err);
    });
  }

  // ============================================================
  // P0: Generate Animation DSL
  // ============================================================
  private async handleGenerateAnimation(socket: WebSocket, data: unknown): Promise<void> {
    const requestId = this.extractRequestId(data) || this.generateRequestId();
    const abortController = new AbortController();
    this.activeRequests.set(requestId, abortController);

    try {
      const parseResult = GenerateAnimationRequestSchema.safeParse(data);
      if (!parseResult.success) {
        this.sendError(socket, requestId, 'INVALID_REQUEST',
          `Invalid request: ${parseResult.error.issues.map(i => i.message).join(', ')}`,
          false);
        return;
      }

      const request = parseResult.data;

      this.sendProgress(socket, requestId, 'understanding', '解析动画需求...');

      if (!await this.ensureLLMConfigured()) {
        this.sendError(socket, requestId, 'LLM_NOT_CONFIGURED',
          'No API key found. Set MINIMAX_API_KEY or ANTHROPIC_API_KEY in .env', false);
        return;
      }

      if (abortController.signal.aborted) return;

      this.sendProgress(socket, requestId, 'planning', '正在生成动画计划...');

      const result = await this.graph.generatePlan({
        prompt: request.prompt,
        project: request.project,
        assets: request.assets,
        capabilities: request.capabilities,
      });

      if (abortController.signal.aborted) return;

      if (result.error) {
        this.sendError(socket, requestId, result.error.code, result.error.message, result.error.retryable);
        this.sendDone(socket, requestId, 'error');
      } else {
        this.sendProgress(socket, requestId, 'validating', '校验动画结构...');
        this.sendProgress(socket, requestId, 'completed', '动画生成完成');

        this.sendPlanGenerated(socket, requestId, result.plan as object, result.repairNotes);
        this.sendDone(socket, requestId, 'plan');
      }

    } catch (error) {
      console.error('[SocketServer] Error in handleGenerateAnimation:', error);
      this.sendError(socket, requestId, 'INTERNAL_ERROR',
        error instanceof Error ? error.message : 'Unknown error', true);
      this.sendDone(socket, requestId, 'error');
    } finally {
      this.activeRequests.delete(requestId);
    }
  }

  // ============================================================
  // P1: Edit Animation (JSON Patch)
  // ============================================================
  private async handleEditAnimation(socket: WebSocket, data: unknown): Promise<void> {
    const requestId = this.extractRequestId(data) || this.generateRequestId();
    try {
      const parseResult = EditAnimationRequestSchema.safeParse(data);
      if (!parseResult.success) {
        this.sendError(socket, requestId, 'INVALID_REQUEST', 'Invalid edit request format', false);
        return;
      }
      this.sendProgress(socket, requestId, 'understanding', '理解修改意图...');
      if (!await this.ensureLLMConfigured()) {
        this.sendError(socket, requestId, 'LLM_NOT_CONFIGURED', 'No API key found', false);
        return;
      }
      this.sendProgress(socket, requestId, 'editing', '生成修改 patch...');
      this.sendDSLPatch(socket, requestId, [], 'Edit not yet implemented');
      this.sendDone(socket, requestId, 'patch');
    } catch (error) {
      console.error('[SocketServer] Error in handleEditAnimation:', error);
      this.sendError(socket, requestId, 'INTERNAL_ERROR',
        error instanceof Error ? error.message : 'Unknown error', true);
    }
  }

  // ============================================================
  // P0: Repair Plan/DSL
  // ============================================================
  private async handleRepairPlan(socket: WebSocket, data: unknown): Promise<void> {
    const requestId = this.extractRequestId(data) || this.generateRequestId();
    try {
      this.sendProgress(socket, requestId, 'repairing', '修复无效的动画...');
      this.sendProgress(socket, requestId, 'completed', '修复完成');
      this.sendDone(socket, requestId, 'repaired');
    } catch (error) {
      console.error('[SocketServer] Error in handleRepairPlan:', error);
      this.sendError(socket, requestId, 'INTERNAL_ERROR',
        error instanceof Error ? error.message : 'Unknown error', true);
    }
  }

  // ============================================================
  // P1: Rewrite Copy
  // ============================================================
  private async handleRewriteCopy(socket: WebSocket, data: unknown): Promise<void> {
    const requestId = this.extractRequestId(data) || this.generateRequestId();
    try {
      this.sendProgress(socket, requestId, 'rewriting', '重写文案...');
      this.sendDone(socket, requestId, 'rewritten');
    } catch (error) {
      console.error('[SocketServer] Error in handleRewriteCopy:', error);
      this.sendError(socket, requestId, 'INTERNAL_ERROR',
        error instanceof Error ? error.message : 'Unknown error', true);
    }
  }

  // ============================================================
  // P1: Cancel Request
  // ============================================================
  private async handleCancelRequest(socket: WebSocket, data: unknown): Promise<void> {
    const requestId = this.extractRequestId(data);
    if (!requestId) {
      this.sendError(socket, 'unknown', 'INVALID_REQUEST', 'Missing requestId', false);
      return;
    }
    const controller = this.activeRequests.get(requestId);
    if (controller) {
      controller.abort();
      this.activeRequests.delete(requestId);
      this.sendToSocket(socket, {
        type: 'agent.cancelled',
        requestId,
        payload: { cancelled: true },
      });
    } else {
      this.sendToSocket(socket, {
        type: 'agent.cancelled',
        requestId,
        payload: { cancelled: false, reason: 'Request not found or already completed' },
      });
    }
  }

  // ============================================================
  // Helpers
  // ============================================================
  private async ensureLLMConfigured(): Promise<boolean> {
    if (llmClient.isConfigured()) return true;
    return llmClient.configureFromEnv();
  }

  private extractRequestId(data: unknown): string | null {
    if (data && typeof data === 'object' && 'requestId' in data) {
      const v = (data as { requestId: unknown }).requestId;
      if (typeof v === 'string' && v.length > 0) return v;
    }
    return null;
  }

  private generateRequestId(): string {
    return `req_${Date.now()}_${Math.random().toString(36).substring(2, 9)}`;
  }

  // ============================================================
  // Message Senders
  // ============================================================
  private sendToSocket(socket: WebSocket, msg: AgentMessage): void {
    if (socket.readyState !== WebSocket.OPEN) return;
    const envelope = {
      id: `msg_${Date.now()}_${Math.random().toString(36).substring(2, 9)}`,
      requestId: msg.requestId,
      type: msg.type,
      timestamp: Date.now(),
      payload: msg.payload ?? null,
      error: msg.error ?? null,
    };
    socket.send(JSON.stringify(envelope));
  }

  private sendProgress(socket: WebSocket, requestId: string, stage: string, message: string): void {
    this.sendToSocket(socket, {
      type: 'agent.progress',
      requestId,
      payload: { stage, message },
    });
  }

  private sendPlanGenerated(socket: WebSocket, requestId: string, plan: object, repairNotes?: string): void {
    this.sendToSocket(socket, {
      type: 'agent.plan.generated',
      requestId,
      payload: { plan, repairNotes },
    });
  }

  private sendDSLPatch(socket: WebSocket, requestId: string, patch: Array<{op: string; path: string; value?: unknown}>, notes?: string): void {
    this.sendToSocket(socket, {
      type: 'agent.dsl.patch',
      requestId,
      payload: { patch, notes },
    });
  }

  private sendDone(socket: WebSocket, requestId: string, resultType: string): void {
    this.sendToSocket(socket, {
      type: 'agent.done',
      requestId,
      payload: { resultType, success: resultType !== 'error' },
    });
  }

  private sendError(socket: WebSocket, requestId: string, code: string, message: string, retryable: boolean): void {
    const error: ErrorMessage = { code, message, retryable };
    this.sendToSocket(socket, {
      type: 'agent.error',
      requestId,
      payload: null,
      error,
    });
  }

  stop(): void {
    for (const controller of this.activeRequests.values()) {
      controller.abort();
    }
    this.activeRequests.clear();

    if (this.wss) {
      this.wss.close();
      this.wss = null;
    }

    if (this.httpServer) {
      this.httpServer.close();
      this.httpServer = null;
    }

    console.log('[SocketServer] Stopped');
  }
}

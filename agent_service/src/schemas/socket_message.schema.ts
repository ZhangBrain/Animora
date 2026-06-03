// Socket Message Schema
// Defines the message envelope structure for Studio <-> Agent communication

import { z } from 'zod';

// Error message schema (defined first to avoid circular reference)
export const ErrorMessageSchema = z.object({
  code: z.string(),
  message: z.string(),
  retryable: z.boolean().optional(),
});

export const SocketMessageEnvelopeSchema = z.object({
  id: z.string(),
  requestId: z.string(),
  type: z.string(),
  timestamp: z.number(),
  payload: z.any().nullable(),
  error: ErrorMessageSchema.nullable(),
});

// Request schemas

export const GenerateAnimationRequestSchema = z.object({
  requestId: z.string().optional(),
  prompt: z.string(),
  project: z.object({
    aspectRatio: z.string(),
    duration: z.number().min(5).max(15),
    style: z.string().optional(),
  }),
  assets: z.array(z.any()),
  capabilities: z.object({
    templates: z.array(z.string()),
    actions: z.array(z.string()),
    maxScenes: z.number(),
    maxObjectsPerScene: z.number(),
  }),
});

export const EditAnimationRequestSchema = z.object({
  requestId: z.string().optional(),
  instruction: z.string(),
  currentPlan: z.any().optional(),
  currentDsl: z.any().optional(),
  selectedObjectId: z.string().optional(),
});

export const RepairPlanRequestSchema = z.object({
  requestId: z.string().optional(),
  invalidPlan: z.any(),
  errors: z.array(z.object({
    code: z.string(),
    path: z.string(),
    message: z.string(),
  })),
});

export const RewriteCopyRequestSchema = z.object({
  requestId: z.string().optional(),
  originalCopy: z.string(),
  style: z.string().optional(),
  maxLength: z.number().optional(),
});

export const CancelRequestSchema = z.object({
  requestId: z.string(),
});

// Agent message types
//
// Outcomes (mutually exclusive, all terminated by `agent.done`):
//   - agent.llm.success       — LLM call returned a plan that passed
//                               validation/repair. payload: { plan, repairNotes? }
//   - agent.llm.failure       — LLM call itself failed (network, auth,
//                               API error). error: { code: 'LLM_ERROR', ... }
//   - agent.llm.timeout       — Single LLM call exceeded the per-call
//                               timeout. error: { code: 'LLM_TIMEOUT', ... }
//   - agent.request.timeout   — The whole generate request (including
//                               repair loops) exceeded the request
//                               timeout. error: { code: 'REQUEST_TIMEOUT', ... }
//   - agent.internal.error    — Server-side issue not attributable to
//                               the LLM (schema validation, repair
//                               limit, etc.). error: { code, ... }
//
// Lifecycle:
//   - agent.ready             — emitted on connect, not request-scoped
//   - agent.progress          — in-flight status updates
//   - agent.done              — terminal: every request ends with this
//   - agent.cancelled         — request cancelled by the client
//   - agent.dsl.patch         — edit-flow output (P1, not yet wired)
export type AgentMessageType =
  | 'agent.ready'
  | 'agent.progress'
  | 'agent.dsl.patch'
  | 'agent.llm.success'
  | 'agent.llm.failure'
  | 'agent.llm.timeout'
  | 'agent.request.timeout'
  | 'agent.internal.error'
  | 'agent.done'
  | 'agent.cancelled';

export interface AgentMessage {
  type: AgentMessageType;
  requestId: string;
  payload: any;
  error?: ErrorMessage;
}

export interface ErrorMessage {
  code: string;
  message: string;
  retryable?: boolean;
}

// Type exports
export type SocketMessageEnvelope = z.infer<typeof SocketMessageEnvelopeSchema>;
export type GenerateAnimationRequest = z.infer<typeof GenerateAnimationRequestSchema>;
export type EditAnimationRequest = z.infer<typeof EditAnimationRequestSchema>;
export type RepairPlanRequest = z.infer<typeof RepairPlanRequestSchema>;
export type RewriteCopyRequest = z.infer<typeof RewriteCopyRequestSchema>;
export type ErrorMessageType = z.infer<typeof ErrorMessageSchema>;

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
export type AgentMessageType =
  | 'agent.ready'
  | 'agent.progress'
  | 'agent.plan.generated'
  | 'agent.dsl.patch'
  | 'agent.error'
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

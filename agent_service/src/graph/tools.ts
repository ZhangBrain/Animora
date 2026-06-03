// Animation Graph Tools
// Define the tools available to the graph agent for DSL generation

import { z } from 'zod';
import { buildToolCallingPrompt } from '../prompts/tool_calling_prompt';
import { planValidator } from '../validators/plan_validator';
import { llmClient } from '../llm/llm_client';

// ============================================================
// Error classes for outcome categorization
// ============================================================
//
// These are thrown by the tool layer and caught by the node layer
// (see nodes.ts) which translates them into a typed `error.code` on
// the graph state. socket_server.ts then maps that code to the right
// outbound WS event type (`agent.llm.failure`, `agent.llm.timeout`,
// `agent.internal.error`, ...).
//
// Keep these distinct so each can be retried with a different
// policy: LLM failures often self-heal on retry (transient network
// blips), LLM timeouts might need a shorter prompt, internal errors
// are usually deterministic and won't get better with retry.

export class LLMTimeoutError extends Error {
  readonly code = 'LLM_TIMEOUT' as const;
  constructor(public readonly timeoutMs: number) {
    super(`LLM call exceeded ${timeoutMs}ms`);
    this.name = 'LLMTimeoutError';
  }
}

const LLM_CALL_TIMEOUT_MS = 60_000;

// Main tool: Generate complete Animation DSL
export const generateDSLTool = {
  name: 'generate_animation_dsl',
  description: 'Generate a complete Animation DSL with scenes, objects, and timeline actions. Use this as the main tool.',
  parameters: z.object({
    prompt: z.string().describe('User animation request'),
    project: z.object({
      aspectRatio: z.string(),
      duration: z.number(),
      style: z.string().optional(),
    }),
    assets: z.array(z.object({
      id: z.string(),
      type: z.string(),
      name: z.string(),
      description: z.string().optional(),
    })),
    capabilities: z.object({
      actions: z.array(z.string()),
      maxScenes: z.number(),
      maxObjectsPerScene: z.number(),
    }),
  }),
};

// Validation tool
export const validateDSLTool = {
  name: 'validate_animation_dsl',
  description: 'Validate an Animation DSL against schema and constraints.',
  parameters: z.object({
    dsl: z.any().describe('The Animation DSL to validate'),
    capabilities: z.object({
      actions: z.array(z.string()),
      maxScenes: z.number(),
      maxObjectsPerScene: z.number(),
    }),
  }),
};

// Repair tool
export const repairDSLTool = {
  name: 'repair_animation_dsl',
  description: 'Repair an invalid Animation DSL based on validation errors.',
  parameters: z.object({
    originalDSL: z.any().describe('The original invalid DSL'),
    errors: z.array(z.object({
      code: z.string(),
      path: z.string(),
      message: z.string(),
    })),
    prompt: z.string(),
    project: z.object({
      aspectRatio: z.string(),
      duration: z.number(),
      style: z.string().optional(),
    }),
    assets: z.array(z.any()),
    capabilities: z.object({
      actions: z.array(z.string()),
      maxScenes: z.number(),
      maxObjectsPerScene: z.number(),
    }),
  }),
};

// Tool implementations

export async function callGenerateDSLTool(input: {
  prompt: string;
  project: { aspectRatio: string; duration: number; style?: string };
  assets: Array<{ id: string; type: string; name: string; description?: string }>;
  capabilities: {
    actions: string[];
    maxScenes: number;
    maxObjectsPerScene: number;
  };
}): Promise<string> {
  const fullPrompt = buildToolCallingPrompt(
    input.prompt,
    input.project,
    input.assets,
    input.capabilities
  );

  // Call LLM with a per-call timeout. The timer is cleared on either
  // resolution or rejection so a fast reply doesn't leave a dangling
  // setTimeout keeping the event loop alive.
  const response = await withLLMTimeout(
    llmClient.complete(fullPrompt),
    LLM_CALL_TIMEOUT_MS,
  );

  // Extract text from response (handle array response format and thinking blocks)
  let text = '';
  const resp = response as unknown;
  if (typeof resp === 'string') {
    text = resp;
  } else if (Array.isArray(resp)) {
    for (const block of resp) {
      if (block && typeof block === 'object') {
        // Handle text blocks
        if ('text' in block) {
          text = String((block as { text: unknown }).text);
          break;
        }
        // Handle thinking blocks (MiniMax M2.7 with thinking mode)
        if ('thinking' in block && 'type' in block && (block as { type: string }).type === 'thinking') {
          // The thinking content may contain embedded JSON in code blocks
          const thinkingContent = String((block as { thinking: unknown }).thinking);
          // Look for JSON code blocks inside the thinking
          const jsonMatch = thinkingContent.match(/```json\n?([\s\S]*?)\n?```/);
          if (jsonMatch) {
            return jsonMatch[1];
          }
          // Fallback: use thinking content as text
          text = thinkingContent;
          break;
        }
      }
    }
  }

  // Try to find JSON in the response
  const jsonMatch = text.match(/```json\n?([\s\S]*?)\n?```|(\{[\s\S]*\})/);
  if (jsonMatch) {
    return jsonMatch[1] || jsonMatch[2];
  }

  // Return the raw text if no JSON found
  return text;
}

export function callValidateDSLTool(input: {
  dsl: unknown;
  capabilities: { actions: string[]; maxScenes: number; maxObjectsPerScene: number };
}): { valid: boolean; errors: Array<{ code: string; path: string; message: string }>; warnings: Array<{ code: string; path: string; message: string }> } {
  return planValidator.validateDSL(input.dsl, input.capabilities);
}

export function callRepairDSLTool(input: {
  originalDSL: unknown;
  errors: Array<{ code: string; path: string; message: string }>;
  prompt: string;
  project: { aspectRatio: string; duration: number; style?: string };
  assets: Array<unknown>;
  capabilities: {
    actions: string[];
    maxScenes: number;
    maxObjectsPerScene: number;
  };
}): { repairedDSL: unknown; repairNotes: string } {
  const dsl = JSON.parse(JSON.stringify(input.originalDSL)) as Record<string, unknown>;
  const repairNotes: string[] = [];

  for (const error of input.errors) {
    switch (error.code) {
      case 'ACTION_NOT_SUPPORTED':
        if (dsl.timeline && Array.isArray(dsl.timeline)) {
          const timeline = dsl.timeline as Array<Record<string, unknown>>;
          const validActions = input.capabilities.actions;
          timeline.forEach((action) => {
            if (!validActions.includes(action.action as string)) {
              action.action = validActions[0] || 'fadeIn';
              repairNotes.push(`Replaced unsupported action with "${validActions[0] || 'fadeIn'}"`);
            }
          });
        }
        break;

      case 'TARGET_NOT_FOUND':
        if (dsl.timeline && Array.isArray(dsl.timeline)) {
          // Build a set of object ids actually present in some scene.
          const scenes = (dsl.scenes as Array<{ objects?: Array<{ id: string }> }>) ?? [];
          const known = new Set(scenes.flatMap((s) => (s.objects ?? []).map((o) => o.id)));
          const timeline = dsl.timeline as Array<Record<string, unknown>>;
          // Only Drop entries we can't salvage — leave a marker
          // for the dropped-entry array surfaced by dslToSequence.
          timeline.forEach((entry) => {
            if (typeof entry.targetId === 'string' && !known.has(entry.targetId)) {
              delete entry.targetId;
              repairNotes.push(`Dropped timeline entry with unknown targetId`);
            }
          });
        }
        break;

      case 'SCENE_COUNT_EXCEEDED':
        if (dsl.scenes && Array.isArray(dsl.scenes)) {
          const scenes = dsl.scenes as Array<Record<string, unknown>>;
          if (scenes.length > input.capabilities.maxScenes) {
            const excess = scenes.splice(input.capabilities.maxScenes);
            repairNotes.push(`Removed ${excess.length} excess scenes`);
          }
        }
        break;

      case 'OBJECT_COUNT_EXCEEDED':
        if (dsl.scenes && Array.isArray(dsl.scenes)) {
          const scenes = dsl.scenes as Array<{ objects?: unknown[] }>;
          scenes.forEach((scene, idx) => {
            if (scene.objects && Array.isArray(scene.objects) && scene.objects.length > input.capabilities.maxObjectsPerScene) {
              scene.objects.splice(input.capabilities.maxObjectsPerScene);
              repairNotes.push(`Trimmed scene ${idx + 1} to ${input.capabilities.maxObjectsPerScene} objects`);
            }
          });
        }
        break;

      case 'DURATION_MISMATCH':
        if (dsl.canvas && typeof dsl.canvas === 'object') {
          const canvas = dsl.canvas as { duration?: number };
          if (dsl.scenes && Array.isArray(dsl.scenes)) {
            const scenes = dsl.scenes as Array<{ duration?: number }>;
            const targetDuration = canvas.duration || 10;
            const totalDuration = scenes.reduce((sum, s) => sum + (s.duration || 0), 0);
            if (totalDuration > 0) {
              const ratio = targetDuration / totalDuration;
              scenes.forEach((s) => {
                s.duration = Math.round(((s.duration || 0) * ratio) * 100) / 100;
              });
              repairNotes.push('Adjusted scene durations to match total');
            }
          }
        }
        break;

      default:
        repairNotes.push(`Could not auto-repair: ${error.message}`);
    }
  }

  return {
    repairedDSL: dsl,
    repairNotes: repairNotes.join('; '),
  };
}

// ============================================================
// Helpers
// ============================================================

/**
 * Race a promise against a timeout. If the timeout fires first, the
 * promise is rejected with `LLMTimeoutError` (so the caller can
 * distinguish it from a regular LLM error and emit `agent.llm.timeout`
 * on the wire). The timer is always cleared — on resolution, on
 * rejection, and on timeout — so we don't leak setTimeouts.
 */
async function withLLMTimeout<T>(promise: Promise<T>, ms: number): Promise<T> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  const timeout = new Promise<never>((_, reject) => {
    timer = setTimeout(() => reject(new LLMTimeoutError(ms)), ms);
  });
  try {
    return await Promise.race([promise, timeout]);
  } finally {
    if (timer !== undefined) clearTimeout(timer);
  }
}

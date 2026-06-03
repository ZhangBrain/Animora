// Animation Graph Nodes
// Define the node functions for the LangGraph - DSL generation version

import { AnimationGenerationState, Nodes } from './state';
import {
  callGenerateDSLTool,
  callValidateDSLTool,
  callRepairDSLTool,
  LLMTimeoutError,
} from './tools';

export async function generateDSLNode(
  state: AnimationGenerationState
): Promise<Partial<AnimationGenerationState>> {
  console.log('[Node] generate_dsl - Generating animation DSL');

  try {
    const rawDSL = await callGenerateDSLTool({
      prompt: state.prompt,
      project: state.project,
      assets: state.assets,
      capabilities: state.capabilities,
    });

    // Parse JSON string to object
    let parsedDSL: unknown;
    try {
      parsedDSL = JSON.parse(rawDSL);
    } catch {
      return {
        error: {
          code: 'INVALID_JSON',
          message: 'LLM returned invalid JSON',
          retryable: true,
        },
        stage: 'error' as const,
      };
    }

    return {
      rawPlan: parsedDSL,
      stage: 'validating' as const,
    };
  } catch (error) {
    // Per-call LLM timeout — distinct from a generic LLM error so
    // the studio can show "the model is slow" rather than "the model
    // failed". socket_server.ts maps this to `agent.llm.timeout`.
    if (error instanceof LLMTimeoutError) {
      return {
        error: {
          code: 'LLM_TIMEOUT',
          message: error.message,
          retryable: true,
        },
        stage: 'error' as const,
      };
    }
    return {
      error: {
        code: 'LLM_ERROR',
        message: error instanceof Error ? error.message : 'Failed to generate DSL',
        retryable: true,
      },
      stage: 'error' as const,
    };
  }
}

export async function validateDSLNode(
  state: AnimationGenerationState
): Promise<Partial<AnimationGenerationState>> {
  console.log('[Node] validate_dsl - Validating animation DSL');

  if (!state.rawPlan) {
    return {
      error: {
        code: 'NO_DSL',
        message: 'No DSL to validate',
        retryable: false,
      },
      stage: 'error' as const,
    };
  }

  try {
    const validationResult = callValidateDSLTool({
      dsl: state.rawPlan,
      capabilities: {
        actions: state.capabilities.actions,
        maxScenes: state.capabilities.maxScenes,
        maxObjectsPerScene: state.capabilities.maxObjectsPerScene,
      },
    });

    return {
      validationResult,
      stage: validationResult.valid ? 'completed' as const : 'repairing' as const,
    };
  } catch (error) {
    return {
      error: {
        code: 'VALIDATION_ERROR',
        message: error instanceof Error ? error.message : 'Failed to validate DSL',
        retryable: false,
      },
      stage: 'error' as const,
    };
  }
}

export async function repairDSLNode(
  state: AnimationGenerationState
): Promise<Partial<AnimationGenerationState>> {
  console.log(`[Node] repair_dsl - Attempting repair (${state.repairCount + 1})`);

  if (!state.validationResult?.errors || !state.rawPlan) {
    return {
      error: {
        code: 'NO_ERRORS_TO_REPAIR',
        message: 'No errors to repair',
        retryable: false,
      },
      stage: 'error' as const,
    };
  }

  try {
    const { repairedDSL, repairNotes } = callRepairDSLTool({
      originalDSL: state.rawPlan,
      errors: state.validationResult.errors,
      prompt: state.prompt,
      project: state.project,
      assets: state.assets,
      capabilities: state.capabilities,
    });

    // Re-validate repaired DSL
    const reValidation = callValidateDSLTool({
      dsl: repairedDSL,
      capabilities: {
        actions: state.capabilities.actions,
        maxScenes: state.capabilities.maxScenes,
        maxObjectsPerScene: state.capabilities.maxObjectsPerScene,
      },
    });

    return {
      rawPlan: repairedDSL,
      validationResult: reValidation,
      repairCount: state.repairCount + 1,
      repairNotes: repairNotes,
      stage: reValidation.valid ? 'completed' as const : 'repairing' as const,
    };
  } catch (error) {
    return {
      error: {
        code: 'REPAIR_ERROR',
        message: error instanceof Error ? error.message : 'Failed to repair DSL',
        retryable: false,
      },
      stage: 'error' as const,
    };
  }
}

export function returnResultNode(
  state: AnimationGenerationState
): Partial<AnimationGenerationState> {
  console.log('[Node] return_result - Returning final result');

  return {
    finalPlan: state.rawPlan,
    stage: 'completed',
  };
}

// Node registry - updated for DSL
export const nodeRegistry: Record<
  string,
  (
    state: AnimationGenerationState
  ) => Promise<Partial<AnimationGenerationState>> | Partial<AnimationGenerationState>
> = {
  [Nodes.GENERATE_PLAN]: generateDSLNode,
  [Nodes.VALIDATE_PLAN]: validateDSLNode,
  [Nodes.REPAIR_PLAN]: repairDSLNode,
  [Nodes.RETURN_RESULT]: returnResultNode,
};

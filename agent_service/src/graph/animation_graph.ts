// Animation Graph
// LangGraph workflow for generating Animation Plans

import { nodeRegistry } from './nodes';
import { Nodes } from './state';
import { AnimationGenerationState } from './state';

export class AnimationGraph {
  private static readonly maxRepairAttempts = 2;

  constructor() {
    console.log('[AnimationGraph] Initialized');
  }

  async generatePlan(input: {
    prompt: string;
    project: { aspectRatio: string; duration: number; style?: string };
    assets: Array<{ id: string; type: string; name: string; description?: string }>;
    capabilities: {
      templates: string[];
      actions: string[];
      maxScenes: number;
      maxObjectsPerScene: number;
    };
  }): Promise<{
    plan?: unknown;
    error?: { code: string; message: string; retryable: boolean };
    repairNotes?: string;
  }> {
    let state: AnimationGenerationState = {
      ...input,
      repairCount: 0,
      stage: 'generating',
    };

    while (state.stage !== 'completed' && state.stage !== 'error') {
      switch (state.stage) {
        case 'generating': {
          const result = await nodeRegistry[Nodes.GENERATE_PLAN](state);
          state = { ...state, ...result };
          if (state.stage === 'generating') {
            state.stage = 'validating';
          }
          break;
        }

        case 'validating': {
          const result = await nodeRegistry[Nodes.VALIDATE_PLAN](state);
          state = { ...state, ...result };
          break;
        }

        case 'repairing': {
          if (state.repairCount >= AnimationGraph.maxRepairAttempts) {
            state = {
              ...state,
              stage: 'error' as const,
              error: {
                code: 'REPAIR_LIMIT_EXCEEDED',
                message: `Failed to produce a valid DSL after ${AnimationGraph.maxRepairAttempts} repair attempts`,
                retryable: true,
              },
            };
            break;
          }

          const result = await nodeRegistry[Nodes.REPAIR_PLAN](state);
          state = { ...state, ...result };
          break;
        }

        default: {
          state = {
            ...state,
            stage: 'error' as const,
            error: {
              code: 'UNKNOWN_STATE',
              message: `Unknown state: ${state.stage}`,
              retryable: false,
            },
          };
        }
      }

      // Route based on validation result - only when node returned 'validating' stage
      // Nodes set explicit stages (repairing/completed), so only route from validating
      if (state.stage === 'validating' && state.validationResult) {
        state.stage = state.validationResult.valid ? 'completed' : 'repairing';
      }
    }

    if (state.error) {
      return { error: state.error };
    }

    return {
      plan: state.finalPlan || state.rawPlan,
      repairNotes: state.repairNotes,
    };
  }
}

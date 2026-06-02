// Animation Graph Edges
// Define the conditional routing logic for the LangGraph - DSL version

import { AnimationGenerationState, GRAPH_CONFIG, Nodes } from './state';

/**
 * Router after validation - determines next step based on validation result
 */
export function routeAfterValidation(
  state: AnimationGenerationState
): string {
  if (state.validationResult?.valid) {
    console.log('[Edge] Validation passed');
    return Nodes.RETURN_RESULT;
  }

  if (state.repairCount >= GRAPH_CONFIG.MAX_REPAIR_ATTEMPTS) {
    console.log(`[Edge] Repair attempts exhausted (${state.repairCount})`);
    return Nodes.RETURN_RESULT;
  }

  console.log(`[Edge] Proceeding to repair (attempt ${state.repairCount + 1})`);
  return Nodes.REPAIR_PLAN;
}

/**
 * Router after repair - determines if we should retry or return error
 */
export function routeAfterRepair(state: AnimationGenerationState): string {
  if (state.validationResult?.valid) {
    console.log('[Edge] Repair successful, validation passed');
    return Nodes.RETURN_RESULT;
  }

  if (state.repairCount >= GRAPH_CONFIG.MAX_REPAIR_ATTEMPTS) {
    console.log(`[Edge] Max repair attempts reached (${state.repairCount})`);
    return Nodes.RETURN_RESULT;
  }

  console.log('[Edge] Repair failed, will retry');
  return Nodes.VALIDATE_PLAN;
}

/**
 * Build conditional edge function for graph routing
 */
export function buildConditionalEdges() {
  return (state: AnimationGenerationState): string => {
    switch (state.stage) {
      case 'validating':
        if (state.validationResult?.valid) {
          return Nodes.RETURN_RESULT;
        }
        return Nodes.REPAIR_PLAN;

      case 'repairing':
        if (state.validationResult?.valid) {
          return Nodes.RETURN_RESULT;
        }
        if (state.repairCount >= GRAPH_CONFIG.MAX_REPAIR_ATTEMPTS) {
          return Nodes.RETURN_RESULT;
        }
        return Nodes.VALIDATE_PLAN;

      case 'completed':
      case 'error':
        return Nodes.RETURN_RESULT;

      default:
        return Nodes.GENERATE_PLAN;
    }
  };
}

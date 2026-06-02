// Animation Graph State
// Define the state structure for the LangGraph

export interface AnimationGenerationState {
  // Input
  prompt: string;
  project: {
    aspectRatio: string;
    duration: number;
    style?: string;
  };
  assets: Array<{
    id: string;
    type: string;
    name: string;
    description?: string;
  }>;
  capabilities: {
    templates: string[];
    actions: string[];
    maxScenes: number;
    maxObjectsPerScene: number;
  };

  // Intermediate state
  rawPlan?: unknown;
  validationResult?: {
    valid: boolean;
    errors: Array<{ code: string; path: string; message: string }>;
    warnings: Array<{ code: string; path: string; message: string }>;
  };
  repairCount: number;
  repairNotes?: string;

  // Output
  finalPlan?: unknown;
  error?: {
    code: string;
    message: string;
    retryable: boolean;
  };
  stage: 'idle' | 'generating' | 'validating' | 'repairing' | 'completed' | 'error';
}

// Node names
export const Nodes = {
  GENERATE_PLAN: 'generate_plan',
  VALIDATE_PLAN: 'validate_plan',
  REPAIR_PLAN: 'repair_plan',
  RETURN_RESULT: 'return_result',
} as const;

// Edge conditions
export const Edges = {
  VALID: 'valid',
  INVALID: 'invalid',
  REPAIR_SUCCESS: 'repair_success',
  REPAIR_EXHAUSTED: 'repair_exhausted',
  RETURN: 'return',
} as const;

// Graph configuration
export const GRAPH_CONFIG = {
  MAX_REPAIR_ATTEMPTS: 2,
} as const;

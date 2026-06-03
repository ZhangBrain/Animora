// Action type definitions for the Animation DSL.
//
// Mirrors the Dart side at
// `studio/lib/components/right_panel/scene_area/actions/` — keep the
// two files in lockstep. The 12 actions split into three runtime
// branches (the same split the Dart `AnimoraAction` hierarchy uses):
//
//   NodeAnimoraAction     — drives a BaseNode via a Flame Effect
//   CameraAnimoraAction   — drives the Viewfinder via a Flame Effect
//   SceneAnimoraAction    — mutates the world (add / remove a node)
//
// `dslToSequence` (in ./convert.ts) builds a `TimedAction` for every
// entry and dispatches to the right branch at runtime.

export type ActionName =
  // Node effects — drive BaseNode state (position, opacity, scale, …)
  | 'fadeIn'
  | 'fadeOut'
  | 'moveTo'
  | 'scaleTo'
  | 'rotateTo'
  | 'slideIn'
  | 'slideOut'
  | 'typewriter'
  | 'bounce'
  // Camera effect — drives the Viewfinder
  | 'cameraZoom'
  // Scene effects — mutate the world's component tree
  | 'load'
  | 'remove';

export type Easing =
  | 'easeIn'
  | 'easeOut'
  | 'easeInOut'
  | 'linear';

export type SlideDirection = 'left' | 'right' | 'up' | 'down';

// --- Per-action parameter shapes (each is the unique fields beyond
// the shared envelope: { action, targetId, at, duration, easing }).

export interface FadeActionParams {
  action: 'fadeIn' | 'fadeOut';
}

export interface MoveActionParams {
  action: 'moveTo';
  toX: number;
  toY: number;
}

export interface ScaleActionParams {
  action: 'scaleTo';
  factor: number;
}

export interface RotateActionParams {
  action: 'rotateTo';
  degrees: number;
}

export interface SlideActionParams {
  action: 'slideIn' | 'slideOut';
  direction: SlideDirection;
  distance: number;
}

export interface TypewriterActionParams {
  action: 'typewriter';
}

export interface BounceActionParams {
  action: 'bounce';
  amplitude: number;
  period: number;
  decay: number;
}

export interface CameraZoomActionParams {
  action: 'cameraZoom';
  zoom: number;
}

export interface LifecycleActionParams {
  action: 'load' | 'remove';
}

// Discriminated union of the per-action parameter shapes. Use the
// `action` field to narrow; a switch on `params.action` lets TS
// check exhaustiveness when the union is extended.
export type ActionParams =
  | FadeActionParams
  | MoveActionParams
  | ScaleActionParams
  | RotateActionParams
  | SlideActionParams
  | TypewriterActionParams
  | BounceActionParams
  | CameraZoomActionParams
  | LifecycleActionParams;

// Branches (mirror the Dart AnimoraAction hierarchy). Each concrete
// action class implements one of these.
export type ActionBranch = 'node' | 'camera' | 'scene';

export function branchFor(action: ActionName): ActionBranch {
  switch (action) {
    case 'cameraZoom':
      return 'camera';
    case 'load':
    case 'remove':
      return 'scene';
    default:
      return 'node';
  }
}

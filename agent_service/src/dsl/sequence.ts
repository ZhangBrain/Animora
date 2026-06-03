// Sequence / Timeline type definitions for the Animation DSL.
//
// Mirrors the Dart side at
// `studio/lib/components/right_panel/scene_area/actions/sequence.dart`.
// A `Sequence` is the runtime form of a plan's `timeline`: a list of
// `TimedAction` entries, each pinned to a start time and a target
// node (or camera, for cameraZoom).
//
// The Studio's `actionSequenceFromDsl` builds the equivalent Dart
// object. `dslToSequence` (in ./convert.ts) is the agent_service
// counterpart — useful for validation, debugging, and any server-side
// pipeline that wants to work with a typed runtime view instead of
// the raw JSON DSL.

import type { ActionParams } from './actions';
import type { SceneNode } from './nodes';

/**
 * One entry in a `Sequence`. `at` is seconds from the moment the
 * sequence starts running; the action's own `duration` (in params
 * for the parameterized actions, or implicit 0 for the lifecycle /
 * camera ones that don't take a duration) controls how long the
 * effect lasts.
 *
 * For NodeAnimoraAction, `target` is a reference to a `BaseNode`
 * in the parent scene. For SceneAnimoraAction (load/remove), the
 * same `target` is added/removed from the world. For
 * CameraAnimoraAction, `target` is ignored — the action drives the
 * SceneGame's viewfinder directly.
 */
export interface TimedAction<P extends ActionParams = ActionParams> {
  /** Absolute time from sequence start, in seconds. */
  at: number;
  /** Per-action parameter block. The `action` field discriminates. */
  params: P;
  /** The node this action drives. Resolved from `targetId` in the DSL. */
  target: SceneNode;
  /** Cached id mirror of the DSL's `targetId` for logging / debugging. */
  targetId: string;
  /** Set to true by the runner once the entry has fired. */
  started?: boolean;
}

/**
 * A `Sequence` is an ordered (by `at`) list of `TimedAction` entries
 * plus the canvas + scene nodes they address. The Dart side
 * (`ActionSequence`) is a runtime `Component` that fires entries
 * as elapsed time crosses each one's `at`; this type is the
 * declarative view of the same data, suitable for inspection or
 * server-side composition.
 */
export interface Sequence {
  /** Canvas the sequence plays inside (matches `canvas` in the DSL). */
  canvasWidth: number;
  canvasHeight: number;
  backgroundColor: string;
  /** Total wall-clock duration — the furthest `at` across all entries. */
  totalDuration: number;
  /** All scene objects referenced by the timeline, keyed by id. */
  nodes: Record<string, SceneNode>;
  /** Timeline entries, sorted by `at` ascending. */
  timeline: TimedAction[];
}

/** Reason an entry was dropped during conversion (for logging). */
export type DropReason =
  | 'missing_targetId'
  | 'unknown_targetId'
  | 'unknown_action'
  | 'camera_action_skipped';

export interface DroppedEntry {
  index: number;
  reason: DropReason;
  raw: Record<string, unknown>;
}

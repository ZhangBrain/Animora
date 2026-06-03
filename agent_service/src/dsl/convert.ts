// Conversion: raw AnimationDSL JSON → typed Sequence.
//
// Mirrors the Dart side at
// `studio/lib/components/right_panel/scene_area/actions/sequence.dart`
// (`actionSequenceFromDsl`). The two should accept the same field
// names on each timeline entry — the LLM is told to emit those names
// via the prompt, and Zod enforces them in the schema.
//
// Dropped entries (unknown action, unknown targetId, etc.) are
// returned in a separate `dropped` array so callers can log/inspect
// them without the conversion failing.

import type {
  ActionName,
  ActionParams,
} from './actions';
import { branchFor } from './actions';
import type {
  AnimationDSL,
  TimelineAction as DslTimelineAction,
} from '../schemas/animation_dsl.schema';
import type { SceneNode } from './nodes';
import {
  type DropReason,
  type DroppedEntry,
  type Sequence,
  type TimedAction,
} from './sequence';

export interface ConvertResult {
  sequence: Sequence | null;
  dropped: DroppedEntry[];
}

/** All action names the converter knows how to build. */
const KNOWN_ACTIONS: ReadonlySet<ActionName> = new Set<ActionName>([
  'fadeIn',
  'fadeOut',
  'moveTo',
  'scaleTo',
  'rotateTo',
  'slideIn',
  'slideOut',
  'typewriter',
  'bounce',
  'cameraZoom',
  'load',
  'remove',
]);

export function dslToSequence(dsl: AnimationDSL): ConvertResult {
  const dropped: DroppedEntry[] = [];
  const nodes: Record<string, SceneNode> = {};
  for (const scene of dsl.scenes) {
    for (const obj of scene.objects) {
      // The Zod `ObjectDefinition` is a wide record (all per-type
      // fields optional). Narrow to the typed `SceneNode` union via
      // a structural cast — the runtime is fine because each `obj`
      // carries the `type` discriminator its fields imply.
      nodes[obj.id] = obj as unknown as SceneNode;
    }
  }

  const timeline: TimedAction[] = [];
  dsl.timeline.forEach((raw, index) => {
    const built = buildTimedAction(raw, nodes, index, dropped);
    if (built) timeline.push(built);
  });

  timeline.sort((a, b) => a.at - b.at);

  const totalDuration = timeline.reduce(
    (max, e) => (e.at > max ? e.at : max),
    0
  );

  if (timeline.length === 0 && dropped.length === 0) {
    return { sequence: null, dropped };
  }

  const sequence: Sequence = {
    canvasWidth: dsl.canvas.width,
    canvasHeight: dsl.canvas.height,
    backgroundColor: dsl.canvas.backgroundColor,
    totalDuration,
    nodes,
    timeline,
  };
  return { sequence, dropped };
}

function buildTimedAction(
  raw: DslTimelineAction,
  nodes: Record<string, SceneNode>,
  index: number,
  dropped: DroppedEntry[]
): TimedAction | null {
  const action = raw.action as ActionName;
  if (!KNOWN_ACTIONS.has(action)) {
    dropped.push({ index, reason: 'unknown_action', raw: raw as Record<string, unknown> });
    return null;
  }
  if (branchFor(action) === 'camera') {
    // cameraZoom has no per-node target semantics in the typed
    // Sequence — it drives the Viewfinder. Skip here; a future
    // dedicated CameraSequence can pick these up.
    dropped.push({ index, reason: 'camera_action_skipped', raw: raw as Record<string, unknown> });
    return null;
  }
  const targetId = raw.targetId;
  if (!targetId) {
    dropped.push({ index, reason: 'missing_targetId', raw: raw as Record<string, unknown> });
    return null;
  }
  const target = nodes[targetId];
  if (!target) {
    dropped.push({ index, reason: 'unknown_targetId', raw: raw as Record<string, unknown> });
    return null;
  }

  const params = buildParams(raw, index, dropped);
  if (!params) return null;

  return {
    at: raw.at,
    params,
    target,
    targetId,
  };
}

function buildParams(
  raw: DslTimelineAction,
  index: number,
  dropped: DroppedEntry[]
): ActionParams | null {
  const action = raw.action as ActionName;
  switch (action) {
    case 'fadeIn':
    case 'fadeOut':
    case 'typewriter':
    case 'load':
    case 'remove':
      // These carry no extra fields beyond the envelope.
      return { action } as ActionParams;
    case 'moveTo':
      return {
        action: 'moveTo',
        toX: readNumber(raw.toX, index, dropped, 'moveTo', 'toX'),
        toY: readNumber(raw.toY, index, dropped, 'moveTo', 'toY'),
      };
    case 'scaleTo':
      return {
        action: 'scaleTo',
        factor: readNumber(raw.factor, index, dropped, 'scaleTo', 'factor'),
      };
    case 'rotateTo':
      return {
        action: 'rotateTo',
        degrees: readNumber(raw.degrees, index, dropped, 'rotateTo', 'degrees'),
      };
    case 'slideIn':
    case 'slideOut':
      return {
        action: action,
        direction: raw.direction ?? 'left',
        distance: readNumber(raw.distance, index, dropped, action, 'distance'),
      };
    case 'bounce':
      return {
        action: 'bounce',
        amplitude: readNumber(raw.amplitude, index, dropped, 'bounce', 'amplitude', 20),
        period: readNumber(raw.period, index, dropped, 'bounce', 'period', 0.5),
        decay: readNumber(raw.decay, index, dropped, 'bounce', 'decay', 4.0),
      };
    case 'cameraZoom':
      return {
        action: 'cameraZoom',
        zoom: readNumber(raw.zoom, index, dropped, 'cameraZoom', 'zoom'),
      };
  }
}

function readNumber(
  v: unknown,
  index: number,
  dropped: DroppedEntry[],
  action: string,
  field: string,
  fallback?: number
): number {
  if (typeof v === 'number' && !Number.isNaN(v)) return v;
  if (fallback !== undefined) return fallback;
  dropped.push({
    index,
    reason: 'unknown_action',
    raw: { action, field, value: v } as unknown as Record<string, unknown>,
  });
  return 0;
}

// Animation DSL Schema
//
// The shape the LLM emits and the agent_service passes through to
// the Studio. Field names are aligned with what the Studio's
// `ActionFactory.fromDsl` and `actionSequenceFromDsl` consume — see
// `studio/lib/components/right_panel/scene_area/actions/`. The two
// sides must stay in lockstep; if a field name changes here, the
// Studio must change in the same commit.
//
// See `src/dsl/` for the typed runtime view (Action / Node /
// Sequence) and `src/dsl/convert.ts` for `dslToSequence`.

import { z } from 'zod';

// ----- Canvas / Asset / Node -------------------------------------------------

export const CanvasConfigSchema = z.object({
  width: z.number(),
  height: z.number(),
  fps: z.number().default(30),
  duration: z.number(),
  backgroundColor: z.string().default('#0F172A'),
});

export const AssetDefinitionSchema = z.object({
  id: z.string(),
  type: z.enum(['image', 'text', 'shape']),
  path: z.string().optional(),
  name: z.string().optional(),
  description: z.string().optional(),
  width: z.number().optional(),
  height: z.number().optional(),
  label: z.string().optional(),
});

export const PositionSchema = z.object({
  x: z.number(),
  y: z.number(),
});

export const SizeSchema = z.object({
  width: z.number(),
  height: z.number(),
});

export const TextStyleSchema = z.object({
  fontSize: z.number().optional(),
  color: z.string().optional(),
  align: z.enum(['left', 'center', 'right']).optional(),
  fontWeight: z.enum(['normal', 'bold']).optional(),
});

export const ObjectDefinitionSchema = z.object({
  id: z.string(),
  type: z.enum(['image', 'text', 'shape']),
  assetId: z.string().optional(),
  content: z.string().optional(),
  position: PositionSchema,
  size: SizeSchema.optional(),
  style: TextStyleSchema.optional(),
  opacity: z.number().min(0).max(1).default(1),
  rotation: z.number().default(0),
});

export const BackgroundSchema = z.object({
  type: z.enum(['color', 'gradient', 'image']),
  value: z.string(),
});

export const SceneDefinitionSchema = z.object({
  id: z.string(),
  name: z.string().optional(),
  start: z.number(),
  duration: z.number(),
  background: BackgroundSchema.optional(),
  objects: z.array(ObjectDefinitionSchema),
});

// ----- Timeline actions ------------------------------------------------------
//
// Shared envelope (every entry has these):
//   action     — discriminator, one of the 12 ActionNames
//   targetId   — id of the scene object this action drives
//   at         — start time, in seconds from sequence start
//   duration   — effect duration, in seconds
//   easing     — 'easeIn' | 'easeOut' | 'easeInOut' | 'linear'
//
// Per-action fields (validated separately, kept optional on the
// union to keep the LLM prompt forgiving):

const CommonActionFields = {
  id: z.string(),
  sceneId: z.string().optional(),
  targetId: z.string(),
  at: z.number(),
  duration: z.number().default(0.5),
  easing: z.enum(['easeIn', 'easeOut', 'easeInOut', 'linear']).default('easeInOut'),
};

export const SlideDirectionSchema = z.enum(['left', 'right', 'up', 'down']);

export const TimelineActionSchema = z.object({
  ...CommonActionFields,
  action: z.enum([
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
  ]),
  // moveTo
  toX: z.number().optional(),
  toY: z.number().optional(),
  // scaleTo
  factor: z.number().optional(),
  // rotateTo
  degrees: z.number().optional(),
  // slideIn / slideOut
  direction: SlideDirectionSchema.optional(),
  distance: z.number().optional(),
  // bounce
  amplitude: z.number().optional(),
  period: z.number().optional(),
  decay: z.number().optional(),
  // cameraZoom
  zoom: z.number().optional(),
});

// ----- Top-level DSL ---------------------------------------------------------

export const AnimationDSLSchema = z.object({
  version: z.string().default('0.2'),
  canvas: CanvasConfigSchema,
  assets: z.array(AssetDefinitionSchema),
  scenes: z.array(SceneDefinitionSchema),
  timeline: z.array(TimelineActionSchema),
});

export type CanvasConfig = z.infer<typeof CanvasConfigSchema>;
export type AssetDefinition = z.infer<typeof AssetDefinitionSchema>;
export type Position = z.infer<typeof PositionSchema>;
export type Size = z.infer<typeof SizeSchema>;
export type TextStyle = z.infer<typeof TextStyleSchema>;
export type ObjectDefinition = z.infer<typeof ObjectDefinitionSchema>;
export type Background = z.infer<typeof BackgroundSchema>;
export type SceneDefinition = z.infer<typeof SceneDefinitionSchema>;
export type SlideDirection = z.infer<typeof SlideDirectionSchema>;
export type TimelineAction = z.infer<typeof TimelineActionSchema>;
export type AnimationDSL = z.infer<typeof AnimationDSLSchema>;

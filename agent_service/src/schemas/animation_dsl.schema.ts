// Animation DSL Schema
// Defines the complete Animation Description Language structure

import { z } from 'zod';

// Canvas configuration
export const CanvasConfigSchema = z.object({
  width: z.number(),
  height: z.number(),
  fps: z.number().default(30),
  duration: z.number(),
  backgroundColor: z.string().default('#0F172A'),
});

// Asset definition
export const AssetDefinitionSchema = z.object({
  id: z.string(),
  type: z.enum(['image', 'text', 'shape']),
  path: z.string().optional(),
  name: z.string().optional(),
  description: z.string().optional(),
  width: z.number().optional(),
  height: z.number().optional(),
});

// Object position
export const PositionSchema = z.object({
  x: z.number(),
  y: z.number(),
});

// Object size
export const SizeSchema = z.object({
  width: z.number(),
  height: z.number(),
});

// Text style
export const TextStyleSchema = z.object({
  fontSize: z.number().optional(),
  color: z.string().optional(),
  align: z.enum(['left', 'center', 'right']).optional(),
  fontWeight: z.enum(['normal', 'bold']).optional(),
});

// Object definition (within a scene)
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

// Background definition
export const BackgroundSchema = z.object({
  type: z.enum(['color', 'gradient', 'image']),
  value: z.string(),
});

// Scene definition
export const SceneDefinitionSchema = z.object({
  id: z.string(),
  name: z.string().optional(),
  start: z.number(),
  duration: z.number(),
  background: BackgroundSchema.optional(),
  objects: z.array(ObjectDefinitionSchema),
});

// Timeline action
export const TimelineActionSchema = z.object({
  id: z.string(),
  sceneId: z.string(),
  target: z.string(),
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
  ]),
  start: z.number(),
  duration: z.number(),
  easing: z.string().default('easeInOut'),
  // Action-specific parameters
  direction: z.enum(['left', 'right', 'top', 'bottom']).optional(),
  distance: z.number().optional(),
  to: PositionSchema.optional(),
  scale: z.number().optional(),
  rotation: z.number().optional(),
  color: z.string().optional(),
  opacity: z.number().optional(),
});

// Complete Animation DSL
export const AnimationDSLSchema = z.object({
  version: z.string().default('0.1'),
  canvas: CanvasConfigSchema,
  assets: z.array(AssetDefinitionSchema),
  scenes: z.array(SceneDefinitionSchema),
  timeline: z.array(TimelineActionSchema),
});

export type CanvasConfig = z.infer<typeof CanvasConfigSchema>;
export type AssetDefinition = z.infer<typeof AssetDefinitionSchema>;
export type ObjectDefinition = z.infer<typeof ObjectDefinitionSchema>;
export type SceneDefinition = z.infer<typeof SceneDefinitionSchema>;
export type TimelineAction = z.infer<typeof TimelineActionSchema>;
export type AnimationDSL = z.infer<typeof AnimationDSLSchema>;

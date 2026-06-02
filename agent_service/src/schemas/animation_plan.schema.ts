// Animation Plan Schema
// Defines the structure of an Animation Plan

import { z } from 'zod';

export const AssetRefSchema = z.object({
  id: z.string(),
  type: z.enum(['image']),
  name: z.string(),
  width: z.number().optional(),
  height: z.number().optional(),
  description: z.string().optional(),
});

export const ScenePlanSchema = z.object({
  purpose: z.string(),
  duration: z.number().min(0.5).max(10),
});

export const AnimationPlanSchema = z.object({
  templateId: z.string(),
  duration: z.number().min(5).max(15),
  style: z.string(),
  copy: z.object({
    headline: z.string().optional(),
    subheadline: z.string().optional(),
    features: z.array(z.string()).max(3).optional(),
    cta: z.string().optional(),
  }),
  assetMapping: z.record(z.string(), z.string()),
  scenePlan: z.array(ScenePlanSchema),
});

export type AnimationPlan = z.infer<typeof AnimationPlanSchema>;

// Plan and DSL Validator
// Validates Animation Plans and DSLs before sending to Studio

import { z } from 'zod';
import { AnimationPlanSchema } from '../schemas/animation_plan.schema';
import { AnimationDSLSchema } from '../schemas/animation_dsl.schema';

export interface ValidationResult {
  valid: boolean;
  errors: Array<{
    code: string;
    path: string;
    message: string;
  }>;
  warnings: Array<{
    code: string;
    path: string;
    message: string;
  }>;
}

// Supported actions
const SUPPORTED_ACTIONS = [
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
];

export class PlanValidator {
  /**
   * Validate Animation Plan
   */
  validate(plan: unknown, capabilities: { templates: string[] }): ValidationResult {
    const errors: ValidationResult['errors'] = [];
    const warnings: ValidationResult['warnings'] = [];

    // Schema validation
    const schemaResult = AnimationPlanSchema.safeParse(plan);
    if (!schemaResult.success) {
      schemaResult.error.issues.forEach((err) => {
        errors.push({
          code: 'SCHEMA_ERROR',
          path: err.path.join('.'),
          message: err.message,
        });
      });
      return { valid: false, errors, warnings };
    }

    const validPlan = schemaResult.data;

    // Template validation
    if (!capabilities.templates.includes(validPlan.templateId)) {
      errors.push({
        code: 'TEMPLATE_NOT_SUPPORTED',
        path: 'templateId',
        message: `Template "${validPlan.templateId}" is not in capabilities`,
      });
    }

    // Duration validation
    const totalSceneDuration = validPlan.scenePlan.reduce(
      (sum, scene) => sum + scene.duration,
      0
    );
    if (Math.abs(totalSceneDuration - validPlan.duration) > 0.1) {
      warnings.push({
        code: 'DURATION_MISMATCH',
        path: 'duration',
        message: `Scene durations (${totalSceneDuration}) do not sum to total duration (${validPlan.duration})`,
      });
    }

    return {
      valid: errors.length === 0,
      errors,
      warnings,
    };
  }

  /**
   * Validate Animation DSL
   */
  validateDSL(
    dsl: unknown,
    capabilities: {
      actions: string[];
      maxScenes: number;
      maxObjectsPerScene: number;
    }
  ): ValidationResult {
    const errors: ValidationResult['errors'] = [];
    const warnings: ValidationResult['warnings'] = [];

    // Schema validation
    const schemaResult = AnimationDSLSchema.safeParse(dsl);
    if (!schemaResult.success) {
      schemaResult.error.issues.forEach((err) => {
        errors.push({
          code: 'SCHEMA_ERROR',
          path: err.path.join('.'),
          message: err.message,
        });
      });
      return { valid: false, errors, warnings };
    }

    const validDSL = schemaResult.data;

    // Validate action types
    for (const action of validDSL.timeline) {
      if (!capabilities.actions.includes(action.action)) {
        errors.push({
          code: 'ACTION_NOT_SUPPORTED',
          path: `timeline[${validDSL.timeline.indexOf(action)}].action`,
          message: `Action "${action.action}" is not in capabilities`,
        });
      }
    }

    // Validate scene count
    if (validDSL.scenes.length > capabilities.maxScenes) {
      errors.push({
        code: 'SCENE_COUNT_EXCEEDED',
        path: 'scenes',
        message: `Scene count (${validDSL.scenes.length}) exceeds max (${capabilities.maxScenes})`,
      });
    }

    // Validate objects per scene
    validDSL.scenes.forEach((scene, idx) => {
      if (scene.objects.length > capabilities.maxObjectsPerScene) {
        errors.push({
          code: 'OBJECT_COUNT_EXCEEDED',
          path: `scenes[${idx}].objects`,
          message: `Scene ${idx} has ${scene.objects.length} objects, max is ${capabilities.maxObjectsPerScene}`,
        });
      }
    });

    // Validate scene durations sum to total
    const totalSceneDuration = validDSL.scenes.reduce(
      (sum, scene) => sum + scene.duration,
      0
    );
    if (Math.abs(totalSceneDuration - validDSL.canvas.duration) > 0.1) {
      errors.push({
        code: 'DURATION_MISMATCH',
        path: 'canvas.duration',
        message: `Scene durations (${totalSceneDuration}) do not sum to canvas duration (${validDSL.canvas.duration})`,
      });
    }

    // Validate timeline references exist
    const objectIds = new Set(
      validDSL.scenes.flatMap((scene) =>
        scene.objects.map((obj) => obj.id)
      )
    );
    for (const action of validDSL.timeline) {
      if (!objectIds.has(action.target)) {
        errors.push({
          code: 'TARGET_NOT_FOUND',
          path: `timeline[${validDSL.timeline.indexOf(action)}].target`,
          message: `Target "${action.target}" does not exist in any scene`,
        });
      }
      if (!validDSL.scenes.some((s) => s.id === action.sceneId)) {
        errors.push({
          code: 'SCENE_NOT_FOUND',
          path: `timeline[${validDSL.timeline.indexOf(action)}].sceneId`,
          message: `Scene "${action.sceneId}" does not exist`,
        });
      }
    }

    // Warnings for potential issues
    validDSL.scenes.forEach((scene, idx) => {
      scene.objects.forEach((obj, objIdx) => {
        if (obj.type === 'text') {
          const text = obj.content || '';
          if (text.length > 50) {
            warnings.push({
              code: 'TEXT_TOO_LONG',
              path: `scenes[${idx}].objects[${objIdx}].content`,
              message: `Text content is ${text.length} characters, consider shortening`,
            });
          }
        }
      });
    });

    return {
      valid: errors.length === 0,
      errors,
      warnings,
    };
  }
}

export const planValidator = new PlanValidator();

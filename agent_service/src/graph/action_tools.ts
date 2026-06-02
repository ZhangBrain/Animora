// Animation Actions Tools
// Define each animation action as a standalone tool for LLM composition

import { z } from 'zod';

// Base action parameters
const BaseActionParams = {
  target: z.string().describe('The object ID to animate'),
  start: z.number().describe('Start time in seconds'),
  duration: z.number().describe('Animation duration in seconds'),
  easing: z.enum([
    'linear',
    'easeIn',
    'easeOut',
    'easeInOut',
    'easeOutBack',
    'easeOutElastic',
  ]).default('easeInOut').describe('Easing function'),
};

// fadeIn action
export const fadeInTool = {
  name: 'fadeIn',
  description: 'Fade an object in from invisible (opacity 0) to fully visible (opacity 1)',
  parameters: z.object({
    ...BaseActionParams,
  }),
};

// fadeOut action
export const fadeOutTool = {
  name: 'fadeOut',
  description: 'Fade an object out from fully visible to invisible (opacity 0)',
  parameters: z.object({
    ...BaseActionParams,
  }),
};

// moveTo action
export const moveToTool = {
  name: 'moveTo',
  description: 'Move an object from current position to a new position',
  parameters: z.object({
    ...BaseActionParams,
    toX: z.number().describe('Target X coordinate'),
    toY: z.number().describe('Target Y coordinate'),
  }),
};

// scaleTo action
export const scaleToTool = {
  name: 'scaleTo',
  description: 'Scale an object from current size to a new size multiplier',
  parameters: z.object({
    ...BaseActionParams,
    scaleX: z.number().describe('Scale multiplier for X axis (1 = no change)'),
    scaleY: z.number().describe('Scale multiplier for Y axis (1 = no change)'),
  }),
};

// rotateTo action
export const rotateToTool = {
  name: 'rotateTo',
  description: 'Rotate an object from current angle to a new angle in degrees',
  parameters: z.object({
    ...BaseActionParams,
    toAngle: z.number().describe('Target rotation angle in degrees'),
  }),
};

// slideIn action
export const slideInTool = {
  name: 'slideIn',
  description: 'Slide an object in from off-screen to its position',
  parameters: z.object({
    ...BaseActionParams,
    direction: z.enum(['left', 'right', 'top', 'bottom']).describe('Direction to slide in from'),
    distance: z.number().describe('Distance to travel in pixels'),
  }),
};

// slideOut action
export const slideOutTool = {
  name: 'slideOut',
  description: 'Slide an object out to off-screen from its position',
  parameters: z.object({
    ...BaseActionParams,
    direction: z.enum(['left', 'right', 'top', 'bottom']).describe('Direction to slide out to'),
    distance: z.number().describe('Distance to travel in pixels'),
  }),
};

// typewriter action
export const typewriterTool = {
  name: 'typewriter',
  description: 'Reveal text character by character like typing',
  parameters: z.object({
    ...BaseActionParams,
    target: z.string().describe('The text object ID to animate'),
    start: z.number().describe('Start time in seconds'),
    duration: z.number().describe('Total animation duration in seconds'),
    easing: z.enum(['linear', 'easeIn', 'easeOut']).default('linear').describe('Easing function'),
  }),
};

// bounce action
export const bounceTool = {
  name: 'bounce',
  description: 'Make an object bounce with elastic effect',
  parameters: z.object({
    ...BaseActionParams,
    scale: z.number().default(1.1).describe('Maximum bounce scale (1.1 = 110%)'),
    delay: z.number().default(0).describe('Delay before bounce starts'),
  }),
};

// cameraZoom action
export const cameraZoomTool = {
  name: 'cameraZoom',
  description: 'Zoom the camera/viewport in or out',
  parameters: z.object({
    ...BaseActionParams,
    toScale: z.number().describe('Target zoom scale (1 = normal, 2 = 200%)'),
    originX: z.number().default(0.5).describe('Zoom origin X (0-1, 0.5 = center)'),
    originY: z.number().default(0.5).describe('Zoom origin Y (0-1, 0.5 = center)'),
  }),
};

// Action registry for validation and reference
export const ACTION_TOOLS = {
  fadeIn: fadeInTool,
  fadeOut: fadeOutTool,
  moveTo: moveToTool,
  scaleTo: scaleToTool,
  rotateTo: rotateToTool,
  slideIn: slideInTool,
  slideOut: slideOutTool,
  typewriter: typewriterTool,
  bounce: bounceTool,
  cameraZoom: cameraZoomTool,
} as const;

export type ActionToolName = keyof typeof ACTION_TOOLS;

// Convert tool call to timeline action format
export function toTimelineAction(
  toolName: ActionToolName,
  params: Record<string, unknown>,
  sceneId: string,
  actionId: string
): Record<string, unknown> {
  const base = {
    id: actionId,
    sceneId,
    target: params.target,
    start: params.start,
    duration: params.duration,
    easing: params.easing || 'easeInOut',
  };

  switch (toolName) {
    case 'fadeIn':
    case 'fadeOut':
      return base;

    case 'moveTo':
      return {
        ...base,
        action: toolName,
        to: { x: params.toX, y: params.toY },
      };

    case 'scaleTo':
      return {
        ...base,
        action: toolName,
        scale: { x: params.scaleX, y: params.scaleY },
      };

    case 'rotateTo':
      return {
        ...base,
        action: toolName,
        rotation: params.toAngle,
      };

    case 'slideIn':
    case 'slideOut':
      return {
        ...base,
        action: toolName,
        direction: params.direction,
        distance: params.distance,
      };

    case 'typewriter':
      return {
        ...base,
        action: toolName,
      };

    case 'bounce':
      return {
        ...base,
        action: toolName,
        scale: params.scale,
        delay: params.delay,
      };

    case 'cameraZoom':
      return {
        ...base,
        action: toolName,
        scale: params.toScale,
        origin: { x: params.originX, y: params.originY },
      };

    default:
      return { ...base, action: toolName };
  }
}

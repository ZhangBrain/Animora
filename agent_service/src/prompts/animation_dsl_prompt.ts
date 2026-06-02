// Animation DSL Prompt
// Constructs prompts for generating complete Animation DSL

export function buildAnimationDSLPrompt(
  prompt: string,
  project: {
    aspectRatio: string;
    duration: number;
    style?: string;
  },
  assets: Array<{
    id: string;
    type: string;
    name: string;
    description?: string;
  }>,
  capabilities: {
    templates: string[];
    actions: string[];
    maxScenes: number;
    maxObjectsPerScene: number;
  }
): string {
  return `
You are an expert motion design assistant for Animora.

Generate a complete Animation DSL based on the user's request.

## User Request
${prompt}

## Project Settings
- Aspect Ratio: ${project.aspectRatio}
- Duration: ${project.duration} seconds
- Style: ${project.style || 'default'}

## Canvas Configuration
- Width: ${project.aspectRatio === '9:16' ? '1080' : '1920'}
- Height: ${project.aspectRatio === '9:16' ? '1920' : '1080'}
- FPS: 30
- Background: #0F172A (dark)

## Available Assets
${assets.map((a) => `- ${a.id}: ${a.name} (${a.description || 'no description'})`).join('\n')}

## Supported Actions
${capabilities.actions.join(', ')}

## Constraints
- Max Scenes: ${capabilities.maxScenes}
- Max Objects Per Scene: ${capabilities.maxObjectsPerScene}
- Scene duration must sum to ${project.duration} seconds

## Output Format
Return a valid JSON object matching this DSL schema:

{
  "version": "0.1",
  "canvas": {
    "width": 1080,
    "height": 1920,
    "fps": 30,
    "duration": ${project.duration},
    "backgroundColor": "#0F172A"
  },
  "assets": [
    {
      "id": "asset_ref",
      "type": "image",
      "name": "filename.png",
      "description": "optional"
    }
  ],
  "scenes": [
    {
      "id": "scene_1",
      "name": "Scene Name",
      "start": 0,
      "duration": 3,
      "background": {
        "type": "color",
        "value": "#0F172A"
      },
      "objects": [
        {
          "id": "obj_1",
          "type": "image",
          "assetId": "asset_ref",
          "position": { "x": 540, "y": 400 },
          "size": { "width": 200, "height": 200 },
          "opacity": 0,
          "rotation": 0
        }
      ]
    }
  ],
  "timeline": [
    {
      "id": "action_1",
      "sceneId": "scene_1",
      "target": "obj_1",
      "action": "fadeIn",
      "start": 0.5,
      "duration": 0.6,
      "easing": "easeOut"
    }
  ]
}

## Animation Action Reference

| Action | Parameters | Description |
|--------|------------|-------------|
| fadeIn | start, duration, easing | Fade from 0 to current opacity |
| fadeOut | start, duration, easing | Fade from current to 0 opacity |
| moveTo | start, duration, to: {x, y}, easing | Move to position |
| scaleTo | start, duration, scale, easing | Scale to multiplier |
| rotateTo | start, duration, rotation, easing | Rotate to angle |
| slideIn | start, duration, direction, distance, easing | Slide in from direction |
| slideOut | start, duration, direction, distance, easing | Slide out to direction |
| typewriter | start, duration | Typewriter text effect |
| bounce | start, duration, easing | Bounce animation |
| cameraZoom | start, duration, scale, easing | Zoom camera |

## Design Guidelines

1. **Scene Structure**: Split ${project.duration}s into ${capabilities.maxScenes} logical scenes
2. **Object Placement**: Center objects at (width/2, height/2) unless specified
3. **Animation Timing**: Use easeOut for entrances, easeIn for exits
4. **Stagger**: Offset animations within a scene by 0.2-0.5s for visual interest
5. **Object Limits**: Max ${capabilities.maxObjectsPerScene} objects per scene

Generate a complete, valid Animation DSL JSON.
`;
}

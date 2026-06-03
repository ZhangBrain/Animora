// Animation DSL Tool Calling Prompt
//
// Tells the LLM the exact field names the Studio consumes. Every
// parameter listed below matches what `ActionFactory.fromDsl` reads
// in `studio/lib/components/right_panel/scene_area/actions/` — if
// you rename a field here, rename it there in the same commit.

export function buildToolCallingPrompt(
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
    actions: string[];
    maxScenes: number;
    maxObjectsPerScene: number;
  }
): string {
  const canvasWidth = project.aspectRatio === '9:16' ? '1080' : '1920';
  const canvasHeight = project.aspectRatio === '9:16' ? '1920' : '1080';

  return `
You are an expert motion design assistant for Animora.

Generate a complete Animation DSL by calling action tools to compose the animation.

## User Request
${prompt}

## Canvas Configuration
- Width: ${canvasWidth}
- Height: ${canvasHeight}
- FPS: 30
- Total Duration: ${project.duration} seconds
- Background: #0F172A (dark)

## Available Assets
${assets.length > 0
    ? assets.map((a) => `- ${a.id}: ${a.name} (${a.description || 'no description'})`).join('\n')
    : '(No assets provided - create text/shape objects instead)'
}

## Available Action Tools
Every timeline entry has the same envelope: \`action\`, \`targetId\`,
\`at\`, \`duration\`, \`easing\`. The per-action extra fields are
listed under each action.

### fadeIn / fadeOut
Fade an object in/out of visibility.
Fields: targetId, at, duration, easing
Direction (fadeIn/fadeOut) is implied by the action name.

### moveTo
Move an object to an absolute position.
Fields: targetId, at, duration, easing, toX, toY

### scaleTo
Scale an object uniformly.
Fields: targetId, at, duration, easing, factor (multiplier, e.g. 1.5)

### rotateTo
Rotate an object to an absolute angle in degrees.
Fields: targetId, at, duration, easing, degrees

### slideIn / slideOut
Slide an object in from off-canvas / out beyond the canvas.
Fields: targetId, at, duration, easing, direction, distance
Direction is one of: left, right, up, down.

### typewriter
Reveal text character by character. The target must be a text object.
Fields: targetId, at, duration, easing

### bounce
Make an object bounce with a damped sine wave. Mutates the target's y
position only; x is left alone.
Fields: targetId, at, duration, easing, amplitude, period, decay
amplitude is pixels (DSL canvas units), period is seconds/cycle,
decay is the exponential envelope coefficient.

### cameraZoom
Zoom the camera in or out around the viewfinder. Does not target a
specific node; the agent-service side skips camera entries when
building a node-level Sequence.
Fields: at, duration, easing, zoom (multiplier, 1.0 = no zoom)

### load
Add a scene object to the world at \`at\`. Use to defer an element's
appearance past the start of a scene.
Fields: targetId, at

### remove
Remove a scene object from the world at \`at\`. Use to take an
element off-canvas before the scene ends.
Fields: targetId, at

## Easing values
'easeIn', 'easeOut', 'easeInOut', 'linear'

## Constraints
- Max ${capabilities.maxScenes} scenes
- Max ${capabilities.maxObjectsPerScene} objects per scene
- Object IDs must be unique within the animation
- Scene IDs: scene_1, scene_2, scene_3
- Object IDs: obj_1, obj_2, etc.
- Action IDs: action_1, action_2, etc.

## Design Guidelines

1. **Scene Structure**: Split the ${project.duration}s into logical scenes
   - Scene 1 (0-${(project.duration * 0.3).toFixed(1)}s): Opening/Brand
   - Scene 2 (${(project.duration * 0.3).toFixed(1)}-${(project.duration * 0.8).toFixed(1)}s): Main content
   - Scene 3 (${(project.duration * 0.8).toFixed(1)}-${project.duration}s): Closing/CTA

2. **Object Positioning**:
   - Center: x = ${canvasWidth}/2 = ${Number(canvasWidth) / 2}
   - Logo area: y = 400-600
   - Headline area: y = 700-900
   - Content area: y = 900-1400
   - CTA area: y = 1500-1700

3. **Animation Timing**:
   - Use easeOut for entrances (feels natural)
   - Use easeIn for exits
   - Stagger animations by 0.2-0.4s for visual interest
   - Use \`load\` to bring an element in later than the start of a
     scene, and \`remove\` to take it out before the scene ends.

4. **Typical Combinations**:
   - Logo entrance: fadeIn + scaleTo together
   - Text entrance: slideIn from bottom
   - Image entrance: fadeIn + slideIn from left/right
   - CTA emphasis: bounce or scaleTo
   - Scene transition: fadeOut current scene elements

## Output Format
Generate a JSON object with this structure:

{
  "version": "0.2",
  "canvas": {
    "width": ${canvasWidth},
    "height": ${canvasHeight},
    "fps": 30,
    "duration": ${project.duration},
    "backgroundColor": "#0F172A"
  },
  "assets": [
    { "id": "asset_ref", "type": "image", "name": "filename.png", "description": "...", "label": "..." }
  ],
  "scenes": [
    {
      "id": "scene_1",
      "name": "Scene Name",
      "start": 0,
      "duration": ${(project.duration * 0.3).toFixed(1)},
      "objects": [
        { "id": "obj_1", "type": "image", "assetId": "asset_ref", "position": {"x": 540, "y": 400}, "size": {"width": 200, "height": 200}, "opacity": 0 }
      ]
    }
  ],
  "timeline": [
    { "id": "action_1", "targetId": "obj_1", "action": "fadeIn", "at": 0.5, "duration": 0.6, "easing": "easeOut" },
    { "id": "action_2", "targetId": "obj_1", "action": "moveTo", "at": 1.2, "duration": 0.4, "toX": 540, "toY": 500, "easing": "easeInOut" },
    { "id": "action_3", "targetId": "obj_2", "action": "bounce", "at": 2.0, "duration": 1.5, "amplitude": 30, "period": 0.4, "decay": 3 }
  ]
}

IMPORTANT:
- Return ONLY the JSON object, no markdown formatting
- Use \`targetId\` (NOT \`target\`) and \`at\` (NOT \`start\`) in every
  timeline entry
- Ensure scene durations sum to exactly ${project.duration} seconds
- All object IDs referenced in timeline must exist in scenes
- All action types must be from the available tools list
- For \`load\`/\`remove\`, the target object should already be
  declared in the scene's \`objects\` array
`;
}

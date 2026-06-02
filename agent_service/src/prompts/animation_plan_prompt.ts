// Animation Plan Prompt
// Constructs prompts for generating Animation Plans

export function buildAnimationPlanPrompt(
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
You are an animation planning assistant for Animora.

Generate an Animation Plan based on the user's request.

## User Request
${prompt}

## Project Settings
- Aspect Ratio: ${project.aspectRatio}
- Duration: ${project.duration} seconds
- Style: ${project.style || 'default'}

## Available Assets
${assets.map((a) => `- ${a.id}: ${a.name} (${a.description || 'no description'})`).join('\n')}

## Studio Capabilities
- Templates: ${capabilities.templates.join(', ')}
- Actions: ${capabilities.actions.join(', ')}
- Max Scenes: ${capabilities.maxScenes}
- Max Objects Per Scene: ${capabilities.maxObjectsPerScene}

## Output Format
Return a valid JSON object matching this schema:
{
  "templateId": "string (must be from capabilities)",
  "duration": number,
  "style": "string",
  "copy": {
    "headline": "string (optional)",
    "subheadline": "string (optional)",
    "features": ["string"] (max 3, optional),
    "cta": "string (optional)"
  },
  "assetMapping": { "role": "assetId" },
  "scenePlan": [
    { "purpose": "string", "duration": number }
  ]
}

Important:
- Use only templates and actions from capabilities
- Scene durations must sum to total duration
- Asset IDs in assetMapping must match available assets
- Keep features to maximum 3 items
`;
}

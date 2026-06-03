// Node type definitions for the Animation DSL.
//
// Mirrors the Dart side at
// `studio/lib/components/right_panel/scene_area/nodes/`. The runtime
// node types and their shared fields are:
//
//   BaseNode       — id, position, size, angle, opacity (the editable
//                    surface). Selection + amber border live in the
//                    UI layer, not the DSL.
//   ImageNode      — references an asset via assetId
//   TextNode       — content + text style (color, fontSize, weight, align)
//   ShapeNode      — color parsed from `content` (hex string)
//   BackgroundNode — full-canvas solid color. Not selectable, not
//                    part of scene.objects — instantiated from
//                    canvas.backgroundColor.
//
// All node coordinates are in the DSL canvas coordinate space
// (default 1080×1920 for 9:16, 1920×1080 for 16:9). The Studio's
// Flame `FixedResolutionViewport` makes the Flame world match these
// coordinates, so a position of {x:540, y:960} is the center of a
// 1080-wide canvas.

export type NodeType = 'image' | 'text' | 'shape';

export interface Position {
  x: number;
  y: number;
}

export interface Size {
  width: number;
  height: number;
}

export interface TextStyle {
  fontSize?: number;
  color?: string;
  align?: 'left' | 'center' | 'right';
  fontWeight?: 'normal' | 'bold';
}

/** Fields shared by every scene object. */
export interface BaseNodeFields {
  id: string;
  position: Position;
  size?: Size;
  opacity?: number; // 0..1, default 1
  rotation?: number; // degrees, default 0
}

export interface ImageNode extends BaseNodeFields {
  type: 'image';
  assetId: string;
}

export interface TextNode extends BaseNodeFields {
  type: 'text';
  content: string;
  style?: TextStyle;
}

export interface ShapeNode extends BaseNodeFields {
  type: 'shape';
  /** Hex color string, e.g. "#FF7700" */
  content: string;
}

export type SceneNode = ImageNode | TextNode | ShapeNode;

/**
 * BackgroundNode lives outside `scene.objects` — it's instantiated
 * from `canvas.backgroundColor`. Not addressed by timeline actions.
 */
export interface BackgroundNode {
  type: 'background';
  size: Size;
  color: string;
}

/** Asset entry in the DSL — referenced by ImageNode.assetId. */
export interface AssetDefinition {
  id: string;
  type: 'image' | 'text' | 'shape';
  path?: string;
  name?: string;
  description?: string;
  width?: number;
  height?: number;
  /** User-facing label shown in the studio's asset list. */
  label?: string;
}

/** The canvas metadata: size, total duration, and the background. */
export interface CanvasConfig {
  width: number;
  height: number;
  fps: number;
  duration: number;
  backgroundColor: string;
}

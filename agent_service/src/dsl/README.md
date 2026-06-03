# Animora DSL

The wire format Animora's LLM emits and the Studio renders. This
directory holds the **typed runtime view** of that wire format
(what the agent_service uses for validation, debugging, and any
server-side pipeline). The Zod schema in
`../schemas/animation_dsl.schema.ts` is the source of truth for the
**wire format** itself.

The same vocabulary lives in three places, and the three must stay
in lockstep:

| Layer        | File                                                                                       |
| ------------ | ------------------------------------------------------------------------------------------ |
| Wire schema  | `agent_service/src/schemas/animation_dsl.schema.ts` (Zod)                                  |
| TS runtime   | `agent_service/src/dsl/` (this directory)                                                 |
| Dart runtime | `studio/lib/components/right_panel/scene_area/` (Nodes, Actions, Sequence, scene_area)    |

---

## Concepts

### Node — a scene object

A Node is one element on the canvas. Three concrete types, all in
`nodes.ts`:

- `ImageNode` — references an asset via `assetId`. Renders the
  asset's image (or a placeholder until the Studio loads the bytes).
- `TextNode` — has a `content` string and a `style` (fontSize,
  color, align, weight). No `assetId`.
- `ShapeNode` — has a `content` hex color. No `assetId` or text.

All three share `id`, `position` (canvas units), optional `size`,
`opacity` (0..1), and `rotation` (degrees, positive = clockwise).

A `BackgroundNode` is a separate type — full-canvas solid color
driven by `canvas.backgroundColor`. It is **not** part of
`scene.objects`; the Studio instantiates it directly.

### Action — one timeline entry

An Action is one thing that happens to one node (or the camera) at
one moment. Three branches (mirror the Dart `AnimoraAction`
hierarchy):

- **Node** — drives a `BaseNode` via a Flame `Effect` (fade, move,
  scale, rotate, slide, typewriter, bounce).
- **Camera** — drives the `Viewfinder` (cameraZoom). No per-node
  target.
- **Scene** — mutates the world's component tree (load, remove).
  The action's target is the node being added/removed.

12 actions total. Field conventions per action (each has the
envelope `action`, `targetId`, `at`, `duration`, `easing`, plus
per-action extras):

| Action       | Extras                              | Branch |
| ------------ | ----------------------------------- | ------ |
| `fadeIn`     | —                                   | node   |
| `fadeOut`    | —                                   | node   |
| `moveTo`     | `toX`, `toY`                        | node   |
| `scaleTo`    | `factor`                            | node   |
| `rotateTo`   | `degrees`                           | node   |
| `slideIn`    | `direction` ∈ {left,right,up,down}, `distance` | node |
| `slideOut`   | `direction` ∈ {left,right,up,down}, `distance` | node |
| `typewriter` | —                                   | node   |
| `bounce`     | `amplitude`, `period`, `decay`      | node   |
| `cameraZoom` | `zoom`                              | camera |
| `load`       | —                                   | scene  |
| `remove`     | —                                   | scene  |

`load` / `remove` ignore `duration` / `easing` (the operation is
instantaneous — the runner just adds/removes the target from the
world at `at`).

`cameraZoom` ignores `targetId` (the camera is a singleton on the
SceneGame). It can be included in `timeline:`, but is skipped by
`dslToSequence` (which only produces node-level entries); a future
dedicated `CameraSequence` will pick these up.

### Timeline — the plan's `timeline` array

A `timeline` is an unordered (the consumer sorts it) `TimelineAction[]`.
Each entry is one Action. The Studio runs the timeline by feeding
it into an `ActionSequence`.

### Sequence — the runtime form of a timeline

A `Sequence` is the typed result of `dslToSequence`:
- canvas dimensions and background
- all `SceneNode`s referenced by the timeline, keyed by id
- the timeline entries, sorted by `at` ascending, with each entry
  holding a `target: SceneNode` reference (already resolved) and
  the action's `params` block

The Dart side's `ActionSequence` is the runtime `Component` that
fires entries as elapsed time crosses each one's `at`. The agent
side's `Sequence` is the **declarative** view — same data, no
runner. It's what `dslToSequence` returns, what server-side
pipelines can inspect, and what you'd serialize for debugging.

---

## Conversion

```ts
import { dslToSequence } from './dsl/convert';

const { sequence, dropped } = dslToSequence(dsl);

if (sequence) {
  // sequence.timeline is sorted by `at` and ready to feed to a runner
}

for (const d of dropped) {
  console.warn(`Dropped timeline[${d.index}]: ${d.reason}`);
}
```

Drop reasons (mirrors the Dart side's silent-skip behavior):

- `missing_targetId` — no `targetId` on the entry.
- `unknown_targetId` — `targetId` doesn't match any scene object.
- `unknown_action` — `action` is not in the 12-action set.
- `camera_action_skipped` — `cameraZoom` is intentionally not
  folded into a node-level `Sequence`.

---

## Why this split?

- The **Zod schema** is the wire format — what the LLM emits, what
  crosses the WebSocket, what the Studio's `setPlan(plan)` consumes.
  Wide shapes (all per-type fields optional) are friendlier to the
  LLM.
- The **TS dsl/** types are the typed runtime view — discriminated
  unions, narrow types, ready for server-side code.
- The **Dart side** is the renderer — same concepts, different
  language. The `convert.ts` ↔ `actionSequenceFromDsl` pair is the
  bridge.

When you change a field name on either side, change it in all three
places in the same commit, otherwise the LLM will start emitting
fields the Studio doesn't read.

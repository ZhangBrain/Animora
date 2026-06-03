// Tests for dslToSequence. Run with `npm run test:dsl` (uses ts-node).
// No external test framework — uses node:assert and a tiny ad-hoc
// runner so we don't add a new dep just for one test file.

import assert from 'node:assert/strict';
import { dslToSequence } from '../src/dsl/convert';
import type { AnimationDSL } from '../src/schemas/animation_dsl.schema';

let pass = 0;
let fail = 0;

function test(name: string, fn: () => void): void {
  try {
    fn();
    console.log(`  ✓ ${name}`);
    pass++;
  } catch (err) {
    fail++;
    console.log(`  ✗ ${name}`);
    console.log(`    ${err instanceof Error ? err.message : err}`);
  }
}

const sample: AnimationDSL = {
  version: '0.2',
  canvas: {
    width: 1080,
    height: 1920,
    fps: 30,
    duration: 10,
    backgroundColor: '#0F172A',
  },
  assets: [
    { id: 'asset_logo', type: 'image', name: 'logo.png', label: 'Logo' },
  ],
  scenes: [
    {
      id: 'scene_1',
      name: 'Opening',
      start: 0,
      duration: 5,
      objects: [
        {
          id: 'obj_logo',
          type: 'image',
          assetId: 'asset_logo',
          position: { x: 540, y: 400 },
          size: { width: 200, height: 200 },
          opacity: 1,
          rotation: 0,
        },
        {
          id: 'obj_title',
          type: 'text',
          content: 'Hello',
          position: { x: 540, y: 700 },
          opacity: 0,
          rotation: 0,
        },
      ],
    },
  ],
  timeline: [
    { id: 'a1', targetId: 'obj_logo',  action: 'fadeIn',    at: 0.0, duration: 0.5, easing: 'easeOut' },
    { id: 'a2', targetId: 'obj_title', action: 'typewriter', at: 0.8, duration: 1.2, easing: 'linear' },
    { id: 'a3', targetId: 'obj_logo',  action: 'moveTo',    at: 2.0, duration: 0.5, easing: 'easeInOut', toX: 540, toY: 500 },
    { id: 'a4', targetId: 'obj_title', action: 'bounce',    at: 3.0, duration: 1.5, easing: 'easeOut',   amplitude: 30, period: 0.4, decay: 3 },
    { id: 'a5', targetId: 'obj_ghost', action: 'load',      at: 4.0, duration: 0.1, easing: 'easeInOut' }, // unknown targetId
    { id: 'a6', targetId: 'obj_title', action: 'cameraZoom',at: 4.5, duration: 0.5, easing: 'easeInOut', zoom: 1.2 }, // camera-skipped
  ],
};

console.log('dsl/convert tests');

test('returns a sequence with the canvas dimensions and bg color', () => {
  const { sequence } = dslToSequence(sample);
  assert.ok(sequence, 'expected a sequence');
  assert.equal(sequence!.canvasWidth, 1080);
  assert.equal(sequence!.canvasHeight, 1920);
  assert.equal(sequence!.backgroundColor, '#0F172A');
});

test('collects all scene objects keyed by id', () => {
  const { sequence } = dslToSequence(sample);
  assert.equal(Object.keys(sequence!.nodes).length, 2);
  assert.equal(sequence!.nodes['obj_logo'].type, 'image');
  assert.equal(sequence!.nodes['obj_title'].type, 'text');
});

test('timeline is sorted by `at` ascending', () => {
  const { sequence } = dslToSequence(sample);
  const ats = sequence!.timeline.map((e) => e.at);
  for (let i = 1; i < ats.length; i++) {
    assert.ok(ats[i] >= ats[i - 1], `out of order at index ${i}: ${ats[i - 1]} → ${ats[i]}`);
  }
});

test('totalDuration is the max `at` of accepted entries (3.0)', () => {
  const { sequence } = dslToSequence(sample);
  assert.equal(sequence!.totalDuration, 3.0);
});

test('accepts the 4 valid entries', () => {
  const { sequence } = dslToSequence(sample);
  assert.equal(sequence!.timeline.length, 4);
});

test('fadeIn entry has no extra params (just action)', () => {
  const { sequence } = dslToSequence(sample);
  const entry = sequence!.timeline.find((e) => e.params.action === 'fadeIn');
  assert.ok(entry);
  assert.deepEqual(entry!.params, { action: 'fadeIn' });
  assert.equal(entry!.targetId, 'obj_logo');
});

test('moveTo entry carries toX/toY', () => {
  const { sequence } = dslToSequence(sample);
  const entry = sequence!.timeline.find((e) => e.params.action === 'moveTo');
  assert.ok(entry);
  if (entry!.params.action === 'moveTo') {
    assert.equal(entry!.params.toX, 540);
    assert.equal(entry!.params.toY, 500);
  }
});

test('bounce entry carries amplitude/period/decay', () => {
  const { sequence } = dslToSequence(sample);
  const entry = sequence!.timeline.find((e) => e.params.action === 'bounce');
  assert.ok(entry);
  if (entry!.params.action === 'bounce') {
    assert.equal(entry!.params.amplitude, 30);
    assert.equal(entry!.params.period, 0.4);
    assert.equal(entry!.params.decay, 3);
  }
});

test('typewriter entry has no extra params', () => {
  const { sequence } = dslToSequence(sample);
  const entry = sequence!.timeline.find((e) => e.params.action === 'typewriter');
  assert.ok(entry);
  assert.deepEqual(entry!.params, { action: 'typewriter' });
});

test('drop unknown_targetId for the load action on obj_ghost', () => {
  const { dropped } = dslToSequence(sample);
  const d = dropped.find((x) => x.reason === 'unknown_targetId');
  assert.ok(d, 'expected an unknown_targetId drop');
  assert.equal(d!.raw['action'], 'load');
});

test('drop camera_action_skipped for cameraZoom', () => {
  const { dropped } = dslToSequence(sample);
  const d = dropped.find((x) => x.reason === 'camera_action_skipped');
  assert.ok(d, 'expected a camera_action_skipped drop');
  assert.equal(d!.raw['action'], 'cameraZoom');
});

test('drop count is exactly 2', () => {
  const { dropped } = dslToSequence(sample);
  assert.equal(dropped.length, 2);
});

test('timeline entry holds a resolved SceneNode reference (not just an id)', () => {
  const { sequence } = dslToSequence(sample);
  const entry = sequence!.timeline[0];
  assert.equal(entry.target.id, entry.targetId);
  assert.ok(entry.target.position);
});

test('empty timeline returns sequence: null with empty dropped', () => {
  const empty: AnimationDSL = { ...sample, timeline: [] };
  const { sequence, dropped } = dslToSequence(empty);
  assert.equal(sequence, null);
  assert.equal(dropped.length, 0);
});

test('unknown action is dropped with reason unknown_action', () => {
  const dsl: AnimationDSL = {
    ...sample,
    timeline: [
      { id: 'x', targetId: 'obj_logo', action: 'flyToTheMoon', at: 0, duration: 0.1, easing: 'linear' } as never,
    ],
  };
  const { sequence, dropped } = dslToSequence(dsl);
  assert.equal(sequence!.timeline.length, 0);
  assert.equal(dropped.length, 1);
  assert.equal(dropped[0].reason, 'unknown_action');
});

console.log(`\n  ${pass} passed, ${fail} failed`);
if (fail > 0) process.exit(1);

// Time-driven Action runner. A sequence holds an ordered list of
// (startAt, action, target) entries; each frame, when the sequence's
// elapsed time crosses an entry's startAt, the entry is dispatched
// based on its action type:
//
//   NodeAnimoraAction   → effectFor(target) is added to the target
//                         component, Flame's own effect controller
//                         drives the animation to completion.
//   SceneAnimoraAction  → run(world, target) is called once; the
//                         action mutates the world (e.g. adds/removes
//                         a node).
//   CameraAnimoraAction → not supported here (camera target isn't
//                         addressed via a BaseNode).
//
// The sequence itself is a Component so it can be attached to the
// world (or any parent) and receive update ticks automatically — the
// caller doesn't have to call anything per frame.
//
// Not auto-played. Whoever owns the SceneGame (today: nobody — the
// timeline is static) is responsible for adding an ActionSequence to
// the world when they want to start playback.

import 'package:flame/components.dart';

import '../nodes/base_node.dart';
import 'action_factory.dart';
import 'animora_action.dart';

class TimedAction {
  TimedAction({
    required this.startAt,
    required this.action,
    required this.target,
  });

  /// Seconds from the moment the sequence starts running.
  final double startAt;
  final AnimoraAction action;
  final BaseNode target;

  bool _started = false;
  bool get started => _started;
}

class ActionSequence extends Component {
  ActionSequence(this.entries, {this.world});

  final List<TimedAction> entries;

  /// The Component that owns all targets. Used by SceneAnimoraAction
  /// entries (e.g. LoadAction adds a target to this). Falls back to
  /// the sequence's own parent when null, which is normally the
  /// world the sequence is added to.
  final Component? world;

  double _elapsed = 0;
  bool _complete = false;

  /// Total wall-clock duration this sequence will run for — the
  /// furthest startAt across all entries. The effects themselves
  /// have their own durations, so the visible animation may extend
  /// past this; this is just the moment the last entry fires.
  double get totalDuration {
    if (entries.isEmpty) return 0;
    var max = 0.0;
    for (final e in entries) {
      if (e.startAt > max) max = e.startAt;
    }
    return max;
  }

  bool get isComplete => _complete;

  Component get _world {
    return world ?? parent ?? this;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_complete) return;
    _elapsed += dt;
    for (final entry in entries) {
      if (entry._started) continue;
      if (_elapsed < entry.startAt) continue;
      _dispatch(entry);
      entry._started = true;
    }
    if (entries.every((e) => e._started)) {
      _complete = true;
    }
  }

  void _dispatch(TimedAction entry) {
    final action = entry.action;
    if (action is SceneAnimoraAction) {
      action.run(_world, entry.target);
    } else if (action is NodeAnimoraAction) {
      entry.target.add(action.effectFor(entry.target));
    }
    // CameraAnimoraAction is intentionally unhandled here — it has
    // no per-node target semantics in this model.
  }
}

/// Build an ActionSequence from a raw DSL `timeline: List<Map>` plus a
/// map of `targetId → BaseNode`. Entries with unknown actions or
/// unknown target ids are silently dropped (the agent_service should
/// keep them aligned, but if it doesn't we don't want a hard crash).
ActionSequence? actionSequenceFromDsl({
  required List<dynamic> timeline,
  required Map<String, BaseNode> nodesById,
  Component? world,
}) {
  final entries = <TimedAction>[];
  for (final raw in timeline.whereType<Map>()) {
    final entry = Map<String, dynamic>.from(raw);
    final targetId = entry['targetId'] as String?;
    if (targetId == null) continue;
    final target = nodesById[targetId];
    if (target == null) continue;
    final action = ActionFactory.fromDsl(entry);
    if (action == null) continue;
    if (action is CameraAnimoraAction) continue;
    final startAt = _readDouble(
      entry['at'] ?? entry['startAt'] ?? entry['startTime'],
      fallback: 0,
    );
    entries.add(
      TimedAction(startAt: startAt, action: action, target: target),
    );
  }
  if (entries.isEmpty) return null;
  entries.sort((a, b) => a.startAt.compareTo(b.startAt));
  return ActionSequence(entries, world: world);
}

double _readDouble(dynamic v, {required double fallback}) {
  if (v is num) return v.toDouble();
  return fallback;
}

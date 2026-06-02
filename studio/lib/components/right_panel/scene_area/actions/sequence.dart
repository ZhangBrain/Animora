// Time-driven Action runner. A sequence holds an ordered list of
// (startAt, action, target) entries; each frame, when the sequence's
// elapsed time crosses an entry's startAt, that entry's effect is
// constructed via AnimoraAction.effectFor(target) and added to the
// target component so Flame's own effect system drives the animation
// to completion. The sequence itself is a Component so it can be
// attached to the world (or any parent) and receive update ticks
// automatically — the caller doesn't have to call anything per frame.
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
  final NodeAnimoraAction action;
  final BaseNode target;

  bool _started = false;
  bool get started => _started;
}

class ActionSequence extends Component {
  ActionSequence(this.entries);

  final List<TimedAction> entries;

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

  @override
  void update(double dt) {
    super.update(dt);
    if (_complete) return;
    _elapsed += dt;
    for (final entry in entries) {
      if (entry._started) continue;
      if (_elapsed < entry.startAt) continue;
      entry.target.add(entry.action.effectFor(entry.target));
      entry._started = true;
    }
    if (entries.every((e) => e._started)) {
      _complete = true;
    }
  }
}

/// Build an ActionSequence from a raw DSL `timeline: List<Map>` plus a
/// map of `targetId → BaseNode`. Entries with unknown actions or
/// unknown target ids are silently dropped (the agent_service should
/// keep them aligned, but if it doesn't we don't want a hard crash).
ActionSequence? actionSequenceFromDsl({
  required List<dynamic> timeline,
  required Map<String, BaseNode> nodesById,
}) {
  final entries = <TimedAction>[];
  for (final raw in timeline.whereType<Map>()) {
    final entry = Map<String, dynamic>.from(raw);
    final targetId = entry['targetId'] as String?;
    if (targetId == null) continue;
    final target = nodesById[targetId];
    if (target == null) continue;
    final action = ActionFactory.fromDsl(entry);
    if (action is! NodeAnimoraAction) continue;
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
  return ActionSequence(entries);
}

double _readDouble(dynamic v, {required double fallback}) {
  if (v is num) return v.toDouble();
  return fallback;
}

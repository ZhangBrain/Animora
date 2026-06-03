// DocumentController
// Owns the animation document being edited:
//   - the latest plan returned by the agent (DSL shape, mutated in place
//     as the user edits object properties)
//   - which scene is currently displayed
//   - which object inside that scene is selected for editing
//   - the apply-edit primitive that mutates a single field on the
//     selected object
//   - the runtime ActionSequence built from the plan, ready to attach
//     to a Flame world when playback starts
//
// The scene-area widgets (SceneArea, SceneHeader, SceneCanvas,
// SceneTimeline) and the properties widgets (PropertiesPanel,
// PropertiesForm) all watch this controller. AssetsController is
// independent.

import 'package:flutter/foundation.dart';

import '../../components/right_panel/scene_area/actions/sequence.dart';

class DocumentController extends ChangeNotifier {
  Map<String, dynamic>? _plan;
  String? _selectedSceneId;
  String? _selectedObjectId;
  ActionSequence? _sequence;

  // ----- Plan / has-plan -----

  Map<String, dynamic>? get plan => _plan;
  bool get hasPlan => _plan != null;

  /// Replace the current plan and reset selection to the first scene
  /// (no object selected). Also clears the cached sequence — it's
  /// tied to the BaseNode instances from the previous SceneGame, and
  /// SceneGame will rebuild and re-populate it once the new scene
  /// is on screen. Called by HomeScreen when AgentState hands over a
  /// new plan from the agent.
  void setPlan(Map<String, dynamic>? plan) {
    _plan = plan == null ? null : Map<String, dynamic>.from(plan);
    _sequence = null;
    final first = scenes.isNotEmpty ? scenes.first['id'] as String? : null;
    _selectedSceneId = first;
    _selectedObjectId = null;
    notifyListeners();
  }

  // ----- Sequence -----

  /// The runtime ActionSequence built by the latest SceneGame rebuild.
  /// `null` when there's no plan, when the scene is empty, or while a
  /// new plan is still being loaded. The sequence's BaseNode targets
  /// reference the live nodes in the current SceneGame — do not hold
  /// this across a rebuild.
  ActionSequence? get sequence => _sequence;

  /// Populated by SceneGame.onLoad once the scene's BaseNodes exist
  /// and the timeline can be resolved against them. The play button
  /// (when it lands) attaches this to a Flame world to start playback.
  void setSequence(ActionSequence? sequence) {
    if (_sequence == sequence) return;
    _sequence = sequence;
    // Do not notify here. SceneGame is rebuilt from DocumentController
    // changes, and onLoad generates a fresh ActionSequence object. If this
    // method notifies, the GameWidget rebuilds, which loads a new SceneGame,
    // which produces another sequence, causing a rebuild loop. The sequence is
    // currently a cached runtime handle for future playback controls, not
    // visible UI state.
  }

  // ----- Scenes -----

  List<Map<String, dynamic>> get scenes {
    final p = _plan;
    if (p == null) return const [];
    final raw = p['scenes'];
    if (raw is! List) return const [];
    return raw.cast<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
  }

  // ----- Selection -----

  String? get selectedSceneId => _selectedSceneId;
  String? get selectedObjectId => _selectedObjectId;

  Map<String, dynamic>? get selectedScene {
    final id = _selectedSceneId;
    if (id == null) return null;
    for (final s in scenes) {
      if (s['id'] == id) return s;
    }
    return null;
  }

  Map<String, dynamic>? get selectedObject {
    final scene = selectedScene;
    if (scene == null) return null;
    final id = _selectedObjectId;
    if (id == null) return null;
    final objects = scene['objects'];
    if (objects is! List) return null;
    for (final o in objects) {
      if (o is Map && o['id'] == id) return Map<String, dynamic>.from(o);
    }
    return null;
  }

  void selectScene(String? id) {
    if (_selectedSceneId == id) return;
    _selectedSceneId = id;
    _selectedObjectId = null;
    notifyListeners();
  }

  void selectObject(String? id) {
    if (_selectedObjectId == id) return;
    _selectedObjectId = id;
    notifyListeners();
  }

  // ----- Editing -----

  /// Update a single field on the currently selected object. `path` can
  /// be dotted for nested fields (e.g. `position.x`, `style.color`).
  /// Mutates the plan in place so the scene preview re-renders with
  /// the new value.
  void updateObjectField(String path, dynamic value) {
    final obj = selectedObject;
    if (obj == null) return;
    _writeNested(obj, path, value);
    notifyListeners();
  }

  void _writeNested(Map<String, dynamic> target, String path, dynamic value) {
    final parts = path.split('.');
    Map<String, dynamic> cursor = target;
    for (var i = 0; i < parts.length - 1; i++) {
      final key = parts[i];
      final next = cursor[key];
      if (next is! Map) {
        cursor[key] = <String, dynamic>{};
      }
      cursor = cursor[key] as Map<String, dynamic>;
    }
    cursor[parts.last] = value;
  }
}

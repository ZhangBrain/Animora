// AssetsController
// Owns the user's asset library. Independent of the plan/document —
// assets can be added or removed without touching the plan.
//
// Components on the left rail (LeftPanel, AssetList, AssetTile) watch
// this controller; the right panel and the document never need to
// know about it.

import 'package:flutter/foundation.dart';

import 'studio_asset.dart';

class AssetsController extends ChangeNotifier {
  final List<StudioAsset> _assets = [
    const StudioAsset(
      id: 'asset_logo',
      type: 'image',
      name: 'logo.png',
      width: 512,
      height: 512,
      description: '公司Logo',
    ),
  ];

  // ----- Read API -----

  List<StudioAsset> get assets => List.unmodifiable(_assets);
  int get count => _assets.length;

  /// Serializes the current library to the JSON shape the agent expects
  /// (matches the AssetRefSchema in agent_service/src/schemas/...).
  List<Map<String, dynamic>> asJson() =>
      _assets.map((a) => a.toJson()).toList();

  // ----- Mutations -----

  void add() {
    final idx = _assets.length + 1;
    _assets.add(StudioAsset(
      id: 'asset_${DateTime.now().millisecondsSinceEpoch}',
      type: 'image',
      name: 'asset_$idx.png',
      description: '',
    ));
    notifyListeners();
  }

  void remove(String id) {
    final before = _assets.length;
    _assets.removeWhere((a) => a.id == id);
    if (_assets.length != before) notifyListeners();
  }
}

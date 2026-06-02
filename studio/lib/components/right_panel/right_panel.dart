// Right side of the home screen: SceneArea on top (2/3) and
// PropertiesPanel on the bottom (1/3), separated by a thin divider.

import 'package:flutter/material.dart';

import 'properties_panel/properties_panel.dart';
import 'scene_area/scene_area.dart';

class RightPanel extends StatelessWidget {
  const RightPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        Expanded(flex: 2, child: SceneArea()),
        Divider(height: 1, thickness: 1),
        Expanded(flex: 1, child: PropertiesPanel()),
      ],
    );
  }
}

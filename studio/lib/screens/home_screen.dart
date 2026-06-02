// Home screen — thin composition layer. Owns the prompt TextEditingController
// and the plan-piping bridge (AgentState.latestPlan → DocumentController.setPlan),
// then lays out three top-level components:
//
//   ┌────────────┬────────────────────────────────┐
//   │  LeftPanel │           RightPanel           │
//   │  (300 px)  │   ┌──────────┬────────────┐     │
//   │            │   │SceneArea │  Status    │     │
//   │            │   │  (2/3)   │  (always   │     │
//   │            │   ├──────────┤   on top)  │     │
//   │            │   │Properties│            │     │
//   │            │   │  (1/3)   │            │     │
//   ├────────────┴────────────┴────────────────┤    │
//   │  StatusBar (28 px — clickable on red)     │    │
//   └──────────────────────────────────────────┘    │
//
// All visual substructure lives under lib/components/.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../components/left_panel/left_panel.dart';
import '../components/right_panel/right_panel.dart';
import '../components/status_bar/status_bar.dart';
import '../models/agent_models.dart';
import '../state/agent_state.dart';
import '../state/studio_state/assets_controller.dart';
import '../state/studio_state/document_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _promptController = TextEditingController(
    text: '做一个10秒产品介绍动画，Logo在场景左侧作sine曲线移动到中间',
  );

  /// Last plan we pushed into DocumentController. Used to dedupe —
  /// AgentState rebuilds on every progress event, but we only want
  /// to push the plan once per arrival.
  Map<String, dynamic>? _lastPushedPlan;

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _onGenerate() {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) return;
    final agent = context.read<AgentState>();
    final assets = context.read<AssetsController>();
    agent.generateAnimation(
      prompt: prompt,
      project: const ProjectSpec(
        aspectRatio: '9:16',
        duration: 10,
        style: 'tech',
      ),
      assets: assets.asJson(),
      capabilities: const AnimationCapabilities(
        templates: ['product_intro_v1'],
        actions: [
          'fadeIn', 'fadeOut', 'moveTo', 'scaleTo', 'rotateTo',
          'slideIn', 'slideOut', 'typewriter', 'bounce', 'cameraZoom',
        ],
        maxScenes: 3,
        maxObjectsPerScene: 6,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: null,//AppBar(title: const Text('Animora Studio')),
      body: Consumer<AgentState>(
        builder: (context, agent, _) {
          _pushPlanIfNew(agent);
          return Column(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 300,
                      child: LeftPanel(
                        promptController: _promptController,
                        onGenerate: _onGenerate,
                      ),
                    ),
                    const VerticalDivider(width: 1, thickness: 1),
                    const Expanded(child: RightPanel()),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1),
              StatusBar(agent: agent),
            ],
          );
        },
      ),
    );
  }

  void _pushPlanIfNew(AgentState agent) {
    final plan = agent.latestPlan;
    if (plan == _lastPushedPlan) return;
    _lastPushedPlan = plan;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<DocumentController>().setPlan(plan);
    });
  }
}

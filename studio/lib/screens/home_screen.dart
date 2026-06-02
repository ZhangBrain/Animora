// Home screen — minimal UI for verifying the agent_service connection
// end-to-end. The service is auto-started; the UI just surfaces the
// lifecycle and lets the user retry on failure.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/agent_models.dart';
import '../state/agent_state.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _promptController = TextEditingController(
    text: '做一个10秒产品介绍动画，展示一个AI报表工具',
  );

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _generate(AgentState state) {
    state.generateAnimation(
      prompt: _promptController.text.trim(),
      project: const ProjectSpec(
        aspectRatio: '9:16',
        duration: 10,
        style: 'tech',
      ),
      assets: [
        {
          'id': 'asset_logo',
          'type': 'image',
          'name': 'logo.png',
          'width': 512,
          'height': 512,
          'description': '公司Logo',
        }
      ],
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
      appBar: AppBar(
        title: const Text('Animora Studio'),
      ),
      body: Consumer<AgentState>(
        builder: (context, state, _) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _LifecycleCard(state: state),
                const SizedBox(height: 12),
                _GenerationPanel(
                  promptController: _promptController,
                  enabled: state.isReady,
                  isBusy: state.isBusy,
                  onGenerate: () => _generate(state),
                  onCancel: state.cancelActive,
                ),
                const SizedBox(height: 12),
                if (state.isBusy) _ActiveRequestCard(state: state),
                if (state.latestPlan != null) _PlanCard(plan: state.latestPlan!),
                const SizedBox(height: 12),
                const _SectionHeader('Event Log'),
                Expanded(child: _EventLog(log: state.log)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _LifecycleCard extends StatelessWidget {
  final AgentState state;
  const _LifecycleCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final visual = _visualFor(state.lifecycle);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            _StatusDot(color: visual.color, spinning: visual.spinning),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(visual.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    visual.subtitle(state),
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (state.lifecycle == AgentLifecycleState.error)
              FilledButton.tonalIcon(
                onPressed: state.retry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
          ],
        ),
      ),
    );
  }

  _LifecycleVisual _visualFor(AgentLifecycleState s) {
    switch (s) {
      case AgentLifecycleState.idle:
        return const _LifecycleVisual(Colors.grey, false, 'Idle', _idleSubtitle);
      case AgentLifecycleState.startingService:
        return const _LifecycleVisual(Colors.amber, true, 'Starting agent_service...', _startingSubtitle);
      case AgentLifecycleState.waitingForService:
        return const _LifecycleVisual(Colors.amber, true, 'Waiting for agent_service...', _startingSubtitle);
      case AgentLifecycleState.connectingSocket:
        return const _LifecycleVisual(Colors.amber, true, 'Connecting socket...', _startingSubtitle);
      case AgentLifecycleState.ready:
        return const _LifecycleVisual(Colors.green, false, 'Connected', _readySubtitle);
      case AgentLifecycleState.error:
        return const _LifecycleVisual(Colors.red, false, 'Error', _errorSubtitle);
      case AgentLifecycleState.stopped:
        return const _LifecycleVisual(Colors.grey, false, 'Stopped', _stoppedSubtitle);
    }
  }

  static String _idleSubtitle(AgentState s) => s.serviceUrl ?? '';
  static String _startingSubtitle(AgentState s) => s.serviceUrl ?? '';
  static String _readySubtitle(AgentState s) => s.serviceUrl ?? '';
  static String _errorSubtitle(AgentState s) => s.error ?? 'Unknown error';
  static String _stoppedSubtitle(AgentState s) => s.serviceUrl ?? '';
}

class _LifecycleVisual {
  final Color color;
  final bool spinning;
  final String label;
  final String Function(AgentState) subtitle;

  const _LifecycleVisual(this.color, this.spinning, this.label, this.subtitle);
}

class _StatusDot extends StatelessWidget {
  final Color color;
  final bool spinning;
  const _StatusDot({required this.color, required this.spinning});

  @override
  Widget build(BuildContext context) {
    if (spinning) {
      return SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2, color: color),
      );
    }
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _GenerationPanel extends StatelessWidget {
  final TextEditingController promptController;
  final bool enabled;
  final bool isBusy;
  final VoidCallback onGenerate;
  final VoidCallback onCancel;

  const _GenerationPanel({
    required this.promptController,
    required this.enabled,
    required this.isBusy,
    required this.onGenerate,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: promptController,
              maxLines: 3,
              minLines: 1,
              decoration: const InputDecoration(
                labelText: 'Animation prompt',
                border: OutlineInputBorder(),
              ),
              enabled: enabled && !isBusy,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: enabled && !isBusy ? onGenerate : null,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Generate animation'),
                  ),
                ),
                if (isBusy) ...[
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: onCancel,
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Cancel'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveRequestCard extends StatelessWidget {
  final AgentState state;
  const _ActiveRequestCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Request ${state.activeRequestId}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (state.activeStage != null)
                    Text('${state.activeStage}: ${state.activeStageMessage ?? ''}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final Map<String, dynamic> plan;
  const _PlanCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    final scenes = plan['scenes'] as List?;
    final objects = scenes?.fold<int>(0, (sum, s) {
      final objs = (s as Map)['objects'] as List?;
      return sum + (objs?.length ?? 0);
    });
    final timeline = plan['timeline'] as List?;
    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Latest plan',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Scenes: ${scenes?.length ?? 0}'),
            Text('Objects: ${objects ?? 0}'),
            Text('Timeline actions: ${timeline?.length ?? 0}'),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class _EventLog extends StatelessWidget {
  final List<AgentEnvelope> log;
  const _EventLog({required this.log});

  @override
  Widget build(BuildContext context) {
    if (log.isEmpty) {
      return const Center(child: Text('No events yet'));
    }
    return Card(
      child: ListView.separated(
        itemCount: log.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final env = log[log.length - 1 - index];
          return ListTile(
            dense: true,
            leading: Icon(_iconFor(env.type), size: 18),
            title: Text(env.type, style: const TextStyle(fontSize: 13)),
            subtitle: Text(
              _summary(env),
              style: const TextStyle(fontSize: 11),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          );
        },
      ),
    );
  }

  IconData _iconFor(String type) {
    return switch (type) {
      'agent.ready' => Icons.power_settings_new,
      'agent.progress' => Icons.hourglass_bottom,
      'agent.plan.generated' => Icons.movie_creation_outlined,
      'agent.dsl.patch' => Icons.edit_note,
      'agent.done' => Icons.check_circle_outline,
      'agent.error' => Icons.error_outline,
      'agent.cancelled' => Icons.block,
      _ => Icons.help_outline,
    };
  }

  String _summary(AgentEnvelope env) {
    final p = env.payload;
    if (p == null) return env.error?.message ?? '';
    if (env.type == 'agent.progress') {
      return '${p['stage']}: ${p['message']}';
    }
    if (env.type == 'agent.done') {
      return 'resultType=${p['resultType']}, success=${p['success']}';
    }
    if (env.type == 'agent.ready') {
      return '${p['service']} v${p['version']} (llmReady=${p['llmReady']})';
    }
    return p.toString();
  }
}

// Top of the left rail: the prompt TextField, Generate/Cancel buttons,
// and the live "stage: message" line while a request is in flight.
//
// The prompt controller is owned by HomeScreen and passed in, so this
// widget doesn't have to reach up the tree to find it.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/agent_state.dart';

class PromptSection extends StatelessWidget {
  final TextEditingController promptController;
  final VoidCallback onGenerate;

  const PromptSection({
    super.key,
    required this.promptController,
    required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    final agent = context.watch<AgentState>();
    final canSubmit = agent.isReady && !agent.isBusy;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: TextField(
            controller: promptController,
            maxLines: 4,
            minLines: 3,
            decoration: const InputDecoration(
              labelText: 'Prompt',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            enabled: canSubmit,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: canSubmit ? onGenerate : null,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Generate'),
                ),
              ),
              if (agent.isBusy) ...[
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  onPressed: agent.cancelActive,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Cancel'),
                ),
              ],
            ],
          ),
        ),
        if (agent.isBusy && agent.activeStage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text(
              '${agent.activeStage}: ${agent.activeStageMessage ?? ''}',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 11),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}

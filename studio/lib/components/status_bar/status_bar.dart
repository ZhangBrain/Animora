// Bottom status strip. Left: connection state with a colored dot/spinner.
// Right: either the last error message (when red) or the service URL.
// The whole bar is clickable only when in the error state — clicking
// calls AgentState.retry() to try one more time.

import 'package:flutter/material.dart';

import '../../state/agent_state.dart';
import 'status_dot.dart';

class StatusBar extends StatelessWidget {
  final AgentState agent;

  const StatusBar({super.key, required this.agent});

  @override
  Widget build(BuildContext context) {
    final visual = _visualFor(agent.lifecycle);
    final clickable = agent.lifecycle == AgentLifecycleState.error;

    return InkWell(
      onTap: clickable ? agent.retry : null,
      child: Container(
        height: 28,
        color: clickable ? Colors.red.shade50 : Colors.grey.shade50,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            StatusDot(color: visual.color, spinning: visual.spinning),
            const SizedBox(width: 8),
            Text(
              visual.label,
              style: TextStyle(
                fontSize: 12,
                color: visual.color,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (clickable) ...[
              const SizedBox(width: 8),
              Text(
                '— click to retry',
                style: TextStyle(color: Colors.red.shade700, fontSize: 11),
              ),
            ],
            const Spacer(),
            if (agent.error != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Text(
                  agent.error!,
                  style: TextStyle(color: Colors.red.shade700, fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            else
              Text(
                agent.serviceUrl ?? '',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
              ),
          ],
        ),
      ),
    );
  }

  _StatusVisual _visualFor(AgentLifecycleState s) {
    switch (s) {
      case AgentLifecycleState.ready:
        return const _StatusVisual(Colors.green, false, 'Connected');
      case AgentLifecycleState.error:
        return const _StatusVisual(Colors.red, false, 'Disconnected');
      case AgentLifecycleState.idle:
      case AgentLifecycleState.startingService:
      case AgentLifecycleState.waitingForService:
      case AgentLifecycleState.connectingSocket:
        return const _StatusVisual(Colors.amber, true, 'Connecting...');
      case AgentLifecycleState.stopped:
        return const _StatusVisual(Colors.grey, false, 'Stopped');
    }
  }
}

class _StatusVisual {
  final Color color;
  final bool spinning;
  final String label;
  const _StatusVisual(this.color, this.spinning, this.label);
}

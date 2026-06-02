// Integration test that uses AgentServiceManager to auto-spawn the
// agent_service process, then connects the socket and runs a full
// generate.animation request.
//
// Run with:
//   dart run integration_test/socket_integration_test.dart
//
// This intentionally does NOT assume a pre-running service. The manager
// handles spawn + health-check + connect timing.

import 'dart:async';
import 'dart:io';

import 'package:studio/models/agent_models.dart';
import 'package:studio/services/agent_service_manager.dart';
import 'package:studio/services/agent_socket_service.dart';

Future<int> main() async {
  stdout.writeln('Starting agent_service via manager ...');

  final manager = AgentServiceManager();
  final stopwatch = Stopwatch()..start();
  final readyCompleter = Completer<void>();

  // Register listener BEFORE start() — broadcast streams drop events
  // emitted before a listener subscribes, and start() can transition
  // to `ready` synchronously when the service is already up.
  final managerSub = manager.statusStream.listen((status) {
    if (readyCompleter.isCompleted) return;
    if (status == AgentServiceStatus.ready) {
      readyCompleter.complete();
    } else if (status == AgentServiceStatus.failed) {
      readyCompleter.completeError(manager.lastError ?? 'manager failed');
    }
  });

  await manager.start();

  // Edge case: if the manager was already in `ready` state by the time we
  // started, the status event was emitted before our listener attached and
  // got dropped. The status is still readable from the manager itself.
  if (!readyCompleter.isCompleted &&
      manager.status == AgentServiceStatus.ready) {
    readyCompleter.complete();
  }

  try {
    await readyCompleter.future.timeout(const Duration(seconds: 45));
  } on TimeoutException {
    stderr.writeln('FAIL: agent_service did not become ready in 45s');
    await managerSub.cancel();
    await manager.dispose();
    return 1;
  } catch (e) {
    stderr.writeln('FAIL: $e');
    await managerSub.cancel();
    await manager.dispose();
    return 1;
  }
  await managerSub.cancel();

  stdout.writeln('  ready in ${stopwatch.elapsedMilliseconds}ms at ${manager.serviceUrl}');

  final service = AgentSocketService();
  final envelopes = <AgentEnvelope>[];
  final sub = service.events.listen(envelopes.add);

  stdout.writeln('Connecting socket ...');
  service.connect(manager.serviceUrl);

  for (var i = 0; i < 50 && !service.isConnected; i++) {
    await Future.delayed(const Duration(milliseconds: 100));
  }
  if (!service.isConnected) {
    stderr.writeln('FAIL: socket did not connect in 5s. lastError=${service.lastError}');
    await sub.cancel();
    await service.dispose();
    await manager.dispose();
    return 1;
  }
  stdout.writeln('  socket connected');

  // Wait briefly for agent.ready
  await Future.delayed(const Duration(milliseconds: 300));

  stdout.writeln('Sending generate.animation request ...');
  final requestId = 'integ_${DateTime.now().millisecondsSinceEpoch}';
  service.generateAnimation(GenerateAnimationRequest(
    requestId: requestId,
    prompt: '做一个3秒的简单logo展示动画',
    project: const ProjectSpec(aspectRatio: '9:16', duration: 5, style: 'tech'),
    assets: [
      {
        'id': 'asset_logo',
        'type': 'image',
        'name': 'logo.png',
        'width': 512,
        'height': 512,
        'description': 'logo',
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
  ));

  final completer = Completer<AgentEnvelope>();
  final filterSub = service.events.listen((env) {
    if (env.requestId != requestId) return;
    if (env.type == 'agent.done' || env.type == 'agent.error') {
      completer.complete(env);
    }
  });

  final AgentEnvelope result;
  try {
    result = await completer.future
        .timeout(const Duration(seconds: 90), onTimeout: () {
      throw TimeoutException('Did not receive done/error in 90s');
    });
  } catch (e) {
    stderr.writeln('FAIL: $e');
    await filterSub.cancel();
    await sub.cancel();
    await service.dispose();
    await manager.dispose();
    return 1;
  }

  await filterSub.cancel();
  await sub.cancel();

  stdout.writeln('  finished in ${stopwatch.elapsedMilliseconds}ms');
  stdout.writeln('  received ${envelopes.length} envelopes');
  stdout.writeln('  final result: type=${result.type}');

  for (final env in envelopes) {
    final p = env.payload;
    final summary = p == null
        ? env.error?.message ?? ''
        : env.type == 'agent.progress'
            ? '${p['stage']}: ${p['message']}'
            : env.type == 'agent.done'
                ? 'resultType=${p['resultType']}, success=${p['success']}'
                : env.type == 'agent.plan.generated'
                    ? 'plan received (${(p['plan']['scenes'] as List).length} scenes)'
                    : p.toString();
    stdout.writeln('    - ${env.type} :: $summary');
  }

  await service.dispose();
  await manager.dispose();

  if (result.type == 'agent.done') {
    final p = result.payload!;
    if (p['success'] == true) {
      stdout.writeln('PASS');
      return 0;
    }
    stderr.writeln('FAIL: agent.done with success=false');
    return 1;
  }
  stderr.writeln('FAIL: final envelope was ${result.type}');
  return 1;
}

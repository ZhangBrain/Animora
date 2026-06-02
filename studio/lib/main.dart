import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'services/agent_service_manager.dart';
import 'services/agent_socket_service.dart';
import 'state/agent_state.dart';
import 'state/studio_state/assets_controller.dart';
import 'state/studio_state/document_controller.dart';

void main() {
  runApp(const AnimoraStudioApp());
}

class AnimoraStudioApp extends StatelessWidget {
  final bool autoStartAgent;

  const AnimoraStudioApp({
    super.key,
    this.autoStartAgent = true,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AgentServiceManager>(
          create: (_) => AgentServiceManager(),
          dispose: (_, m) => m.dispose(),
        ),
        Provider<AgentSocketService>(
          create: (_) => AgentSocketService(),
          dispose: (_, s) => s.dispose(),
        ),
        ChangeNotifierProvider<AgentState>(
          create: (ctx) => AgentState(
            ctx.read<AgentServiceManager>(),
            ctx.read<AgentSocketService>(),
            autoStart: autoStartAgent,
          ),
        ),
        ChangeNotifierProvider<AssetsController>(
          create: (_) => AssetsController(),
        ),
        ChangeNotifierProvider<DocumentController>(
          create: (_) => DocumentController(),
        ),
      ],
      child: MaterialApp(
        title: 'Animora Studio',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}

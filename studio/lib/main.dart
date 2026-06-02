import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'services/agent_service_manager.dart';
import 'services/agent_socket_service.dart';
import 'state/agent_state.dart';

void main() {
  runApp(const AnimoraStudioApp());
}

class AnimoraStudioApp extends StatelessWidget {
  const AnimoraStudioApp({super.key});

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
          ),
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

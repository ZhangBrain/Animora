// AgentState
// Owns the full lifecycle: spawn agent_service, wait for /health, connect
// the socket, surface incoming events to the UI.
//
// The UI only sees one status (AgentLifecycleState) and the latest envelopes.

import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import '../models/agent_models.dart';
import '../services/agent_service_manager.dart';
import '../services/agent_socket_service.dart';

/// Unified lifecycle as seen by the UI. Internally this is derived from the
/// service-manager status + the socket-connection state.
enum AgentLifecycleState {
  idle,
  startingService,
  waitingForService,
  connectingSocket,
  ready,
  error,
  stopped,
}

class AgentState extends ChangeNotifier {
  final AgentServiceManager _manager;
  final AgentSocketService _service;

  StreamSubscription<AgentServiceStatus>? _managerSub;
  StreamSubscription<AgentConnectionState>? _socketSub;
  StreamSubscription<AgentEnvelope>? _eventSub;
  Timer? _reconcileTimer;

  AgentLifecycleState _lifecycle = AgentLifecycleState.idle;
  String? _error;
  String? _serviceUrl;
  bool _disposed = false;

  final List<AgentEnvelope> _log = [];
  Map<String, dynamic>? _latestPlan;
  String? _activeRequestId;
  String? _activeStage;
  String? _activeStageMessage;

  static const int _maxLogEntries = 200;

  AgentState(
    this._manager,
    this._service, {
    bool autoStart = true,
  }) {
    _serviceUrl = _manager.serviceUrl;
    _lifecycle = _lifecycleFor(_manager.status, _service.state);

    _managerSub = _manager.statusStream.listen(_onManagerStatus);
    _socketSub = _service.connectionState.listen(_onSocketState);
    _eventSub = _service.events.listen(_onEvent);

    // Widget tests can opt out explicitly so they don't spawn Node or leave
    // pending socket timers. The environment check is kept as an extra guard
    // for command-line test runners that set it.
    if (!autoStart || Platform.environment['FLUTTER_TEST'] == 'true') {
      _lifecycle = AgentLifecycleState.idle;
      return;
    }

    // Kick off the service process asynchronously so the constructor returns
    // quickly and the UI can render the "startingService" state.
    Future.microtask(() {
      _manager.start();
      _ensureConnected();
    });

    // Safety net: periodically reconcile. If the manager is ready but the
    // socket isn't, try to connect. Catches missed broadcast events,
    // late-registered listeners, and any other race in either layer.
    _reconcileTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      _ensureConnected();
    });
  }

  // ============================================================
  // Getters
  // ============================================================

  AgentLifecycleState get lifecycle => _lifecycle;
  String? get error => _error;
  String? get serviceUrl => _serviceUrl;
  bool get isReady => _lifecycle == AgentLifecycleState.ready;
  bool get isBusy => _activeRequestId != null;
  String? get activeRequestId => _activeRequestId;
  String? get activeStage => _activeStage;
  String? get activeStageMessage => _activeStageMessage;
  Map<String, dynamic>? get latestPlan => _latestPlan;
  List<AgentEnvelope> get log => List.unmodifiable(_log);

  // ============================================================
  // Actions
  // ============================================================

  void retry() {
    _error = null;
    _lifecycle = AgentLifecycleState.idle;
    notifyListeners();
    _manager.start();
  }

  void generateAnimation({
    required String prompt,
    required ProjectSpec project,
    required List<Map<String, dynamic>> assets,
    required AnimationCapabilities capabilities,
  }) {
    if (_activeRequestId != null) return;
    final requestId = 'studio_${DateTime.now().millisecondsSinceEpoch}';
    _activeRequestId = requestId;
    _latestPlan = null;
    _activeStage = 'queued';
    _activeStageMessage = '已加入生成队列...';
    notifyListeners();

    _service.generateAnimation(GenerateAnimationRequest(
      requestId: requestId,
      prompt: prompt,
      project: project,
      assets: assets,
      capabilities: capabilities,
    ));
  }

  void cancelActive() {
    final id = _activeRequestId;
    if (id == null) return;
    _service.cancelRequest(id);
  }

  // ============================================================
  // Internals
  // ============================================================

  void _onManagerStatus(AgentServiceStatus status) {
    switch (status) {
      case AgentServiceStatus.ready:
        _lifecycle = AgentLifecycleState.connectingSocket;
        _ensureConnected();
        break;
      case AgentServiceStatus.starting:
        _lifecycle = AgentLifecycleState.startingService;
        break;
      case AgentServiceStatus.waitingForService:
        _lifecycle = AgentLifecycleState.waitingForService;
        break;
      case AgentServiceStatus.failed:
        _lifecycle = AgentLifecycleState.error;
        _error = _manager.lastError ?? 'Failed to start agent_service';
        break;
      case AgentServiceStatus.stopped:
        _lifecycle = AgentLifecycleState.stopped;
        break;
      case AgentServiceStatus.idle:
        _lifecycle = AgentLifecycleState.idle;
        break;
    }
    notifyListeners();
  }

  void _onSocketState(AgentConnectionState state) {
    if (state == AgentConnectionState.connected) {
      _lifecycle = AgentLifecycleState.ready;
      _error = null;
    } else if (state == AgentConnectionState.error && _manager.status == AgentServiceStatus.ready) {
      _lifecycle = AgentLifecycleState.error;
      _error = _service.lastError ?? 'Socket connection error';
    }
    notifyListeners();
  }

  /// If the manager is ready and the socket isn't already connected/connecting,
  /// trigger a connect. Safe to call repeatedly; the service itself is
  /// idempotent (returns early if already connecting/connected).
  void _ensureConnected() {
    if (_disposed) return;
    if (_manager.status != AgentServiceStatus.ready) return;
    if (_service.state == AgentConnectionState.connected ||
        _service.state == AgentConnectionState.connecting) {
      return;
    }
    // ignore: avoid_print
    print('[AgentState] service is up, connecting socket to $_serviceUrl');
    _lifecycle = AgentLifecycleState.connectingSocket;
    notifyListeners();
    _service.connect(_serviceUrl!);
  }

  void _onEvent(AgentEnvelope env) {
    _appendLog(env);

    if (_activeRequestId != null && env.requestId == _activeRequestId) {
      switch (env.type) {
        case 'agent.progress':
          final p = env.payload;
          if (p != null) {
            _activeStage = p['stage'] as String?;
            _activeStageMessage = p['message'] as String?;
          }
          break;
        case 'agent.plan.generated':
          final p = env.payload;
          if (p != null) {
            _latestPlan = p['plan'] as Map<String, dynamic>?;
          }
          break;
        case 'agent.done':
        case 'agent.error':
        case 'agent.cancelled':
          _activeRequestId = null;
          _activeStage = null;
          _activeStageMessage = null;
          break;
      }
    }

    notifyListeners();
  }

  void _appendLog(AgentEnvelope env) {
    _log.add(env);
    if (_log.length > _maxLogEntries) {
      _log.removeRange(0, _log.length - _maxLogEntries);
    }
  }

  AgentLifecycleState _lifecycleFor(
      AgentServiceStatus manager, AgentConnectionState socket) {
    if (manager == AgentServiceStatus.ready && socket == AgentConnectionState.connected) {
      return AgentLifecycleState.ready;
    }
    return switch (manager) {
      AgentServiceStatus.idle => AgentLifecycleState.idle,
      AgentServiceStatus.starting => AgentLifecycleState.startingService,
      AgentServiceStatus.waitingForService => AgentLifecycleState.waitingForService,
      AgentServiceStatus.ready => AgentLifecycleState.connectingSocket,
      AgentServiceStatus.failed => AgentLifecycleState.error,
      AgentServiceStatus.stopped => AgentLifecycleState.stopped,
    };
  }

  @override
  void dispose() {
    _disposed = true;
    _reconcileTimer?.cancel();
    _managerSub?.cancel();
    _socketSub?.cancel();
    _eventSub?.cancel();
    super.dispose();
  }
}

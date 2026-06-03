// AgentState
// Owns the full lifecycle: spawn agent_service, wait for /health, connect
// the socket, surface incoming events to the UI.
//
// The UI only sees one status (AgentLifecycleState), the latest envelopes,
// and the outcome of the most recent request (RequestOutcome). Each
// outcome type is processed in its own switch arm so the studio can
// distinguish "the model is slow" from "the model is broken" from
// "the request took too long" from "the server hit an internal error".

import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import '../models/agent_models.dart';
import '../services/agent_logger.dart';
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

/// Outcome of the most recent generate.animation request, surfaced to
/// the UI. The `failure` cases carry a message; the `success` case
/// means a plan was received and pushed to DocumentController.
enum RequestOutcome {
  /// No request has been issued, or one is in flight.
  none,

  /// `agent.llm.success` was received — the plan is in
  /// `latestPlan` and the studio is rendering it.
  success,

  /// `agent.llm.failure` — the model returned a network/auth error.
  llmFailure,

  /// `agent.llm.timeout` — a single LLM call exceeded 60s.
  llmTimeout,

  /// `agent.request.timeout` — the whole request (incl. repair) hit 120s.
  requestTimeout,

  /// `agent.internal.error` — server-side issue (schema validation,
  /// repair limit, etc.).
  internalError,

  /// `agent.cancelled` — the user cancelled via `cancelActive()`.
  cancelled,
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

  /// Outcome of the most recent completed request. Updated when
  /// `agent.done` / `agent.cancelled` / an outcome event arrives.
  /// Reset to `none` when a new request starts.
  RequestOutcome _lastOutcome = RequestOutcome.none;
  String? _lastOutcomeErrorCode;
  String? _lastOutcomeErrorMessage;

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

  /// Outcome of the most recent completed request. Stays at its
  /// value until the next `generateAnimation` clears it back to
  /// [RequestOutcome.none].
  RequestOutcome get lastOutcome => _lastOutcome;
  String? get lastOutcomeErrorCode => _lastOutcomeErrorCode;
  String? get lastOutcomeErrorMessage => _lastOutcomeErrorMessage;

  /// True if the most recent request failed for any retryable reason.
  /// The UI uses this to decide whether to enable a "Retry" button.
  bool get lastRequestFailed {
    switch (_lastOutcome) {
      case RequestOutcome.llmFailure:
      case RequestOutcome.llmTimeout:
      case RequestOutcome.requestTimeout:
      case RequestOutcome.internalError:
        return true;
      case RequestOutcome.success:
      case RequestOutcome.cancelled:
      case RequestOutcome.none:
        return false;
    }
  }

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
    // Reset the previous outcome so the UI doesn't show a stale error
    // while the new request is still in flight.
    _lastOutcome = RequestOutcome.none;
    _lastOutcomeErrorCode = null;
    _lastOutcomeErrorMessage = null;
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
        AgentLogger.state('lifecycle: manager ready → connecting socket');
        _ensureConnected();
        break;
      case AgentServiceStatus.starting:
        _lifecycle = AgentLifecycleState.startingService;
        AgentLogger.state('lifecycle: manager starting');
        break;
      case AgentServiceStatus.waitingForService:
        _lifecycle = AgentLifecycleState.waitingForService;
        AgentLogger.state('lifecycle: waiting for service to respond');
        break;
      case AgentServiceStatus.failed:
        _lifecycle = AgentLifecycleState.error;
        _error = _manager.lastError ?? 'Failed to start agent_service';
        AgentLogger.state(
            'lifecycle: manager failed — ${_error ?? "unknown error"}');
        break;
      case AgentServiceStatus.stopped:
        _lifecycle = AgentLifecycleState.stopped;
        AgentLogger.state('lifecycle: manager stopped');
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
      AgentLogger.state('lifecycle: socket connected → ready');
    } else if (state == AgentConnectionState.error &&
        _manager.status == AgentServiceStatus.ready) {
      _lifecycle = AgentLifecycleState.error;
      _error = _service.lastError ?? 'Socket connection error';
      AgentLogger.state('lifecycle: socket error — $_error');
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
    AgentLogger.conn('manager ready — connecting socket to $_serviceUrl');
    _lifecycle = AgentLifecycleState.connectingSocket;
    notifyListeners();
    _service.connect(_serviceUrl!);
  }

  void _onEvent(AgentEnvelope env) {
    _appendLog(env);

    if (_activeRequestId != null && env.requestId == _activeRequestId) {
      switch (env.type) {
        case AgentEventTypes.progress:
          final p = env.payload;
          if (p != null) {
            _activeStage = p['stage'] as String?;
            _activeStageMessage = p['message'] as String?;
          }
          break;

        // ---- Outcomes (mutually exclusive per request) ----
        case AgentEventTypes.llmSuccess:
        case AgentEventTypes.planGenerated:
          final p = env.payload;
          if (p != null) {
            _latestPlan = p['plan'] as Map<String, dynamic>?;
          }
          _lastOutcome = RequestOutcome.success;
          _lastOutcomeErrorCode = null;
          _lastOutcomeErrorMessage = null;
          final planBytes =
              p != null ? jsonEncode(p['plan'] ?? const {}).length : 0;
          AgentLogger.out(
              '✓ request ${env.requestId} succeeded — plan ${planBytes}B');
          break;

        case AgentEventTypes.llmFailure:
          _lastOutcome = RequestOutcome.llmFailure;
          _captureErrorFromEnvelope(env);
          AgentLogger.out(
              '✗ request ${env.requestId} LLM failure — $_lastOutcomeErrorCode $_lastOutcomeErrorMessage');
          break;

        case AgentEventTypes.llmTimeout:
          _lastOutcome = RequestOutcome.llmTimeout;
          _captureErrorFromEnvelope(env);
          AgentLogger.out(
              '✗ request ${env.requestId} LLM timeout — $_lastOutcomeErrorCode $_lastOutcomeErrorMessage');
          break;

        case AgentEventTypes.requestTimeout:
          _lastOutcome = RequestOutcome.requestTimeout;
          _captureErrorFromEnvelope(env);
          AgentLogger.out(
              '✗ request ${env.requestId} request timeout — $_lastOutcomeErrorCode $_lastOutcomeErrorMessage');
          break;

        case AgentEventTypes.internalError:
          _lastOutcome = RequestOutcome.internalError;
          _captureErrorFromEnvelope(env);
          AgentLogger.out(
              '✗ request ${env.requestId} internal error — $_lastOutcomeErrorCode $_lastOutcomeErrorMessage');
          break;

        // ---- Lifecycle ----
        case AgentEventTypes.done:
          final payload = env.payload ?? const <String, dynamic>{};
          final success = payload['success'] == true;
          final resultType = payload['resultType'] ?? 'unknown';
          final errorSuffix = success || _lastOutcomeErrorMessage == null
              ? ''
              : ' — $_lastOutcomeErrorCode $_lastOutcomeErrorMessage';
          AgentLogger.out(
              '· request ${env.requestId} done resultType=$resultType success=$success$errorSuffix');
          _activeRequestId = null;
          _activeStage = null;
          _activeStageMessage = null;
          break;

        case AgentEventTypes.cancelled:
          _activeRequestId = null;
          _activeStage = null;
          _activeStageMessage = null;
          // If we never saw a failure event, treat the cancel as a
          // "cancelled" outcome (not an error).
          if (_lastOutcome == RequestOutcome.none) {
            _lastOutcome = RequestOutcome.cancelled;
            AgentLogger.out('· request ${env.requestId} cancelled by user');
          } else {
            AgentLogger.out(
                '· request ${env.requestId} cancelled (after failure: $_lastOutcome)');
          }
          break;
      }
    }

    notifyListeners();
  }

  void _captureErrorFromEnvelope(AgentEnvelope env) {
    final err = env.error;
    if (err == null) {
      _lastOutcomeErrorCode = null;
      _lastOutcomeErrorMessage = null;
      return;
    }
    _lastOutcomeErrorCode = err.code;
    _lastOutcomeErrorMessage = err.message;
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

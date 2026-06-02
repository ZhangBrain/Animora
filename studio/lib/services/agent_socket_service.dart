// Agent Socket Service
// Plain WebSocket client that talks to Animora agent_service.
//
// Wire format — each frame is a JSON object with a `type` discriminator.
//   Client -> Server requests:
//     { "type": "generate.animation", "requestId"?, "prompt", "project",
//       "assets", "capabilities" }
//   Server -> Client envelopes:
//     { "id", "requestId", "type", "timestamp", "payload" | null, "error" | null }
//
// Usage:
//   final service = AgentSocketService();
//   service.connect('ws://localhost:30011');
//   service.events.listen((envelope) { ... });
//   service.generateAnimation(request);

import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as ws_status;

import '../models/agent_models.dart';

/// Connection state surfaced to the UI.
enum AgentConnectionState {
  disconnected,
  connecting,
  connected,
  error,
}

class AgentSocketService {
  static const _connectTimeout = Duration(seconds: 5);

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _channelSub;
  Timer? _connectTimer;

  final StreamController<AgentEnvelope> _eventController =
      StreamController<AgentEnvelope>.broadcast();
  final StreamController<AgentConnectionState> _stateController =
      StreamController<AgentConnectionState>.broadcast();

  AgentConnectionState _state = AgentConnectionState.disconnected;
  String? _lastError;
  String? _serverUrl;

  AgentConnectionState get state => _state;
  String? get lastError => _lastError;
  String? get serverUrl => _serverUrl;
  bool get isConnected => _state == AgentConnectionState.connected;

  /// All envelopes received from the agent (progress, plan, done, error, ...).
  Stream<AgentEnvelope> get events => _eventController.stream;

  /// Coarse-grained connection state changes.
  Stream<AgentConnectionState> get connectionState => _stateController.stream;

  /// `http://...` and `https://...` URLs are auto-upgraded to `ws://` / `wss://`.
  void connect(String url) {
    if (_state == AgentConnectionState.connecting ||
        _state == AgentConnectionState.connected) {
      return;
    }

    // If a previous channel is still around (e.g. a prior connect attempt
    // failed without onDone firing, or reconnect was triggered while the
    // socket was still closing), tear it down before opening a new one.
    // Otherwise the old socket leaks as an ESTABLISHED TCP connection.
    _tearDownChannel();

    final wsUrl = _toWebSocketUrl(url);
    _serverUrl = url;
    _setState(AgentConnectionState.connecting);
    _lastError = null;

    try {
      final ch = WebSocketChannel.connect(Uri.parse(wsUrl));
      _channel = ch;
      _channelSub = ch.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
        cancelOnError: false,
      );
      _connectTimer = Timer(_connectTimeout, () {
        if (_state != AgentConnectionState.connecting) return;
        _lastError = 'Timed out waiting for agent_service handshake';
        _tearDownChannel();
        _setState(AgentConnectionState.error);
      });
    } catch (e) {
      _lastError = 'Failed to open WebSocket: $e';
      _tearDownChannel();
      _setState(AgentConnectionState.error);
    }
  }

  void disconnect() {
    _tearDownChannel();
    _setState(AgentConnectionState.disconnected);
  }

  /// Cancel the subscription and close the sink, but DON'T broadcast a state
  /// change. Used internally when we want to recycle the channel without
  /// flipping the public state (e.g. when replacing a leaked channel or
  /// recovering from a sync open failure).
  void _tearDownChannel() {
    _connectTimer?.cancel();
    _connectTimer = null;
    _channelSub?.cancel();
    _channelSub = null;
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      try {
        ch.sink.close(ws_status.normalClosure);
      } catch (_) {}
    }
  }

  void generateAnimation(GenerateAnimationRequest request) {
    _send('generate.animation', request.toJson());
  }

  void editAnimation(Map<String, dynamic> payload) {
    _send('edit.animation', payload);
  }

  void repairPlan(Map<String, dynamic> payload) {
    _send('repair.plan', payload);
  }

  void cancelRequest(String requestId) {
    _send('cancel.request', {'requestId': requestId});
  }

  void _send(String type, Map<String, dynamic> payload) {
    final ch = _channel;
    if (ch == null) {
      _lastError = 'Not connected to agent_service';
      _setState(AgentConnectionState.error);
      return;
    }
    final msg = {'type': type, ...payload};
    ch.sink.add(jsonEncode(msg));
  }

  void _onMessage(dynamic data) {
    if (data is! String) return;
    try {
      final json = jsonDecode(data);
      if (json is! Map) return;
      final envelope = AgentEnvelope.fromJson(Map<String, dynamic>.from(json));
      // First valid message = connected.
      if (_state != AgentConnectionState.connected) {
        _connectTimer?.cancel();
        _connectTimer = null;
        _setState(AgentConnectionState.connected);
      }
      _eventController.add(envelope);
    } catch (e) {
      _lastError = 'Failed to parse envelope: $e';
    }
  }

  void _onError(Object err, [StackTrace? stack]) {
    _tearDownChannel();
    _lastError = err.toString();
    _setState(AgentConnectionState.error);
  }

  void _onDone() {
    _tearDownChannel();
    if (_state == AgentConnectionState.connected) {
      _setState(AgentConnectionState.disconnected);
    } else if (_state == AgentConnectionState.connecting) {
      _lastError = 'agent_service closed the socket before handshake';
      _setState(AgentConnectionState.error);
    }
  }

  String _toWebSocketUrl(String url) {
    if (url.startsWith('ws://') || url.startsWith('wss://')) return url;
    if (url.startsWith('https://')) return 'wss://${url.substring(8)}';
    if (url.startsWith('http://')) return 'ws://${url.substring(7)}';
    return url;
  }

  void _setState(AgentConnectionState newState) {
    _state = newState;
    if (!_stateController.isClosed) {
      _stateController.add(newState);
    }
  }

  Future<void> dispose() async {
    disconnect();
    await _eventController.close();
    await _stateController.close();
  }
}

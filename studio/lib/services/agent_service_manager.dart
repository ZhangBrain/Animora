// AgentServiceManager
// Spawns and supervises the agent_service Node process so the studio can
// come up without any manual setup.
//
// On start():
//   1. Probe http://localhost:30011/health. If a service is already there,
//      treat it as ready and don't spawn a duplicate.
//   2. Otherwise, `npx ts-node src/index.ts` in the agent_service dir.
//   3. Poll /health until 200, then mark ready.
//
// Stops the spawned child process on dispose() so quitting the app kills the
// service cleanly.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'agent_logger.dart';

enum AgentServiceStatus {
  idle,
  starting,
  waitingForService,
  ready,
  failed,
  stopped,
}

class AgentServiceManager {
  static const _defaultPort = 30011;
  static const _defaultUrl = 'http://localhost:$_defaultPort';
  static const _startupTimeout = Duration(seconds: 30);
  static const _pollInterval = Duration(milliseconds: 500);

  final String _serviceDir;
  final String _serviceUrl;

  Process? _process;
  Timer? _pollTimer;
  Timer? _startupTimer;
  Timer? _retryTimer;

  AgentServiceStatus _status = AgentServiceStatus.idle;
  String? _lastError;
  bool _disposed = false;
  bool _stopping = false;

  final StreamController<AgentServiceStatus> _statusController =
      StreamController<AgentServiceStatus>.broadcast();

  AgentServiceManager({String? serviceDir, String? serviceUrl})
      : _serviceDir = serviceDir ?? _resolveServiceDir(),
        _serviceUrl = serviceUrl ?? _resolveServiceUrl(serviceDir);

  String get serviceUrl => _serviceUrl;
  AgentServiceStatus get status => _status;
  String? get lastError => _lastError;
  Stream<AgentServiceStatus> get statusStream => _statusController.stream;

  static String _resolveServiceDir() {
    final fromEnv = Platform.environment['AGENT_SERVICE_DIR'];
    if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;

    final candidates = <String>[
      Directory.current.path,
      File(Platform.resolvedExecutable).parent.path,
      Platform.script.toFilePath(windows: Platform.isWindows),
    ].where((p) => p.isNotEmpty).toList();

    for (final start in candidates) {
      final resolved = _findAgentServiceDir(Directory(start));
      if (resolved != null) return resolved;
    }

    // Fallback for normal `flutter run` from the studio directory.
    return Directory.current.parent
        .uri
        .resolve('agent_service')
        .toFilePath(windows: Platform.isWindows);
  }

  static String? _findAgentServiceDir(Directory start) {
    var dir = start;
    for (var i = 0; i < 10; i++) {
      final direct = Directory(
        '${dir.path}${Platform.pathSeparator}agent_service',
      );
      if (_looksLikeAgentServiceDir(direct)) return direct.path;

      final sibling = Directory(
        '${dir.path}${Platform.pathSeparator}..${Platform.pathSeparator}agent_service',
      );
      if (_looksLikeAgentServiceDir(sibling)) return sibling.absolute.path;

      final parent = dir.parent;
      if (parent.path == dir.path) break;
      dir = parent;
    }
    return null;
  }

  static bool _looksLikeAgentServiceDir(Directory dir) {
    return File('${dir.path}${Platform.pathSeparator}package.json').existsSync() &&
        File('${dir.path}${Platform.pathSeparator}src${Platform.pathSeparator}index.ts')
            .existsSync();
  }

  static String _resolveServiceUrl(String? serviceDir) {
    final fromEnv = Platform.environment['AGENT_SERVICE_URL'];
    if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;
    return _defaultUrl;
  }

  Future<void> start() async {
    if (_disposed) return;
    if (_status == AgentServiceStatus.starting ||
        _status == AgentServiceStatus.waitingForService ||
        _status == AgentServiceStatus.ready) {
      return;
    }

    // In widget-test runs (FLUTTER_TEST=true), don't actually spawn the
    // process — there's no Node available and the test framework would
    // trip on the resulting pending timer.
    if (Platform.environment['FLUTTER_TEST'] == 'true') {
      _setStatus(AgentServiceStatus.idle);
      return;
    }

    _setStatus(AgentServiceStatus.starting);
    _lastError = null;
    _stopping = false;
    AgentLogger.state('manager: starting service at $_serviceUrl');

    // Reuse an already-running service instead of spawning a duplicate.
    if (await _isServiceUp()) {
      AgentLogger.state('manager: reusing existing agent_service on $_serviceUrl');
      _setStatus(AgentServiceStatus.ready);
      return;
    }

    try {
      final process = await _spawnAgentService();
      _process = process;
      AgentLogger.state(
          'manager: spawned agent_service (pid=${process.pid}) in $_serviceDir');

      _forwardStream(process.stdout, 'stdout');
      _forwardStream(process.stderr, 'stderr');

      process.exitCode.then((code) {
        if (_disposed || _stopping || _process != process) {
          return;
        }
        _process = null;
        _lastError = 'agent_service exited with code $code';
        AgentLogger.err('manager: agent_service exited with code $code');
        _setStatus(AgentServiceStatus.failed);
        _scheduleFailedRetry();
      });

      _setStatus(AgentServiceStatus.waitingForService);
      _beginPolling();
      _scheduleStartupTimeout();
    } catch (e) {
      _lastError = 'Failed to spawn agent_service: $e';
      AgentLogger.err('manager: failed to spawn agent_service', e);
      _setStatus(AgentServiceStatus.failed);
      _scheduleFailedRetry();
    }
  }

  /// Launch the agent_service process.
  ///
  /// Dart's `Process.start` inherits the parent env. When the studio is
  /// launched from VSCode (Flutter debug), the inherited PATH often does
  /// NOT include the user's shell PATH — so `npx` (typically installed via
  /// Homebrew or nvm) can't be found. To work around this, we:
  ///   1. Try `which npx` to resolve an absolute path.
  ///   2. Fall back to common Homebrew / nvm locations.
  ///   3. As a last resort, spawn through a login shell so the user's
  ///      full PATH (loaded from .zprofile / .bash_profile) is available.
  Future<Process> _spawnAgentService() async {
    final npx = await _resolveNpx();

    if (npx != null) {
      return Process.start(
        npx,
        ['ts-node', 'src/index.ts'],
        workingDirectory: _serviceDir,
        environment: Platform.environment,
        mode: ProcessStartMode.normal,
      );
    }

    // Last-resort: invoke through a login shell. This loads the user's
    // full PATH (e.g. from .zprofile) before exec'ing npx.
    return Process.start(
      '/bin/sh',
      [r'-lc', r'cd "$0" && exec npx ts-node src/index.ts', _serviceDir],
      environment: Platform.environment,
      mode: ProcessStartMode.normal,
    );
  }

  Future<String?> _resolveNpx() async {
    // 1. `which npx` — works if /usr/bin/which is on PATH (usually yes).
    try {
      final r = await Process.run('which', ['npx']);
      if (r.exitCode == 0) {
        final p = r.stdout.toString().trim();
        if (p.isNotEmpty && File(p).existsSync()) return p;
      }
    } catch (_) {}

    // 2. Common install locations.
    const candidates = [
      '/usr/local/bin/npx',
      '/opt/homebrew/bin/npx',
      '/usr/bin/npx',
    ];
    // Add nvm-managed installs if a Node version is currently selected.
    final nvm = Platform.environment['NVM_BIN'];
    if (nvm != null && nvm.isNotEmpty) {
      final nvmNpx = '$nvm${Platform.pathSeparator}npx';
      if (File(nvmNpx).existsSync()) return nvmNpx;
    }
    for (final c in candidates) {
      if (File(c).existsSync()) return c;
    }
    return null;
  }

  Future<void> stop() async {
    _stopping = true;
    _pollTimer?.cancel();
    _startupTimer?.cancel();
    _retryTimer?.cancel();
    _pollTimer = null;
    _startupTimer = null;
    _retryTimer = null;

    final p = _process;
    _process = null;
    if (p != null) {
      p.kill();
    }
    if (_status != AgentServiceStatus.idle) {
      _setStatus(AgentServiceStatus.stopped);
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await stop();
    await _statusController.close();
  }

  // ============================================================
  // Internals
  // ============================================================

  void _beginPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (timer) async {
      if (await _isServiceUp()) {
        timer.cancel();
        _pollTimer = null;
        _startupTimer?.cancel();
        _startupTimer = null;
        AgentLogger.state('manager: /health responded — service is ready');
        _setStatus(AgentServiceStatus.ready);
      }
    });
  }

  void _scheduleStartupTimeout() {
    _startupTimer?.cancel();
    _startupTimer = Timer(_startupTimeout, () {
      if (_status == AgentServiceStatus.ready || _status == AgentServiceStatus.stopped) {
        return;
      }
      _pollTimer?.cancel();
      _lastError = 'agent_service did not become ready within ${_startupTimeout.inSeconds}s';
      AgentLogger.err(
          'manager: agent_service did not become ready within ${_startupTimeout.inSeconds}s');
      _setStatus(AgentServiceStatus.failed);
      _scheduleFailedRetry();
    });
  }

  /// While in `failed` state, keep probing the health endpoint so the user
  /// can recover by simply starting the service externally — no need to
  /// press Retry. When the service comes up, transition to `ready`.
  void _scheduleFailedRetry() {
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (_disposed || _status != AgentServiceStatus.failed) {
        timer.cancel();
        _retryTimer = null;
        return;
      }
      if (await _isServiceUp()) {
        timer.cancel();
        _retryTimer = null;
        _lastError = null;
        _setStatus(AgentServiceStatus.ready);
        return;
      }

      // If the service was one we spawned and it crashed, try to bring it
      // back automatically. This also recovers from transient npx/node errors
      // after the user fixes the environment.
      await start();
    });
  }

  Future<bool> _isServiceUp() async {
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 1);
      final req = await client.getUrl(Uri.parse('$_serviceUrl/health'));
      final resp = await req.close().timeout(const Duration(seconds: 1));
      final body = await resp.transform(utf8.decoder).join();
      if (resp.statusCode != 200) return false;
      final json = jsonDecode(body);
      return json is Map && json['service'] == 'animora-agent-service';
    } catch (_) {
      return false;
    } finally {
      client?.close(force: true);
    }
  }

  void _forwardStream(Stream<List<int>> stream, String label) {
    stream.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
      // Pipe the agent_service's own stdout/stderr through the logger
      // so the full log stream stays ordered and tagged.
      AgentLogger.child(label, line);
    }, onError: (_) {});
  }

  void _setStatus(AgentServiceStatus s) {
    _status = s;
    if (!_statusController.isClosed) {
      _statusController.add(s);
    }
  }
}

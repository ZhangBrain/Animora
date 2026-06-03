// AgentLogger
// Categorized console output for every agent_service interaction.
//
// Why this exists: when a request hangs or fails, you want to be able
// to read a single log stream and reconstruct the whole conversation
// between Studio and agent_service. Scattered `print()` calls in
// individual files don't give you that — categories make the timeline
// scannable at a glance.
//
// Categories:
//   CONN     — WebSocket connection state changes (connect, drop, err)
//   REQ      — outgoing request frames (the type and a payload summary)
//   RX       — incoming envelopes (type + requestId + key payload fields)
//   OUTCOME  — terminal outcome of a request (success/llm-failure/etc.)
//   STATE    — local AgentState transitions (lifecycle, plan loaded)
//   ERR      — anything that throws or fails to parse
//
// Output goes through `debugPrint` so it's throttled and shows up in
// `flutter run` and the macOS app's stderr. No file logging — keep
// the surface small.

class AgentLogger {
  static const String _tag = 'AgentService';

  // Toggleable at runtime for ad-hoc deep dives. Off by default so
  // the console isn't drowned in payload dumps; flip on when
  // investigating a specific bug.
  static bool verbose = false;

  static String _now() {
    final dt = DateTime.now();
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    final ms = dt.millisecond.toString().padLeft(3, '0');
    return '$h:$m:$s.$ms';
  }

  static void _emit(String category, String message) {
    // Keep this logger platform-neutral: integration tests run with
    // `dart run`, where Flutter's debugPrint/dart:ui are unavailable.
    // ignore: avoid_print
    print('[${_now()}][$_tag][$category] $message');
  }

  /// WebSocket connection state — connect attempts, drops, errors.
  static void conn(String message) => _emit('CONN', message);

  /// Outgoing request frames (one line per `_send` call).
  static void req(String message) => _emit('REQ', message);

  /// Incoming envelopes, after JSON parse. Payload fields are
  /// summarized — enable `verbose` to dump the full envelope.
  static void rx(String message) => _emit('RX', message);

  /// Terminal outcome of a request (one line per `agent.done`).
  static void out(String message) => _emit('OUTCOME', message);

  /// Local AgentState transitions (lifecycle changes, plan loaded).
  static void state(String message) => _emit('STATE', message);

  /// Anything that threw or failed to parse.
  static void err(String message, [Object? cause]) {
    _emit('ERR', message);
    if (cause != null) {
      _emit('ERR', '  cause: $cause');
    }
  }

  /// Lines forwarded from the agent_service's own stdout/stderr. Kept
  /// distinct from our own log lines so you can tell at a glance which
  /// side of the wire said what.
  static void child(String stream, String line) {
    _emit('CHILD', '[$stream] $line');
  }

  /// Truncate long strings for the summary line. The full payload is
  /// still available via `verbose = true`.
  static String truncate(String s, {int max = 60}) {
    if (s.length <= max) return s;
    return '${s.substring(0, max)}…';
  }
}

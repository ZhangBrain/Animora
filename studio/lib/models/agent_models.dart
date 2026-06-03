// Agent message models
// Mirrors the socket envelope schema defined in agent_service/src/schemas/socket_message.schema.ts

/// Discriminator constants for the `type` field on every envelope.
/// Centralized so call sites don't have to remember string literals
/// and the studio can be cross-checked against the WS protocol.
class AgentEventTypes {
  /// Emitted on connect (not request-scoped).
  static const String ready = 'agent.ready';

  /// In-flight progress (no terminal semantics).
  static const String progress = 'agent.progress';

  /// Edit-flow output (P1, not yet wired into the UI).
  static const String dslPatch = 'agent.dsl.patch';

  // -- Outcomes (one per request, before the terminal `done`) --

  /// LLM call returned a plan that passed validation/repair.
  /// Payload: `{ plan, repairNotes? }`.
  static const String llmSuccess = 'agent.llm.success';

  /// Legacy success event emitted by older agent_service builds.
  /// Kept for compatibility so Studio can still consume a stale
  /// service already listening on 30011.
  static const String planGenerated = 'agent.plan.generated';

  /// LLM call itself failed (network, auth, upstream 5xx).
  /// Error code: `LLM_ERROR`.
  static const String llmFailure = 'agent.llm.failure';

  /// Single LLM call exceeded the per-call timeout (60s).
  /// Error code: `LLM_TIMEOUT`.
  static const String llmTimeout = 'agent.llm.timeout';

  /// The whole request (including repair loops) exceeded 120s.
  /// Error code: `REQUEST_TIMEOUT`.
  static const String requestTimeout = 'agent.request.timeout';

  /// Server-side issue not attributable to the LLM (schema validation,
  /// repair limit, request body invalid, etc.). Error code varies.
  static const String internalError = 'agent.internal.error';

  // -- Lifecycle --

  /// Terminal — emitted after every request outcome.
  static const String done = 'agent.done';

  /// Request was cancelled by the client.
  static const String cancelled = 'agent.cancelled';
}

class AgentError {
  final String code;
  final String message;
  final bool? retryable;

  const AgentError({
    required this.code,
    required this.message,
    this.retryable,
  });

  factory AgentError.fromJson(Map<String, dynamic> json) => AgentError(
        code: json['code'] as String,
        message: json['message'] as String,
        retryable: json['retryable'] as bool?,
      );

  Map<String, dynamic> toJson() => {
        'code': code,
        'message': message,
        if (retryable != null) 'retryable': retryable,
      };
}

/// The standard envelope wrapping every agent -> studio message.
class AgentEnvelope {
  final String id;
  final String requestId;
  final String type;
  final int timestamp;
  final Map<String, dynamic>? payload;
  final AgentError? error;

  const AgentEnvelope({
    required this.id,
    required this.requestId,
    required this.type,
    required this.timestamp,
    this.payload,
    this.error,
  });

  factory AgentEnvelope.fromJson(Map<String, dynamic> json) => AgentEnvelope(
        id: json['id'] as String,
        requestId: json['requestId'] as String,
        type: json['type'] as String,
        timestamp: (json['timestamp'] as num).toInt(),
        payload: json['payload'] as Map<String, dynamic>?,
        error: json['error'] == null
            ? null
            : AgentError.fromJson(json['error'] as Map<String, dynamic>),
      );
}

/// Concrete event types — payloads are typed narrowly so call sites get
/// autocompletion and refactor safety.

class AgentReadyPayload {
  final String service;
  final String version;
  final bool llmReady;

  const AgentReadyPayload({
    required this.service,
    required this.version,
    required this.llmReady,
  });

  factory AgentReadyPayload.fromJson(Map<String, dynamic> json) =>
      AgentReadyPayload(
        service: json['service'] as String,
        version: json['version'] as String,
        llmReady: json['llmReady'] as bool? ?? false,
      );
}

class AgentProgressPayload {
  final String stage;
  final String message;

  const AgentProgressPayload({required this.stage, required this.message});

  factory AgentProgressPayload.fromJson(Map<String, dynamic> json) =>
      AgentProgressPayload(
        stage: json['stage'] as String,
        message: json['message'] as String,
      );
}

class AgentPlanGeneratedPayload {
  final Map<String, dynamic> plan;
  final String? repairNotes;

  const AgentPlanGeneratedPayload({required this.plan, this.repairNotes});

  factory AgentPlanGeneratedPayload.fromJson(Map<String, dynamic> json) =>
      AgentPlanGeneratedPayload(
        plan: json['plan'] as Map<String, dynamic>,
        repairNotes: json['repairNotes'] as String?,
      );
}

class AgentDonePayload {
  final String resultType; // 'plan' | 'error' | 'patch' | 'repaired' | ...
  final bool success;

  const AgentDonePayload({required this.resultType, required this.success});

  factory AgentDonePayload.fromJson(Map<String, dynamic> json) =>
      AgentDonePayload(
        resultType: json['resultType'] as String? ?? 'unknown',
        success: json['success'] as bool? ?? false,
      );
}

// ============================================================
// Studio -> Agent request types
// ============================================================

class AnimationCapabilities {
  final List<String> templates;
  final List<String> actions;
  final int maxScenes;
  final int maxObjectsPerScene;

  const AnimationCapabilities({
    required this.templates,
    required this.actions,
    required this.maxScenes,
    required this.maxObjectsPerScene,
  });

  Map<String, dynamic> toJson() => {
        'templates': templates,
        'actions': actions,
        'maxScenes': maxScenes,
        'maxObjectsPerScene': maxObjectsPerScene,
      };
}

class GenerateAnimationRequest {
  final String requestId;
  final String prompt;
  final ProjectSpec project;
  final List<Map<String, dynamic>> assets;
  final AnimationCapabilities capabilities;

  const GenerateAnimationRequest({
    required this.requestId,
    required this.prompt,
    required this.project,
    required this.assets,
    required this.capabilities,
  });

  Map<String, dynamic> toJson() => {
        'requestId': requestId,
        'prompt': prompt,
        'project': project.toJson(),
        'assets': assets,
        'capabilities': capabilities.toJson(),
      };
}

class ProjectSpec {
  final String aspectRatio;
  final int duration;
  final String? style;

  const ProjectSpec({
    required this.aspectRatio,
    required this.duration,
    this.style,
  });

  Map<String, dynamic> toJson() => {
        'aspectRatio': aspectRatio,
        'duration': duration,
        if (style != null) 'style': style,
      };
}

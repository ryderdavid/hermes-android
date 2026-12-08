/// Authoritative gateway-owned session project scope models and exceptions.
library;

/// Canonical project scope acknowledged by the Hermes gateway for one stored session.
class SessionScope {
  final String sessionId;
  final String mode; // 'project' | 'unscoped' | 'quick_chat'
  final String? projectId;
  final String? projectName;
  final List<String> allowedRoots;
  final String? scratchDir;
  final int revision;
  final String creationMode;
  final bool legacyAmbiguous;
  final int protocolVersion;

  const SessionScope({
    required this.sessionId,
    required this.mode,
    this.projectId,
    this.projectName,
    this.allowedRoots = const [],
    this.scratchDir,
    this.revision = 1,
    this.creationMode = 'standard',
    this.legacyAmbiguous = false,
    this.protocolVersion = 1,
  });

  bool get isProject => mode == 'project';
  bool get isQuickChat => mode == 'quick_chat';
  bool get isUnscoped => mode == 'unscoped';

  static SessionScope? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final sessionId = map['session_id']?.toString().trim() ?? '';
    final mode = map['mode']?.toString().trim() ?? '';
    if (sessionId.isEmpty && mode.isEmpty) return null;
    final rawRoots = map['allowed_roots'];
    final roots = rawRoots is List
        ? rawRoots
              .map((item) => item?.toString().trim() ?? '')
              .where((item) => item.isNotEmpty)
              .toList(growable: false)
        : const <String>[];
    final revRaw = map['revision'];
    final revision = revRaw is int
        ? revRaw
        : int.tryParse(revRaw?.toString() ?? '') ?? 0;
    final protoRaw = map['protocol_version'];
    final protocolVersion = protoRaw is int
        ? protoRaw
        : int.tryParse(protoRaw?.toString() ?? '') ?? 1;
    final projectId = map['project_id']?.toString().trim();
    final projectName = map['project_name']?.toString().trim();
    final scratchDir = map['scratch_dir']?.toString().trim();
    return SessionScope(
      sessionId: sessionId,
      mode: mode.isEmpty ? 'unscoped' : mode,
      projectId: (projectId?.isNotEmpty ?? false) ? projectId : null,
      projectName: (projectName?.isNotEmpty ?? false) ? projectName : null,
      allowedRoots: roots,
      scratchDir: (scratchDir?.isNotEmpty ?? false) ? scratchDir : null,
      revision: revision,
      creationMode: map['creation_mode']?.toString().trim().isNotEmpty == true
          ? map['creation_mode'].toString().trim()
          : 'standard',
      legacyAmbiguous: map['legacy_ambiguous'] == true,
      protocolVersion: protocolVersion,
    );
  }

  Map<String, dynamic> toJson() => {
    'session_id': sessionId,
    'mode': mode,
    if (projectId != null) 'project_id': projectId,
    if (projectName != null) 'project_name': projectName,
    'allowed_roots': allowedRoots,
    if (scratchDir != null) 'scratch_dir': scratchDir,
    'revision': revision,
    'creation_mode': creationMode,
    'legacy_ambiguous': legacyAmbiguous,
    'protocol_version': protocolVersion,
  };
}

/// Retained client draft intent bound before any session-creating RPC can run.
class SessionScopeDraftIntent {
  final String mode; // 'project' | 'quick_chat' | 'unscoped'
  final String? projectId;
  final String? projectName;
  final String? workingDirectory;
  final String? idempotencyKey;
  final bool enforceScopeContract;
  final String? boundStoredSessionId;
  final int? acknowledgedRevision;

  const SessionScopeDraftIntent({
    required this.mode,
    this.projectId,
    this.projectName,
    this.workingDirectory,
    this.idempotencyKey,
    this.enforceScopeContract = false,
    this.boundStoredSessionId,
    this.acknowledgedRevision,
  });

  bool get isProject =>
      mode == 'project' ||
      (projectId?.trim().isNotEmpty ?? false) ||
      (workingDirectory?.trim().isNotEmpty ?? false);

  SessionScopeDraftIntent copyWith({
    String? boundStoredSessionId,
    int? acknowledgedRevision,
  }) => SessionScopeDraftIntent(
    mode: mode,
    projectId: projectId,
    projectName: projectName,
    workingDirectory: workingDirectory,
    idempotencyKey: idempotencyKey,
    enforceScopeContract: enforceScopeContract,
    boundStoredSessionId: boundStoredSessionId ?? this.boundStoredSessionId,
    acknowledgedRevision: acknowledgedRevision ?? this.acknowledgedRevision,
  );

  Map<String, dynamic> toJson() => {
    'mode': mode,
    if (projectId != null) 'project_id': projectId,
    if (projectName != null) 'project_name': projectName,
    if (workingDirectory != null) 'working_directory': workingDirectory,
    if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
    'enforce_scope_contract': enforceScopeContract,
    if (boundStoredSessionId != null)
      'bound_stored_session_id': boundStoredSessionId,
    if (acknowledgedRevision != null)
      'acknowledged_revision': acknowledgedRevision,
  };

  static SessionScopeDraftIntent? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final mode = map['mode']?.toString().trim() ?? 'unscoped';
    final revRaw = map['acknowledged_revision'];
    return SessionScopeDraftIntent(
      mode: mode,
      projectId: map['project_id']?.toString(),
      projectName: map['project_name']?.toString(),
      workingDirectory: map['working_directory']?.toString(),
      idempotencyKey: map['idempotency_key']?.toString(),
      enforceScopeContract: map['enforce_scope_contract'] == true,
      boundStoredSessionId: map['bound_stored_session_id']?.toString(),
      acknowledgedRevision: revRaw is int
          ? revRaw
          : int.tryParse(revRaw?.toString() ?? ''),
    );
  }
}

/// Blocking owner-only decision request emitted by the gateway when a parent or
/// delegated worker requests access outside the session's approved project scope.
class ScopeDecisionRequest {
  final String requestId;
  final String? serverRequestId;
  final String sessionId;
  final String storedSessionId;
  final int revision;
  final String currentMode;
  final String? currentProjectId;
  final String? currentProjectName;
  final String? destinationProjectId;
  final String? destinationProjectName;
  final String? destinationRoot;
  final String actor; // 'parent' | 'subagent'
  final String? subagentId;
  final String? subagentGoal;
  final String operation;
  final String accessMode;
  final String targetPath;
  final String effectSummary;
  final List<String> allowedDecisions;
  final double? expiresAt;

  const ScopeDecisionRequest({
    required this.requestId,
    this.serverRequestId,
    required this.sessionId,
    required this.storedSessionId,
    required this.revision,
    required this.currentMode,
    this.currentProjectId,
    this.currentProjectName,
    this.destinationProjectId,
    this.destinationProjectName,
    this.destinationRoot,
    this.actor = 'parent',
    this.subagentId,
    this.subagentGoal,
    required this.operation,
    this.accessMode = 'read',
    required this.targetPath,
    this.effectSummary = '',
    this.allowedDecisions = const ['deny'],
    this.expiresAt,
  });

  bool get isSubagent => actor == 'subagent';

  static ScopeDecisionRequest fromEventData(Map<String, dynamic> data) {
    final current = data['current_scope'] is Map
        ? Map<String, dynamic>.from(data['current_scope'] as Map)
        : const <String, dynamic>{};
    final dest = data['destination'] is Map
        ? Map<String, dynamic>.from(data['destination'] as Map)
        : const <String, dynamic>{};
    final rawAllowed = data['allowed_decisions'];
    final allowed = rawAllowed is List
        ? rawAllowed
              .map((item) => item?.toString().trim() ?? '')
              .where((item) => item.isNotEmpty)
              .toList(growable: false)
        : const <String>['deny'];
    final revRaw = data['revision'];
    final expRaw = data['expires_at'];
    return ScopeDecisionRequest(
      requestId:
          data['request_id']?.toString().trim() ??
          data['server_request_id']?.toString().trim() ??
          '',
      serverRequestId: data['server_request_id']?.toString().trim(),
      sessionId: data['session_id']?.toString().trim() ?? '',
      storedSessionId: data['stored_session_id']?.toString().trim() ?? '',
      revision: revRaw is int
          ? revRaw
          : int.tryParse(revRaw?.toString() ?? '') ?? 0,
      currentMode: current['mode']?.toString().trim() ?? 'unscoped',
      currentProjectId: current['project_id']?.toString().trim(),
      currentProjectName: current['project_name']?.toString().trim(),
      destinationProjectId: dest['project_id']?.toString().trim(),
      destinationProjectName: dest['project_name']?.toString().trim(),
      destinationRoot: dest['root']?.toString().trim(),
      actor: data['actor']?.toString().trim().isNotEmpty == true
          ? data['actor'].toString().trim()
          : 'parent',
      subagentId: data['subagent_id']?.toString().trim(),
      subagentGoal: data['subagent_goal']?.toString().trim(),
      operation: data['operation']?.toString().trim() ?? '',
      accessMode: data['access_mode']?.toString().trim() ?? 'read',
      targetPath: data['target_path']?.toString().trim() ?? '',
      effectSummary: data['effect_summary']?.toString().trim() ?? '',
      allowedDecisions: allowed,
      expiresAt: expRaw is num ? expRaw.toDouble() : null,
    );
  }
}

/// A scope decision drawn as a transcript item at the turn that asked
/// (hmy-06un), placed like approval and question cards
/// (`ChatApprovalAnchor`).
class ScopeDecisionEntry {
  const ScopeDecisionEntry({
    required this.request,
    required this.createdAt,
    this.anchorMessageId,
  });

  /// Keeps these keys apart from approval request ids and the `ask:` and
  /// `secret:` keys, which share the transcript's card placement.
  static const keyPrefix = 'scope:';

  static String keyFor(String requestId) => '$keyPrefix$requestId';

  static bool isScopeKey(String key) => key.startsWith(keyPrefix);

  final ScopeDecisionRequest request;
  final DateTime createdAt;

  /// The tool call (or stored row) that was newest when the request
  /// arrived; the card goes directly below it.
  final String? anchorMessageId;

  String get key => keyFor(request.requestId);
}

/// Profile-scoped Project folders discovery policy (`desktop.repo_scan_*`).
/// Membership here populates the trusted owner picker only and grants NO chat access.
class ProjectDiscoveryPolicy {
  final bool enabled;
  final List<String> roots;
  final List<String> excludePaths;

  const ProjectDiscoveryPolicy({
    this.enabled = false,
    this.roots = const [],
    this.excludePaths = const [],
  });

  static ProjectDiscoveryPolicy fromJson(Map<String, dynamic> json) {
    final rawRoots = json['roots'];
    final rawExcludes = json['exclude_paths'];
    return ProjectDiscoveryPolicy(
      enabled: json['enabled'] == true,
      roots: rawRoots is List
          ? rawRoots
                .map((e) => e?.toString().trim() ?? '')
                .where((e) => e.isNotEmpty)
                .toList(growable: false)
          : const [],
      excludePaths: rawExcludes is List
          ? rawExcludes
                .map((e) => e?.toString().trim() ?? '')
                .where((e) => e.isNotEmpty)
                .toList(growable: false)
          : const [],
    );
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'roots': roots,
    'exclude_paths': excludePaths,
  };
}

/// Thrown when the gateway's acknowledged session binding conflicts with the
/// chat's retained project intent or expected revision.
class SessionScopeMismatchException implements Exception {
  final String message;
  final String? expectedProjectId;
  final String? expectedWorkingDirectory;
  final String? actualProjectId;
  final String? actualWorkingDirectory;
  final SessionScope? actualScope;

  const SessionScopeMismatchException({
    required this.message,
    this.expectedProjectId,
    this.expectedWorkingDirectory,
    this.actualProjectId,
    this.actualWorkingDirectory,
    this.actualScope,
  });

  @override
  String toString() => message;
}

/// Thrown when a project chat connects to an older gateway that cannot attest
/// to or enforce the versioned `session_scope` contract.
class SessionScopeUnsupportedException implements Exception {
  final String message;

  const SessionScopeUnsupportedException(this.message);

  @override
  String toString() => message;
}

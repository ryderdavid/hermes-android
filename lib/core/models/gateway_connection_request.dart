/// The `manage_connections` card's state, projected from the gateway's
/// `connection.request` / `connection.update` events.
///
/// The gateway owns the operation: its id, the per-target states, the
/// deadline and settlement. This model is a cache the card renders from; it
/// never derives an outcome. Every frame carries a monotonic `seq`, and a
/// frame whose seq is not higher than the one held is older and is dropped.
///
/// The phone answers only what it can present safely: approving an install
/// or enable of an MCP server, catalog plugin or skill that needs no
/// credentials, and declining ("Not now") any unresolved row. Everything else
/// (hosted-account sign-in links, rows that ask for credential values, the
/// connector directory) fails closed: it can be declined but never approved
/// from Android, and nothing is ever answered automatically.
library;

/// One credential field an install asks for (`required_env`).
class GatewayConnectionEnvField {
  const GatewayConnectionEnvField({
    required this.name,
    required this.required,
    required this.secret,
    required this.defaultValue,
  });

  final String name;
  final bool required;
  final bool secret;
  final String defaultValue;

  static GatewayConnectionEnvField? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name']?.toString().trim() ?? '';
    if (name.isEmpty) return null;
    return GatewayConnectionEnvField(
      name: name,
      required: raw['required'] == true,
      secret: raw['secret'] != false,
      defaultValue: raw['default']?.toString() ?? '',
    );
  }
}

/// Why a row cannot be approved from the phone.
enum GatewayConnectionUnsupported {
  /// The row needs credential values typed in; the phone never collects them.
  needsCredentials,

  /// A hosted-account sign-in or OAuth leg; finish it on the desktop.
  signIn,

  /// A target kind or action this build does not know.
  unknown,
}

class GatewayConnectionTarget {
  const GatewayConnectionTarget({
    required this.name,
    required this.kind,
    required this.action,
    required this.state,
    required this.resolved,
    this.display,
    this.description,
    this.detail,
    this.launchKind,
    this.launchTarget,
    this.requiredEnv = const [],
    this.tools = const [],
    this.tier,
    this.repo,
    this.sha,
  });

  final String name;
  final String kind;
  final String action;
  final String state;
  final bool resolved;
  final String? display;
  final String? description;
  final String? detail;
  final String? launchKind;
  final String? launchTarget;
  final List<GatewayConnectionEnvField> requiredEnv;
  final List<String> tools;
  final String? tier;
  final String? repo;
  final String? sha;

  static const _approvableKinds = {'mcp', 'plugin', 'skill'};
  static const _approvableActions = {'install', 'enable'};
  static const _declinableStates = {
    'pending',
    'initiated',
    'failed',
    'expired',
  };

  String get label {
    final shown = display?.trim() ?? '';
    return shown.isEmpty ? name : shown;
  }

  bool get isPending => state == 'pending';

  /// A credential the backend still needs and has no default for.
  bool get needsCredentials =>
      requiredEnv.any((field) => field.required && field.defaultValue.isEmpty);

  /// Null when the phone can approve this row; otherwise why not.
  GatewayConnectionUnsupported? get unsupported {
    if (!_approvableKinds.contains(kind) ||
        !_approvableActions.contains(action)) {
      return kind == 'connector' ||
              action == 'authorize' ||
              action == 'connect' ||
              action == 'reconnect'
          ? GatewayConnectionUnsupported.signIn
          : GatewayConnectionUnsupported.unknown;
    }
    if (needsCredentials) return GatewayConnectionUnsupported.needsCredentials;
    return null;
  }

  /// Approve starts the backend's work; only a pending row, never a retry.
  bool get canApprove => isPending && !resolved && unsupported == null;

  /// Not now: any unresolved row can be declined, supported or not.
  bool get canDecline => !resolved && _declinableStates.contains(state);

  static GatewayConnectionTarget? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name']?.toString().trim() ?? '';
    final kind = raw['kind']?.toString().trim() ?? '';
    final action = raw['action']?.toString().trim() ?? '';
    final state = raw['state']?.toString().trim() ?? '';
    if (name.isEmpty || kind.isEmpty || action.isEmpty || state.isEmpty) {
      return null;
    }
    final launch = raw['launch'];
    final env = raw['required_env'];
    final tools = raw['tools'];
    String? text(Object? value) {
      final s = value?.toString().trim() ?? '';
      return s.isEmpty ? null : s;
    }

    return GatewayConnectionTarget(
      name: name,
      kind: kind,
      action: action,
      state: state,
      // `resolved` is the backend's word; absent, only terminal states count.
      resolved: raw['resolved'] is bool
          ? raw['resolved'] as bool
          : const {'connected', 'skipped'}.contains(state),
      display: text(raw['display']),
      description: text(raw['description']),
      detail: text(raw['detail']),
      launchKind: launch is Map ? text(launch['kind']) : null,
      launchTarget: launch is Map ? text(launch['target']) : null,
      requiredEnv: env is List
          ? [
              for (final field in env)
                ?GatewayConnectionEnvField.fromJson(field),
            ]
          : const [],
      tools: tools is List
          ? [for (final tool in tools) tool.toString()]
          : const [],
      tier: text(raw['tier']),
      repo: text(raw['repo']),
      sha: text(raw['sha']),
    );
  }
}

/// How a frame changed the card.
enum GatewayConnectionFrame {
  /// A new operation (or the first frame seen for it).
  opened,

  /// A newer frame of the operation the card holds.
  updated,

  /// An older or duplicate frame, or another session's: nothing moved.
  stale,
}

class GatewayConnectionRequest {
  const GatewayConnectionRequest({
    required this.opId,
    required this.gatewaySessionId,
    required this.seq,
    required this.deadlineAt,
    required this.targets,
    this.settled = false,
    this.settledBy,
    this.isDirectory = false,
    this.toolCallId,
  });

  final String opId;

  /// The runtime session the operation belongs to (the event's session).
  final String gatewaySessionId;
  final int seq;

  /// Server deadline, seconds since the epoch.
  final double deadlineAt;
  final List<GatewayConnectionTarget> targets;
  final bool settled;
  final String? settledBy;

  /// A `display` operation (the connector directory); the phone cannot
  /// render it, so it only offers Continue.
  final bool isDirectory;
  final String? toolCallId;

  DateTime get deadline =>
      DateTime.fromMillisecondsSinceEpoch((deadlineAt * 1000).round());

  bool isPastDeadline(DateTime now) => !now.isBefore(deadline);

  /// Whether the user can still answer anything on this card.
  bool isOpen(DateTime now) => !settled && !isPastDeadline(now);

  /// Parses a `connection.request` payload, a `pending_connection` resume
  /// snapshot, or a session-owned `connection.update` (which carries the
  /// full snapshot). Returns null for anything malformed or account-owned.
  static GatewayConnectionRequest? fromPayload(
    Map<String, dynamic> payload, {
    required String gatewaySessionId,
  }) {
    final owner = payload['owner'];
    if (owner is Map && owner['type'] != null && owner['type'] != 'session') {
      return null;
    }
    if (owner is Map) {
      final ownerSession = owner['session_id']?.toString() ?? '';
      if (ownerSession.isNotEmpty &&
          gatewaySessionId.isNotEmpty &&
          ownerSession != gatewaySessionId) {
        return null;
      }
    }
    final opId = payload['op_id']?.toString().trim() ?? '';
    final seq = payload['seq'];
    final deadline = payload['deadline_at'];
    final rawTargets = payload['targets'];
    if (opId.isEmpty ||
        seq is! num ||
        deadline is! num ||
        rawTargets is! List) {
      return null;
    }
    final targets = [
      for (final raw in rawTargets) ?GatewayConnectionTarget.fromJson(raw),
    ];
    final isDirectory = payload['display'] is Map;
    // A frame whose rows did not all parse is not something to answer.
    if (targets.length != rawTargets.length) return null;
    if (targets.isEmpty && !isDirectory && payload['settled'] != true) {
      return null;
    }
    final settledBy = payload['settled_by']?.toString();
    return GatewayConnectionRequest(
      opId: opId,
      gatewaySessionId: gatewaySessionId,
      seq: seq.toInt(),
      deadlineAt: deadline.toDouble(),
      targets: List.unmodifiable(targets),
      settled:
          payload['settled'] == true ||
          (payload['settled_at'] is num && settledBy != null),
      settledBy: settledBy,
      isDirectory: isDirectory,
      toolCallId: payload['tool_call_id']?.toString(),
    );
  }

  /// Folds [next] into the card that holds [current].
  static (GatewayConnectionRequest?, GatewayConnectionFrame) fold(
    GatewayConnectionRequest? current,
    GatewayConnectionRequest next,
  ) {
    if (current == null || current.opId != next.opId) {
      // A settled frame for an operation this card never showed has nothing
      // left to answer, so it opens nothing.
      if (next.settled) return (current, GatewayConnectionFrame.stale);
      return (next, GatewayConnectionFrame.opened);
    }
    if (next.seq <= current.seq) return (current, GatewayConnectionFrame.stale);
    return (
      GatewayConnectionRequest(
        opId: next.opId,
        gatewaySessionId: next.gatewaySessionId.isEmpty
            ? current.gatewaySessionId
            : next.gatewaySessionId,
        seq: next.seq,
        deadlineAt: next.deadlineAt,
        targets: next.targets,
        settled: next.settled,
        settledBy: next.settledBy,
        isDirectory: current.isDirectory || next.isDirectory,
        toolCallId: next.toolCallId ?? current.toolCallId,
      ),
      GatewayConnectionFrame.updated,
    );
  }

  /// The `connection.respond` answer for one row.
  static Map<String, dynamic> answerFor(
    String target, {
    required bool approve,
  }) => {
    'targets': [
      {'name': target, 'status': approve ? 'approved' : 'skipped'},
    ],
  };

  /// Continue: end the operation now with whatever is unresolved.
  static const Map<String, dynamic> continueAnswer = {'settled_by': 'continue'};
}

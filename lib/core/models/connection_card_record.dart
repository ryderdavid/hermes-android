/// The connection card as the chat transcript keeps it (hmy-7ps).
///
/// A `manage_connections` request is drawn once, inline, where its tool call
/// sits in the conversation, and stays there. The gateway's frames
/// ([GatewayConnectionRequest]) move its rows; the user's acknowledged
/// answers are recorded here. A record is what the chat persists so a
/// reopened chat shows the same card with its outcome, never its controls.
///
/// Persistence carries display facts only: names, labels, kinds, the
/// scrubbed launch line, states and decisions. It never carries credential
/// field names or values (`required_env`), failure details, sign-in links or
/// anything the gateway did not show on the card before an answer.
library;

import 'gateway_connection_request.dart';

/// What the user answered for one row, once the gateway acknowledged it.
enum ConnectionDecision { approved, declined }

/// One row of the card. The presentation fields are frozen when the row is
/// first seen, so the card keeps its layout footprint while the gateway
/// moves the row's [state].
class ConnectionCardRow {
  const ConnectionCardRow({
    required this.name,
    required this.label,
    required this.kind,
    required this.action,
    required this.state,
    required this.offeredApprove,
    required this.offeredDecline,
    this.resolved = false,
    this.description,
    this.launchKind,
    this.launchTarget,
    this.repo,
    this.sha,
    this.unsupported,
    this.decision,
    this.detail,
  });

  final String name;
  final String label;
  final String kind;
  final String action;
  final String state;
  final bool resolved;

  /// Whether the row offered Approve / Decline when first seen. The action
  /// slot is reserved for exactly those controls for the card's lifetime.
  final bool offeredApprove;
  final bool offeredDecline;

  final String? description;
  final String? launchKind;
  final String? launchTarget;
  final String? repo;
  final String? sha;
  final GatewayConnectionUnsupported? unsupported;

  /// The acknowledged answer; null while unanswered.
  final ConnectionDecision? decision;

  /// The gateway's live note for a failed row. Never persisted.
  final String? detail;

  bool get hasActionSlot => offeredApprove || offeredDecline;

  ConnectionCardRow copyWith({
    String? state,
    bool? resolved,
    ConnectionDecision? decision,
    String? detail,
    bool clearDetail = false,
  }) => ConnectionCardRow(
    name: name,
    label: label,
    kind: kind,
    action: action,
    state: state ?? this.state,
    resolved: resolved ?? this.resolved,
    offeredApprove: offeredApprove,
    offeredDecline: offeredDecline,
    description: description,
    launchKind: launchKind,
    launchTarget: launchTarget,
    repo: repo,
    sha: sha,
    unsupported: unsupported,
    decision: decision ?? this.decision,
    detail: clearDetail ? null : (detail ?? this.detail),
  );

  static ConnectionCardRow fromTarget(GatewayConnectionTarget target) =>
      ConnectionCardRow(
        name: target.name,
        label: target.label,
        kind: target.kind,
        action: target.action,
        state: target.state,
        resolved: target.resolved,
        offeredApprove: target.canApprove,
        offeredDecline: target.canDecline,
        description: target.description,
        launchKind: target.launchKind,
        launchTarget: target.launchTarget,
        repo: target.repo,
        sha: target.sha,
        unsupported: target.unsupported,
        detail: target.state == 'failed' ? target.detail : null,
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'label': label,
    'kind': kind,
    'action': action,
    'state': state,
    'resolved': resolved,
    'offered_approve': offeredApprove,
    'offered_decline': offeredDecline,
    'description': ?description,
    'launch_kind': ?launchKind,
    'launch_target': ?launchTarget,
    'repo': ?repo,
    'sha': ?sha,
    if (unsupported != null) 'unsupported': unsupported!.name,
    if (decision != null) 'decision': decision!.name,
  };

  static ConnectionCardRow? fromJson(Object? raw) {
    if (raw is! Map) return null;
    String? text(Object? value) {
      final s = value?.toString().trim() ?? '';
      return s.isEmpty ? null : s;
    }

    final name = text(raw['name']);
    final kind = text(raw['kind']);
    final action = text(raw['action']);
    final state = text(raw['state']);
    if (name == null || kind == null || action == null || state == null) {
      return null;
    }
    final unsupported = text(raw['unsupported']);
    final decision = text(raw['decision']);
    return ConnectionCardRow(
      name: name,
      label: text(raw['label']) ?? name,
      kind: kind,
      action: action,
      state: state,
      resolved: raw['resolved'] == true,
      offeredApprove: raw['offered_approve'] == true,
      offeredDecline: raw['offered_decline'] == true,
      description: text(raw['description']),
      launchKind: text(raw['launch_kind']),
      launchTarget: text(raw['launch_target']),
      repo: text(raw['repo']),
      sha: text(raw['sha']),
      unsupported: GatewayConnectionUnsupported.values
          .where((value) => value.name == unsupported)
          .firstOrNull,
      decision: ConnectionDecision.values
          .where((value) => value.name == decision)
          .firstOrNull,
    );
  }
}

/// A card in the transcript: what it shows and where it goes.
class ConnectionCardRecord {
  const ConnectionCardRecord({
    required this.opId,
    required this.gatewaySessionId,
    required this.seq,
    required this.deadlineAt,
    required this.createdAt,
    required this.rows,
    this.toolCallId,
    this.anchorMessageId,
    this.isDirectory = false,
    this.offeredContinue = false,
    this.continued = false,
    this.settled = false,
    this.closed = false,
  });

  final String opId;
  final String gatewaySessionId;
  final int seq;

  /// Server deadline, seconds since the epoch.
  final double deadlineAt;

  /// When this device first saw the request; places the card by time when
  /// neither its tool row nor its anchor message is in the loaded history.
  final DateTime createdAt;
  final List<ConnectionCardRow> rows;

  /// The tool call that opened the operation; the card sits right after
  /// that call's row.
  final String? toolCallId;

  /// Row id of the newest stored message when the request arrived.
  final String? anchorMessageId;

  /// A connector-directory operation: only Continue can be answered.
  final bool isDirectory;
  final bool offeredContinue;

  /// The gateway acknowledged Continue.
  final bool continued;
  final bool settled;

  /// The gateway said the operation is gone (stale, 4004).
  final bool closed;

  DateTime get deadline =>
      DateTime.fromMillisecondsSinceEpoch((deadlineAt * 1000).round());

  bool isPastDeadline(DateTime now) => !now.isBefore(deadline);

  /// Whether any control may be offered at [now], before the row checks.
  bool isOpen(DateTime now) => !settled && !closed && !isPastDeadline(now);

  bool get allDecided =>
      rows.isNotEmpty &&
      rows.every(
        (row) => row.decision != null || row.resolved || !row.hasActionSlot,
      );

  ConnectionCardRecord _copy({
    int? seq,
    double? deadlineAt,
    List<ConnectionCardRow>? rows,
    bool? continued,
    bool? settled,
    bool? closed,
    String? toolCallId,
  }) => ConnectionCardRecord(
    opId: opId,
    gatewaySessionId: gatewaySessionId,
    seq: seq ?? this.seq,
    deadlineAt: deadlineAt ?? this.deadlineAt,
    createdAt: createdAt,
    rows: rows ?? this.rows,
    toolCallId: toolCallId ?? this.toolCallId,
    anchorMessageId: anchorMessageId,
    isDirectory: isDirectory,
    offeredContinue: offeredContinue,
    continued: continued ?? this.continued,
    settled: settled ?? this.settled,
    closed: closed ?? this.closed,
  );

  /// A new card for the first frame seen of an operation.
  static ConnectionCardRecord open(
    GatewayConnectionRequest request, {
    required DateTime createdAt,
    String? anchorMessageId,
  }) => ConnectionCardRecord(
    opId: request.opId,
    gatewaySessionId: request.gatewaySessionId,
    seq: request.seq,
    deadlineAt: request.deadlineAt,
    createdAt: createdAt,
    rows: List.unmodifiable([
      for (final target in request.targets)
        ConnectionCardRow.fromTarget(target),
    ]),
    toolCallId: request.toolCallId,
    anchorMessageId: anchorMessageId,
    isDirectory: request.isDirectory,
    offeredContinue:
        request.isDirectory && request.targets.isEmpty && !request.settled,
    settled: request.settled,
  );

  /// Folds a newer frame of this operation in. Rows keep their frozen
  /// presentation; only states move. A decline the gateway reports as the
  /// user's own transition out of `pending` (given on another client) is
  /// learned; a decision is never cleared.
  ConnectionCardRecord applyFrame(
    GatewayConnectionRequest request, {
    Map<String, dynamic>? change,
  }) {
    if (request.opId != opId || request.seq <= seq) return this;
    final byName = {for (final target in request.targets) target.name: target};
    final changed = change?['target']?.toString();
    final from = change?['from']?.toString();
    final to = change?['to']?.toString();
    final actor = change?['actor']?.toString();
    // Only a decline is the user's own transition on the wire; the gateway
    // moves an approved row as its backend, so an approval is known only
    // from the acknowledged answer.
    final learned =
        changed != null &&
            actor == 'user' &&
            from == 'pending' &&
            to == 'skipped'
        ? ConnectionDecision.declined
        : null;
    final next = <ConnectionCardRow>[
      for (final row in rows)
        if (byName[row.name] case final target?)
          row.copyWith(
            state: target.state,
            resolved: target.resolved,
            decision: row.decision ?? (row.name == changed ? learned : null),
            detail: target.state == 'failed' ? target.detail : null,
            clearDetail: target.state != 'failed',
          )
        else
          row,
    ];
    return _copy(
      seq: request.seq,
      deadlineAt: request.deadlineAt,
      rows: List.unmodifiable(next),
      settled: settled || request.settled,
      toolCallId: request.toolCallId,
    );
  }

  /// The gateway acknowledged the user's answer for [name].
  ConnectionCardRecord withDecision(String name, ConnectionDecision decision) =>
      _copy(
        rows: List.unmodifiable([
          for (final row in rows)
            row.name == name && row.decision == null
                ? row.copyWith(decision: decision)
                : row,
        ]),
      );

  ConnectionCardRecord withContinued() => _copy(continued: true);

  ConnectionCardRecord withClosed() => _copy(closed: true);

  Map<String, dynamic> toJson() => {
    'op_id': opId,
    'gateway_session_id': gatewaySessionId,
    'seq': seq,
    'deadline_at': deadlineAt,
    'created_at': createdAt.millisecondsSinceEpoch,
    'tool_call_id': ?toolCallId,
    'anchor_message_id': ?anchorMessageId,
    'is_directory': isDirectory,
    'offered_continue': offeredContinue,
    'continued': continued,
    'settled': settled,
    'closed': closed,
    'rows': [for (final row in rows) row.toJson()],
  };

  static ConnectionCardRecord? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final opId = raw['op_id']?.toString().trim() ?? '';
    final seq = raw['seq'];
    final deadline = raw['deadline_at'];
    final created = raw['created_at'];
    final rawRows = raw['rows'];
    if (opId.isEmpty ||
        seq is! num ||
        deadline is! num ||
        created is! num ||
        rawRows is! List) {
      return null;
    }
    final rows = [for (final row in rawRows) ?ConnectionCardRow.fromJson(row)];
    if (rows.length != rawRows.length) return null;
    String? text(Object? value) {
      final s = value?.toString().trim() ?? '';
      return s.isEmpty ? null : s;
    }

    return ConnectionCardRecord(
      opId: opId,
      gatewaySessionId: raw['gateway_session_id']?.toString() ?? '',
      seq: seq.toInt(),
      deadlineAt: deadline.toDouble(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(created.toInt()),
      rows: List.unmodifiable(rows),
      toolCallId: text(raw['tool_call_id']),
      anchorMessageId: text(raw['anchor_message_id']),
      isDirectory: raw['is_directory'] == true,
      offeredContinue: raw['offered_continue'] == true,
      continued: raw['continued'] == true,
      settled: raw['settled'] == true,
      closed: raw['closed'] == true,
    );
  }
}

/// The inline approval card as the chat keeps it (hmy-ksqj.1, design D5).
///
/// One card per gateway approval request, drawn in the transcript at the
/// newest item present when the request arrived. A record is what the chat
/// persists on this device so a reopened chat redraws the card read-only.
///
/// A record holds display facts only: the request key, the arrival anchor,
/// tool and thread labels, the description shown, the offered choice ids,
/// the line count and the outcome. It **never** holds the command text: the
/// transcript's own tool row (from gateway history) is where the command and
/// its result appear. A restored record never becomes actionable; a live
/// `approval.request` with the same id must arrive in that chat first.
library;

import 'gateway_approval.dart';

/// What happened to an approval request, as far as this device knows.
///
/// The wording these map to describes permission only, never execution: an
/// approved command may still fail, and the card never says it ran.
enum ApprovalOutcome {
  once('once'),
  session('session'),
  always('always'),
  deny('deny'),

  /// The gateway's own timeout ended the request before an answer.
  expired('expired'),

  /// The gateway withdrew the request with no answer committed (turn
  /// interrupted, session closed, gateway shutdown): not approved.
  withdrawn('withdrawn'),

  /// Another surface (a second device or client) committed an answer
  /// (`request.cancel` reason `resolved`). This device does not know which
  /// choice, so the card never says approved or not approved.
  resolvedElsewhere('resolved'),

  /// The request ended in a way this device cannot read (an unknown cancel
  /// reason, or `resolved` while this card's own answer failed). The
  /// outcome is unknown and the card says so.
  unknown('unknown');

  const ApprovalOutcome(this.wireValue);

  final String wireValue;

  static ApprovalOutcome? fromWireValue(Object? raw) {
    for (final outcome in values) {
      if (outcome.wireValue == raw) return outcome;
    }
    return null;
  }

  static ApprovalOutcome forChoice(GatewayApprovalChoice choice) =>
      switch (choice) {
        GatewayApprovalChoice.once => ApprovalOutcome.once,
        GatewayApprovalChoice.session => ApprovalOutcome.session,
        GatewayApprovalChoice.always => ApprovalOutcome.always,
        GatewayApprovalChoice.deny => ApprovalOutcome.deny,
      };

  /// Whether the user's acknowledged answer granted the request.
  bool get isApproval =>
      this == ApprovalOutcome.once ||
      this == ApprovalOutcome.session ||
      this == ApprovalOutcome.always;
}

class ApprovalCardRecord {
  const ApprovalCardRecord({
    required this.requestKey,
    required this.createdAt,
    required this.description,
    required this.offeredChoices,
    required this.lineCount,
    this.gatewayRequestId,
    this.anchorMessageId,
    this.toolName,
    this.languageLabel,
    this.threadName,
    this.isThread = false,
    this.outcome,
    this.decidedAt,
    this.cardOnly = false,
    this.expiresAt,
  });

  /// `(connection, session, request)` is the card key; the connection and
  /// session are the store's namespace, so this is the request part: the
  /// server request id, or a local id minted on the legacy path.
  final String requestKey;

  /// The gateway's approval id, stable across replays; used to keep one card
  /// when a reconnect re-delivers the request under a new transport id.
  final String? gatewayRequestId;

  /// The stored message that was newest when the request arrived.
  final String? anchorMessageId;
  final DateTime createdAt;

  /// The gateway's `tool_name`, when it sent one.
  final String? toolName;

  /// The code language the card showed, when one was detected.
  final String? languageLabel;

  /// Lines in the command as received (for the read-only summary).
  final int lineCount;

  /// The description the card showed, as received.
  final String description;

  /// Whether a thread raised the request, and its name when it had one.
  final bool isThread;
  final String? threadName;

  /// The choices the gateway offered, after the safety filter, in order.
  final List<GatewayApprovalChoice> offeredChoices;

  /// `null` while unanswered.
  final ApprovalOutcome? outcome;
  final DateTime? decidedAt;

  /// The gateway runs this request card-only: only this card answers it.
  final bool cardOnly;

  /// When the gateway stops waiting, if it said. Lets a card restored after
  /// an app restart tell "expired" from "still waiting" without a frame.
  final DateTime? expiresAt;

  bool get settled => outcome != null;

  static int countLines(String command) {
    if (command.isEmpty) return 0;
    var lines = 1;
    for (final unit in command.codeUnits) {
      if (unit == 0x0A) lines++;
    }
    // A trailing newline ends the last line rather than opening a new one.
    return command.endsWith('\n') ? lines - 1 : lines;
  }

  /// The record for a freshly arrived request.
  factory ApprovalCardRecord.open(
    GatewayApprovalRequest request, {
    required String requestKey,
    required DateTime createdAt,
    String? anchorMessageId,
    String? languageLabel,
  }) => ApprovalCardRecord(
    requestKey: requestKey,
    gatewayRequestId: request.gatewayRequestId,
    anchorMessageId: anchorMessageId,
    createdAt: createdAt,
    toolName: request.toolName,
    languageLabel: languageLabel,
    lineCount: countLines(request.command),
    description: request.description,
    isThread: request.thread != null,
    threadName: request.thread?.goal,
    offeredChoices: request.choices,
    cardOnly: request.cardOnly,
    expiresAt: request.expiresAt,
  );

  /// The same card showing a newer frame of the same request: its display
  /// facts follow the live frame, its place and outcome do not move.
  ApprovalCardRecord refreshedFrom(
    GatewayApprovalRequest request, {
    required String requestKey,
  }) => ApprovalCardRecord(
    requestKey: requestKey,
    gatewayRequestId: request.gatewayRequestId ?? gatewayRequestId,
    anchorMessageId: anchorMessageId,
    createdAt: createdAt,
    toolName: request.toolName,
    languageLabel: languageLabel,
    lineCount: countLines(request.command),
    description: request.description,
    isThread: request.thread != null,
    threadName: request.thread?.goal,
    offeredChoices: request.choices,
    outcome: outcome,
    decidedAt: decidedAt,
    cardOnly: request.cardOnly,
    expiresAt: request.expiresAt ?? expiresAt,
  );

  ApprovalCardRecord withOutcome(ApprovalOutcome next, DateTime at) =>
      ApprovalCardRecord(
        requestKey: requestKey,
        gatewayRequestId: gatewayRequestId,
        anchorMessageId: anchorMessageId,
        createdAt: createdAt,
        toolName: toolName,
        languageLabel: languageLabel,
        lineCount: lineCount,
        description: description,
        isThread: isThread,
        threadName: threadName,
        offeredChoices: offeredChoices,
        outcome: next,
        decidedAt: at,
        cardOnly: cardOnly,
        expiresAt: expiresAt,
      );

  /// The persisted shape. There is deliberately no command field.
  Map<String, dynamic> toJson() => {
    'request_key': requestKey,
    'gateway_request_id': ?gatewayRequestId,
    'anchor_message_id': ?anchorMessageId,
    'created_at': createdAt.toUtc().toIso8601String(),
    'tool_name': ?toolName,
    'language': ?languageLabel,
    'line_count': lineCount,
    'description': description,
    if (isThread) 'thread': true,
    'thread_name': ?threadName,
    'choices': [for (final choice in offeredChoices) choice.wireValue],
    'outcome': ?outcome?.wireValue,
    'decided_at': ?decidedAt?.toUtc().toIso8601String(),
    if (cardOnly) 'card_only': true,
    'expires_at': ?expiresAt?.toUtc().toIso8601String(),
  };

  static ApprovalCardRecord? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final key = raw['request_key'];
    final createdAt = DateTime.tryParse(raw['created_at']?.toString() ?? '');
    if (key is! String || key.isEmpty || createdAt == null) return null;
    final choices = <GatewayApprovalChoice>[];
    final rawChoices = raw['choices'];
    if (rawChoices is List) {
      for (final value in rawChoices) {
        final choice = GatewayApprovalChoice.fromWireValue(value.toString());
        if (choice != null && !choices.contains(choice)) choices.add(choice);
      }
    }
    String? text(String field) {
      final value = raw[field];
      return value is String && value.isNotEmpty ? value : null;
    }

    final lineCount = raw['line_count'];
    return ApprovalCardRecord(
      requestKey: key,
      gatewayRequestId: text('gateway_request_id'),
      anchorMessageId: text('anchor_message_id'),
      createdAt: createdAt,
      toolName: text('tool_name'),
      languageLabel: text('language'),
      lineCount: lineCount is int && lineCount >= 0 ? lineCount : 0,
      description: raw['description'] is String
          ? raw['description'] as String
          : '',
      isThread: raw['thread'] == true || text('thread_name') != null,
      threadName: text('thread_name'),
      offeredChoices: List.unmodifiable(choices),
      outcome: ApprovalOutcome.fromWireValue(raw['outcome']),
      decidedAt: DateTime.tryParse(raw['decided_at']?.toString() ?? ''),
      cardOnly: raw['card_only'] == true,
      expiresAt: DateTime.tryParse(raw['expires_at']?.toString() ?? ''),
    );
  }
}

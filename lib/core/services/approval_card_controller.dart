/// The chat's inline approval cards and the live-request guard
/// (hmy-ksqj.1, design D1, D2, D5, D6).
///
/// One card per request key: the `server_request_id` of the peer-to-peer
/// request, or a local id minted on arrival on the legacy session-keyed
/// path. A replay with a known key, or with the gateway's own approval id,
/// updates the existing card and never adds a second one.
///
/// Authority stays with the gateway. A choice may be sent only from a
/// **live** card, and a card is live only while all of these hold:
///  * a live `approval.request` frame for it reached this chat (a card
///    restored from device history never is live on its own);
///  * the transport still owns the request: `ownsApprovalRequest(session,
///    id)` for a server request; on the legacy path, the card is the newest
///    legacy card, its response generation is current, and no server
///    approval is active for the session (the session-keyed fallback would
///    otherwise answer that request instead);
///  * the request was not cancelled, and no answer for it is in flight or
///    acknowledged.
///
/// Nothing in here sends anything. The chat asks [beginSend] before it calls
/// the transport, and reports the result with [acknowledge] or [fail].
/// Scrolling, leaving the chat, Back, reconnect, replay, `request.cancel`
/// and restore never produce a choice.
library;

import '../models/approval_card_record.dart';
import '../models/gateway_approval.dart';

/// What a card shows in its decision slot.
enum ApprovalCardPhase {
  /// Controls are offered and a tap may send a choice.
  live,

  /// A choice is in flight; every control waits for the gateway.
  sending,

  /// The gateway acknowledged a choice, or ended the request.
  settled,

  /// Not answerable here (restored, superseded, owned elsewhere or the
  /// transport went away) and no outcome is known. Nothing was sent.
  inactive,
}

class ApprovalCardEntry {
  ApprovalCardEntry._({
    required this.record,
    required this.request,
    required this.legacy,
    required this.responseGeneration,
    required this.legacySerial,
  });

  ApprovalCardRecord record;

  /// The newest live frame, with the command as received. `null` for a card
  /// restored from device history; such a card never shows code.
  GatewayApprovalRequest? request;

  /// Whether the request came on the legacy session-keyed path (no id).
  final bool legacy;
  int? responseGeneration;
  final int legacySerial;

  /// The choice being sent, while a send is in flight.
  GatewayApprovalChoice? sending;

  /// The last send failure, shown inside the card until the next tap.
  String? error;

  /// The transport that carried the request went away without the gateway
  /// ending it. A replay of the same gateway request revives the card.
  bool detached = false;

  /// The gateway reported the request `resolved` while this card's own
  /// answer was in flight. The acknowledgement decides: success means this
  /// card's answer is the one that settled it; a failure leaves the outcome
  /// unknown (never "not approved").
  bool resolvedWhileSending = false;

  String get key => record.requestKey;
  bool get hasLiveFrame => request != null;
}

/// The result of [ApprovalCardController.intake].
class ApprovalIntake {
  const ApprovalIntake(this.key, {required this.opened});

  final String key;

  /// A new card was added (as opposed to a replay updating one).
  final bool opened;
}

class ApprovalCardController {
  ApprovalCardController({
    required this.ownsServerRequest,
    required this.hasActiveServerApproval,
    required this.currentGeneration,
  });

  /// Whether the transport still owns server request [requestId] as this
  /// session's active approval.
  final bool Function(String requestId) ownsServerRequest;

  /// Whether a server approval is active for this session; a legacy
  /// session-keyed answer would resolve that one instead.
  final bool Function() hasActiveServerApproval;

  /// The chat's current response generation.
  final int Function() currentGeneration;

  final Map<String, ApprovalCardEntry> _cards = {};
  int _localSerial = 0;
  int _legacySerial = 0;

  /// Prefix of keys minted for legacy requests, which carry no identity.
  static const localKeyPrefix = 'local:';

  ApprovalCardEntry? operator [](String key) => _cards[key];
  Iterable<ApprovalCardEntry> get entries => _cards.values;
  bool get isEmpty => _cards.isEmpty;

  /// Every card's record, for persistence. Records never hold the command.
  List<ApprovalCardRecord> get records => [
    for (final entry in _cards.values) entry.record,
  ];

  /// Takes a live `approval.request` frame.
  ///
  /// Returns `null` when the frame opens nothing: a server request this chat
  /// does not own and has no card for (already answered elsewhere, or a
  /// stale replay).
  ApprovalIntake? intake(
    GatewayApprovalRequest request, {
    required int responseGeneration,
    required DateTime now,
    String? anchorMessageId,
  }) {
    final serverId = request.serverRequestId;
    if (serverId != null) {
      final existing = _cards[serverId];
      if (existing != null) {
        _refresh(existing, request, responseGeneration);
        return ApprovalIntake(serverId, opened: false);
      }
      final rebound = _rebind(request, serverId, responseGeneration);
      if (rebound != null) return ApprovalIntake(rebound, opened: false);
      if (!ownsServerRequest(serverId)) return null;
      _cards[serverId] = ApprovalCardEntry._(
        record: ApprovalCardRecord.open(
          request,
          requestKey: serverId,
          createdAt: now,
          anchorMessageId: anchorMessageId,
        ),
        request: request,
        legacy: false,
        responseGeneration: responseGeneration,
        legacySerial: 0,
      );
      return ApprovalIntake(serverId, opened: true);
    }

    // Legacy: the gateway's approval id, when present, identifies a replay.
    final gatewayId = request.gatewayRequestId;
    if (gatewayId != null) {
      for (final entry in _cards.values) {
        if (entry.legacy &&
            !entry.record.settled &&
            entry.record.gatewayRequestId == gatewayId &&
            entry.responseGeneration == responseGeneration) {
          _refresh(entry, request, responseGeneration);
          return ApprovalIntake(entry.key, opened: false);
        }
      }
    }
    // Unique beyond this screen's lifetime, so a restored legacy record
    // never shares a key with a new request.
    final key =
        '$localKeyPrefix${now.microsecondsSinceEpoch.toRadixString(36)}'
        '.${++_localSerial}';
    _cards[key] = ApprovalCardEntry._(
      record: ApprovalCardRecord.open(
        request,
        requestKey: key,
        createdAt: now,
        anchorMessageId: anchorMessageId,
      ),
      request: request,
      legacy: true,
      responseGeneration: responseGeneration,
      legacySerial: ++_legacySerial,
    );
    return ApprovalIntake(key, opened: true);
  }

  void _refresh(
    ApprovalCardEntry entry,
    GatewayApprovalRequest request,
    int responseGeneration,
  ) {
    // A settled card keeps its outcome; a late replay never revives it.
    if (entry.record.settled) return;
    entry.request = request;
    entry.record = entry.record.refreshedFrom(request, requestKey: entry.key);
    entry.responseGeneration = responseGeneration;
    entry.detached = false;
  }

  /// A reconnect re-delivers an open request under a new transport id. The
  /// gateway's own approval id says it is the same request, so the card
  /// keeps its place under the new key. Settled cards never rebind.
  String? _rebind(
    GatewayApprovalRequest request,
    String serverId,
    int responseGeneration,
  ) {
    final gatewayId = request.gatewayRequestId;
    if (gatewayId == null || !ownsServerRequest(serverId)) return null;
    ApprovalCardEntry? match;
    for (final entry in _cards.values) {
      if (!entry.legacy &&
          !entry.record.settled &&
          entry.sending == null &&
          entry.record.gatewayRequestId == gatewayId) {
        match = entry;
      }
    }
    if (match == null) return null;
    final rebound = ApprovalCardEntry._(
      record: match.record.refreshedFrom(request, requestKey: serverId),
      request: request,
      legacy: false,
      responseGeneration: responseGeneration,
      legacySerial: 0,
    );
    _cards.remove(match.key);
    _cards[serverId] = rebound;
    return serverId;
  }

  /// Whether a tap on [key] may send a choice right now.
  bool isLive(String key) {
    final entry = _cards[key];
    if (entry == null ||
        !entry.hasLiveFrame ||
        entry.record.settled ||
        entry.sending != null ||
        entry.detached) {
      return false;
    }
    if (!entry.legacy) return ownsServerRequest(key);
    return entry.responseGeneration == currentGeneration() &&
        entry.legacySerial == _legacySerial &&
        !hasActiveServerApproval();
  }

  ApprovalCardPhase phaseOf(String key) {
    final entry = _cards[key];
    if (entry == null) return ApprovalCardPhase.inactive;
    if (entry.record.settled) return ApprovalCardPhase.settled;
    if (entry.sending != null) return ApprovalCardPhase.sending;
    return isLive(key) ? ApprovalCardPhase.live : ApprovalCardPhase.inactive;
  }

  /// Claims [key] for sending [choice]. Returns `false`, and changes
  /// nothing, unless the card is live and the gateway offered [choice].
  bool beginSend(String key, GatewayApprovalChoice choice) {
    final entry = _cards[key];
    if (entry == null || !isLive(key)) return false;
    if (!entry.record.offeredChoices.contains(choice)) return false;
    entry
      ..sending = choice
      ..error = null;
    return true;
  }

  /// The transport call for [choice] returned without error. The first
  /// outcome wins: a cancel that landed meanwhile is not overwritten.
  void acknowledge(String key, GatewayApprovalChoice choice, DateTime now) {
    final entry = _cards[key];
    if (entry == null) return;
    entry.sending = null;
    entry.resolvedWhileSending = false;
    if (entry.record.settled) return;
    entry.error = null;
    entry.record = entry.record.withOutcome(
      ApprovalOutcome.forChoice(choice),
      now,
    );
  }

  /// The transport call failed; the choices come back with the error.
  ///
  /// When the gateway already reported the request `resolved` during the
  /// send, someone answered it and this card cannot tell whose answer won:
  /// the card settles as [ApprovalOutcome.unknown] instead of offering the
  /// choices again.
  void fail(String key, String error, {DateTime? now}) {
    final entry = _cards[key];
    if (entry == null) return;
    entry.sending = null;
    if (entry.record.settled) return;
    if (entry.resolvedWhileSending) {
      entry
        ..resolvedWhileSending = false
        ..error = null
        ..record = entry.record.withOutcome(
          ApprovalOutcome.unknown,
          now ?? DateTime.now(),
        );
      return;
    }
    entry.error = error;
  }

  /// A choice made outside the card (a notification action answered by the
  /// app-level controller) was acknowledged by the gateway.
  bool applyExternalAnswer(
    String key,
    GatewayApprovalChoice choice,
    DateTime now,
  ) {
    final entry = _cards[key];
    if (entry == null || entry.record.settled || entry.sending != null) {
      return false;
    }
    // Card-only: an answer from outside the card never settles it.
    if (entry.record.cardOnly) return false;
    if (!entry.record.offeredChoices.contains(choice)) return false;
    entry.error = null;
    entry.record = entry.record.withOutcome(
      ApprovalOutcome.forChoice(choice),
      now,
    );
    return true;
  }

  /// `request.cancel` for server request [requestId].
  ///
  /// Reasons follow the gateway's `RequestCancelReason`
  /// (`tui_gateway/contracts/server_requests.py`) and say only what is
  /// known:
  ///  * `timeout` expires the card (not approved);
  ///  * `interrupted`, `shutdown` and `session_closed` withdraw it with no
  ///    answer committed (not approved);
  ///  * `resolved` means another surface committed an answer this device
  ///    cannot see: [ApprovalOutcome.resolvedElsewhere], never "not
  ///    approved". While this card's own answer is in flight, the
  ///    acknowledgement decides instead (see [fail]);
  ///  * any other non-empty reason (callers may pass their own wording)
  ///    ends the card as [ApprovalOutcome.unknown];
  ///  * no reason is the client's own transport dropping the request: the
  ///    card goes inactive without an outcome, and a replay of the same
  ///    gateway request can revive it.
  ///
  /// Returns whether a card changed.
  bool cancel(String requestId, {String? reason, required DateTime now}) {
    final entry = _cards[requestId];
    if (entry == null || entry.record.settled) return false;
    final why = reason?.trim() ?? '';
    if (why.isEmpty) {
      entry.detached = true;
      return true;
    }
    final outcome = outcomeForCancelReason(why);
    if (outcome == ApprovalOutcome.resolvedElsewhere && entry.sending != null) {
      entry.resolvedWhileSending = true;
      return true;
    }
    entry.record = entry.record.withOutcome(outcome, now);
    entry.error = null;
    return true;
  }

  /// The outcome a non-empty `request.cancel` [reason] establishes.
  static ApprovalOutcome outcomeForCancelReason(String reason) =>
      switch (reason) {
        'timeout' => ApprovalOutcome.expired,
        'interrupted' ||
        'shutdown' ||
        'session_closed' => ApprovalOutcome.withdrawn,
        'resolved' => ApprovalOutcome.resolvedElsewhere,
        _ => ApprovalOutcome.unknown,
      };

  /// Whether [key] is a card-only request: only a tap on it may answer.
  bool isCardOnly(String key) => _cards[key]?.record.cardOnly ?? false;

  /// Whether [key]'s transport went away and the card waits for the
  /// gateway's replay of the same request (the request stays pending there).
  bool isReconnecting(String key) {
    final entry = _cards[key];
    return entry != null &&
        !entry.record.settled &&
        (entry.detached || !entry.hasLiveFrame);
  }

  /// Settles every unsettled card whose gateway deadline has passed as
  /// expired: the gateway stopped waiting, so nothing can still answer it.
  /// Returns whether a card changed.
  bool expireOverdue(DateTime now) {
    var changed = false;
    for (final entry in _cards.values) {
      final expiresAt = entry.record.expiresAt;
      if (entry.record.settled ||
          entry.sending != null ||
          expiresAt == null ||
          expiresAt.isAfter(now)) {
        continue;
      }
      entry
        ..record = entry.record.withOutcome(ApprovalOutcome.expired, now)
        ..error = null;
      changed = true;
    }
    return changed;
  }

  /// Adds cards read from device history. A restored card has no live frame,
  /// so it never offers controls; a card already shown live keeps its live
  /// state (the live frame is the truth about an open request).
  void restore(Iterable<ApprovalCardRecord> stored) {
    final restored = <String, ApprovalCardEntry>{};
    for (final record in stored) {
      final live = _cards[record.requestKey];
      if (live != null) {
        restored[record.requestKey] = live;
        continue;
      }
      restored[record.requestKey] = ApprovalCardEntry._(
        record: record,
        request: null,
        legacy: record.requestKey.startsWith(localKeyPrefix),
        responseGeneration: null,
        legacySerial: 0,
      );
    }
    for (final entry in _cards.entries) {
      restored.putIfAbsent(entry.key, () => entry.value);
    }
    _cards
      ..clear()
      ..addAll(restored);
  }
}

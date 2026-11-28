import 'dart:convert';

import 'surface_wire.dart';

/// What applying one event to the transcript came to.
enum SurfaceFollowUpChange {
  /// Not an event of a follow-up reply. Nothing changed.
  none,

  /// The reply in the transcript changed.
  changed,

  /// The reply is complete. The stored history can be read.
  finished,

  /// A turn that was not the reply ended while one was awaited, or a turn
  /// taken for the reply turned out not to be (what was shown of it has been
  /// removed). The stored history can be read; the reply is still awaited.
  refresh,
}

/// Puts the reply to a surface action into the live transcript.
///
/// An accepted follow-up action makes the gateway run a hidden turn the chat
/// did not submit, so no `prompt.submit` listener of the chat's sees its
/// events. While a reply is [expected], the turn's `message.*` events are
/// applied here instead: a hidden turn boundary and one assistant message
/// are appended to the chat's message list, and the message grows with each
/// delta. No user bubble is ever added, and the action's labelled text is
/// never shown.
///
/// Which turn is the reply (contract section 5, "The follow-up turn on the
/// wire"):
///
/// - The action result names the turn (`turn_id`), and that turn's
///   `message.start` and `message.delta` carry the same id: only frames with
///   that id are the reply. This also covers a `message.start` that arrived
///   before the result did, and an action folded into a turn that was
///   already running (its remaining text is the answer).
/// - `message.start.origin` says a turn came from a surface action
///   (`{"kind": "surface_action", "request_id": …}`). It decides when the
///   result gave no id (`"turn_id": null`: another process runs the turn).
/// - A gateway whose result has neither `turn_id` nor `queued` predates
///   both. For it only: the first turn that *starts* after the action was
///   sent, within [patience], is taken. A turn already running is never
///   taken (its `message.start` came before), nor is the turn that follows
///   a thread's completion or message (the coordinator's report). At
///   `message.complete` such a turn is checked again: a follow-up turn has
///   no rendered user row (`persisted_turn.user_row_ids` is absent); a turn
///   that has one is not the reply, and what was shown of it is removed.
class SurfaceFollowUpReply {
  SurfaceFollowUpReply({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  /// The event types [apply] reads.
  static const eventTypes = {
    'message.start',
    'message.delta',
    'message.complete',
    'turn.end',
    'turn.error',
    'error',
  };

  /// How long an accepted action waits for its reply to begin when the
  /// gateway does not name the turn. The wait starts again when a turn the
  /// action was queued behind ends.
  static const patience = Duration(seconds: 45);

  /// How long a reply the gateway named is waited for.
  static const namedPatience = Duration(minutes: 10);

  DateTime? _expectedAt;
  String? _turnId;
  String? _requestId;

  /// The gateway marks turns (the result had `turn_id` or `queued`): a turn
  /// with neither a matching id nor a surface-action origin is not the
  /// reply, whenever it starts.
  bool _marked = false;
  Map<String, dynamic>? _marker;
  Map<String, dynamic>? _reply;

  /// An action call is in flight. The turn it starts can announce itself
  /// before the call's result arrives.
  bool _sending = false;

  /// The `message.start` seen while the call was in flight, and the text
  /// that followed it.
  Map<String, dynamic>? _earlyStart;
  final StringBuffer _earlyText = StringBuffer();

  /// A turn was taken before any event could put it in the transcript.
  bool _adopted = false;

  /// Inside a turn that is not the reply, until its terminal event.
  bool _foreign = false;

  /// The turn being shown was found already running (see [attach]).
  bool _attached = false;

  /// A thread reported: the next gateway-started turn is the coordinator's.
  bool _skipNext = false;

  /// A reply is on its way: an action was accepted and its turn has not
  /// completed.
  bool get expected {
    final since = _expectedAt;
    if (since == null) return false;
    final limit = _turnId == null ? patience : namedPatience;
    if (_reply == null &&
        !_adopted &&
        !_foreign &&
        _now().difference(since) > limit) {
      reset();
      return false;
    }
    return true;
  }

  /// The gateway named the reply's turn, so it is matched exactly.
  bool get named => _expectedAt != null && _turnId != null;

  /// The reply has begun and is being shown.
  bool get streaming => _reply != null || _adopted;

  /// A turn this chat did not submit in this process is running on the
  /// gateway and its text is taken as it comes: the session was resumed
  /// mid-turn (the app was restarted while a form waited), or a waiting form
  /// was answered and the turn that asked goes on. The turn began before
  /// this chat was listening, so no `message.start` is waited for, and it is
  /// the user's own turn, so no hidden boundary is put in front of it.
  /// [partialText] is what the gateway says the turn has written so far.
  void attach({String partialText = ''}) {
    reset();
    _expectedAt = _now();
    _attached = true;
    _adopted = true;
    _earlyText.write(partialText);
  }

  /// A turn found running is being followed (see [attach]).
  bool get attached => _attached && _expectedAt != null;

  /// An action is being sent. Until [expect] or [notSent], the start of a
  /// turn is remembered: it may be the reply's, ahead of the call's result.
  void sending() {
    if (_expectedAt != null) return;
    _sending = true;
    _earlyStart = null;
    _earlyText.clear();
  }

  /// The action was refused, or no answer came: nothing is expected.
  void notSent() {
    _sending = false;
    _earlyStart = null;
    _earlyText.clear();
  }

  /// An action was accepted as a follow-up turn. [turnId] is the gateway's
  /// name for that turn, when it gave one; [marked] says the gateway marks
  /// turns at all (its result had `turn_id` or `queued`); [requestId] is
  /// the action's, which a surface-action `origin` repeats.
  void expect({String? turnId, bool marked = false, String? requestId}) {
    final early = _sending ? _earlyStart : null;
    final earlyText = _earlyText.toString();
    reset();
    _expectedAt = _now();
    _turnId = turnId == null || turnId.isEmpty ? null : turnId;
    _marked = marked || _turnId != null;
    _requestId = requestId;
    // The turn announced itself while the call was still in flight.
    if (early != null && _claims(early)) {
      _adopted = true;
      _earlyText.write(earlyText);
    }
  }

  /// Whether [turnId] (the `turn_id` of an event) is the reply's turn.
  bool isTurn(Object? turnId) => _turnId != null && _text(turnId) == _turnId;

  /// Forgets a reply that will not be shown here: the chat was closed over,
  /// its session was bound again, the action went into the chat's own turn,
  /// or the turn failed.
  void reset() {
    _expectedAt = null;
    _turnId = null;
    _requestId = null;
    _marked = false;
    _marker = null;
    _reply = null;
    _foreign = false;
    _skipNext = false;
    _sending = false;
    _earlyStart = null;
    _earlyText.clear();
    _adopted = false;
    _attached = false;
  }

  /// A thread of this chat completed or sent a message: the gateway starts a
  /// coordinator turn for it, which is not the reply.
  void noteThreadReport() {
    if (_expectedAt != null && _reply == null && !_foreign && !_adopted) {
      _skipNext = true;
    }
  }

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  /// The `origin` of a turn as `message.start` gives it: an object with a
  /// `kind` (a bare string is read as the kind). `null` when there is none.
  static ({String kind, String? requestId})? _originOf(
    Map<String, dynamic> data,
  ) {
    final origin = data['origin'];
    if (origin is Map) {
      return (
        kind: _text(origin['kind']) ?? 'unknown',
        requestId: _text(origin['request_id']),
      );
    }
    final kind = _text(origin);
    return kind == null ? null : (kind: kind, requestId: null);
  }

  /// The `origin.kind` of a turn a surface action started.
  static const surfaceActionOrigin = 'surface_action';

  /// Whether the turn `message.start` announces is the reply.
  bool _claims(Map<String, dynamic> data) {
    if (_attached) return true;
    final turnId = _text(data['turn_id']);
    final origin = _originOf(data);
    final expectedTurn = _turnId;
    if (expectedTurn != null && turnId != null) return turnId == expectedTurn;
    if (origin != null) {
      if (origin.kind != surfaceActionOrigin) return false;
      final mine = _requestId;
      // Another action's turn (another device's tap) is not this reply.
      if (mine != null && origin.requestId != null) {
        return origin.requestId == mine;
      }
      return true;
    }
    // A gateway that marks turns left this one unmarked: not the reply.
    if (_marked) return false;
    if (_skipNext) {
      _skipNext = false;
      return false;
    }
    return true;
  }

  /// Whether a completed turn was not a hidden follow-up turn after all.
  /// Only asked of a gateway that does not mark turns.
  bool _disproved(Map<String, dynamic> data) {
    if (_marked || _attached) return false;
    final receipt = data['persisted_turn'];
    if (receipt is! Map) return false;
    // A hidden row is not a rendered user row: a follow-up turn lists none.
    final rendered = receipt['user_row_ids'];
    return rendered is List && rendered.isNotEmpty;
  }

  Map<String, dynamic> _ensureReply(List<Map<String, dynamic>> messages) {
    final held = _reply;
    // A history read may have replaced the list since the reply began.
    if (held != null && messages.any((message) => identical(message, held))) {
      return held;
    }
    final marker = <String, dynamic>{
      'role': 'user',
      'content': SurfaceFollowUpText.header,
      'display_kind': SurfaceDisplayKind.hidden,
      '_surface_follow_up': true,
    };
    final early = _earlyText.toString();
    _earlyText.clear();
    _adopted = false;
    final reply = <String, dynamic>{
      'role': 'assistant',
      'content': held?['content'] ?? early,
      '_gateway_pending_response': true,
      '_surface_follow_up': true,
    };
    if (_attached) {
      // The turn's own user message is already in the transcript.
      messages.add(reply);
      return _reply = reply;
    }
    messages
      ..add(marker)
      ..add(reply);
    _marker = marker;
    return _reply = reply;
  }

  /// Applies one event of a turn the chat did not start to [messages].
  SurfaceFollowUpChange apply(
    String type,
    Map<String, dynamic> data,
    List<Map<String, dynamic>> messages,
  ) {
    if (!eventTypes.contains(type)) return SurfaceFollowUpChange.none;
    if (_sending && _expectedAt == null) {
      // The action's result has not arrived. Remember a turn that starts.
      switch (type) {
        case 'message.start':
          _earlyStart = Map<String, dynamic>.of(data);
          _earlyText.clear();
        case 'message.delta':
          if (_earlyStart != null && _earlyText.length < 65536) {
            _earlyText.write(data['text']?.toString() ?? '');
          }
        default:
          _earlyStart = null;
          _earlyText.clear();
      }
      return SurfaceFollowUpChange.none;
    }
    if (!expected) return SurfaceFollowUpChange.none;
    switch (type) {
      case 'message.start':
        if (_reply != null) return SurfaceFollowUpChange.none;
        if (!_claims(data)) {
          _adopted = false;
          _foreign = true;
          return SurfaceFollowUpChange.none;
        }
        _foreign = false;
        _ensureReply(messages);
        return SurfaceFollowUpChange.changed;
      case 'message.delta':
        // Text of a turn whose start was not seen (it was already running
        // when the action was sent) or was not taken is not the reply,
        // unless the gateway named the reply's turn and this is it: the
        // action was folded into that running turn, which answers it.
        if (_reply == null && !_adopted && !isTurn(data['turn_id'])) {
          return SurfaceFollowUpChange.none;
        }
        final token = data['text']?.toString() ?? '';
        if (token.isEmpty && _reply != null) return SurfaceFollowUpChange.none;
        _foreign = false;
        final reply = _ensureReply(messages);
        reply['content'] = '${reply['content'] ?? ''}$token';
        return SurfaceFollowUpChange.changed;
      case 'message.complete':
        if (_reply == null && !_adopted) return _otherTurnEnded();
        if (_reply != null && _disproved(data)) {
          _discard(messages);
          return SurfaceFollowUpChange.refresh;
        }
        final text =
            data['rendered']?.toString() ?? data['text']?.toString() ?? '';
        if (text.isNotEmpty || _adopted) {
          final reply = _ensureReply(messages);
          if (text.isNotEmpty) reply['content'] = text;
        }
        _finish(messages);
        return SurfaceFollowUpChange.finished;
      default:
        // The end of a turn with no reply begun is another turn's (the one
        // the action was queued behind): keep waiting.
        if (_reply == null && !_adopted) return _otherTurnEnded();
        _finish(messages);
        return SurfaceFollowUpChange.finished;
    }
  }

  /// A turn that is not the reply ended. A queued follow-up starts next, so
  /// the wait begins again; the history holds what that turn wrote.
  SurfaceFollowUpChange _otherTurnEnded() {
    final wasForeign = _foreign;
    _foreign = false;
    _expectedAt = _now();
    return wasForeign
        ? SurfaceFollowUpChange.refresh
        : SurfaceFollowUpChange.none;
  }

  /// Removes what was shown of a turn that was not the reply, and goes on
  /// waiting.
  void _discard(List<Map<String, dynamic>> messages) {
    final reply = _reply;
    final marker = _marker;
    messages
      ..removeWhere((message) => identical(message, reply))
      ..removeWhere((message) => identical(message, marker));
    _reply = null;
    _marker = null;
    _foreign = false;
    _expectedAt = _now();
  }

  /// Ends the reply as it stands: what was shown stays, nothing more is
  /// taken for it.
  void finishNow(List<Map<String, dynamic>> messages) => _finish(messages);

  void _finish(List<Map<String, dynamic>> messages) {
    final reply = _reply;
    if (reply != null) {
      reply['_gateway_pending_response'] = false;
      if ((reply['content']?.toString() ?? '').isEmpty) {
        messages
          ..removeWhere((message) => identical(message, reply))
          ..removeWhere((message) => identical(message, _marker));
      }
    }
    reset();
  }
}

/// The words on the control an action came from, for "You chose: …".
///
/// Looks in the surface's A2UI payload for the one `Button`, `DecisionCard`
/// choice or `OptionCompare` option whose event is [action] (with [context],
/// when several share the name). Returns `null` when the action did not come
/// from such a control, or the control cannot be told apart.
String? surfaceActionLabel(
  SurfaceEnvelope surface,
  String action,
  Map<String, dynamic> context,
) {
  final messages = surface.a2uiMessages;
  if (messages == null) return null;
  final components = <String, Map<String, dynamic>>{};
  for (final message in messages) {
    for (final key in const ['createSurface', 'updateComponents']) {
      final body = message[key];
      final list = body is Map ? body['components'] : null;
      if (list is! List) continue;
      for (final item in list) {
        if (item is Map && item['id'] is String) {
          components[item['id'] as String] = Map<String, dynamic>.from(item);
        }
      }
    }
  }

  String? textOf(Object? childId) {
    final child = components[childId];
    final text = child?['text'];
    return child?['component'] == 'Text' && text is String ? text : null;
  }

  final candidates = <(Object? context, String? label)>[];
  void consider(Object? rawAction, String? label) {
    final event = rawAction is Map ? rawAction['event'] : null;
    if (event is Map && event['name'] == action) {
      candidates.add((event['context'], label));
    }
  }

  for (final component in components.values) {
    switch (component['component']) {
      case 'Button':
        consider(component['action'], textOf(component['child']));
      case 'DecisionCard':
        final choices = component['choices'];
        if (choices is List) {
          for (final choice in choices) {
            if (choice is Map) {
              consider(choice['action'], _string(choice['label']));
            }
          }
        }
      case 'OptionCompare':
        final options = component['options'];
        if (options is List) {
          for (final option in options) {
            if (option is Map) {
              consider(option['action'], _string(option['title']));
            }
          }
        }
    }
  }
  if (candidates.isEmpty) return null;
  if (candidates.length > 1) {
    final sent = _canonical(context);
    candidates.retainWhere(
      (candidate) => _canonical(candidate.$1 ?? const {}) == sent,
    );
    if (candidates.length != 1) return action;
  }
  final label = candidates.single.$2?.trim();
  return label == null || label.isEmpty ? action : label;
}

String? _string(Object? value) => value is String ? value : null;

String _canonical(Object? value) {
  Object? sorted(Object? node) {
    if (node is Map) {
      final keys = node.keys.map((key) => '$key').toList()..sort();
      return {for (final key in keys) key: sorted(node[key])};
    }
    if (node is List) return node.map(sorted).toList();
    return node;
  }

  try {
    return jsonEncode(sorted(value));
  } catch (_) {
    return '';
  }
}

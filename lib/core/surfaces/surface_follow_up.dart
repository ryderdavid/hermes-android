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
class SurfaceFollowUpReply {
  /// The event types [apply] reads.
  static const eventTypes = {
    'message.start',
    'message.delta',
    'message.complete',
    'turn.end',
    'turn.error',
    'error',
  };

  /// How long an accepted action waits for its reply to begin.
  static const patience = Duration(minutes: 3);

  DateTime? _expectedAt;
  Map<String, dynamic>? _marker;
  Map<String, dynamic>? _reply;

  /// A reply is on its way: an action was accepted and its turn has not
  /// completed.
  bool get expected {
    final since = _expectedAt;
    if (since == null) return false;
    if (_reply == null && DateTime.now().difference(since) > patience) {
      _expectedAt = null;
      return false;
    }
    return true;
  }

  /// An action was accepted as a follow-up turn.
  void expect() => _expectedAt = DateTime.now();

  /// Forgets a reply that will not be shown here (the chat was closed over,
  /// or its history was read instead).
  void reset() {
    _expectedAt = null;
    _marker = null;
    _reply = null;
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
    final reply = <String, dynamic>{
      'role': 'assistant',
      'content': held?['content'] ?? '',
      '_gateway_pending_response': true,
      '_surface_follow_up': true,
    };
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
    if (!eventTypes.contains(type) || !expected) {
      return SurfaceFollowUpChange.none;
    }
    switch (type) {
      case 'message.start':
        _ensureReply(messages);
        return SurfaceFollowUpChange.changed;
      case 'message.delta':
        final token = data['text']?.toString() ?? '';
        if (token.isEmpty) return SurfaceFollowUpChange.none;
        final reply = _ensureReply(messages);
        reply['content'] = '${reply['content'] ?? ''}$token';
        return SurfaceFollowUpChange.changed;
      case 'message.complete':
        final text =
            data['rendered']?.toString() ?? data['text']?.toString() ?? '';
        if (text.isNotEmpty) _ensureReply(messages)['content'] = text;
        _finish(messages);
        return SurfaceFollowUpChange.finished;
      default:
        // The end of a turn with no reply begun is another turn's (the one
        // the action was queued behind): keep waiting.
        if (_reply == null) return SurfaceFollowUpChange.none;
        _finish(messages);
        return SurfaceFollowUpChange.finished;
    }
  }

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

/// Bounds on the shape of an A2UI payload, checked before anything is
/// mounted. The gateway bounds a payload in bytes; inside those bytes a
/// payload can still be a problem for a renderer: thousands of components,
/// values nested hundreds deep, a child that is its own ancestor. A payload
/// past one of these is not drawn: the card shows the fallback text.
library;

/// The limits. Generous beside anything a card needs.
abstract final class HermesPayloadBounds {
  /// Messages in one surface's list.
  static const messages = 500;

  /// Components over all messages of a surface.
  static const components = 1000;

  /// Levels of JSON inside one message (the message object is level 1).
  static const depth = 32;

  /// Items in any one literal list (the largest catalog list is 500).
  static const listLength = 2000;

  /// Children one component names.
  static const children = 500;
}

/// Property names whose value names child components.
const _childKeys = {'child', 'children', 'trigger', 'content'};

/// The bound [messages] break, as a short code for the log, or `null`.
String? hermesStructureProblem(List<Map<String, dynamic>> messages) {
  if (messages.length > HermesPayloadBounds.messages) {
    return 'too_many_messages';
  }
  final children = <String, Set<String>>{};
  var components = 0;
  for (final message in messages) {
    final problem = _shapeProblem(message);
    if (problem != null) return problem;
    for (final body in message.values) {
      final list = body is Map ? body['components'] : null;
      if (list is! List) continue;
      components += list.length;
      if (components > HermesPayloadBounds.components) {
        return 'too_many_components';
      }
      for (final component in list) {
        if (component is! Map) continue;
        final id = component['id'];
        if (id is! String) continue;
        final named = <String>{};
        _collectChildren(component, named, 0);
        if (named.length > HermesPayloadBounds.children) {
          return 'too_many_children';
        }
        // A later message replaces a component of the same id.
        children[id] = named;
      }
    }
  }
  return _hasCycle(children) ? 'cyclic_children' : null;
}

/// Depth and list lengths, without recursion: a value nested ten thousand
/// deep must not overflow the stack of the check itself.
String? _shapeProblem(Object? root) {
  final stack = <(Object?, int)>[(root, 1)];
  while (stack.isNotEmpty) {
    final (value, depth) = stack.removeLast();
    if (value is! Map && value is! List) continue;
    if (depth > HermesPayloadBounds.depth) return 'too_deep';
    if (value is List) {
      if (value.length > HermesPayloadBounds.listLength) return 'list_too_long';
      for (final item in value) {
        if (item is Map || item is List) stack.add((item, depth + 1));
      }
    } else if (value is Map) {
      if (value.length > HermesPayloadBounds.listLength) return 'list_too_long';
      for (final item in value.values) {
        if (item is Map || item is List) stack.add((item, depth + 1));
      }
    }
  }
  return null;
}

/// The component ids [value] names as children: a `child`, `trigger` or
/// `content` id, a `children` list of ids, a `children` template
/// (`componentId`), and the same inside nested objects (a tab's `child`).
void _collectChildren(Object? value, Set<String> into, int depth) {
  if (depth > 6) return;
  if (value is List) {
    for (final item in value) {
      _collectChildren(item, into, depth + 1);
    }
    return;
  }
  if (value is! Map) return;
  for (final entry in value.entries) {
    final key = entry.key;
    final item = entry.value;
    if (_childKeys.contains(key)) {
      if (item is String) {
        into.add(item);
      } else if (item is List) {
        into.addAll(item.whereType<String>());
      } else if (item is Map && item['componentId'] is String) {
        into.add(item['componentId'] as String);
      }
    } else if (item is Map || item is List) {
      _collectChildren(item, into, depth + 1);
    }
  }
}

/// Whether the child graph has a loop, walked without recursion.
bool _hasCycle(Map<String, Set<String>> children) {
  // 0 unseen, 1 on the current path, 2 done.
  final state = <String, int>{};
  for (final start in children.keys) {
    if (state[start] == 2) continue;
    final path = <(String, Iterator<String>)>[
      (start, (children[start] ?? const <String>{}).iterator),
    ];
    state[start] = 1;
    while (path.isNotEmpty) {
      final (id, iterator) = path.last;
      if (!iterator.moveNext()) {
        state[id] = 2;
        path.removeLast();
        continue;
      }
      final next = iterator.current;
      final seen = state[next] ?? 0;
      if (seen == 1) return true;
      if (seen == 2) continue;
      state[next] = 1;
      path.add((next, (children[next] ?? const <String>{}).iterator));
    }
  }
  return false;
}

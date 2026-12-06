import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../utils/media_tags.dart';
import 'design_artifact.dart';

/// Opens [ref] in full view. [origin] is the card that asked, so focus can
/// return to it on Back (design D11).
typedef OpenArtifactFullView =
    void Function(
      MediaTagRef ref,
      DesignArtifactRef? designRef,
      BuildContext origin,
    );

/// What a chat gives the visual items in its transcript (openspec
/// `contextual-visual-replies`): the artifact history derived from the
/// transcript's paths, the registry of what is on screen, and the full
/// view. Absent outside a chat; cards then behave as before.
class ChatVisualScope extends InheritedWidget {
  const ChatVisualScope({
    required this.history,
    required this.registry,
    required this.openFullView,
    required this.openRevision,
    required super.child,
    this.previewBuilder,
    super.key,
  });

  /// Test seam: stands in for the platform WebView of artifact previews.
  final Widget Function(Uint8List bytes)? previewBuilder;

  final DesignArtifactHistory history;
  final VisibleSubjectRegistry registry;
  final OpenArtifactFullView openFullView;

  /// Shows another revision: scrolls to its card, or opens it in full view
  /// when its card is not built.
  final void Function(DesignArtifactRef ref) openRevision;

  static ChatVisualScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ChatVisualScope>();

  @override
  bool updateShouldNotify(ChatVisualScope oldWidget) =>
      !history.sameAs(oldWidget.history) ||
      registry != oldWidget.registry ||
      openFullView != oldWidget.openFullView ||
      openRevision != oldWidget.openRevision;
}

class _Registration {
  _Registration(this.context, this.referent, this.path);
  final BuildContext context;
  final ChatReferent? Function() referent;
  final String? path;
}

/// The artifact cards and native surfaces currently built in a transcript,
/// so the chat can tell which one is most visible (design D5).
class VisibleSubjectRegistry {
  final Map<Object, _Registration> _entries = {};

  void register(
    Object token,
    BuildContext context,
    ChatReferent? Function() referent, {
    String? path,
  }) {
    _entries[token] = _Registration(context, referent, path);
  }

  void unregister(Object token) => _entries.remove(token);

  /// The built card for the gateway [path], if one is mounted.
  BuildContext? contextForPath(String path) {
    for (final entry in _entries.values) {
      if (entry.path == path && entry.context.mounted) return entry.context;
    }
    return null;
  }

  /// The gateway paths of every mounted card.
  Iterable<String> get builtPaths sync* {
    for (final entry in _entries.values) {
      final path = entry.path;
      if (path != null && entry.context.mounted) yield path;
    }
  }

  /// The subject with the largest visible area inside [viewport] (global
  /// coordinates), or `null` when none is visible at all.
  ChatReferent? mostVisible(Rect viewport) {
    ChatReferent? best;
    var bestArea = 0.0;
    for (final entry in _entries.values) {
      final context = entry.context;
      if (!context.mounted) continue;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.hasSize || !box.attached) continue;
      final origin = box.localToGlobal(Offset.zero);
      final rect = origin & box.size;
      final visible = rect.intersect(viewport);
      if (visible.width <= 0 || visible.height <= 0) continue;
      final area = visible.width * visible.height;
      if (area > bestArea) {
        final referent = entry.referent();
        if (referent == null) continue;
        bestArea = area;
        best = referent;
      }
    }
    return best;
  }
}

/// Registers its child as a possible visible subject for as long as it is
/// built.
class VisibleSubjectRegistration extends StatefulWidget {
  const VisibleSubjectRegistration({
    required this.registry,
    required this.referent,
    required this.child,
    this.path,
    super.key,
  });

  final VisibleSubjectRegistry registry;
  final ChatReferent? Function() referent;
  final String? path;
  final Widget child;

  @override
  State<VisibleSubjectRegistration> createState() =>
      _VisibleSubjectRegistrationState();
}

class _VisibleSubjectRegistrationState
    extends State<VisibleSubjectRegistration> {
  final Object _token = Object();

  @override
  void initState() {
    super.initState();
    _register();
  }

  @override
  void didUpdateWidget(VisibleSubjectRegistration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.registry != widget.registry) {
      oldWidget.registry.unregister(_token);
    }
    _register();
  }

  void _register() => widget.registry.register(
    _token,
    context,
    () => widget.referent(),
    path: widget.path,
  );

  @override
  void dispose() {
    widget.registry.unregister(_token);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

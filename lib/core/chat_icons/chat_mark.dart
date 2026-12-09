import 'package:material_ui/material_ui.dart';

import '../expressive/shapes.dart';
import 'chat_icon_labeller.dart';
import 'chat_icon_settings.dart';
import 'chat_icon_store.dart';
import 'chat_topics.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Hands a connection's chat icon labels, and the labeller that fills them,
/// to every [ChatMark] below it.
class ChatIconScope extends InheritedWidget {
  const ChatIconScope({
    required this.store,
    this.labeller,
    required super.child,
    super.key,
  });

  final ChatIconStore store;

  /// Null where nothing may ask Hermes (an open chat reads labels only).
  final ChatIconLabeller? labeller;

  static ChatIconScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ChatIconScope>();

  @override
  bool updateShouldNotify(ChatIconScope oldWidget) =>
      store != oldWidget.store || labeller != oldWidget.labeller;
}

/// The shape and tone of chat [sessionId]'s topic mark: picked from its id,
/// so it is the same everywhere and never changes (design D5).
MarkStyle chatMarkStyle(String sessionId, {bool mixedShapes = true}) {
  var hash = 0;
  for (final unit in sessionId.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  // Mix the bits, so ids that differ only at the end (session-1,
  // session-2) still land on different shapes and tones.
  hash ^= hash >> 16;
  hash = (hash * 0x45d9f3b) & 0x7fffffff;
  hash ^= hash >> 16;
  const shapes = ExpressiveShape.chatMarks;
  return MarkStyle(
    mixedShapes ? shapes[hash % shapes.length] : ExpressiveShape.cookie,
    MarkTone.values[(hash >> 8) % MarkTone.values.length],
  );
}

/// The glyph a topic mark holds while it has no topic icon.
const IconData chatMarkPlaceholderIcon = HermesIcons.chatBubble;

/// The placeholder glyph's key, for tests.
const Key chatMarkPlaceholderKey = ValueKey<String>('chat-mark-placeholder');

/// A chat's mark in lists and its app bar.
///
/// With Chat icons set to Letter it is the [letterStyle] mark it always was.
/// Otherwise it is the chat's own shape holding its topic icon: Hermes's
/// label when there is one, else the on-device match, else the title's
/// first letter.
class ChatMark extends StatelessWidget {
  const ChatMark({
    required this.sessionId,
    required this.title,
    required this.letterStyle,
    this.letterLabel,
    this.letterIcon,
    this.badge,
    this.size = 44,
    this.busy = false,
    this.colors,
    this.motion,
    super.key,
  });

  final String sessionId;
  final String title;
  final MarkStyle letterStyle;

  /// What the Letter mark shows; defaults to [title].
  final String? letterLabel;
  final IconData? letterIcon;

  /// A small state glyph (a pin) shown on the corner of a topic mark, where
  /// the icon can no longer carry it.
  final IconData? badge;
  final double size;

  /// While true (the chat's turn is running), the mark's background morphs
  /// through the M3E shape sequence and the inner icon stays still.
  final bool busy;

  final (Color fill, Color ink)? colors;
  final MarkMotion? motion;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ChatIconSettings>(
      valueListenable: chatIconSelection,
      builder: (context, settings, _) {
        if (!settings.mode.showsTopics) {
          return ShapeMark(
            style: letterStyle,
            label: letterLabel ?? title,
            icon: letterIcon,
            size: size,
            busy: busy,
            colors: colors,
            motion: motion,
          );
        }
        final scope = ChatIconScope.maybeOf(context);
        Widget topicMark() {
          ChatTopic? topic;
          var waiting = false;
          if (settings.mode == ChatIconMode.hermes && scope != null) {
            topic = scope.store.topicFor(sessionId, title);
            final labeller = scope.labeller;
            if (topic == null && labeller != null) {
              labeller.request(sessionId, title);
              waiting = labeller.isPending(sessionId);
            }
          }
          topic ??= matchChatTopic(title);
          final style = chatMarkStyle(
            sessionId,
            mixedShapes: settings.mixedShapes,
          );
          if (topic != null) {
            return _withBadge(
              context,
              ShapeMark(
                style: style,
                label: title,
                icon: topic.icon,
                iconScale: 0.5,
                size: size,
                busy: busy,
                colors: colors,
                motion: motion,
              ),
            );
          }
          // No topic yet, or none fits: the shape holds a plain chat glyph,
          // never the title's letter. While Hermes is being asked it
          // breathes.
          final (_, ink) =
              colors ?? style.colors(Theme.of(context).colorScheme);
          return _withBadge(
            context,
            Stack(
              alignment: Alignment.center,
              children: [
                ShapeMark(
                  style: style,
                  label: '',
                  size: size,
                  busy: busy,
                  colors: colors,
                  motion: motion,
                ),
                ExcludeSemantics(
                  child: _BreathingGlyph(
                    key: chatMarkPlaceholderKey,
                    icon: chatMarkPlaceholderIcon,
                    size: size * 0.5,
                    color: ink,
                    breathing: waiting,
                  ),
                ),
              ],
            ),
          );
        }

        if (scope == null) return topicMark();
        return ListenableBuilder(
          listenable: Listenable.merge([scope.store, scope.store.waiting]),
          builder: (context, _) => topicMark(),
        );
      },
    );
  }

  Widget _withBadge(BuildContext context, Widget mark) {
    final badge = this.badge;
    if (badge == null) return mark;
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          mark,
          Positioned(
            right: -3,
            bottom: -3,
            child: ExcludeSemantics(
              child: Container(
                width: size * 0.42,
                height: size * 0.42,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.surface, width: 2),
                ),
                child: Icon(badge, size: size * 0.24, color: scheme.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [icon] at full strength, or fading between 55 % and full while
/// [breathing]. Holds still when animations are off.
class _BreathingGlyph extends StatefulWidget {
  const _BreathingGlyph({
    required this.icon,
    required this.size,
    required this.color,
    required this.breathing,
    super.key,
  });

  final IconData icon;
  final double size;
  final Color color;
  final bool breathing;

  @override
  State<_BreathingGlyph> createState() => _BreathingGlyphState();
}

class _BreathingGlyphState extends State<_BreathingGlyph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_BreathingGlyph oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final animate =
        widget.breathing && !MediaQuery.disableAnimationsOf(context);
    if (animate) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
    } else if (_breath.isAnimating || _breath.value != 1) {
      _breath
        ..stop()
        ..value = 1;
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _breath.drive(Tween<double>(begin: 0.55, end: 1)),
      child: Icon(widget.icon, size: widget.size, color: widget.color),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../expressive/spring_widgets.dart';
import '../expressive/springs.dart';
import '../theme/hermes_theme.dart';

/// What the chat header's scope pill says (openspec chat-header-scope-pill).
enum ChatScopePillKind {
  /// A quick chat (no project): a calm "Quick chat" tag.
  quickChat,

  /// Another chat with no project: the same calm tag, "Unassigned".
  unassigned,

  /// A chat bound to a project: the project as a tonal tag.
  project,

  /// The chat is being bound to the project: the project tag breathes.
  binding,
}

/// The project or "Quick chat" tag that leads line two of the chat header.
///
/// A small M3 tag (assist-chip look, compact): label medium on a fully
/// rounded container, from colour roles only: tonal (secondary container)
/// for a project, neutral for Quick chat. The label alone, no glyph, so the
/// tag stays as narrow as the text it replaced. While binding, the tag's
/// container
/// breathes (its fill fades and draws in a little, the label stays crisp);
/// under reduced motion it holds still. The tag adds no semantics of its own:
/// the title block announces it ("Binding to `project`").
class ChatScopePill extends StatefulWidget {
  const ChatScopePill({
    required this.kind,
    required this.label,
    this.maxLabelWidth = double.infinity,
    this.labelKey,
    super.key,
  });

  final ChatScopePillKind kind;
  final String label;

  /// The widest the label is drawn before it ellipsizes.
  final double maxLabelWidth;

  /// Key of the label text, for the title block's tests and layout.
  final Key? labelKey;

  // Deviation (no M3 chip this small; a 32dp chip would grow the app bar):
  // a compact tag one label line tall. Label medium, 8dp sides (the M3
  // chip's own leading padding), 1dp above and below so line two keeps the
  // header's 64dp bar; recorded in chat-header-scope-pill design.md.
  static const double horizontalPadding = HermesSpacing.sm;
  static const double verticalPadding = 1;

  /// One breath in or out. A loop the springs cannot express (they settle);
  /// recorded in design.md as a deviation, like the indeterminate loops.
  static const Duration breathHalfPeriod = Duration(milliseconds: 1400);

  /// The fill at the bottom of a breath: its opacity and scale.
  static const double breathFillOpacity = 0.55;
  static const double breathFillScale = 0.94;

  /// Width the tag adds around its label.
  static const double chromeWidth = horizontalPadding * 2;

  /// Height the tag adds around its label.
  static const double chromeHeight = verticalPadding * 2;

  static TextStyle? labelStyle(ThemeData theme) => theme.textTheme.labelMedium;

  /// The tag's fill and ink for [kind], from colour roles.
  static (Color fill, Color ink) colors(
    ColorScheme scheme,
    ChatScopePillKind kind,
  ) => switch (kind) {
    ChatScopePillKind.quickChat || ChatScopePillKind.unassigned => (
      scheme.surfaceContainerHighest,
      scheme.onSurfaceVariant,
    ),
    ChatScopePillKind.project || ChatScopePillKind.binding => (
      scheme.secondaryContainer,
      scheme.onSecondaryContainer,
    ),
  };

  static const pillKey = Key('chat-scope-pill');
  static const fillKey = Key('chat-scope-pill-fill');

  @override
  State<ChatScopePill> createState() => _ChatScopePillState();
}

class _ChatScopePillState extends State<ChatScopePill>
    with SingleTickerProviderStateMixin {
  /// 0 at rest (full fill), 1 at the bottom of a breath.
  late final AnimationController _breath = AnimationController.unbounded(
    vsync: this,
  );

  bool get _breathing =>
      widget.kind == ChatScopePillKind.binding &&
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(ChatScopePill oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (_breathing) {
      if (!_breath.isAnimating) _breathe();
      return;
    }
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _breath.value = 0;
    } else if (_breath.value != 0) {
      // Bound: the fill settles back from wherever the breath was, on the
      // effects spring (no overshoot for opacity).
      springTo(_breath, HermesSprings.effectsDefault, 0);
    }
  }

  Future<void> _breathe() async {
    var target = _breath.value >= 0.5 ? 0.0 : 1.0;
    while (mounted && _breathing) {
      try {
        await _breath
            .animateTo(
              target,
              duration: ChatScopePill.breathHalfPeriod,
              curve: Curves.easeInOutSine,
            )
            .orCancel;
      } on TickerCanceled {
        return;
      }
      target = 1 - target;
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (fill, ink) = ChatScopePill.colors(theme.colorScheme, widget.kind);
    final label = Text(
      widget.label,
      key: widget.labelKey,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      style: ChatScopePill.labelStyle(theme)?.copyWith(color: ink),
    );
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ChatScopePill.horizontalPadding,
        vertical: ChatScopePill.verticalPadding,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxLabelWidth),
        child: label,
      ),
    );
    const shape = BorderRadius.all(Radius.circular(HermesRadius.xxl));
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _breath,
            builder: (context, child) {
              final t = _breath.value.clamp(0.0, 1.0);
              return Opacity(
                opacity: 1 - (1 - ChatScopePill.breathFillOpacity) * t,
                child: Transform.scale(
                  scale: 1 - (1 - ChatScopePill.breathFillScale) * t,
                  child: child,
                ),
              );
            },
            child: DecoratedBox(
              key: ChatScopePill.fillKey,
              decoration: BoxDecoration(color: fill, borderRadius: shape),
            ),
          ),
        ),
        content,
      ],
    );
  }
}

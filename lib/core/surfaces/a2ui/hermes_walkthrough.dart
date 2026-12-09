import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../expressive/spring_widgets.dart' show springTo;
import '../../expressive/springs.dart';
import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'hermes_support.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The catalog's limits on walkthrough `frames` (catalog 1.1, design C3-D6).
abstract final class HermesFrameLimits {
  static const frames = 12;

  /// The opacity of a part the shown frame does not highlight: M3's
  /// disabled-content opacity (design.md, Material Expressive conformance).
  /// Deviation: dimmed text falls below 4.5:1 on purpose (design.md).
  static const dimmed = 0.38;
}

/// One step of a walkthrough: the ids it highlights and its note.
class HermesFrame {
  const HermesFrame(this.highlight, this.note);
  final Set<String> highlight;
  final String note;
}

/// The walkthrough frames of a `Diagram` or `Sequence`, at most
/// [HermesFrameLimits.frames]. An id not in [known] is left out; a frame
/// without a note is left out.
List<HermesFrame> hermesFrames(Object? raw, Set<String> known) => [
  for (final item in hermesObjects(raw, limit: HermesFrameLimits.frames))
    if ((hermesText(item['note']) ?? '').trim() case final note
        when note.isNotEmpty)
      HermesFrame({
        if (item['highlight'] case final List<Object?> ids)
          for (final id in ids)
            if (id is String && known.contains(id)) id,
      }, note),
];

/// How each part of a component is drawn at one moment of its walkthrough.
class HermesFrameFocus {
  const HermesFrameFocus._(this._from, this._to, this._t);

  /// No walkthrough: every part is drawn as usual.
  static const none = HermesFrameFocus._(null, null, 1);

  /// [frame], fully shown.
  HermesFrameFocus.at(HermesFrame frame) : this._(null, frame.highlight, 1);

  /// How highlighted each part was when the step began; a part not listed
  /// starts where it ends.
  final Map<String, double>? _from;

  /// The ids the frame being shown highlights; `null` without frames.
  final Set<String>? _to;

  /// How far the change to [_to] has gone, 0 to 1.
  final double _t;

  /// Whether a frame is shown: parts are highlighted or dimmed.
  bool get active => _to != null;

  /// How highlighted the part [id] is: 1 when the frame highlights it, 0
  /// when it dims it or there is no frame, in between while a step
  /// changes. A part without an id is never highlighted.
  double highlight(String? id) {
    final to = _to;
    if (to == null) return 0;
    final target = id != null && to.contains(id) ? 1.0 : 0.0;
    final from = _from?[id] ?? target;
    return from + (target - from) * _t;
  }

  /// The opacity of a part drawn with highlight [amount] (from
  /// [highlight]): whole when highlighted or without frames, dimmed when
  /// the frame passes it by.
  double opacityOf(double amount) => active
      ? HermesFrameLimits.dimmed + (1 - HermesFrameLimits.dimmed) * amount
      : 1;

  /// The opacity of the part [id].
  double opacity(String? id) => opacityOf(highlight(id));
}

/// A `Diagram` or `Sequence` with walkthrough frames: [builder] draws the
/// component, and a stepper under it shows the position ("2 / 5"),
/// previous and next, and the note (design C3-D6). The first frame shows
/// first. Stepping is local view state: it never sends a turn and never
/// moves on by itself. A step's highlight changes on an effects spring, at
/// once under reduced motion. Under reduced motion, and with a screen
/// reader, every note is also listed in order.
///
/// [builder] gets the focus as a listenable, so only the parts it wraps in
/// a [ListenableBuilder] are rebuilt while a highlight changes; [ids] are
/// every part a frame may name.
class HermesWalkthrough extends StatefulWidget {
  const HermesWalkthrough({
    required this.frames,
    required this.ids,
    required this.builder,
    super.key,
  });

  final List<HermesFrame> frames;
  final Set<String> ids;
  final Widget Function(
    BuildContext context,
    ValueListenable<HermesFrameFocus> focus,
  )
  builder;

  @override
  State<HermesWalkthrough> createState() => _HermesWalkthroughState();
}

class _HermesWalkthroughState extends State<HermesWalkthrough>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  Map<String, double>? _from;
  late final AnimationController _progress = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  late final _focus = _FocusListenable(this);

  int get _shown => _index.clamp(0, widget.frames.length - 1);

  HermesFrameFocus _focusNow() => widget.frames.isEmpty
      ? HermesFrameFocus.none
      : HermesFrameFocus._(
          _from,
          widget.frames[_shown].highlight,
          _progress.value.clamp(0.0, 1.0),
        );

  void _go(int index) {
    if (index < 0 || index >= widget.frames.length || index == _shown) return;
    final now = _focusNow();
    setState(() {
      _from = {for (final id in widget.ids) id: now.highlight(id)};
      _index = index;
    });
    if (hermesReducedMotion(context)) {
      _progress
        ..stop()
        ..value = 1;
    } else {
      _progress.value = 0;
      springTo(_progress, HermesSprings.effectsDefault, 1);
    }
  }

  @override
  void didUpdateWidget(HermesWalkthrough oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new revision with fewer frames: show the last one it has, at once.
    if (_index >= widget.frames.length) {
      _index = widget.frames.isEmpty ? 0 : widget.frames.length - 1;
      _from = null;
      _progress
        ..stop()
        ..value = 1;
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final drawing = widget.builder(context, _focus);
    if (widget.frames.isEmpty) return drawing;
    final listed =
        hermesReducedMotion(context) ||
        MediaQuery.accessibleNavigationOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        drawing,
        const SizedBox(height: HermesSpacing.sm),
        _Stepper(
          frames: widget.frames,
          index: _shown,
          onPrevious: () => _go(_shown - 1),
          onNext: () => _go(_shown + 1),
        ),
        if (listed) _NoteList(frames: widget.frames, index: _shown),
      ],
    );
  }
}

/// The walkthrough's focus as the parts read it: it notifies on each tick
/// of a highlight change, and its value is always the current one.
class _FocusListenable implements ValueListenable<HermesFrameFocus> {
  _FocusListenable(this._state);
  final _HermesWalkthroughState _state;

  @override
  HermesFrameFocus get value => _state._focusNow();

  @override
  void addListener(VoidCallback listener) =>
      _state._progress.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _state._progress.removeListener(listener);
}

/// Previous, the position, next, and the note under them. Its height is the
/// tallest note's, so a step never changes the card's height. With focus
/// inside it, the arrow keys step too.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.frames,
    required this.index,
    required this.onPrevious,
    required this.onNext,
  });

  final List<HermesFrame> frames;
  final int index;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final first = index == 0;
    final last = index == frames.length - 1;
    void previous() {
      if (!first) onPrevious();
    }

    void next() {
      if (!last) onNext();
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): rtl
            ? next
            : previous,
        const SingleActivator(LogicalKeyboardKey.arrowRight): rtl
            ? previous
            : next,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                key: const Key('surface-frames-previous'),
                tooltip: l10n.surface_frames_previous,
                icon: const Icon(HermesIcons.chevronLeft),
                onPressed: first ? null : onPrevious,
              ),
              // Announced when it changes: the position and the note.
              Semantics(
                container: true,
                liveRegion: true,
                label: l10n.surface_a11y_frames_step(
                  index + 1,
                  frames.length,
                  frames[index].note,
                ),
                child: ExcludeSemantics(
                  child: Text(
                    l10n.surface_frames_position(index + 1, frames.length),
                    key: const Key('surface-frames-position'),
                    style: theme.textTheme.labelMedium!.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const Key('surface-frames-next'),
                tooltip: l10n.surface_frames_next,
                icon: const Icon(HermesIcons.chevronRight),
                onPressed: last ? null : onNext,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: HermesSpacing.md,
              end: HermesSpacing.md,
              bottom: HermesSpacing.xs,
            ),
            child: ExcludeSemantics(
              child: IndexedStack(
                key: const Key('surface-frames-note'),
                index: index,
                children: [
                  for (final frame in frames)
                    Text(
                      frame.note,
                      style: theme.textTheme.bodySmall!.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Every note in order, numbered; the one shown is marked.
class _NoteList extends StatelessWidget {
  const _NoteList({required this.frames, required this.index});

  final List<HermesFrame> frames;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall!;
    return Padding(
      key: const Key('surface-frames-list'),
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.md,
        HermesSpacing.sm,
        HermesSpacing.md,
        HermesSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            container: true,
            header: true,
            child: Text(
              l10n.surface_frames_list,
              style: theme.textTheme.labelMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: HermesSpacing.xs),
          for (final (position, frame) in frames.indexed)
            Semantics(
              container: true,
              selected: position == index,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  l10n.surface_frames_list_item(position + 1, frame.note),
                  style: style.copyWith(
                    color: position == index
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                    fontWeight: position == index ? FontWeight.w600 : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

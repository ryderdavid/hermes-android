import 'package:flutter/material.dart';

import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import 'measure_size.dart';
import 'transcript_edge_fade.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

// Shared pieces of the floating composer (design: floating composer, mock
// v2). `ChatComposer` assembles them into the chat input; the thread view's
// steer / follow-up bar assembles the same ones, so both inputs share one
// card surface, field, control styling and overlay layout (hmy-3hi).

/// The floating card: detached [sideMargin] from the screen sides and
/// [bottomMargin] above the keyboard or system inset, with a [cardRadius]
/// corner, a tonal surface and a soft shadow.
///
/// [compact] is the one-row shape for very short viewports: tighter margins
/// and card padding. [maxHeight] caps the whole region (margins included).
/// Give the widget a key to find the full region; [cardKey] keys the card.
class FloatingComposerCard extends StatelessWidget {
  const FloatingComposerCard({
    required this.child,
    this.cardKey,
    this.maxHeight = double.infinity,
    this.compact = false,
    super.key,
  });

  final Widget child;
  final Key? cardKey;
  final double maxHeight;
  final bool compact;

  /// Distance from the screen's side edges to the card.
  static const double sideMargin = 12;

  /// Distance from the keyboard / bottom inset to the card.
  static const double bottomMargin = 12;

  /// Gap above the card, so the last message never touches it.
  static const double topMargin = 8;

  static const double cardRadius = 28;

  /// The card's boundary and shadow. Shared with Home's dock (composer pill
  /// and search button) so the two cannot drift apart.
  static BoxDecoration decorationFor(
    ColorScheme scheme, {
    BoxShape shape = BoxShape.rectangle,
  }) => BoxDecoration(
    color: scheme.surfaceContainerLow,
    shape: shape,
    borderRadius: shape == BoxShape.circle
        ? null
        : BorderRadius.circular(cardRadius),
    border: Border.all(
      color: scheme.outlineVariant.withValues(alpha: 0.35),
      width: 0.5,
    ),
    boxShadow: [
      BoxShadow(
        color: scheme.shadow.withValues(alpha: 0.06),
        blurRadius: 6,
        offset: const Offset(0, 2),
      ),
      BoxShadow(
        color: scheme.shadow.withValues(alpha: 0.10),
        blurRadius: 24,
        offset: const Offset(0, 10),
      ),
    ],
  );

  /// Padding between the card's edge and its content (regular shape).
  static const double cardPadding = 6;

  /// Visual size of the round controls; each keeps a 48dp touch target.
  static const double controlSize = 44;

  /// Minimum height of the text area.
  static const double fieldMinHeight = 52;

  /// Height the regular (two-tier) card needs: margins, card padding, the
  /// field and the controls row. Below this the composer goes compact.
  static const double regularMinHeight =
      topMargin + bottomMargin + 2 * cardPadding + fieldMinHeight + 48;

  /// The most the composer may take of [availableHeight] (the height the
  /// scaffold leaves for the transcript and composer together): enough to
  /// leave some transcript visible, but never less than its fixed controls.
  static double maxHeightFor(double availableHeight) {
    const minimumControlsHeight = 56.0;
    return availableHeight <= minimumControlsHeight
        ? availableHeight
        : (availableHeight * 0.85)
              .clamp(minimumControlsHeight, availableHeight)
              .toDouble();
  }

  /// Whether a composer capped at [maxHeight] must fold to one row.
  /// [extraHeight] is room content above the field needs of its own.
  static bool isCompact(double maxHeight, {double extraHeight = 0}) =>
      maxHeight < regularMinHeight + extraHeight;

  /// Bottom space the system navigation (3-button bar, gesture handle or
  /// large-screen taskbar) covers under a floating composer, reserved once
  /// by the card and painted opaque by [FloatingComposerLayer].
  ///
  /// [MediaQueryData.padding] is the navigation inset still visible above
  /// the keyboard: it shrinks to zero as the keyboard opens, so the card
  /// rides the keyboard without double spacing. Where the system reports a
  /// gesture area taller than the bar (some OEM taskbars), that excess is
  /// reserved too, scaled away with the padding as the keyboard opens.
  ///
  /// [systemBar] is the window's navigation bar height before any keyboard
  /// consumed it; a Scaffold body's [MediaQueryData.viewPadding] has already
  /// been reduced by the keyboard, so [navigationInsetOf] reads it from the
  /// [View].
  static double navigationInset(MediaQueryData media, {double? systemBar}) {
    final padding = media.padding.bottom;
    if (padding <= 0) return 0;
    var bar = systemBar ?? media.viewPadding.bottom;
    if (bar < padding) bar = padding;
    final excess = media.systemGestureInsets.bottom - bar;
    if (excess <= 0) return padding;
    return padding + excess * (padding / bar);
  }

  /// [navigationInset] for [context]'s media and window.
  static double navigationInsetOf(BuildContext context) {
    final view = View.maybeOf(context);
    return navigationInset(
      MediaQuery.of(context),
      systemBar: view == null
          ? null
          : view.viewPadding.bottom / view.devicePixelRatio,
    );
  }

  @override
  Widget build(BuildContext context) => FloatingComposerFrame(
    maxHeight: maxHeight,
    compact: compact,
    child: FloatingComposerSurface(
      surfaceKey: cardKey,
      padding: EdgeInsets.all(compact ? 2.0 : cardPadding),
      child: child,
    ),
  );
}

/// Where a floating composer sits: the card's side margins, the gap above
/// it and the bottom margin plus [FloatingComposerCard.navigationInsetOf].
/// The chat's [FloatingComposerCard] and Home's dock are both framed by it.
class FloatingComposerFrame extends StatelessWidget {
  const FloatingComposerFrame({
    required this.child,
    this.maxHeight = double.infinity,
    this.compact = false,
    super.key,
  });

  final Widget child;
  final double maxHeight;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final navigation = FloatingComposerCard.navigationInsetOf(context);
    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            FloatingComposerCard.sideMargin,
            compact ? 0 : FloatingComposerCard.topMargin,
            FloatingComposerCard.sideMargin,
            navigation + (compact ? 4 : FloatingComposerCard.bottomMargin),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// The composer's surface: colour, hairline outline, corner and shadow
/// ([FloatingComposerCard.decorationFor]), rounded or [circle]. With
/// [onTap] it is one tappable surface whose ripple keeps its shape.
class FloatingComposerSurface extends StatelessWidget {
  const FloatingComposerSurface({
    required this.child,
    this.circle = false,
    this.onTap,
    this.padding = EdgeInsets.zero,
    this.surfaceKey,
    super.key,
  });

  /// Key on the decorated surface itself.
  final Key? surfaceKey;
  final Widget child;
  final bool circle;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final decoration = FloatingComposerCard.decorationFor(
      scheme,
      shape: circle ? BoxShape.circle : BoxShape.rectangle,
    );
    Widget content = Padding(padding: padding, child: child);
    // A plain surface (the chat's card) draws nothing over its content.
    if (onTap == null && !circle) {
      return DecoratedBox(
        key: surfaceKey,
        decoration: decoration,
        child: content,
      );
    }
    if (onTap != null) content = InkWell(onTap: onTap, child: content);
    return DecoratedBox(
      key: surfaceKey,
      decoration: decoration,
      child: Material(
        type: MaterialType.transparency,
        shape: circle
            ? const CircleBorder()
            : const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(FloatingComposerCard.cardRadius),
                ),
              ),
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
}

/// The field and its controls inside a [FloatingComposerCard].
///
/// Regular: the field spans the card, with one row below holding [leading],
/// then [middle] (start-aligned, filling the gap), then [trailing]. Compact:
/// one bottom-aligned row of [leading], the field and [trailing].
///
/// Both shapes keep the field at the same place in the tree (first child of
/// the [slotKey] slot), so switching shapes when the keyboard opens never
/// rebuilds the TextField: focus, selection and its scroll position stay.
class ComposerFieldLayout extends StatelessWidget {
  const ComposerFieldLayout({
    required this.slotKey,
    required this.compact,
    required this.field,
    this.leading = const [],
    this.middle,
    this.trailing = const [],
    super.key,
  });

  final Key slotKey;
  final bool compact;
  final Widget field;
  final List<Widget> leading;
  final Widget? middle;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final slot = Expanded(
      key: slotKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [field, if (!compact) _controlsRow()],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: compact ? [...leading, slot, ...trailing] : [slot],
    );
  }

  /// Controls are 44dp inside 48dp targets, 2dp apart, which reads as a 6dp
  /// visual gap.
  Widget _controlsRow() {
    return Row(
      children: [
        ...leading,
        // 2dp padding inside a 48dp target + 4dp: a 6dp visual gap.
        if (leading.isNotEmpty) const SizedBox(width: 4),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: middle ?? const SizedBox.shrink(),
          ),
        ),
        ...trailing,
      ],
    );
  }
}

/// The borderless text area of a floating composer: 12dp inner padding,
/// [minHeight] minimum and the one-line text vertically centred in it.
///
/// [folded] is the idle one-row composer (chat-review-and-compose D7/D8):
/// the same TextField stays mounted, one line tall, under a one-line,
/// ellipsized preview of the draft (or [foldedHint] when empty). A tap goes
/// through the preview to the field, which takes focus; the cursor and
/// selection it had are put back, so the composer expands with the draft
/// exactly as it was left. Unfolded, the field renders as it always has.
class ComposerTextField extends StatefulWidget {
  const ComposerTextField({
    required this.textFieldKey,
    required this.controller,
    required this.hintText,
    required this.semanticsLabel,
    required this.availableHeight,
    this.enabled = true,
    this.minHeight = FloatingComposerCard.fieldMinHeight,
    this.maxLines = 5,
    this.focusNode,
    this.folded = false,
    this.foldedHint,
    super.key,
  });

  final Key textFieldKey;
  final TextEditingController controller;
  final String hintText;

  /// What a screen reader calls the field.
  final String semanticsLabel;

  /// Height the scaffold leaves for transcript and composer; the field
  /// grows to at most 30% of it (and never past 160dp).
  final double availableHeight;
  final bool enabled;
  final double minHeight;
  final int maxLines;

  /// The field's focus; the composer folds while it does not have focus.
  final FocusNode? focusNode;

  /// Show the folded one-line preview over the field.
  final bool folded;

  /// Preview text while folded with an empty draft; defaults to [hintText].
  final String? foldedHint;

  /// Key of the folded one-line preview.
  static const Key foldedPreviewKey = Key('composer-folded-preview');

  /// What the folded row shows for [text]: its first non-blank line, with
  /// an ellipsis when more lines follow; null for an empty draft.
  static String? foldedPreviewText(String text) {
    final lines = text
        .split('\n')
        .map((line) => line.trimRight())
        .where((line) => line.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) return null;
    return lines.length > 1 ? '${lines.first}…' : lines.first;
  }

  @override
  State<ComposerTextField> createState() => _ComposerTextFieldState();
}

class _ComposerTextFieldState extends State<ComposerTextField> {
  /// The selection when a tap on the folded field began; the tap would
  /// otherwise move the cursor to where the finger landed.
  TextSelection? _selectionBeforeTap;

  void _onPointerDown(PointerDownEvent event) {
    _selectionBeforeTap = widget.folded ? widget.controller.selection : null;
  }

  void _onTap() {
    final selection = _selectionBeforeTap;
    _selectionBeforeTap = null;
    if (selection == null || !selection.isValid) return;
    if (selection.end > widget.controller.text.length) return;
    widget.controller.selection = selection;
  }

  @override
  Widget build(BuildContext context) {
    final folded = widget.folded;
    // The preview sits in the same Stack slot in both states, so folding
    // never rebuilds the TextField: its draft, cursor and selection stay.
    return Stack(
      children: [
        Opacity(
          opacity: folded ? 0 : 1,
          // The field keeps speaking for itself to a screen reader.
          alwaysIncludeSemantics: true,
          child: Listener(
            onPointerDown: _onPointerDown,
            child: _buildField(context),
          ),
        ),
        if (folded)
          Positioned.fill(
            key: ComposerTextField.foldedPreviewKey,
            // Taps reach the field below; the field is the accessible node.
            child: IgnorePointer(
              child: ExcludeSemantics(child: _buildPreview(context)),
            ),
          ),
      ],
    );
  }

  Widget _buildPreview(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final draft = ComposerTextField.foldedPreviewText(controller.text);
        final color = draft == null
            ? scheme.onSurfaceVariant
            : scheme.onSurface.withValues(alpha: widget.enabled ? 1 : 0.38);
        // A painted mirror of the field, not a second copy of the draft:
        // a bare RichText, so finders for the draft's text find the field.
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: RichText(
              text: TextSpan(
                text: draft ?? widget.foldedHint ?? widget.hintText,
                style: DefaultTextStyle.of(
                  context,
                ).style.merge(theme.textTheme.bodyLarge).copyWith(color: color),
              ),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }

  /// Height of the folded field: [ComposerTextField.minHeight], or one line
  /// of text with the field's vertical padding when larger text needs more.
  double _foldedHeight(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    final line = MediaQuery.textScalerOf(
      context,
    ).scale((style?.fontSize ?? 16) * (style?.height ?? 1.5));
    return line + 20 > widget.minHeight ? line + 20 : widget.minHeight;
  }

  Widget _buildField(BuildContext context) {
    const noBorder = InputBorder.none;
    final folded = widget.folded;
    // Folded, the field keeps its line limit (so typed or dictated line
    // breaks are never filtered out) and is only held to one line's height
    // under the preview.
    final minHeight = folded ? _foldedHeight(context) : widget.minHeight;
    final maxHeight = folded
        ? minHeight
        : (widget.availableHeight * 0.30).clamp(minHeight, 160.0);
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: MergeSemantics(
        child: Semantics(
          label: widget.semanticsLabel,
          textField: true,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: minHeight,
              maxHeight: maxHeight,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              heightFactor: 1,
              child: TextField(
                key: widget.textFieldKey,
                controller: widget.controller,
                focusNode: widget.focusNode,
                onTap: _onTap,
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  filled: false,
                  border: noBorder,
                  enabledBorder: noBorder,
                  focusedBorder: noBorder,
                  disabledBorder: noBorder,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  isDense: true,
                ),
                minLines: 1,
                maxLines: widget.maxLines,
                textCapitalization: TextCapitalization.sentences,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                enabled: widget.enabled,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The 44dp control style shared by the composer's round buttons, inside a
/// padded 48dp touch target.
ButtonStyle composerControlStyle({
  Color? background,
  Color? foreground,
  OutlinedBorder? shape,
}) => IconButton.styleFrom(
  backgroundColor: background,
  foregroundColor: foreground,
  fixedSize: const Size.square(FloatingComposerCard.controlSize),
  minimumSize: const Size.square(FloatingComposerCard.controlSize),
  maximumSize: const Size.square(FloatingComposerCard.controlSize),
  padding: EdgeInsets.zero,
  tapTargetSize: MaterialTapTargetSize.padded,
  shape: shape,
);

/// A secondary round composer control (attach, stop a thread): a tonal
/// surface button that reads as one labelled, tappable node to
/// accessibility services.
class ComposerIconButton extends StatelessWidget {
  const ComposerIconButton({
    required this.icon,
    required this.onPressed,
    required this.semanticsLabel,
    required this.tooltip,
    this.buttonKey,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticsLabel;
  final String tooltip;

  /// Key for the inner [IconButton].
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: semanticsLabel,
      button: true,
      enabled: onPressed != null,
      excludeSemantics: true,
      onTap: onPressed,
      child: IconButton.filledTonal(
        key: buttonKey,
        icon: Icon(icon),
        onPressed: onPressed,
        tooltip: tooltip,
        style: composerControlStyle(
          background: scheme.surfaceContainerHigh,
          foreground: scheme.onSurface,
        ),
      ),
    );
  }
}

/// The composer's primary action: a round Send that springs to a rounded
/// square Stop while [streaming], so the change of meaning shows in the
/// shape as well as the icon.
///
/// Send looks disabled until [textController] holds text (or
/// [hasExtraContent]) and [onSend] is set; a null [onSend] disables it.
class ComposerSendButton extends StatelessWidget {
  const ComposerSendButton({
    required this.textController,
    required this.onSend,
    this.streaming = false,
    this.onStop,
    this.hasExtraContent = false,
    this.sendLabel,
    this.sendTooltip,
    this.buttonKey,
    super.key,
  });

  final TextEditingController textController;
  final VoidCallback? onSend;
  final bool streaming;
  final VoidCallback? onStop;

  /// Content besides the text (attachments) that makes Send look enabled.
  final bool hasExtraContent;

  /// Screen-reader label of Send; defaults to "Send message".
  final String? sendLabel;

  /// Tooltip of Send; defaults to "Send".
  final String? sendTooltip;

  /// Key for the Send [IconButton].
  final Key? buttonKey;

  static const double _controlSize = FloatingComposerCard.controlSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SpringValueBuilder(
      value: streaming ? 14 : _controlSize / 2,
      spring: HermesSprings.spatialFast,
      builder: (context, radius, _) {
        final shape = RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            radius.clamp(0, _controlSize / 2),
          ),
        );
        return Semantics(
          label: streaming
              ? context.l10n.stop_response
              : sendLabel ?? context.l10n.send_message,
          button: true,
          enabled: streaming || onSend != null,
          excludeSemantics: true,
          // excludeSemantics drops the inner IconButton's tap action, so the
          // merged node must re-declare it: without it the button reports as
          // a non-clickable button to Android accessibility services
          // (TalkBack, voice keyboards pressing Send via ACTION_CLICK).
          onTap: streaming ? onStop : onSend,
          child: streaming
              ? IconButton.filled(
                  icon: const Icon(HermesIcons.stopFill),
                  onPressed: onStop,
                  tooltip: context.l10n.stop_response,
                  style: composerControlStyle(shape: shape),
                )
              : ListenableBuilder(
                  listenable: textController,
                  builder: (context, _) {
                    final hasContent =
                        textController.text.trim().isNotEmpty ||
                        hasExtraContent;
                    final looksEnabled = onSend != null && hasContent;
                    return IconButton.filled(
                      key: buttonKey,
                      icon: const Icon(HermesIcons.sendFill),
                      onPressed: onSend,
                      tooltip: sendTooltip ?? context.l10n.send,
                      style: looksEnabled
                          ? composerControlStyle(shape: shape)
                          : composerControlStyle(
                              shape: shape,
                              background: scheme.surfaceContainerHighest,
                              foreground: scheme.onSurface.withValues(
                                alpha: 0.38,
                              ),
                            ),
                    );
                  },
                ),
        );
      },
    );
  }
}

/// Whether [notification] is the start of the owner's own drag of the
/// transcript itself: a vertical drag on the outermost list (depth zero,
/// including a drag that starts on message text). A focused composer gives
/// up its focus on it and folds, like a tap on the transcript
/// (chat-review-and-compose D7/D8).
///
/// Programmatic movement (end alignment, streaming follow, Go to end,
/// keyboard insets) starts without drag details, and a table, diagram or
/// code block scrolling inside a card reports a deeper depth, so neither
/// counts.
bool isTranscriptDragStart(ScrollNotification notification) =>
    notification is ScrollStartNotification &&
    notification.depth == 0 &&
    notification.dragDetails != null &&
    notification.metrics.axis == Axis.vertical;

/// The composer layer of a screen whose transcript scrolls under a floating
/// composer: pinned to the bottom of a [Stack], reporting its height through
/// [onSizeChanged] so the transcript can pad its end by it and the last
/// row scrolls clear of the card.
///
/// Behind the composer it paints the navigation backdrop: the app surface,
/// fully opaque over the system navigation inset
/// ([FloatingComposerCard.navigationInset]), fading to transparent over
/// [navigationFadeHeight] above it. Transcript text scrolling past the card
/// therefore never shows behind the Android buttons, gesture handle or
/// taskbar. The backdrop takes no pointers or semantics, adds no layout
/// space, and sits below the card's top, so the last message is unmasked
/// once scrolled clear. With the keyboard open the inset is zero and
/// nothing is painted over the keyboard.
///
/// Key it (and every other layer of the Stack): a conditional sibling layer
/// shifting into an unkeyed composer's slot would rebuild the composer and
/// drop the field's focus and keyboard.
class FloatingComposerLayer extends StatelessWidget {
  const FloatingComposerLayer({
    required this.onSizeChanged,
    required this.child,
    this.band = false,
    this.scrollController,
    super.key,
  });

  final ValueChanged<Size> onSizeChanged;
  final Widget child;

  /// Paints one solid band of the app surface behind the whole overlay,
  /// from its top (a threads pill or tray, else the card) down to the
  /// bottom edge, so transcript text never shows between the pill and the
  /// card or around the card; above the band the transcript fades out over
  /// [bandFadeHeight] (canvas artboard 31, the chat).
  final bool band;

  /// The transcript's scroll position: the fade above the [band] clears as
  /// the transcript reaches its end, so the last row is never masked.
  final ScrollController? scrollController;

  /// How far above the band the transcript fades out.
  static const double bandFadeHeight = 32;

  /// Key of the solid band behind the composer overlay.
  static const Key bandKey = Key('floating-composer-band');

  /// Key of the fade above the band.
  static const Key bandFadeKey = Key('floating-composer-band-fade');

  /// Height of the transparent-to-opaque ramp above the navigation inset:
  /// the gap below the card plus a little behind its rounded bottom.
  /// Shared with the chat header's mirrored fade.
  static const double navigationFadeHeight =
      TranscriptEdgeFade.defaultFadeExtent;

  /// Key of the painted navigation backdrop.
  static const Key navigationBackdropKey = Key(
    'floating-composer-navigation-backdrop',
  );

  @override
  Widget build(BuildContext context) {
    final inset = FloatingComposerCard.navigationInsetOf(context);
    final surface = Theme.of(context).scaffoldBackgroundColor.withAlpha(255);
    final height = inset > 0 ? inset + navigationFadeHeight : 0.0;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: height,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: inset > 0
                    ? TranscriptEdgeFade(
                        key: navigationBackdropKey,
                        edge: TranscriptEdge.bottom,
                        color: surface,
                        solidExtent: inset,
                        fadeExtent: navigationFadeHeight,
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
          if (band) ...[
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: ColoredBox(key: bandKey, color: surface),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: -bandFadeHeight,
              height: bandFadeHeight,
              child: _BandFade(controller: scrollController, color: surface),
            ),
          ],
          MeasureSize(onChange: onSizeChanged, child: child),
        ],
      ),
    );
  }
}

/// The ramp above the composer band: full while transcript remains below
/// the viewport, gone at the transcript's end.
class _BandFade extends StatefulWidget {
  const _BandFade({required this.controller, required this.color});

  final ScrollController? controller;
  final Color color;

  @override
  State<_BandFade> createState() => _BandFadeState();
}

class _BandFadeState extends State<_BandFade> {
  bool _waiting = false;
  int _rechecks = 0;

  /// The transcript attaches after this layer first builds, and attaching
  /// does not notify: look again once the frame is laid out, a couple of
  /// times at most, so a transcript that is not shown (the canvas drawer)
  /// never keeps frames coming. The next scroll notifies anyway.
  void _recheck() {
    if (_waiting || _rechecks >= 2) return;
    _rechecks++;
    _waiting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _waiting = false;
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget fade(double opacity) => TranscriptEdgeFade(
      key: FloatingComposerLayer.bandFadeKey,
      edge: TranscriptEdge.bottom,
      color: widget.color,
      fadeExtent: FloatingComposerLayer.bandFadeHeight,
      opacity: opacity,
    );
    final controller = widget.controller;
    if (controller == null) return fade(1);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.hasClients ||
            controller.positions.length != 1 ||
            !controller.position.hasContentDimensions) {
          _recheck();
          return fade(0);
        }
        _rechecks = 0;
        final after = controller.position.extentAfter;
        return fade(
          (after / FloatingComposerLayer.bandFadeHeight).clamp(0.0, 1.0),
        );
      },
    );
  }
}

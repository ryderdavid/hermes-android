import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart' show kPressTimeout, kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';

/// Hold-to-copy for the user's own message bubbles (hmy-35tl).
///
/// Wrap one bubble in a [MessageCopyTarget] and its painted surface in a
/// [MessageCopySurface]. Anything inside the target can open the copy pill
/// with `MessageCopyTarget.maybeOf(context)?.open()`, typically from a long
/// press anywhere on the bubble.
///
/// While open, the bubble lifts (a slight spring scale, a soft shadow and
/// corners 2dp rounder), the rest of the screen dims behind a light scrim,
/// and ONE tonal Copy pill floats at the bubble's top right (below it when
/// there is no room above). Tapping Copy copies [text] exactly, morphs the
/// pill to a primary "Copied" with a check, then the pill dissolves and the
/// bubble settles. A pointer down anywhere outside the pill, a scroll, Back
/// or Esc dismisses it without copying; opening another bubble closes the
/// first. Reduced motion drops the springs and scaling.
///
/// The approved design is `docs/mockups/user-bubble-copy-v1.html`.
class MessageCopyTarget extends StatefulWidget {
  const MessageCopyTarget({super.key, required this.text, required this.child});

  /// Copied verbatim (markdown included) when the user taps Copy.
  final String text;
  final Widget child;

  /// The floating Copy pill.
  static const Key pillKey = Key('message-copy-pill');

  /// The scrim that dims the rest of the screen while the pill is open.
  static const Key scrimKey = Key('message-copy-scrim');

  /// The controller of the enclosing target, if any.
  static MessageCopyController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_MessageCopyScope>()?.controller;

  @override
  State<MessageCopyTarget> createState() => _MessageCopyTargetState();
}

/// Opens or dismisses one bubble's copy pill.
abstract class MessageCopyController {
  /// Lifts the bubble and shows the Copy pill.
  void open();

  /// Dismisses the pill without copying.
  void dismiss();

  /// Whether the pill is showing (or animating away).
  bool get isOpen;
}

class _MessageCopyScope extends InheritedWidget {
  const _MessageCopyScope({required this.controller, required super.child});

  final _MessageCopyTargetState controller;

  @override
  bool updateShouldNotify(_MessageCopyScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Bubble lift on open (CSS `scale(1.025)` in the mock).
const double _kLiftScale = 1.025;

/// Bubble press-in while held (CSS `scale(.985)`).
const double _kPressScale = 0.985;

/// How much rounder the lifted bubble's corners get.
const double _kLiftCornerGrowth = 2;

/// The rest of the screen keeps this much of its contrast while open.
const double _kDimmedOpacity = 0.34;

/// Gap between the bubble and the pill.
const double _kPillGap = 10;
const double _kPillHeight = 48;

/// The pill's spring entry starts this small.
const double _kPillStartScale = 0.55;

const Duration _kOpenDuration = Duration(milliseconds: 360);
const Duration _kCloseDuration = Duration(milliseconds: 220);
const Duration _kPressDuration = Duration(milliseconds: 180);
const Duration _kCopiedDuration = Duration(milliseconds: 220);
const Duration _kCopiedHold = Duration(milliseconds: 950);
const Duration _kCopiedHoldReduced = Duration(milliseconds: 700);

/// The mock's `cubic-bezier(.34,1.56,.64,1)` spring.
const Curve _kSpring = Cubic(0.34, 1.56, 0.64, 1);

class _MessageCopyTargetState extends State<MessageCopyTarget>
    with TickerProviderStateMixin
    implements MessageCopyController {
  /// Only one bubble's pill is open at a time.
  static _MessageCopyTargetState? _active;

  final LayerLink _link = LayerLink();
  final GlobalKey _anchorKey = GlobalKey();

  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: _kPressDuration,
  );
  late final AnimationController _lift = AnimationController(
    vsync: this,
    duration: _kOpenDuration,
    reverseDuration: _kCloseDuration,
  );
  late final AnimationController _copied = AnimationController(
    vsync: this,
    duration: _kCopiedDuration,
  );

  OverlayEntry? _entry;

  /// The resting shape of the [MessageCopySurface], for the scrim cut-out.
  BorderRadius _surfaceRadius = BorderRadius.zero;
  bool _closing = false;
  bool _above = true;
  bool _reducedMotion = false;
  Timer? _pressTimer;
  Timer? _copiedTimer;
  Offset? _downPosition;
  ScrollPosition? _scrollPosition;
  _DismissOnBack? _popEntry;
  ModalRoute<Object?>? _route;

  @override
  bool get isOpen => _entry != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _removeEntry(rebuild: false);
    _pressTimer?.cancel();
    _press.dispose();
    _lift.dispose();
    _copied.dispose();
    super.dispose();
  }

  // ── press-in ────────────────────────────────────────────────────────────

  void _handlePointerDown(PointerDownEvent event) {
    if (isOpen) return;
    _downPosition = event.position;
    _pressTimer?.cancel();
    // A short delay, so a fling that starts on a bubble does not flash it.
    _pressTimer = Timer(kPressTimeout, () {
      if (mounted && !_reducedMotion) _press.forward();
    });
  }

  void _handlePointerMove(PointerMoveEvent event) {
    final down = _downPosition;
    if (down == null || (event.position - down).distance <= kTouchSlop) return;
    _releasePress();
  }

  void _releasePress() {
    _downPosition = null;
    _pressTimer?.cancel();
    _pressTimer = null;
    // Also when the press-in has started but not ticked yet.
    if (_press.isAnimating || _press.value != 0) _press.reverse();
  }

  // ── open / dismiss ──────────────────────────────────────────────────────

  @override
  void open() {
    if (!mounted || isOpen) return;
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    final active = _active;
    if (active != null && active != this) active._removeEntry();
    _active = this;
    _releasePress();
    _reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _above = _roomAbove();
    _closing = false;
    _copied.value = 0;
    _lift.duration = _reducedMotion ? Duration.zero : _kOpenDuration;
    _lift.reverseDuration = _reducedMotion ? Duration.zero : _kCloseDuration;
    _copied.duration = _reducedMotion ? Duration.zero : _kCopiedDuration;

    _entry = OverlayEntry(builder: _buildOverlay);
    overlay.insert(_entry!);
    _lift.forward(from: 0);

    _scrollPosition = Scrollable.maybeOf(context)?.position;
    _scrollPosition?.addListener(dismiss);
    _route = ModalRoute.of(context);
    _popEntry = _DismissOnBack(dismiss);
    _route?.registerPopEntry(_popEntry!);
    HardwareKeyboard.instance.addHandler(_handleKey);
    unawaited(HapticFeedback.selectionClick());
    setState(() {});
  }

  /// Whether the pill fits above the bubble, clear of the header.
  bool _roomAbove() {
    final box = _anchorKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return true;
    final top = box.localToGlobal(Offset.zero).dy;
    var limit = MediaQuery.paddingOf(context).top + kToolbarHeight;
    final viewport = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (viewport is RenderBox && viewport.hasSize) {
      final viewportTop = viewport.localToGlobal(Offset.zero).dy;
      if (viewportTop > limit) limit = viewportTop;
    }
    return top - _kPillGap - _kPillHeight >= limit;
  }

  @override
  void dismiss() {
    if (!isOpen || _closing) return;
    _closing = true;
    _copiedTimer?.cancel();
    _detachListeners();
    _entry?.markNeedsBuild();
    _lift.reverse().whenCompleteOrCancel(() {
      if (_closing) _removeEntry();
    });
  }

  void _detachListeners() {
    _scrollPosition?.removeListener(dismiss);
    _scrollPosition = null;
    final popEntry = _popEntry;
    final route = _route;
    if (popEntry != null) {
      // Back may be iterating the route's pop entries right now.
      scheduleMicrotask(() {
        if (route != null && route.isActive) route.unregisterPopEntry(popEntry);
        popEntry.dispose();
      });
    }
    _popEntry = null;
    _route = null;
    HardwareKeyboard.instance.removeHandler(_handleKey);
  }

  /// Takes the pill down immediately (another bubble opened, or teardown).
  void _removeEntry({bool rebuild = true}) {
    _copiedTimer?.cancel();
    _copiedTimer = null;
    _detachListeners();
    final entry = _entry;
    _entry = null;
    _closing = false;
    if (entry != null) {
      entry.remove();
      entry.dispose();
    }
    if (identical(_active, this)) _active = null;
    if (_lift.value != 0) _lift.value = 0;
    _copied.value = 0;
    if (rebuild && mounted) setState(() {});
  }

  bool _handleKey(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape &&
        isOpen) {
      dismiss();
      return true;
    }
    return false;
  }

  Future<void> _copy() async {
    if (!isOpen || _closing || _copied.value != 0) return;
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted || !isOpen || _closing) return;
    unawaited(HapticFeedback.lightImpact());
    unawaited(_copied.forward());
    _entry?.markNeedsBuild();
    _copiedTimer = Timer(
      _reducedMotion ? _kCopiedHoldReduced : _kCopiedHold,
      dismiss,
    );
  }

  // ── overlay ─────────────────────────────────────────────────────────────

  /// The bubble's resting rect in [overlayBox] coordinates.
  Rect? _anchorRect(RenderBox overlayBox) {
    final box = _anchorKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return null;
    final origin = box.localToGlobal(Offset.zero, ancestor: overlayBox);
    return origin & box.size;
  }

  Widget _buildOverlay(BuildContext overlayContext) {
    final scheme = Theme.of(context).colorScheme;
    final radius = _surfaceRadius;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final liftCurve = CurvedAnimation(
      parent: _lift,
      curve: _reducedMotion ? Curves.linear : _kSpring,
      reverseCurve: Curves.easeInCubic,
    );
    return IgnorePointer(
      ignoring: _closing,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Any pointer down outside the pill dismisses it. The scrim only
          // listens, so the same touch still scrolls or taps underneath.
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => dismiss(),
              child: IgnorePointer(
                child: Builder(
                  builder: (scrimContext) => CustomPaint(
                    key: MessageCopyTarget.scrimKey,
                    painter: _LiftScrimPainter(
                      lift: _lift,
                      liftCurve: liftCurve,
                      anchorRect: () {
                        final overlayBox =
                            scrimContext.findRenderObject() as RenderBox?;
                        return overlayBox == null || !overlayBox.hasSize
                            ? null
                            : _anchorRect(overlayBox);
                      },
                      borderRadius: radius,
                      scale: _reducedMotion ? 1 : _kLiftScale,
                      scrimColor: scheme.surface.withValues(
                        alpha: 1 - _kDimmedOpacity,
                      ),
                      shadows: _liftShadows(scheme, dark: dark),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: CompositedTransformFollower(
              link: _link,
              showWhenUnlinked: false,
              targetAnchor: _above ? Alignment.topRight : Alignment.bottomRight,
              followerAnchor: _above
                  ? Alignment.bottomRight
                  : Alignment.topRight,
              offset: Offset(0, _above ? -_kPillGap : _kPillGap),
              child: _CopyPill(
                key: MessageCopyTarget.pillKey,
                entrance: liftCurve,
                copied: _copied,
                reducedMotion: _reducedMotion,
                alignment: _above ? Alignment.bottomRight : Alignment.topRight,
                shadows: _liftShadows(scheme, dark: dark),
                onPressed: () => unawaited(_copy()),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      _MessageCopyScope(controller: this, child: widget.child);
}

/// The soft two-layer shadow the mock gives the lifted bubble and the pill.
List<BoxShadow> _liftShadows(ColorScheme scheme, {required bool dark}) => [
  BoxShadow(
    color: scheme.shadow.withValues(alpha: dark ? 0.5 : 0.18),
    offset: const Offset(0, 1),
    blurRadius: 2,
  ),
  BoxShadow(
    color: scheme.shadow.withValues(alpha: dark ? 0.55 : 0.18),
    offset: Offset(0, dark ? 8 : 6),
    blurRadius: dark ? 22 : 18,
  ),
];

/// The painted bubble of a [MessageCopyTarget]: background, press-in,
/// lift and the anchor the pill follows. Without an enclosing target it is
/// a plain [DecoratedBox].
class MessageCopySurface extends StatelessWidget {
  const MessageCopySurface({
    super.key,
    required this.color,
    required this.borderRadius,
    required this.child,
  });

  final Color color;
  final BorderRadius borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final target = context
        .getInheritedWidgetOfExactType<_MessageCopyScope>()
        ?.controller;
    final resting = DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: borderRadius),
      child: child,
    );
    if (target == null) return resting;
    target._surfaceRadius = borderRadius;
    final grown = BorderRadius.only(
      topLeft: borderRadius.topLeft + const Radius.circular(_kLiftCornerGrowth),
      topRight:
          borderRadius.topRight + const Radius.circular(_kLiftCornerGrowth),
      bottomLeft:
          borderRadius.bottomLeft + const Radius.circular(_kLiftCornerGrowth),
      bottomRight:
          borderRadius.bottomRight + const Radius.circular(_kLiftCornerGrowth),
    );
    final lift = CurvedAnimation(
      parent: target._lift,
      curve: target._reducedMotion ? Curves.linear : _kSpring,
      reverseCurve: Curves.easeInCubic,
    );
    final press = CurvedAnimation(parent: target._press, curve: Curves.easeOut);
    return Listener(
      onPointerDown: target._handlePointerDown,
      onPointerMove: target._handlePointerMove,
      onPointerUp: (_) => target._releasePress(),
      onPointerCancel: (_) => target._releasePress(),
      child: CompositedTransformTarget(
        key: target._anchorKey,
        link: target._link,
        child: AnimatedBuilder(
          animation: Listenable.merge([lift, press]),
          child: child,
          builder: (context, child) {
            final t = lift.value;
            final scale = target._reducedMotion
                ? 1.0
                : (1 - (1 - _kPressScale) * press.value) *
                      (1 + (_kLiftScale - 1) * t);
            final radius = t == 0
                ? borderRadius
                : BorderRadius.lerp(borderRadius, grown, t.clamp(0, 1))!;
            return Transform.scale(
              scale: scale,
              child: DecoratedBox(
                decoration: BoxDecoration(color: color, borderRadius: radius),
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Dims everything but the lifted bubble, and draws its soft shadow.
class _LiftScrimPainter extends CustomPainter {
  _LiftScrimPainter({
    required this.lift,
    required this.liftCurve,
    required this.anchorRect,
    required this.borderRadius,
    required this.scale,
    required this.scrimColor,
    required this.shadows,
  }) : super(repaint: lift);

  final Animation<double> lift;
  final Animation<double> liftCurve;
  final Rect? Function() anchorRect;
  final BorderRadius borderRadius;
  final double scale;
  final Color scrimColor;
  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    final fade = lift.value.clamp(0.0, 1.0);
    if (fade == 0) return;
    final full = Offset.zero & size;
    final rect = anchorRect();
    if (rect == null) {
      canvas.drawRect(full, Paint()..color = _faded(scrimColor, fade));
      return;
    }
    final t = liftCurve.value;
    final s = 1 + (scale - 1) * t;
    final lifted = Rect.fromCenter(
      center: rect.center,
      width: rect.width * s,
      height: rect.height * s,
    );
    final growth = Radius.circular(_kLiftCornerGrowth * t.clamp(0.0, 1.0));
    final rrect = RRect.fromRectAndCorners(
      lifted,
      topLeft: (borderRadius.topLeft + growth) * s,
      topRight: (borderRadius.topRight + growth) * s,
      bottomLeft: (borderRadius.bottomLeft + growth) * s,
      bottomRight: (borderRadius.bottomRight + growth) * s,
    );
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(full)
      ..addRRect(rrect);
    canvas.drawPath(outside, Paint()..color = _faded(scrimColor, fade));
    canvas.save();
    canvas.clipPath(outside);
    for (final shadow in shadows) {
      final paint = shadow.toPaint()..color = _faded(shadow.color, fade);
      canvas.drawRRect(
        rrect.shift(shadow.offset).inflate(shadow.spreadRadius),
        paint,
      );
    }
    canvas.restore();
  }

  static Color _faded(Color color, double fade) =>
      color.withValues(alpha: color.a * fade);

  @override
  bool shouldRepaint(_LiftScrimPainter oldDelegate) =>
      oldDelegate.lift != lift ||
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.scale != scale ||
      oldDelegate.scrimColor != scrimColor;
}

/// The one floating action: a 48dp tonal stadium reading Copy, which turns
/// primary with a check and "Copied" once tapped.
class _CopyPill extends StatelessWidget {
  const _CopyPill({
    super.key,
    required this.entrance,
    required this.copied,
    required this.reducedMotion,
    required this.alignment,
    required this.shadows,
    required this.onPressed,
  });

  final Animation<double> entrance;
  final Animation<double> copied;
  final bool reducedMotion;
  final Alignment alignment;
  final List<BoxShadow> shadows;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final labelStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      height: 1,
    );
    final iconSwap = CurvedAnimation(
      parent: copied,
      curve: reducedMotion ? Curves.linear : _kSpring,
    );
    return AnimatedBuilder(
      animation: Listenable.merge([entrance, copied]),
      builder: (context, _) {
        final e = entrance.value;
        final c = copied.value.clamp(0.0, 1.0);
        final swap = iconSwap.value;
        final background = Color.lerp(
          scheme.surfaceContainerHighest,
          scheme.primary,
          c,
        )!;
        final foreground = Color.lerp(scheme.onSurface, scheme.onPrimary, c)!;
        final iconColor = Color.lerp(scheme.primary, scheme.onPrimary, c)!;
        final done = c >= 0.5;
        final pill = Semantics(
          button: !done,
          liveRegion: true,
          label: done ? l10n.copied : l10n.copy_message,
          excludeSemantics: true,
          onTap: done ? null : onPressed,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: background,
              shadows: shadows,
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: done ? null : onPressed,
                child: SizedBox(
                  height: _kPillHeight,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 14,
                      end: 20,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox.square(
                          dimension: 22,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Opacity(
                                opacity: 1 - c,
                                child: Transform.rotate(
                                  angle: -0.52 * swap,
                                  child: Transform.scale(
                                    scale: 1 - 0.6 * swap,
                                    child: Icon(
                                      Icons.content_copy_rounded,
                                      size: 22,
                                      color: iconColor,
                                    ),
                                  ),
                                ),
                              ),
                              Opacity(
                                opacity: c,
                                child: Transform.rotate(
                                  angle: 0.52 * (1 - swap),
                                  child: Transform.scale(
                                    scale: 0.4 + 0.6 * swap,
                                    child: Icon(
                                      Icons.check_rounded,
                                      size: 22,
                                      color: iconColor,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Both labels lay out, so the pill keeps one width.
                        Stack(
                          alignment: AlignmentDirectional.centerStart,
                          children: [
                            Opacity(
                              opacity: 1 - c,
                              child: Transform.translate(
                                offset: Offset(0, -6 * c),
                                child: Text(
                                  l10n.copy,
                                  style: labelStyle?.copyWith(
                                    color: foreground,
                                  ),
                                ),
                              ),
                            ),
                            Opacity(
                              opacity: c,
                              child: Transform.translate(
                                offset: Offset(0, 6 * (1 - c)),
                                child: Text(
                                  l10n.copied,
                                  style: labelStyle?.copyWith(
                                    color: foreground,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        if (reducedMotion) return Opacity(opacity: e.clamp(0, 1), child: pill);
        return Opacity(
          opacity: (e * 2).clamp(0.0, 1.0),
          child: Transform.scale(
            alignment: alignment,
            scale: _kPillStartScale + (1 - _kPillStartScale) * e,
            child: pill,
          ),
        );
      },
    );
  }
}

/// Holds Back while the pill is open: the first Back dismisses it.
class _DismissOnBack extends PopEntry<Object?> {
  _DismissOnBack(this.onBack);

  final VoidCallback onBack;
  final ValueNotifier<bool> _canPop = ValueNotifier<bool>(false);

  @override
  ValueListenable<bool> get canPopNotifier => _canPop;

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {
    if (!didPop) onBack();
  }

  void dispose() => _canPop.dispose();
}

/// Copies [text] for a screen reader's "Copy message" action and says so.
Future<void> copyMessageForAccessibility(
  BuildContext context,
  String text,
) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  final view = View.maybeOf(context);
  if (view == null) return;
  await SemanticsService.sendAnnouncement(
    view,
    context.l10n.copied,
    Directionality.maybeOf(context) ?? TextDirection.ltr,
  );
}

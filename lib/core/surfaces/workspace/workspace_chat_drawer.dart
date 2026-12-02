import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../expressive/shapes.dart';
import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';

/// Where the bottom drawer rests (openspec `android-canvas-chat-drawer`,
/// design D4).
enum ChatDrawerState { collapsed, peek, expanded }

/// The open state of the chat drawer beside a canvas, kept by the chat
/// screen so a fold or unfold keeps it, and the reply status its handle
/// shows.
class WorkspaceChatDrawerController extends ChangeNotifier {
  ChatDrawerState _bottom = ChatDrawerState.collapsed;
  bool _trailingOpen = true;
  bool? _trailing;
  bool _peekAvailable = true;
  bool _pending = false;
  int _unread = 0;
  int _cue = 0;

  /// Where the bottom drawer rests.
  ChatDrawerState get bottom => _bottom;

  /// Whether the trailing drawer is shown (rather than its collapsed card).
  bool get trailingOpen => _trailingOpen;

  /// The drawer is the trailing one (unfolded), not the bottom one.
  bool get trailing => _trailing ?? false;

  /// The transcript is on screen: peek, expanded, or the trailing drawer.
  bool get isOpen =>
      trailing ? _trailingOpen : _bottom != ChatDrawerState.collapsed;

  /// A reply is awaited.
  bool get pending => _pending;

  /// Replies that came and have not been seen in the drawer.
  int get unread => _unread;

  /// Bumped once per reply arrival that was not on screen: the handle
  /// plays its one cue when this changes.
  int get cueSerial => _cue;

  /// A useful peek fits above the composer (design D4).
  bool get peekAvailable => _peekAvailable;

  void setStatus({required bool pending, required int unread}) {
    if (pending == _pending && unread == _unread) return;
    _pending = pending;
    _unread = unread;
    notifyListeners();
  }

  /// A reply arrived that is not on screen.
  void cueArrival() {
    _cue++;
    notifyListeners();
  }

  /// Opens the drawer: collapsed → peek (expanded when no peek fits), the
  /// trailing card → the trailing drawer. An open drawer keeps its state.
  void open() {
    if (trailing) {
      _setTrailing(true);
    } else if (_bottom == ChatDrawerState.collapsed) {
      _setBottom(
        _peekAvailable ? ChatDrawerState.peek : ChatDrawerState.expanded,
      );
    }
  }

  void collapse() {
    if (trailing) {
      _setTrailing(false);
    } else {
      _setBottom(ChatDrawerState.collapsed);
    }
  }

  /// The handle's tap.
  void toggle() => isOpen ? collapse() : open();

  /// The chevron: peek ↔ expanded at the bottom, show or hide trailing.
  void toggleExpanded() {
    if (trailing) {
      _setTrailing(!_trailingOpen);
      return;
    }
    _setBottom(
      _bottom == ChatDrawerState.expanded
          ? (_peekAvailable ? ChatDrawerState.peek : ChatDrawerState.collapsed)
          : ChatDrawerState.expanded,
    );
  }

  /// Where a drag released the bottom drawer.
  void settle(ChatDrawerState state) {
    if (state == ChatDrawerState.peek && !_peekAvailable) {
      state = ChatDrawerState.expanded;
    }
    _setBottom(state);
  }

  void _setBottom(ChatDrawerState state) {
    if (state == _bottom) return;
    _bottom = state;
    notifyListeners();
  }

  void _setTrailing(bool open) {
    if (open == _trailingOpen) return;
    _trailingOpen = open;
    notifyListeners();
  }

  /// The layout chose the bottom or the trailing drawer. On a change the
  /// open state carries over: a collapsed drawer stays collapsed, an open
  /// one opens to peek or to the trailing drawer. Does not notify: called
  /// during layout.
  void syncPosture({required bool trailing, required bool peekAvailable}) {
    _peekAvailable = peekAvailable;
    final was = _trailing;
    _trailing = trailing;
    if (was == null || was == trailing) return;
    if (trailing) {
      _trailingOpen = _bottom != ChatDrawerState.collapsed;
    } else {
      _bottom = _trailingOpen
          ? ChatDrawerState.peek
          : ChatDrawerState.collapsed;
    }
  }
}

/// Where the trailing drawer goes, in physical coordinates of the drawer's
/// box.
@immutable
class TrailingPlacement {
  const TrailingPlacement({
    required this.left,
    required this.width,
    required this.hinge,
  });

  final double left;
  final double width;

  /// The drawer fills the region after a separating hinge.
  final bool hinge;

  @override
  bool operator ==(Object other) =>
      other is TrailingPlacement &&
      other.left == left &&
      other.width == width &&
      other.hinge == hinge;

  @override
  int get hashCode => Object.hash(left, width, hinge);
}

/// Geometry rules of the drawer (design D4, D5). Pure, for tests.
abstract final class ChatDrawerGeometry {
  static const double trailingMinWindow = 600;
  static const double minTrailingWidth = 320;
  static const double minCanvasWidth = 280;
  static const double peekFraction = 0.34;
  static const double minPeek = 120;

  /// The strip of canvas the expanded bottom drawer leaves above it.
  static const double canvasStrip = 56;

  /// The collapsed trailing card's margin from the edges.
  static const double cardMargin = 8;
  static const double maxCardWidth = 372;

  /// Whether [feature] splits the window into two regions.
  static bool separates(DisplayFeature feature) {
    if (feature.bounds.width <= 0 && feature.type == DisplayFeatureType.fold) {
      return feature.state == DisplayFeatureState.postureHalfOpened;
    }
    if (feature.type == DisplayFeatureType.hinge) return true;
    return feature.type == DisplayFeatureType.fold &&
        feature.state == DisplayFeatureState.postureHalfOpened;
  }

  /// The trailing drawer's place in a [size] box at [origin] in the
  /// window, or `null` when the bottom drawer is used instead.
  static TrailingPlacement? trailing({
    required Size size,
    required List<DisplayFeature> features,
    required TextDirection direction,
    Offset origin = Offset.zero,
  }) {
    final width = size.width;
    if (width < trailingMinWindow) return null;
    final ltr = direction == TextDirection.ltr;
    for (final feature in features) {
      final bounds = feature.bounds.shift(-origin);
      final vertical = bounds.height >= bounds.width;
      if (!vertical || !separates(feature)) continue;
      if (bounds.right <= 0 || bounds.left >= width) continue;
      final regionLeft = ltr ? bounds.right : 0.0;
      final regionWidth = ltr ? width - bounds.right : bounds.left;
      if (regionWidth < minTrailingWidth) return null;
      return TrailingPlacement(
        left: regionLeft,
        width: regionWidth,
        hinge: true,
      );
    }
    final drawer = width >= 840
        ? (width * 0.4).clamp(360.0, 480.0)
        : (width * 0.44).clamp(minTrailingWidth, 400.0);
    if (width - drawer < minCanvasWidth) return null;
    return TrailingPlacement(
      left: ltr ? width - drawer : 0,
      width: drawer,
      hinge: false,
    );
  }

  /// The peek height for a body of [height] with [available] room above
  /// the composer, or `null` when no useful peek fits: a short window, or
  /// text so large that a peek would show only a line or two.
  static double? peek({
    required double height,
    required double available,
    double textScale = 1,
  }) {
    final peek = math.min(height * peekFraction, available);
    return peek < minPeek * textScale.clamp(1.0, 3.0) ? null : peek;
  }
}

/// What the drawer and the overlay cover of the canvas, for the page.
class WorkspaceCoveredScope
    extends InheritedNotifier<ValueNotifier<EdgeInsets>> {
  const WorkspaceCoveredScope({
    required ValueNotifier<EdgeInsets> covered,
    required super.child,
    super.key,
  }) : super(notifier: covered);

  /// The covered insets in the drawer's box (physical left and right), or
  /// `null` outside a drawer.
  static ValueListenable<EdgeInsets>? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<WorkspaceCoveredScope>()
      ?.notifier;
}

/// The chat beside an open canvas: the canvas laid out once at full size,
/// and over it a drawer with a handle, the chat's own transcript and its
/// composer (openspec `android-canvas-chat-drawer`).
///
/// At the bottom (cover screen) the drawer is collapsed, peek or expanded;
/// at the trailing edge (unfolded, about 600dp and wider) it is open or a
/// collapsed card. Nothing the drawer does changes the canvas's size.
class WorkspaceChatDrawer extends StatefulWidget {
  const WorkspaceChatDrawer({
    required this.controller,
    required this.canvas,
    required this.transcript,
    required this.composer,
    this.preview = '',
    super.key,
  });

  final WorkspaceChatDrawerController controller;
  final Widget canvas;

  /// The chat's transcript. Always mounted, at zero height while collapsed,
  /// so its scroll position and state stay.
  final Widget transcript;

  /// The selection chip and the composer.
  final Widget composer;

  /// The last message, for the handle when nothing is awaited or unread.
  final String preview;

  @override
  State<WorkspaceChatDrawer> createState() => _WorkspaceChatDrawerState();
}

class _WorkspaceChatDrawerState extends State<WorkspaceChatDrawer>
    with TickerProviderStateMixin {
  // 0 = collapsed, 1 = peek, 2 = expanded.
  late final AnimationController _bottom = AnimationController(
    vsync: this,
    lowerBound: 0,
    upperBound: 2,
    value: _positionOf(widget.controller.bottom),
  );

  // 0 = the collapsed card, 1 = the open trailing drawer.
  late final AnimationController _trailing = AnimationController(
    vsync: this,
    value: widget.controller.trailingOpen ? 1 : 0,
  );

  final ValueNotifier<EdgeInsets> _covered = ValueNotifier(EdgeInsets.zero);
  final _DrawerMetrics _metrics = _DrawerMetrics();
  final GlobalKey _transcriptSlot = GlobalKey(debugLabel: 'drawer-transcript');
  final GlobalKey _composerSlot = GlobalKey(debugLabel: 'drawer-composer');
  final GlobalKey _handleSlot = GlobalKey(debugLabel: 'drawer-handle');

  double? _dragHeight;
  double _dragStart = 0;

  static double _positionOf(ChatDrawerState state) => switch (state) {
    ChatDrawerState.collapsed => 0,
    ChatDrawerState.peek => 1,
    ChatDrawerState.expanded => 2,
  };

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onController);
  }

  @override
  void didUpdateWidget(WorkspaceChatDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onController);
      widget.controller.addListener(_onController);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onController);
    _bottom.dispose();
    _trailing.dispose();
    _covered.dispose();
    super.dispose();
  }

  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  void _onController() {
    if (!mounted) return;
    final controller = widget.controller;
    final bottomTarget = _positionOf(controller.bottom);
    final trailingTarget = controller.trailingOpen ? 1.0 : 0.0;
    if (_reduced) {
      _bottom.value = bottomTarget;
      _trailing.value = trailingTarget;
    } else {
      if (_bottom.value != bottomTarget && _dragHeight == null) {
        _bottom.animateTo(
          bottomTarget,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      }
      if (_trailing.value != trailingTarget) {
        _trailing.animateTo(
          trailingTarget,
          duration: HermesMotion.emphasized,
          curve: Curves.easeOutCubic,
        );
      }
    }
    setState(() {});
  }

  void _onDragStart(DragStartDetails details) {
    if (widget.controller.trailing) return;
    _bottom.stop();
    _dragStart = _metrics.transcriptHeight;
    _dragHeight = _dragStart;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final start = _dragHeight;
    if (start == null) return;
    setState(() {
      _dragHeight = (start - details.delta.dy).clamp(0.0, _metrics.max);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final height = _dragHeight;
    if (height == null) return;
    final velocity = details.velocity.pixelsPerSecond.dy / 1000; // px/ms
    final peek = _metrics.peek;
    final max = _metrics.max;
    ChatDrawerState target;
    if (velocity > 0.45) {
      target = peek != null && height > peek + 8
          ? ChatDrawerState.peek
          : ChatDrawerState.collapsed;
    } else if (velocity < -0.45) {
      target = peek != null && height < peek - 8
          ? ChatDrawerState.peek
          : ChatDrawerState.expanded;
    } else {
      final points = <ChatDrawerState, double>{
        ChatDrawerState.collapsed: 0,
        ChatDrawerState.peek: ?peek,
        ChatDrawerState.expanded: max,
      };
      target = points.entries
          .reduce(
            (a, b) =>
                (b.value - height).abs() < (a.value - height).abs() ? b : a,
          )
          .key;
    }
    // Continue from where the finger left the sheet.
    _bottom.value = _metrics.positionFor(height);
    _dragHeight = null;
    final controller = widget.controller;
    if (target == controller.bottom) {
      _onController();
    } else {
      controller.settle(target);
    }
  }

  void _publish(EdgeInsets covered) {
    if (covered == _covered.value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _covered.value = covered;
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final direction = Directionality.of(context);
    final controller = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final placement = ChatDrawerGeometry.trailing(
          size: size,
          features: media.displayFeatures,
          direction: direction,
        );
        final trailing = placement != null;
        final keyboard = media.viewInsets.bottom;
        final bottomPadding = math.max(keyboard, media.padding.bottom);
        final open = controller.isOpen || _dragHeight != null;
        return Stack(
          key: const Key('canvas-chat-drawer'),
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              key: const ValueKey<String>('canvas-chat-drawer-canvas'),
              child: WorkspaceCoveredScope(
                covered: _covered,
                child: widget.canvas,
              ),
            ),
            Positioned.fill(
              key: const ValueKey<String>('canvas-chat-drawer-sheet'),
              child: AnimatedBuilder(
                animation: Listenable.merge([_bottom, _trailing]),
                builder: (context, _) => CustomMultiChildLayout(
                  delegate: _DrawerLayout(
                    placement: placement,
                    position: _bottom.value,
                    dragHeight: _dragHeight,
                    trailingOpen: _trailing.value,
                    keyboard: keyboard,
                    bottomPadding: bottomPadding,
                    textScale: media.textScaler.scale(1),
                    metrics: _metrics,
                    onLaidOut: (metrics) {
                      controller.syncPosture(
                        trailing: trailing,
                        peekAvailable: metrics.peek != null,
                      );
                      _publish(metrics.covered);
                    },
                  ),
                  children: [
                    LayoutId(
                      id: _Slot.background,
                      child: _SheetBackground(
                        trailing: trailing,
                        open: trailing ? _trailing.value > 0.5 : true,
                        scheme: scheme,
                      ),
                    ),
                    LayoutId(
                      id: _Slot.handle,
                      child: KeyedSubtree(
                        key: _handleSlot,
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onVerticalDragStart: trailing ? null : _onDragStart,
                          onVerticalDragUpdate: trailing ? null : _onDragUpdate,
                          onVerticalDragEnd: trailing ? null : _onDragEnd,
                          child: _ChatHandle(
                            controller: controller,
                            trailing: trailing,
                            trailingOpen: trailing && _trailing.value > 0.5,
                            preview: widget.preview,
                          ),
                        ),
                      ),
                    ),
                    LayoutId(
                      id: _Slot.transcript,
                      child: KeyedSubtree(
                        key: _transcriptSlot,
                        child: ClipRect(
                          child: IgnorePointer(
                            ignoring: !open,
                            child: ExcludeSemantics(
                              excluding: !open,
                              child: Material(
                                type: MaterialType.transparency,
                                child: widget.transcript,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    LayoutId(
                      id: _Slot.composer,
                      child: KeyedSubtree(
                        key: _composerSlot,
                        child: Material(
                          type: MaterialType.transparency,
                          child: widget.composer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

enum _Slot { background, handle, transcript, composer }

/// The last layout's numbers, for drag snapping (design D4).
class _DrawerMetrics {
  double transcriptHeight = 0;
  double? peek;
  double max = 0;
  EdgeInsets covered = EdgeInsets.zero;

  /// The animation position (0…2) that shows [height] of transcript.
  double positionFor(double height) {
    final peek = this.peek;
    if (peek == null || peek <= 0) {
      return max <= 0 ? 0 : 2 * (height / max).clamp(0.0, 1.0);
    }
    if (height <= peek) return height / peek;
    final span = max - peek;
    return span <= 0 ? 2 : 1 + ((height - peek) / span).clamp(0.0, 1.0);
  }
}

class _DrawerLayout extends MultiChildLayoutDelegate {
  _DrawerLayout({
    required this.placement,
    required this.position,
    required this.dragHeight,
    required this.trailingOpen,
    required this.keyboard,
    required this.bottomPadding,
    required this.textScale,
    required this.metrics,
    required this.onLaidOut,
  });

  final double textScale;
  final TrailingPlacement? placement;
  final double position;
  final double? dragHeight;
  final double trailingOpen;
  final double keyboard;
  final double bottomPadding;
  final _DrawerMetrics metrics;
  final ValueChanged<_DrawerMetrics> onLaidOut;

  @override
  void performLayout(Size size) {
    final placement = this.placement;
    if (placement == null) {
      _layoutBottom(size);
    } else {
      _layoutTrailing(size, placement);
    }
    onLaidOut(metrics);
  }

  void _layoutBottom(Size size) {
    final width = size.width;
    final handle = layoutChild(
      _Slot.handle,
      BoxConstraints.tightFor(width: width),
    );
    final composerBox = layoutChild(
      _Slot.composer,
      BoxConstraints(maxWidth: width, minWidth: width, maxHeight: size.height),
    );
    final available = math.max(
      0.0,
      size.height -
          keyboard -
          ChatDrawerGeometry.canvasStrip -
          handle.height -
          composerBox.height -
          (bottomPadding - keyboard),
    );
    final peek = ChatDrawerGeometry.peek(
      height: size.height,
      available: available,
      textScale: textScale,
    );
    final drag = dragHeight;
    final double height;
    if (drag != null) {
      height = drag.clamp(0.0, available);
    } else if (position <= 1) {
      height = (peek ?? available) * position;
    } else {
      final from = peek ?? available;
      height = from + (available - from) * (position - 1);
    }
    layoutChild(
      _Slot.transcript,
      BoxConstraints.tightFor(width: width, height: height),
    );
    final composerTop = size.height - bottomPadding - composerBox.height;
    final transcriptTop = composerTop - height;
    final handleTop = transcriptTop - handle.height;
    positionChild(_Slot.composer, Offset(0, composerTop));
    positionChild(_Slot.transcript, Offset(0, transcriptTop));
    positionChild(_Slot.handle, Offset(0, handleTop));
    final backgroundBottom = size.height - keyboard;
    layoutChild(
      _Slot.background,
      BoxConstraints.tightFor(
        width: width,
        height: math.max(0.0, backgroundBottom - handleTop),
      ),
    );
    positionChild(_Slot.background, Offset(0, handleTop));
    metrics
      ..transcriptHeight = height
      ..peek = peek
      ..max = available
      ..covered = EdgeInsets.only(bottom: size.height - handleTop);
  }

  void _layoutTrailing(Size size, TrailingPlacement placement) {
    final t = trailingOpen.clamp(0.0, 1.0);
    final openWidth = placement.width;
    final cardWidth = math.min(
      openWidth - 2 * ChatDrawerGeometry.cardMargin,
      ChatDrawerGeometry.maxCardWidth,
    );
    final width = cardWidth + (openWidth - cardWidth) * t;
    final rightAligned = placement.left + placement.width >= size.width - 0.5;
    final margin = ChatDrawerGeometry.cardMargin * (1 - t);
    final left = rightAligned
        ? placement.left + placement.width - width - margin
        : placement.left + margin;
    final handle = layoutChild(
      _Slot.handle,
      BoxConstraints.tightFor(width: width),
    );
    final composerBox = layoutChild(
      _Slot.composer,
      BoxConstraints(minWidth: width, maxWidth: width, maxHeight: size.height),
    );
    final bottom = size.height - bottomPadding - margin;
    final composerTop = bottom - composerBox.height;
    final fullTop = 0.0;
    final openTranscript = math.max(0.0, composerTop - fullTop - handle.height);
    final transcriptHeight = openTranscript * t;
    final transcriptTop = composerTop - transcriptHeight;
    final handleTop = transcriptTop - handle.height;
    layoutChild(
      _Slot.transcript,
      BoxConstraints.tightFor(width: width, height: transcriptHeight),
    );
    positionChild(_Slot.composer, Offset(left, composerTop));
    positionChild(_Slot.transcript, Offset(left, transcriptTop));
    positionChild(_Slot.handle, Offset(left, handleTop));
    final backgroundBottom = t >= 1 ? size.height - keyboard : bottom;
    layoutChild(
      _Slot.background,
      BoxConstraints.tightFor(
        width: width,
        height: math.max(0.0, backgroundBottom - handleTop),
      ),
    );
    positionChild(_Slot.background, Offset(left, handleTop));
    final coveredSide = t >= 0.5
        ? openWidth
        : cardWidth + 2 * ChatDrawerGeometry.cardMargin;
    metrics
      ..transcriptHeight = transcriptHeight
      ..peek = null
      ..max = openTranscript
      ..covered = rightAligned
          ? EdgeInsets.only(right: coveredSide, bottom: keyboard)
          : EdgeInsets.only(left: coveredSide, bottom: keyboard);
  }

  @override
  bool shouldRelayout(_DrawerLayout oldDelegate) =>
      oldDelegate.placement != placement ||
      oldDelegate.position != position ||
      oldDelegate.dragHeight != dragHeight ||
      oldDelegate.trailingOpen != trailingOpen ||
      oldDelegate.keyboard != keyboard ||
      oldDelegate.textScale != textScale ||
      oldDelegate.bottomPadding != bottomPadding;
}

/// The drawer's tonal surface. It takes the touches that land on it, so the
/// canvas under it gets none.
class _SheetBackground extends StatelessWidget {
  const _SheetBackground({
    required this.trailing,
    required this.open,
    required this.scheme,
  });

  final bool trailing;
  final bool open;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final BoxDecoration decoration;
    if (!trailing) {
      decoration = BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(HermesRadius.xlPlus),
        ),
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      );
    } else if (open) {
      decoration = BoxDecoration(
        color: scheme.surface,
        border: BorderDirectional(
          start: BorderSide(color: scheme.outlineVariant),
        ),
      );
    } else {
      decoration = BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(HermesRadius.xlPlus),
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      );
    }
    return GestureDetector(
      key: const Key('canvas-chat-drawer-surface'),
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      child: DecoratedBox(decoration: decoration),
    );
  }
}

/// The handle: one button that opens or collapses the chat, with the reply
/// status, and a separate chevron (design D4, D10).
class _ChatHandle extends StatefulWidget {
  const _ChatHandle({
    required this.controller,
    required this.trailing,
    required this.trailingOpen,
    required this.preview,
  });

  final WorkspaceChatDrawerController controller;
  final bool trailing;
  final bool trailingOpen;
  final String preview;

  @override
  State<_ChatHandle> createState() => _ChatHandleState();
}

class _ChatHandleState extends State<_ChatHandle>
    with TickerProviderStateMixin {
  // One morph of the waiting mark into the dot, and one pulse of the
  // handle's surface: never repeated.
  late final AnimationController _arrive = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
    value: 1,
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: 1,
  );
  late int _cue = widget.controller.cueSerial;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onController);
  }

  @override
  void didUpdateWidget(_ChatHandle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onController);
      widget.controller.addListener(_onController);
      _cue = widget.controller.cueSerial;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onController);
    _arrive.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _onController() {
    if (!mounted) return;
    final serial = widget.controller.cueSerial;
    if (serial != _cue) {
      _cue = serial;
      if (!MediaQuery.disableAnimationsOf(context)) {
        _arrive.forward(from: 0);
        _pulse.forward(from: 0);
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final controller = widget.controller;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final pending = controller.pending;
    final unread = controller.unread;
    final trailing = widget.trailing;
    final open = trailing ? widget.trailingOpen : controller.isOpen;

    final String status;
    final String semanticStatus;
    if (pending) {
      status = l10n.canvas_chat_waiting;
      semanticStatus = l10n.canvas_chat_waiting_semantics;
    } else if (unread > 0) {
      status = l10n.canvas_chat_new_replies(unread);
      semanticStatus = l10n.canvas_chat_unread_semantics(unread);
    } else {
      status = widget.preview.replaceAll(RegExp(r'\s+'), ' ').trim();
      semanticStatus = l10n.canvas_chat_no_unread;
    }
    final action = trailing
        ? (open ? l10n.canvas_chat_hide : l10n.canvas_chat_show)
        : (open ? l10n.canvas_chat_collapse : l10n.canvas_chat_open);

    final Widget mark;
    if (pending) {
      mark = reduced
          ? CustomPaint(
              painter: ExpressiveMorphPainter(
                progress: 0,
                color: scheme.primary,
              ),
            )
          : const _PendingMark();
    } else if (unread > 0) {
      mark = AnimatedBuilder(
        animation: _arrive,
        builder: (context, _) {
          final t = Curves.easeOutCubic.transform(_arrive.value);
          final size = 18 - 9 * t;
          return Center(
            child: t >= 1
                ? Container(
                    key: const Key('canvas-chat-unread-dot'),
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                  )
                : SizedBox.square(
                    dimension: size,
                    child: CustomPaint(
                      painter: ExpressiveMorphPainter(
                        progress: t,
                        color: scheme.primary,
                      ),
                    ),
                  ),
          );
        },
      );
    } else {
      mark = const SizedBox.shrink();
    }

    final showsMark = pending || unread > 0;
    final statusStyle = unread > 0 && !pending
        ? theme.textTheme.bodyMedium?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w600,
          )
        : theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);

    final body = Row(
      children: [
        if (showsMark) ...[
          SizedBox.square(
            key: const Key('canvas-chat-mark'),
            dimension: 24,
            child: mark,
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.canvas_chat_title,
                style: theme.textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (status.isNotEmpty)
                Text(
                  status,
                  key: const Key('canvas-chat-status'),
                  style: statusStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        if (unread > 0)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: HermesSpacing.sm),
            child: Container(
              key: const Key('canvas-chat-count'),
              constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                '$unread',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );

    final IconData chevron;
    final String chevronLabel;
    if (trailing) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final towardsEnd = open != rtl;
      chevron = towardsEnd ? Icons.chevron_right : Icons.chevron_left;
      chevronLabel = open ? l10n.canvas_chat_hide : l10n.canvas_chat_show;
    } else {
      final expanded = controller.bottom == ChatDrawerState.expanded;
      chevron = expanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up;
      chevronLabel = expanded
          ? l10n.canvas_chat_show_less
          : l10n.canvas_chat_expand;
    }

    final minHeight = trailing && open ? 64.0 : 56.0;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        if (reduced || _pulse.value >= 1) return child!;
        return ColoredBox(
          key: const Key('canvas-chat-arrival-pulse'),
          color: scheme.primary.withValues(alpha: 0.30 * (1 - _pulse.value)),
          child: child,
        );
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Stack(
          children: [
            if (!trailing)
              Positioned(
                top: 7,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 32,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.only(top: trailing ? 0 : 10),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      key: const Key('canvas-chat-handle'),
                      container: true,
                      button: true,
                      expanded: open,
                      label: l10n.canvas_chat_handle_semantics(
                        semanticStatus,
                        action,
                      ),
                      excludeSemantics: true,
                      onTap: controller.toggle,
                      child: InkWell(
                        onTap: controller.toggle,
                        borderRadius: const BorderRadius.horizontal(
                          left: Radius.circular(HermesRadius.xlPlus),
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 20,
                              end: 4,
                              top: 4,
                              bottom: 4,
                            ),
                            child: body,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 4),
                    child: IconButton(
                      key: const Key('canvas-chat-expand'),
                      icon: Icon(chevron),
                      tooltip: chevronLabel,
                      onPressed: controller.toggleExpanded,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing && open)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: scheme.outlineVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The waiting mark: the Expressive shape morphing in place.
class _PendingMark extends StatefulWidget {
  const _PendingMark();

  @override
  State<_PendingMark> createState() => _PendingMarkState();
}

class _PendingMarkState extends State<_PendingMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: ExpressiveMorphPainter(
            progress: _controller.value,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// A "New" line above the first unread reply when the drawer opens.
class CanvasChatNewDivider extends StatelessWidget {
  const CanvasChatNewDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final line = Expanded(
      child: Divider(
        height: 1,
        thickness: 1,
        color: scheme.primary.withValues(alpha: 0.5),
      ),
    );
    return Padding(
      key: const Key('canvas-chat-new-divider'),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Semantics(
        container: true,
        label: context.l10n.canvas_chat_new_divider,
        excludeSemantics: true,
        child: Row(
          children: [
            line,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                context.l10n.canvas_chat_new_divider,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            line,
          ],
        ),
      ),
    );
  }
}

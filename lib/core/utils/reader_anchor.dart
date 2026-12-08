import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A scroll controller for a transcript whose rows grow while they are read
/// (openspec transcript-placement-and-streaming P6).
///
/// Flutter has no scroll anchoring: when a row above the reader grows (a
/// card streams in, a poster or a size hint resolves its height), every row
/// below it moves down. While [holdReader] says so, this controller's
/// position keeps the line being read where it is, in the same layout pass,
/// so not one frame shows it displaced.
///
/// The line being read is the first row that starts in view and kept its
/// height; failing that, the first row in view that kept its height; failing
/// that, the first row in view. Content growing above it extends upward,
/// below it downward, except that a row whose top was in view is never
/// pushed out over the top of the view: a card wholly on screen grows
/// upward only until its top meets the top of the view, then downward.
/// When the list's width changes (fold, unfold,
/// rotation), every row reflows: the row at the top of the view keeps the
/// same part of it at the top.
///
/// A row is matched with itself across layouts by its render object, and
/// only while it keeps its index: when rows are added or removed above the
/// reader, [ListView]'s owner puts the reader back by row identity instead.
class ReaderAnchorScrollController extends ScrollController {
  ReaderAnchorScrollController({
    required this.holdReader,
    super.initialScrollOffset,
    super.keepScrollOffset,
    super.debugLabel,
  });

  /// Whether the line being read is held. Asked during layout; it reads
  /// state and changes nothing. While the transcript follows its end it
  /// returns false, and the end is followed instead.
  final bool Function() holdReader;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _ReaderAnchorPosition(
    holdReader: holdReader,
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
    debugLabel: debugLabel,
  );
}

/// Where a row was laid out: its index, its offset in the list and, when
/// the next row is laid out too, its extent.
class _Placed {
  const _Placed(this.index, this.offset, this.extent);

  final int index;
  final double offset;
  final double? extent;
}

class _ReaderAnchorPosition extends ScrollPositionWithSingleContext {
  _ReaderAnchorPosition({
    required this.holdReader,
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  final bool Function() holdReader;

  RenderSliverMultiBoxAdaptor? _sliver;

  /// The rows as last laid out, by render object.
  Map<RenderBox, _Placed> _placed = {};
  double? _crossAxisExtent;

  /// Corrections the viewport applied since [_placed] was taken (a list
  /// that found its first row at the wrong offset moves every row, and the
  /// scroll offset with them).
  double _corrected = 0;

  @override
  void correctBy(double correction) {
    _corrected += correction;
    super.correctBy(correction);
  }

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    final shift = _readerShift();
    if (shift != null) {
      final target = (pixels + shift).clamp(minScrollExtent, maxScrollExtent);
      if ((target - pixels).abs() > 0.01) {
        // Not counted in [_corrected]: [_placed] is already where the rows
        // are now. The viewport lays out again at the new offset.
        super.correctBy(target - pixels);
        return false;
      }
    }
    return super.applyContentDimensions(minScrollExtent, maxScrollExtent);
  }

  /// How far the view must move to keep the line being read in place, or
  /// null. Records this layout for the next one either way.
  double? _readerShift() {
    final sliver = _transcriptSliver();
    if (sliver == null || sliver.geometry == null) {
      _placed = {};
      _crossAxisExtent = null;
      _corrected = 0;
      return null;
    }
    final constraints = sliver.constraints;
    final now = <RenderBox, _Placed>{};
    RenderBox? previous;
    var child = sliver.firstChild;
    while (child != null) {
      final data = child.parentData! as SliverMultiBoxAdaptorParentData;
      final index = data.index;
      final offset = data.layoutOffset;
      if (index != null && offset != null) {
        // A row's extent is where the next one starts: its size may not be
        // read from here, outside the list's own layout.
        final before = previous == null ? null : now[previous];
        if (previous != null && before != null && before.index + 1 == index) {
          now[previous] = _Placed(
            before.index,
            before.offset,
            offset - before.offset,
          );
        }
        now[child] = _Placed(index, offset, null);
        previous = child;
      }
      child = sliver.childAfter(child);
    }
    final shift = _placed.isEmpty || !holdReader()
        ? null
        : _shiftFor(now, constraints);
    _placed = now;
    _crossAxisExtent = constraints.crossAxisExtent;
    _corrected = 0;
    return shift;
  }

  double? _shiftFor(
    Map<RenderBox, _Placed> now,
    SliverConstraints constraints,
  ) {
    // The view over the rows as they were laid out last time.
    final viewTop = constraints.scrollOffset - _corrected;
    final viewBottom = viewTop + constraints.remainingPaintExtent;
    final lastWidth = _crossAxisExtent;
    final reflowed =
        lastWidth != null &&
        (constraints.crossAxisExtent - lastWidth).abs() > 0.5;
    (_Placed, _Placed)? firstInView;
    (_Placed, _Placed)? firstKept;
    (_Placed, _Placed)? firstKeptStarting;
    // The top, now, of the first row that started in view, should it lie
    // above the anchor: it is not pushed out over the top of the view.
    double? firstStartingTop;
    for (final entry in now.entries) {
      final was = _placed[entry.key];
      final placed = entry.value;
      if (was == null || was.index != placed.index) continue;
      final wasEnd = was.extent == null
          ? double.infinity
          : was.offset + was.extent!;
      if (was.offset >= viewBottom || wasEnd <= viewTop) continue;
      firstInView ??= (was, placed);
      if (reflowed) break;
      if (was.offset >= viewTop) firstStartingTop ??= placed.offset;
      final kept =
          was.extent != null &&
          placed.extent != null &&
          (was.extent! - placed.extent!).abs() < 0.5;
      if (!kept) continue;
      firstKept ??= (was, placed);
      if (was.offset >= viewTop) {
        firstKeptStarting = (was, placed);
        break;
      }
    }
    final anchor = firstKeptStarting ?? firstKept ?? firstInView;
    if (anchor == null) return null;
    final (was, placed) = anchor;
    if (reflowed &&
        was.offset < viewTop &&
        was.extent != null &&
        placed.extent != null &&
        was.extent! > 0) {
      // The same part of the row stays at the top of the view.
      final part = (viewTop - was.offset) / was.extent!;
      return placed.offset + part * placed.extent! - constraints.scrollOffset;
    }
    final shift = placed.offset - was.offset - _corrected;
    final limit = firstStartingTop == null
        ? null
        : firstStartingTop - constraints.scrollOffset;
    return limit != null && shift > limit ? limit : shift;
  }

  /// The transcript's list sliver: the first one under this scrollable.
  RenderSliverMultiBoxAdaptor? _transcriptSliver() {
    final cached = _sliver;
    if (cached != null && cached.attached) return cached;
    _sliver = null;
    final root = context.notificationContext?.findRenderObject();
    if (root == null) return null;
    RenderSliverMultiBoxAdaptor? found;
    void visit(RenderObject object) {
      if (found != null) return;
      if (object is RenderSliverMultiBoxAdaptor) {
        found = object;
        return;
      }
      object.visitChildren(visit);
    }

    root.visitChildren(visit);
    return _sliver = found;
  }
}

import 'dart:async';

import 'package:flutter/widgets.dart';

import 'surface_store.dart';
import 'workspace/surface_workspace.dart';

/// Keeps a chat's view state in Flutter's restoration data, so the chat
/// comes back to the same place after the system ends the process
/// (openspec transcript-placement-and-streaming P8, task 8.3):
///
/// - the scroll anchor, as the distance from the end of the transcript;
/// - the surface expanded in the workspace;
/// - the revision of it on screen, the referent a draft binds to.
///
/// Documents never go in: the surface is read from the gateway again and
/// reopened once [store] holds it. Artifact full views (`artifact:` and
/// `html:` workspace ids) are not surfaces and are not restored here.
///
/// Restores nothing unless an ancestor gives it a restoration bucket (a
/// restorable route under a `MaterialApp.restorationScopeId`).
class ChatViewRestoration extends StatefulWidget {
  const ChatViewRestoration({
    required this.restorationId,
    required this.workspace,
    required this.store,
    required this.scrollController,
    required this.openSurface,
    required this.child,
    super.key,
  });

  final String restorationId;
  final SurfaceWorkspaceController workspace;
  final SurfaceStore store;

  /// The transcript's scroll controller.
  final ScrollController scrollController;

  /// Reopens a surface in the workspace (the binding's `openWorkspace`).
  final ValueChanged<String> openSurface;
  final Widget child;

  @override
  State<ChatViewRestoration> createState() => ChatViewRestorationState();
}

class ChatViewRestorationState extends State<ChatViewRestoration>
    with RestorationMixin {
  final RestorableStringN _expanded = RestorableStringN(null);
  final RestorableIntN _revision = RestorableIntN(null);
  final RestorableDouble _fromEnd = RestorableDouble(0);

  /// A surface to reopen once the store holds it.
  String? _pendingSurface;

  /// Whether the gateway was asked for [_pendingSurface]'s document.
  bool _readRequested = false;

  /// A scroll position to put back once the transcript has content.
  double? _pendingFromEnd;
  int _rescrollFrames = 0;

  /// The transcript's extent when it was last put at its end.
  double? _endSeen;

  /// The position to put back once more when the restored surface opens:
  /// it narrows the transcript, which changes its rows' heights.
  double? _reapplyFromEnd;

  /// Frames to wait for the transcript to grow long enough.
  static const int maxRescrollFrames = 120;

  /// The surface expanded when the process ended, until it is reopened.
  String? get restoredSurface => _pendingSurface;

  /// The revision of [expandedSurface] last on screen.
  int? get displayedRevision => _revision.value;

  /// The surface expanded now.
  String? get expandedSurface => _expanded.value;

  @override
  String? get restorationId => widget.restorationId;

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_expanded, 'expanded_surface');
    registerForRestoration(_revision, 'displayed_revision');
    registerForRestoration(_fromEnd, 'scroll_from_end');
    if (!initialRestore) return;
    _pendingSurface = _expanded.value;
    if (_fromEnd.value > 0) _pendingFromEnd = _fromEnd.value;
    if (_pendingSurface != null) _reapplyFromEnd = _pendingFromEnd;
    WidgetsBinding.instance.addPostFrameCallback((_) => _reopen());
    WidgetsBinding.instance.addPostFrameCallback((_) => _rescroll());
  }

  @override
  void initState() {
    super.initState();
    widget.workspace.addListener(_onWorkspace);
    widget.store.addListener(_onStore);
    widget.scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(ChatViewRestoration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workspace != widget.workspace) {
      oldWidget.workspace.removeListener(_onWorkspace);
      widget.workspace.addListener(_onWorkspace);
    }
    if (oldWidget.store != widget.store) {
      oldWidget.store.removeListener(_onStore);
      widget.store.addListener(_onStore);
    }
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController.removeListener(_onScroll);
      widget.scrollController.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.workspace.removeListener(_onWorkspace);
    widget.store.removeListener(_onStore);
    widget.scrollController.removeListener(_onScroll);
    _expanded.dispose();
    _revision.dispose();
    _fromEnd.dispose();
    super.dispose();
  }

  static bool _isSurface(String id) =>
      !id.startsWith('artifact:') && !id.startsWith('html:');

  void _onWorkspace() {
    final id = widget.workspace.current?.id;
    final surface = id != null && _isSurface(id) ? id : null;
    // A restored surface still waiting for its read is kept until it opens.
    if (surface == null && _pendingSurface != null) return;
    _pendingSurface = null;
    _expanded.value = surface;
    _revision.value = surface == null
        ? null
        : widget.store.envelope(surface)?.revision;
  }

  void _onStore() {
    final surface = _expanded.value;
    if (surface != null && _pendingSurface == null) {
      final revision = widget.store.envelope(surface)?.revision;
      if (revision != null && revision != _revision.value) {
        _revision.value = revision;
      }
    }
    _reopen();
  }

  void _reopen() {
    final surface = _pendingSurface;
    if (!mounted || surface == null) return;
    final envelope = widget.store.envelope(surface);
    if (envelope == null || !envelope.hasPayload) {
      // Its card may be off screen and never ask: read it once here.
      if (!_readRequested && !(widget.store.entry(surface)?.loading ?? false)) {
        _readRequested = true;
        unawaited(widget.store.repair(surface));
      }
      return;
    }
    _pendingSurface = null;
    widget.openSurface(surface);
    final again = _reapplyFromEnd;
    _reapplyFromEnd = null;
    // Only if the owner has not scrolled since the position was put back.
    if (again != null &&
        _pendingFromEnd == null &&
        (_fromEnd.value - again).abs() < 1) {
      _pendingFromEnd = again;
      _rescrollFrames = 0;
      _endSeen = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _rescroll());
    }
  }

  void _onScroll() {
    final controller = widget.scrollController;
    if (_pendingFromEnd != null || controller.positions.length != 1) return;
    final position = controller.position;
    if (!position.hasContentDimensions) return;
    final fromEnd = (position.maxScrollExtent - position.pixels).clamp(
      0.0,
      double.infinity,
    );
    if (fromEnd != _fromEnd.value) _fromEnd.value = fromEnd;
  }

  /// Puts the reading position back once the transcript is long enough to
  /// hold it; until then, it waits for content, for a bounded number of
  /// frames.
  void _rescroll() {
    final fromEnd = _pendingFromEnd;
    final controller = widget.scrollController;
    if (!mounted || fromEnd == null) return;
    final waited = ++_rescrollFrames >= maxRescrollFrames;
    if (controller.positions.length != 1 ||
        !controller.position.hasContentDimensions ||
        controller.position.maxScrollExtent < fromEnd) {
      if (waited) {
        _pendingFromEnd = null;
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) => _rescroll());
      }
      return;
    }
    final position = controller.position;
    final max = position.maxScrollExtent;
    // The anchor is a distance from the end, so the end is laid out first:
    // until then a lazy transcript's extent is only an estimate.
    if (!waited && (_endSeen != max || position.pixels != max)) {
      _endSeen = max;
      controller.jumpTo(max);
      WidgetsBinding.instance.addPostFrameCallback((_) => _rescroll());
      return;
    }
    _pendingFromEnd = null;
    controller.jumpTo(max - fromEnd);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

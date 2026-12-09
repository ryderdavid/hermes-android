import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../services/app_notices.dart';
import '../../theme/hermes_theme.dart';
import '../../trusted_host/t1_host_pool.dart';
import '../../trusted_host/trusted_host_controller.dart';
import '../../trusted_host/webview_reclaim.dart';
import '../surface_wire.dart';
import '../workspace/surface_workspace.dart';
import 'mock_binding.dart';
import 'mock_comments.dart';
import 'mock_studio_chrome.dart';
import 'mock_studio_protocol.dart';
import 'mock_studio_sheets.dart';
import 'mock_studio_session.dart';
import 'mock_wire.dart';

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// The live Studio of one mock in the workspace host (design MS8): full
/// screen below 840dp, beside the chat at 840dp and wider.
///
/// It holds the chat's T1 host page ([T1HostPool], placement rule W3) for
/// exactly as long as it is open: the kept page when a T1 workspace closed
/// less than a minute ago, else a new one. On close the page is handed back
/// and kept for the grace. The workspace host keeps this state across fold,
/// unfold and rotation, so the page is not reloaded. Backgrounding or
/// memory pressure destroys the page ([WebViewReclaim]); it is loaded
/// again on return.
class MockStudioView extends StatefulWidget {
  const MockStudioView({
    required this.envelope,
    required this.payload,
    this.binding,
    this.newController,
    super.key,
  });

  final SurfaceEnvelope envelope;
  final MockPayload payload;

  /// The chat's mock binding; without one the Studio only shows the mock.
  final ChatMockBinding? binding;
  final TrustedHostController Function()? newController;

  @override
  State<MockStudioView> createState() => MockStudioViewState();
}

class MockStudioViewState extends State<MockStudioView> {
  late final MockStudioSession session;
  late T1HostPool _pool;

  /// Without the chat's pool (tests, tools) the page is this Studio's alone
  /// and goes with it.
  T1HostPool? _ownPool;
  late T1HostLease _lease;
  late final StreamSubscription<WebViewReclaimReason> _reclaimSub;
  late final StreamSubscription<void> _resumeSub;
  bool _released = false;

  /// The width class the owner chose; `null` follows the Studio's width
  /// (compact on the artboard).
  MockWidthClass? _chosenWidth;

  /// Artboard or single view as the owner chose (design MS8b); `null`
  /// follows the window: the artboard from 840dp.
  bool? _chosenArtboard;

  /// The comments of this mock, kept by the chat's binding.
  MockComments? _comments;
  StreamSubscription<MockPick>? _pickSub;

  /// Platforms the owner added from "More platforms" (view state).
  final List<String> _addedPlatforms = [];
  bool _keeping = false;

  /// The comment box or done detail beside its part, at 840dp and wider.
  (Rect, Widget)? _anchored;
  bool _sendNow = false;
  bool _sending = false;
  final TextEditingController _note = TextEditingController();

  TrustedHostController get controller => _lease.controller;

  TrustedHostController _newController() =>
      widget.newController?.call() ??
      widget.binding?.newController() ??
      TrustedHostController(protocol: const MockStudioPageProtocol());

  @override
  void initState() {
    super.initState();
    session = MockStudioSession(
      surfaceId: widget.envelope.surfaceId,
      payload: widget.payload,
      revision: widget.envelope.revision,
      view: MockView(pack: widget.payload.pack),
    );
    _pool =
        widget.binding?.hostPool ??
        (_ownPool = T1HostPool(create: _newController, grace: Duration.zero));
    _comments = widget.binding?.commentsFor(widget.envelope.surfaceId)
      ?..addListener(_pushPins);
    _pickSub = session.picks.listen(_onPick);
    final binding = widget.binding;
    if (binding != null) {
      unawaited(
        binding.commentStore.readSendNow().then((v) {
          if (mounted) _sendNow = v;
        }),
      );
    }
    _applyPayloadLater();
    final reclaim = WebViewReclaim.instance;
    _reclaimSub = reclaim.reclaims.listen(_release);
    _resumeSub = reclaim.resumes.listen((_) {
      if (_released) _restart();
    });
  }

  bool _started = false;

  void _start() {
    _lease = _pool.acquire(mockStudioPageAsset, create: _newController);
    final comments = _comments;
    if (comments != null) session.setPins(comments.pins(studioOpen: true));
    session.attach(_lease.controller);
  }

  /// The comments the gateway recorded on this revision; applied after the
  /// frame, since it notifies widgets being built now.
  void _applyPayloadLater() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _comments?.applyPayload(widget.payload);
    });
  }

  /// Destroys the page now (background, trim memory).
  void _release(WebViewReclaimReason _) {
    if (_released || !mounted) return;
    _released = true;
    session.detach();
    _lease.discard();
    setState(() {});
  }

  void _restart() {
    if (!_released || !mounted) return;
    _released = false;
    setState(_start);
  }

  /// The page's process ended: a new page is loaded.
  void _reload() {
    session.detach();
    _lease.discard();
    setState(_start);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scheme = Theme.of(context).colorScheme;
    session.setAppearance(
      accent: {
        'primary': _hex(scheme.primary),
        'on_primary': _hex(scheme.onPrimary),
      },
      reducedMotion: MediaQuery.disableAnimationsOf(context),
    );
    session.setView(
      session.view.copyWith(dark: scheme.brightness == Brightness.dark),
    );
    // Attached once the appearance is known, so a kept page gets one render.
    if (!_started) {
      _started = true;
      _start();
    }
  }

  @override
  void didUpdateWidget(MockStudioView oldWidget) {
    super.didUpdateWidget(oldWidget);
    session.update(widget.payload, widget.envelope.revision);
    if (!identical(oldWidget.payload, widget.payload)) _applyPayloadLater();
  }

  @override
  void dispose() {
    unawaited(_reclaimSub.cancel());
    unawaited(_resumeSub.cancel());
    unawaited(_pickSub?.cancel());
    _comments
      ?..removeListener(_pushPins)
      // Done pins seen here are hidden from now on (design MS7).
      ..leaveStudio();
    _note.dispose();
    session.dispose();
    // Kept for the grace by the chat's pool; destroyed now without one.
    if (_started && !_released) _lease.release();
    _ownPool?.dispose();
    super.dispose();
  }

  // ── View state ───────────────────────────────────────────────────────

  List<String> get _platforms => [
    ...widget.payload.targets,
    for (final p in _addedPlatforms)
      if (!widget.payload.targets.contains(p)) p,
  ];

  void _setView(MockView view) {
    if (view.widthClass != session.view.widthClass) {
      _chosenWidth = view.widthClass;
    }
    session.setView(view);
    setState(() {});
  }

  void _setArtboard(bool on) {
    session.select(null);
    setState(() {
      _chosenArtboard = on;
      _anchored = null;
    });
  }

  void _setCommentMode(bool on) {
    session.setCommentMode(on);
    if (!on) session.select(null);
    setState(() => _anchored = null);
  }

  /// The owner picked a platform from "More platforms": view state until
  /// kept (design MS4a).
  void _addPlatform(String pack) {
    setState(() {
      if (!_addedPlatforms.contains(pack)) _addedPlatforms.add(pack);
    });
    _setView(session.view.copyWith(pack: pack));
  }

  bool get _hasUnkeptPlatforms =>
      _addedPlatforms.any((p) => !widget.payload.targets.contains(p));

  Future<void> _keepPlatforms() async {
    final binding = widget.binding;
    if (binding == null || _keeping) return;
    setState(() => _keeping = true);
    await binding.keepTargets(widget.envelope.surfaceId, _platforms);
    if (mounted) setState(() => _keeping = false);
  }

  void _pushPins() {
    final comments = _comments;
    if (comments == null) return;
    session.setPins(comments.pins(studioOpen: true));
    if (mounted) setState(() {});
  }

  // ── Commenting ───────────────────────────────────────────────────────

  bool get _wide =>
      MediaQuery.sizeOf(context).width >= SurfaceWorkspaceHost.splitBreakpoint;

  void _onPick(MockPick pick) {
    if (!mounted || !session.commentMode) return;
    final comments = _comments;
    if (comments == null) return;
    // A tap on a part whose done pin shows opens that comment's detail.
    for (final c in comments.done) {
      if (c.mid == pick.mid && (!comments.isHidden(c.n) || comments.showDone)) {
        _showDone(c, box: pick.box);
        return;
      }
    }
    _openCommentBox(pick.mid, pick.label, box: pick.box, frame: pick.frame);
  }

  Future<void> _sheet(WidgetBuilder builder) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
    builder: (context) => mockSheetBody(context, builder(context)),
  );

  /// The comment box for one part: a card beside it at 840dp and wider, a
  /// bottom sheet docked above the keyboard below.
  /// [frame] is the artboard frame it was picked in; without one, the frame
  /// the single view shows.
  void _openCommentBox(
    String mid,
    String label, {
    Rect? box,
    MockComment? editing,
    MockFrame? frame,
  }) {
    final shownLabel = label.isEmpty ? mid : label;
    final madeOn = frame ?? session.view.frame;
    session.select(mid, frame: frame);
    if (_wide && box != null && editing == null) {
      setState(
        () => _anchored = (
          box,
          MockCommentBox(
            key: ValueKey('mock-comment-box-$mid'),
            label: shownLabel,
            sendNow: _sendNow,
            onCancel: _closeAnchored,
            onConfirm: (text, sendNow) {
              _closeAnchored();
              _confirm(mid, label, text, sendNow, madeOn);
            },
          ),
        ),
      );
      return;
    }
    unawaited(
      _sheet(
        (sheet) => MockCommentBox(
          label: shownLabel,
          sendNow: editing == null && _sendNow,
          initialText: editing?.text ?? '',
          onCancel: () => Navigator.of(sheet).pop(),
          onConfirm: (text, sendNow) {
            Navigator.of(sheet).pop();
            if (editing != null) {
              _comments?.edit(editing.id, text);
            } else {
              _confirm(mid, label, text, sendNow, madeOn);
            }
          },
        ),
      ).whenComplete(() {
        if (mounted) session.select(null);
      }),
    );
  }

  void _closeAnchored() {
    session.select(null);
    setState(() => _anchored = null);
  }

  void _confirm(
    String mid,
    String label,
    String text,
    bool sendNow,
    MockFrame frame,
  ) {
    final comments = _comments;
    if (comments == null) return;
    if (sendNow != _sendNow) {
      _sendNow = sendNow;
      unawaited(widget.binding?.commentStore.writeSendNow(sendNow));
    }
    final draft = comments.add(
      mid: mid,
      label: label,
      text: text,
      frame: frame,
    );
    if (sendNow) unawaited(_send(which: [draft.id]));
  }

  /// Sends [which] (every waiting comment when `null`) as one message.
  Future<void> _send({List<String>? which}) async {
    final binding = widget.binding;
    final comments = _comments;
    if (binding == null || comments == null || _sending) return;
    if (!binding.canSend) return;
    final send = comments.buildSend(
      revision: widget.envelope.revision,
      which: which,
      note: which == null ? _note.text : '',
    );
    if (send == null) return;
    setState(() => _sending = true);
    final ok = await binding.sendComments(comments, send);
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) {
      if (which == null) _note.clear();
    } else {
      appNotices.error(context.l10n.mock_send_failed);
    }
  }

  void _showDone(MockSentComment comment, {Rect? box}) {
    final comments = _comments;
    if (comments == null) return;
    void reopen() => comments.reopen(comment.n);
    void again() => _openCommentBox(comment.mid, comment.label);
    if (_wide && box != null) {
      setState(
        () => _anchored = (
          box,
          MockDoneDetail(
            comment: comment,
            onReopen: () {
              _closeAnchored();
              reopen();
            },
            onNewComment: () {
              _closeAnchored();
              _openCommentBox(comment.mid, comment.label, box: box);
            },
          ),
        ),
      );
      return;
    }
    unawaited(
      _sheet(
        (sheet) => MockDoneDetail(
          comment: comment,
          onReopen: () {
            Navigator.of(sheet).pop();
            reopen();
          },
          onNewComment: () {
            Navigator.of(sheet).pop();
            again();
          },
        ),
      ),
    );
  }

  void _openReview() {
    final comments = _comments;
    if (comments == null) return;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        useSafeArea: true,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        builder: (sheet) => MockReviewSheet(
          comments: comments,
          note: _note,
          actions: _ReviewActions(this, sheet),
        ),
      ),
    );
  }

  /// "Comment on a part…": the mock's labelled parts, for commenting
  /// without pointing (TalkBack).
  void _commentOnPart() {
    unawaited(
      _sheet(
        (sheet) => ListenableBuilder(
          listenable: session,
          builder: (context, _) => MockPartsList(
            parts: session.parts,
            onPick: (part) {
              Navigator.of(sheet).pop();
              _openCommentBox(part.mid, part.label);
            },
          ),
        ),
      ),
    );
  }

  // ── Inspector and waivers ────────────────────────────────────────────

  void _openInspector() {
    final binding = widget.binding;
    unawaited(
      _sheet(
        (sheet) => ListenableBuilder(
          listenable: binding == null
              ? session
              : Listenable.merge([binding, binding.store]),
          builder: (context, _) {
            // `widget` is the newest envelope the workspace holds.
            return MockInspector(
              findings: binding?.findingsFor(widget.envelope) ?? const [],
              waivers: widget.payload.waivers,
              onWaive: binding == null
                  ? null
                  : (finding) => _waive(sheet, finding),
              onUnwaive: binding == null
                  ? null
                  : (waiver) => unawaited(
                      binding.unwaive(widget.envelope.surfaceId, waiver.rule),
                    ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _waive(BuildContext sheet, MockFinding finding) async {
    final binding = widget.binding;
    if (binding == null) return;
    final reason = await showMockWaiveDialog(sheet, finding.rule);
    if (reason == null || !mounted) return;
    final ok = await binding.waive(widget.envelope, finding.rule, reason);
    if (!ok && mounted) {
      appNotices.error(context.l10n.mock_waive_failed);
    }
  }

  // ── Layout ───────────────────────────────────────────────────────────

  Widget _page() {
    Widget unavailable() => _Unavailable(
      fallback: widget.envelope.fallbackText,
      onReload: _released
          ? _restart
          : controller.gone
          ? _reload
          : null,
    );
    if (_released) return unavailable();
    return ListenableBuilder(
      listenable: controller.changes,
      // A new page after a reload is a new view. Built here, so a page that
      // died offers Open Studio (`controller.gone` is read on each change).
      builder: (context, _) => _lease.buildView(unavailable: unavailable()),
    );
  }

  Widget _anchoredCard(BoxConstraints constraints) {
    final (box, child) = _anchored!;
    // Deviation (design.md conformance): no M3 source for a form anchored
    // beside content; 320dp wide, kept 280dp clear of the bottom.
    const width = 320.0;
    const gap = HermesSpacing.sm;
    final maxLeft = (constraints.maxWidth - width - gap).clamp(
      gap,
      double.infinity,
    );
    final left = box.right + gap + width <= constraints.maxWidth
        ? box.right + gap
        : (box.left - gap - width).clamp(gap, maxLeft);
    final top = box.top.clamp(
      gap,
      (constraints.maxHeight - 280).clamp(gap, double.infinity),
    );
    return Positioned(
      left: left.toDouble(),
      top: top.toDouble(),
      width: width,
      child: Card(
        key: const Key('mock-anchored-card'),
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HermesRadius.xl),
        ),
        child: Padding(
          padding: const EdgeInsets.all(HermesSpacing.lg),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final binding = widget.binding;
    final comments = _comments;
    return LayoutBuilder(
      builder: (context, constraints) {
        final artboard = _chosenArtboard ?? _wide;
        if (constraints.maxWidth.isFinite) {
          session.setView(
            session.view.copyWith(
              widthClass:
                  _chosenWidth ??
                  (artboard
                      ? MockWidthClass.compact
                      : MockWidthClass.forWidth(constraints.maxWidth)),
            ),
          );
        }
        final platforms = _platforms;
        if (!platforms.contains(session.view.pack)) {
          session.setView(session.view.copyWith(pack: platforms.first));
        }
        final l10n = context.l10n;
        session.setArtboard(
          on: artboard,
          packs: platforms,
          stateLabels: {
            MockState.populated.name: l10n.mock_state_populated,
            MockState.loading.name: l10n.mock_state_loading,
            MockState.empty.name: l10n.mock_state_empty,
            MockState.error.name: l10n.mock_state_error,
          },
          packLabels: {for (final p in platforms) p: mockPackLabels[p] ?? p},
        );
        final menu = [
          for (final pack in mockPacks)
            if (!platforms.contains(pack)) pack,
        ];
        final chrome = ListenableBuilder(
          listenable: binding ?? session,
          builder: (context, _) => MockStudioChrome(
            platforms: platforms,
            view: session.view,
            onView: _setView,
            commentMode: session.commentMode,
            onCommentMode: _setCommentMode,
            revision: widget.envelope.revision,
            patchBytes: widget.payload.patchBytes,
            onInspect: _openInspector,
            platformMenu: binding == null ? null : menu,
            onAddPlatform: _addPlatform,
            onKeepPlatforms: binding != null && _hasUnkeptPlatforms && !_keeping
                ? _keepPlatforms
                : null,
            findings: binding?.findingsFor(widget.envelope).length ?? 0,
            artboard: artboard,
            onArtboard: _setArtboard,
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            chrome,
            Expanded(
              child: LayoutBuilder(
                builder: (context, inner) => Stack(
                  fit: StackFit.expand,
                  children: [
                    _page(),
                    if (_anchored != null) _anchoredCard(inner),
                  ],
                ),
              ),
            ),
            if (comments != null && binding != null)
              ListenableBuilder(
                listenable: Listenable.merge([comments, binding]),
                builder: (context, _) =>
                    comments.drafts.isEmpty &&
                        comments.open.isEmpty &&
                        comments.done.isEmpty
                    ? const SizedBox.shrink()
                    : MockCommentTray(
                        comments: comments,
                        canSend: binding.canSend,
                        sending: _sending,
                        onReview: _openReview,
                        onSend: () => unawaited(_send()),
                      ),
              ),
          ],
        );
      },
    );
  }
}

class _ReviewActions implements MockReviewActions {
  _ReviewActions(this.state, this.sheet);

  final MockStudioViewState state;
  final BuildContext sheet;

  @override
  void edit(MockComment draft) =>
      state._openCommentBox(draft.mid, draft.label, editing: draft);

  @override
  void delete(MockComment draft) => state._comments?.delete(draft.id);

  @override
  void openDone(MockSentComment comment) {
    Navigator.of(sheet).pop();
    state._showDone(comment);
  }

  @override
  void commentOnPart() {
    Navigator.of(sheet).pop();
    state._commentOnPart();
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.fallback, this.onReload});

  final String fallback;
  final VoidCallback? onReload;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const Key('mock-studio-unavailable'),
      padding: const EdgeInsets.all(HermesSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(context.l10n.mock_studio_unavailable),
          ),
          const SizedBox(height: HermesSpacing.md),
          Text(fallback, style: Theme.of(context).textTheme.bodyMedium),
          if (onReload != null) ...[
            const SizedBox(height: HermesSpacing.md),
            FilledButton.tonal(
              onPressed: onReload,
              child: Text(context.l10n.mock_open_studio),
            ),
          ],
        ],
      ),
    );
  }
}

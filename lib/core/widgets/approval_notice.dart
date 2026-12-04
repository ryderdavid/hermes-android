import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hermes_android/core/l10n/l10n.dart';

import '../services/approval_notice.dart';

/// Shows the app-wide "Approval waiting" pill over [child] (hmy-jd3k); the
/// same pill says "Hermes is asking" or "Hermes needs a secret" for a
/// waiting question or secret card (hmy-v3iy).
///
/// A Material 3 Expressive pill under the page header (12dp below it, 16dp
/// side margins, 56dp tall) in primaryContainer: a shield, "Approval
/// waiting" and where ("in `chat` · `what asked`"), a Review button and a
/// dismiss button. It sits at the top of the screen, so it never covers the
/// composer, and it is not shown at all while the waiting card's chat is
/// the screen in front (see [ApprovalNoticeController]).
///
/// Lives above the app's Navigator, so it uses no tooltips (there is no
/// Overlay up here) and brings its own [Material].
class ApprovalNoticeHost extends StatefulWidget {
  const ApprovalNoticeHost({
    super.key,
    required this.controller,
    required this.onReview,
    required this.child,
    this.chats,
  });

  final ApprovalNoticeController controller;

  /// Opens what the notice points at: the chat at its card, or the list of
  /// waiting approvals when more than one waits.
  final ValueChanged<ApprovalNoticeState> onReview;

  /// Supplies the visible chat's header height; defaults to [visibleChats].
  final VisibleChatTracker? chats;
  final Widget child;

  /// Header height assumed when the screen in front does not report one:
  /// the tallest standard header in the app, so the pill never overlaps it.
  static const double defaultHeaderExtent = 72;

  /// Gap between the header and the pill.
  static const double gap = 12;
  static const double height = 56;

  static const noticeKey = Key('approval-notice');
  static const reviewKey = Key('approval-notice-review');
  static const dismissKey = Key('approval-notice-dismiss');

  @override
  State<ApprovalNoticeHost> createState() => _ApprovalNoticeHostState();
}

class _ApprovalNoticeHostState extends State<ApprovalNoticeHost> {
  VisibleChatTracker get _chats => widget.chats ?? visibleChats;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _chats.addListener(_changed);
  }

  @override
  void didUpdateWidget(ApprovalNoticeHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
    final oldChats = oldWidget.chats ?? visibleChats;
    if (oldChats != _chats) {
      oldChats.removeListener(_changed);
      _chats.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _chats.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state;
    final top =
        MediaQuery.paddingOf(context).top +
        (_chats.visible?.headerExtent ??
            ApprovalNoticeHost.defaultHeaderExtent) +
        ApprovalNoticeHost.gap;
    return Stack(
      children: [
        widget.child,
        Positioned(
          top: top,
          left: 16,
          right: 16,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, -0.25),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: state == null
                ? const SizedBox.shrink()
                : _ApprovalNoticePill(
                    key: ValueKey(state.item.key),
                    state: state,
                    onReview: () {
                      widget.controller.dismiss();
                      widget.onReview(state);
                    },
                    onDismiss: widget.controller.dismiss,
                  ),
          ),
        ),
      ],
    );
  }
}

class _ApprovalNoticePill extends StatelessWidget {
  const _ApprovalNoticePill({
    super.key,
    required this.state,
    required this.onReview,
    required this.onDismiss,
  });

  final ApprovalNoticeState state;
  final VoidCallback onReview;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onPrimaryContainer;
    final kind = state.item.kind;
    final title = state.waitingElsewhere > 1
        ? (state.onlyApprovals
              ? l10n.pending_approvals_waiting(state.waitingElsewhere)
              : l10n.inline_requests_waiting(state.waitingElsewhere))
        : switch (kind) {
            ApprovalNoticeKind.approval => l10n.approval_notice_title,
            ApprovalNoticeKind.question => l10n.inline_ask_eyebrow,
            ApprovalNoticeKind.secret => l10n.inline_secret_eyebrow,
          };
    final icon = switch (kind) {
      ApprovalNoticeKind.approval => Icons.shield_outlined,
      ApprovalNoticeKind.question => Icons.help_outline_rounded,
      ApprovalNoticeKind.secret => Icons.key_outlined,
    };
    final where = [
      if (state.chatTitle case final String chat when chat.trim().isNotEmpty)
        l10n.approval_notice_in_chat(chat.trim()),
      if (state.item.detail case final String detail
          when detail.trim().isNotEmpty)
        detail.trim(),
    ].join(' · ');
    return Semantics(
      container: true,
      liveRegion: true,
      child: Material(
        key: ApprovalNoticeHost.noticeKey,
        color: scheme.primaryContainer,
        shape: const StadiumBorder(),
        elevation: 6,
        shadowColor: scheme.shadow,
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: ApprovalNoticeHost.height,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
            child: Row(
              children: [
                Icon(icon, size: 20, color: ink),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (where.isNotEmpty)
                        Text(
                          where,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: ink,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Tonal against the pill: the container's ink as fill.
                FilledButton(
                  key: ApprovalNoticeHost.reviewKey,
                  onPressed: onReview,
                  style: FilledButton.styleFrom(
                    backgroundColor: ink,
                    foregroundColor: scheme.primaryContainer,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    minimumSize: const Size(48, 40),
                  ),
                  child: Text(l10n.pending_approvals_review),
                ),
                Semantics(
                  label: l10n.dismiss,
                  button: true,
                  excludeSemantics: true,
                  child: IconButton(
                    key: ApprovalNoticeHost.dismissKey,
                    onPressed: onDismiss,
                    color: ink,
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Reports to [visibleChats] whether this chat is the screen in front.
///
/// "In front" means its route is current, or only popups (sheets, menus,
/// dialogs) sit above it: a page pushed over it hides it. Reports are sent
/// after the frame, never during a build or while the tree is locked.
class VisibleChatReporter extends StatefulWidget {
  const VisibleChatReporter({
    super.key,
    required this.chat,
    required this.child,
    this.tracker,
  });

  final VisibleChat chat;
  final VisibleChatTracker? tracker;
  final Widget child;

  @override
  State<VisibleChatReporter> createState() => _VisibleChatReporterState();
}

class _VisibleChatReporterState extends State<VisibleChatReporter> {
  final Object _owner = Object();
  ModalRoute<dynamic>? _route;
  Animation<double>? _secondary;

  VisibleChatTracker get _tracker => widget.tracker ?? visibleChats;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != _route) {
      _secondary?.removeStatusListener(_onSecondary);
      _route = route;
      _secondary = route?.secondaryAnimation;
      _secondary?.addStatusListener(_onSecondary);
    }
    _schedule();
  }

  @override
  void didUpdateWidget(VisibleChatReporter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chat != widget.chat) _schedule();
  }

  void _onSecondary(AnimationStatus _) => _schedule();

  bool get _visible {
    final route = _route;
    if (route == null) return true;
    if (!route.isActive) return false;
    if (route.isCurrent) return true;
    // Covered: by a page (the secondary animation runs) or only by a popup.
    return _secondary?.isDismissed ?? false;
  }

  bool _scheduled = false;

  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    scheduleMicrotask(() {
      _scheduled = false;
      if (!mounted) return;
      _tracker.report(_owner, widget.chat, visible: _visible);
    });
  }

  @override
  void dispose() {
    _secondary?.removeStatusListener(_onSecondary);
    final tracker = _tracker;
    final owner = _owner;
    scheduleMicrotask(() => tracker.remove(owner));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Depend on the route's status so a page pushed or popped above this
    // one re-reports.
    ModalRoute.of(context);
    return widget.child;
  }
}

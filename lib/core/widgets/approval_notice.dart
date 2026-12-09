import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:hermes_android/core/l10n/l10n.dart';

import '../services/app_notices.dart';
import '../services/approval_notice.dart';
import 'hermes_shell.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The app root's part of the app-wide notice: every toast (hmy-r4d6) and
/// the "Approval waiting" pill (hmy-jd3k), which also says "Hermes is
/// asking" or "Hermes needs a secret" for a waiting question or secret
/// card (hmy-v3iy).
///
/// A Material 3 Expressive pill with 16dp side margins. A screen with a
/// header puts a [HeaderNoticeSlot] directly under it and the pill shows
/// there, 12dp below the header. When no slot on the screen in front claims
/// it (no header, or a sheet or dialog in front), the pill shows here under
/// the status bar. Either way it takes its own space and the page below
/// slides down by its height, so it never covers a chat bubble or the
/// composer. Approval notices outrank toasts; one shows at a time.
///
/// Lives above the app's Navigator, so it uses no tooltips (there is no
/// Overlay up here) and the pill brings its own [Material].
class ApprovalNoticeHost extends StatefulWidget {
  const ApprovalNoticeHost({
    super.key,
    required this.controller,
    required this.onReview,
    required this.child,
    this.notices,
  });

  final ApprovalNoticeController controller;

  /// Opens what the approval notice points at: the chat at its card, or the
  /// list of waiting approvals when more than one waits.
  final ValueChanged<ApprovalNoticeState> onReview;

  /// The notice to show; defaults to [appNotices].
  final AppNoticeController? notices;
  final Widget child;

  /// Gap between the header (or the status bar) and the pill.
  static const double gap = 12;

  /// Gap between the pill and the page below it.
  static const double below = 4;
  static const double sideMargin = 16;

  /// Height of the approval pill, and the least height of an error toast.
  static const double height = 56;

  /// Least height of an info or success toast.
  static const double toastHeight = 52;

  /// How long the page takes to slide.
  static const Duration motion = Duration(milliseconds: 250);

  static const noticeKey = Key('approval-notice');
  static const reviewKey = Key('approval-notice-review');
  static const dismissKey = Key('approval-notice-dismiss');
  static const toastKey = Key('app-toast');
  static const toastActionKey = Key('app-toast-action');
  static const toastDismissKey = Key('app-toast-dismiss');

  @override
  State<ApprovalNoticeHost> createState() => _ApprovalNoticeHostState();
}

class _ApprovalNoticeHostState extends State<ApprovalNoticeHost> {
  final Object _region = Object();

  AppNoticeController get _notices => widget.notices ?? appNotices;

  @override
  void initState() {
    super.initState();
    _notices.regionMounted();
    _notices.attachApprovals(widget.controller, onReview: widget.onReview);
  }

  @override
  void didUpdateWidget(ApprovalNoticeHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldNotices = oldWidget.notices ?? appNotices;
    if (!identical(oldNotices, _notices) ||
        !identical(oldWidget.controller, widget.controller)) {
      oldNotices.detachApprovals(oldWidget.controller);
      if (!identical(oldNotices, _notices)) {
        oldNotices.regionUnmounted(_region);
        _notices.regionMounted();
      }
    }
    _notices.attachApprovals(widget.controller, onReview: widget.onReview);
  }

  @override
  void dispose() {
    _notices.detachApprovals(widget.controller);
    _notices.regionUnmounted(_region);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notices = _notices;
    return ListenableBuilder(
      listenable: notices,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final top = media.padding.top;
        return _NoticeReveal(
          notices: notices,
          show: notices.activeSlot == null && notices.hasNotice,
          padding: EdgeInsets.fromLTRB(
            ApprovalNoticeHost.sideMargin,
            top + ApprovalNoticeHost.gap,
            ApprovalNoticeHost.sideMargin,
            ApprovalNoticeHost.below,
          ),
          // The page slides down: the status bar space moves above the
          // pill, so the page's own top padding shrinks as the pill grows.
          below: (t) => MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(top: top * (1 - t)),
              viewPadding: media.viewPadding.copyWith(
                top: media.viewPadding.top * (1 - t),
              ),
            ),
            child: child!,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Where a screen's header ends: the app-wide notice shows here, 12dp below
/// the header, and the content below slides down by its height.
///
/// Put it directly under the header (for a [Scaffold] with an app bar, use
/// [HeaderNoticeArea] around the body). Only the slot on the screen in
/// front shows the notice: its route is current and, in the shell, its pane
/// is the selected one.
class HeaderNoticeSlot extends StatefulWidget {
  const HeaderNoticeSlot({super.key, this.notices});

  /// The notice to show; defaults to [appNotices].
  final AppNoticeController? notices;

  @override
  State<HeaderNoticeSlot> createState() => _HeaderNoticeSlotState();
}

class _HeaderNoticeSlotState extends State<HeaderNoticeSlot> {
  final Object _slot = Object();
  bool _claimed = false;
  bool _wanted = false;
  bool _scheduled = false;

  AppNoticeController get _notices => widget.notices ?? appNotices;

  @override
  void initState() {
    super.initState();
    _notices.regionMounted();
  }

  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    scheduleMicrotask(() {
      _scheduled = false;
      if (!mounted || _wanted == _claimed) return;
      _claimed = _wanted;
      _notices.claimSlot(_slot, claim: _wanted);
    });
  }

  @override
  void dispose() {
    _notices.regionUnmounted(_slot);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    _wanted =
        (route?.isCurrent ?? true) &&
        HermesPaneVisibility.of(context) &&
        TickerMode.valuesOf(context).enabled;
    if (_wanted != _claimed) _schedule();
    final notices = _notices;
    return ListenableBuilder(
      listenable: notices,
      builder: (context, _) => _NoticeReveal(
        notices: notices,
        show: identical(notices.activeSlot, _slot) && notices.hasNotice,
        padding: const EdgeInsets.fromLTRB(
          ApprovalNoticeHost.sideMargin,
          ApprovalNoticeHost.gap,
          ApprovalNoticeHost.sideMargin,
          ApprovalNoticeHost.below,
        ),
      ),
    );
  }
}

/// A [Scaffold] body with a [HeaderNoticeSlot] on top, directly under the
/// app bar.
class HeaderNoticeArea extends StatelessWidget {
  const HeaderNoticeArea({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const HeaderNoticeSlot(),
      Expanded(child: child),
    ],
  );
}

/// Grows to fit the notice and shrinks away after it, keeping the last
/// notice on screen while it shrinks. [below], when given, is the page
/// under the notice, built with how far the notice is open (0 to 1).
class _NoticeReveal extends StatefulWidget {
  const _NoticeReveal({
    required this.notices,
    required this.show,
    required this.padding,
    this.below,
  });

  final AppNoticeController notices;
  final bool show;
  final EdgeInsets padding;
  final Widget Function(double open)? below;

  @override
  State<_NoticeReveal> createState() => _NoticeRevealState();
}

class _NoticeRevealState extends State<_NoticeReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: ApprovalNoticeHost.motion,
    value: widget.show ? 1 : 0,
  );

  /// What shows now, or showed last while the notice shrinks away.
  Object? _notice;

  Object? get _current =>
      widget.show ? (widget.notices.approval ?? widget.notices.toast) : null;

  @override
  void initState() {
    super.initState();
    _notice = _current;
  }

  @override
  void didUpdateWidget(_NoticeReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    final current = _current;
    if (current != null) _notice = current;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _open.duration = reduce ? Duration.zero : ApprovalNoticeHost.motion;
    if (current != null) {
      _open.forward();
    } else {
      _open.reverse().whenCompleteOrCancel(() {
        if (mounted && _open.isDismissed && _current == null) {
          setState(() => _notice = null);
        }
      });
    }
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final notice = _notice;
    return AnimatedBuilder(
      animation: _open,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_open.value);
        final region = notice == null || (_open.isDismissed && !widget.show)
            ? const SizedBox(width: double.infinity)
            : ClipRect(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  heightFactor: t,
                  child: Padding(
                    padding: widget.padding,
                    child: AnimatedSwitcher(
                      duration: reduce
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      child: AppNoticePill(
                        key: ValueKey(_keyOf(notice)),
                        notice: notice,
                        notices: widget.notices,
                      ),
                    ),
                  ),
                ),
              );
        final below = widget.below;
        if (below == null) return region;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            region,
            Expanded(child: below(t)),
          ],
        );
      },
    );
  }

  static String _keyOf(Object notice) => switch (notice) {
    ApprovalNoticeState(:final item) => 'approval|${item.key}',
    AppToast(:final id) => 'toast|$id',
    _ => '$notice',
  };
}

/// The pill for one notice (an [AppToast] or an [ApprovalNoticeState]);
/// swiping it up dismisses it. Shown by the slot or the app root; public for
/// the golden gallery.
class AppNoticePill extends StatefulWidget {
  const AppNoticePill({super.key, required this.notice, required this.notices});

  final Object notice;
  final AppNoticeController notices;

  @override
  State<AppNoticePill> createState() => _NoticePillState();
}

class _NoticePillState extends State<AppNoticePill> {
  Timer? _autoDismiss;
  double _drag = 0;

  @override
  void initState() {
    super.initState();
    final notice = widget.notice;
    if (notice is AppToast && notice.autoDismisses) {
      _autoDismiss = Timer(
        AppToast.autoDismissAfter,
        () => widget.notices.dismiss(notice),
      );
    }
  }

  @override
  void dispose() {
    _autoDismiss?.cancel();
    super.dispose();
  }

  void _dismiss() {
    switch (widget.notice) {
      case ApprovalNoticeState():
        widget.notices.dismissApproval();
      case final AppToast toast:
        widget.notices.dismiss(toast);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notice = widget.notice;
    final pill = switch (notice) {
      final ApprovalNoticeState state => _ApprovalNoticePill(
        state: state,
        onReview: () => widget.notices.reviewApproval(state),
        onDismiss: _dismiss,
      ),
      final AppToast toast => _ToastPill(toast: toast, onDismiss: _dismiss),
      _ => const SizedBox.shrink(),
    };
    return GestureDetector(
      onVerticalDragUpdate: (details) =>
          setState(() => _drag = (_drag + details.delta.dy).clamp(-80, 0)),
      onVerticalDragEnd: (details) {
        final flung = (details.primaryVelocity ?? 0) < -300;
        if (flung || _drag < -24) {
          _dismiss();
        } else {
          setState(() => _drag = 0);
        }
      },
      child: Transform.translate(
        offset: Offset(0, _drag),
        child: Opacity(opacity: 1 + _drag / 160, child: pill),
      ),
    );
  }
}

class _ToastPill extends StatelessWidget {
  const _ToastPill({required this.toast, required this.onDismiss});

  final AppToast toast;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (fill, ink) = switch (toast.kind) {
      AppToastKind.success => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      AppToastKind.info => (scheme.surfaceContainerHighest, scheme.onSurface),
      AppToastKind.error => (scheme.errorContainer, scheme.onErrorContainer),
    };
    final icon = switch (toast.kind) {
      AppToastKind.success => HermesIcons.check,
      AppToastKind.info => null,
      AppToastKind.error => HermesIcons.error,
    };
    final action = toast.action;
    final trailing = action != null || toast.hasDismiss;
    final error = toast.kind == AppToastKind.error;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Material(
        key: ApprovalNoticeHost.toastKey,
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ApprovalNoticeHost.height / 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: error
                ? ApprovalNoticeHost.height
                : ApprovalNoticeHost.toastHeight,
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: 16,
              end: trailing ? 4 : 16,
              top: 4,
              bottom: 4,
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: ink),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      toast.message,
                      maxLines: error ? 4 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(width: 8),
                  _TonalPillButton(
                    key: ApprovalNoticeHost.toastActionKey,
                    label: action.label,
                    ink: ink,
                    fill: fill,
                    onPressed: () {
                      onDismiss();
                      action.onPressed();
                    },
                  ),
                ],
                if (toast.hasDismiss)
                  _PillDismissButton(
                    key: ApprovalNoticeHost.toastDismissKey,
                    ink: ink,
                    onPressed: onDismiss,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tonal against the pill: the container's ink as fill.
class _TonalPillButton extends StatelessWidget {
  const _TonalPillButton({
    super.key,
    required this.label,
    required this.ink,
    required this.fill,
    required this.onPressed,
  });

  final String label;
  final Color ink;
  final Color fill;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: ink,
      foregroundColor: fill,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      minimumSize: const Size(48, 40),
    ),
    child: Text(label),
  );
}

class _PillDismissButton extends StatelessWidget {
  const _PillDismissButton({
    super.key,
    required this.ink,
    required this.onPressed,
  });

  final Color ink;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.dismiss,
    button: true,
    excludeSemantics: true,
    child: IconButton(
      onPressed: onPressed,
      color: ink,
      icon: const Icon(HermesIcons.close, size: 20),
    ),
  );
}

class _ApprovalNoticePill extends StatelessWidget {
  const _ApprovalNoticePill({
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
      ApprovalNoticeKind.approval => HermesIcons.shield,
      ApprovalNoticeKind.question => HermesIcons.help,
      ApprovalNoticeKind.secret => HermesIcons.key,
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
                _TonalPillButton(
                  key: ApprovalNoticeHost.reviewKey,
                  label: l10n.pending_approvals_review,
                  ink: ink,
                  fill: scheme.primaryContainer,
                  onPressed: onReview,
                ),
                _PillDismissButton(
                  key: ApprovalNoticeHost.dismissKey,
                  ink: ink,
                  onPressed: onDismiss,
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

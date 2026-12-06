/// The app's one notice (hmy-r4d6): every toast, and the "Approval
/// waiting" pill (hmy-jd3k), show as one pill under the page header.
///
/// [AppNoticeController] holds the current toast and, once the app attaches
/// it, the [ApprovalNoticeController] whose waiting requests outrank any
/// toast. It also decides where the pill shows: a screen places a
/// `HeaderNoticeSlot` directly under its header, and the slot of the screen
/// in front claims the pill. When no slot claims it (a screen without a
/// header, or a sheet or dialog in front), the app root shows it under the
/// status bar. Either way it takes its own space: the page below slides
/// down instead of being covered.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'approval_notice.dart';

/// What a toast reports.
enum AppToastKind {
  /// A confirmation ("Copied", "Job paused"): check icon, 4 s.
  success,

  /// A neutral note: no icon, 4 s.
  info,

  /// Something failed: alert icon, stays until dismissed or replaced.
  error,
}

/// The one action a toast can offer (Undo, Retry, Review, …).
@immutable
class AppToastAction {
  const AppToastAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;
}

/// One toast.
@immutable
class AppToast {
  const AppToast._({
    required this.id,
    required this.message,
    required this.kind,
    this.action,
  });

  /// Unique for the run; a newer toast always has a larger id.
  final int id;
  final String message;
  final AppToastKind kind;
  final AppToastAction? action;

  /// How long an info or success toast stays.
  static const Duration autoDismissAfter = Duration(seconds: 4);

  /// Errors stay until dismissed or replaced; the rest leave on their own.
  bool get autoDismisses => kind != AppToastKind.error;

  /// Errors and toasts with an action carry a dismiss button.
  bool get hasDismiss => kind == AppToastKind.error || action != null;
}

/// The app-wide notice: the current toast, the approval notice that
/// outranks it, and which header slot shows them.
class AppNoticeController extends ChangeNotifier {
  AppToast? _toast;
  int _nextId = 1;

  /// The toast waiting to show, if any.
  AppToast? get toast => _toast;

  /// Shows [message]; a newer toast replaces the one showing.
  AppToast show(
    String message, {
    AppToastKind kind = AppToastKind.info,
    AppToastAction? action,
  }) {
    final toast = AppToast._(
      id: _nextId++,
      message: message,
      kind: kind,
      action: action,
    );
    _toast = toast;
    notifyListeners();
    return toast;
  }

  AppToast success(String message, {AppToastAction? action}) =>
      show(message, kind: AppToastKind.success, action: action);

  AppToast info(String message, {AppToastAction? action}) =>
      show(message, kind: AppToastKind.info, action: action);

  AppToast error(String message, {AppToastAction? action}) =>
      show(message, kind: AppToastKind.error, action: action);

  /// Removes [toast], or whichever toast shows when [toast] is null. A
  /// toast already replaced is left alone.
  void dismiss([AppToast? toast]) {
    final current = _toast;
    if (current == null) return;
    if (toast != null && toast.id != current.id) return;
    _toast = null;
    notifyListeners();
  }

  // Approval, question and secret notices (hmy-jd3k, hmy-v3iy).

  ApprovalNoticeController? _approvals;
  ValueChanged<ApprovalNoticeState>? _onReview;

  /// Lets [approvals]' notice outrank toasts; [onReview] opens what it
  /// points at.
  void attachApprovals(
    ApprovalNoticeController approvals, {
    required ValueChanged<ApprovalNoticeState> onReview,
  }) {
    if (identical(_approvals, approvals)) {
      _onReview = onReview;
      return;
    }
    _approvals?.removeListener(notifyListeners);
    _approvals = approvals;
    _onReview = onReview;
    approvals.addListener(notifyListeners);
    notifyListeners();
  }

  void detachApprovals(ApprovalNoticeController approvals) {
    if (!identical(_approvals, approvals)) return;
    approvals.removeListener(notifyListeners);
    _approvals = null;
    _onReview = null;
    notifyListeners();
  }

  /// The waiting request the notice points at; it outranks any toast.
  ApprovalNoticeState? get approval => _approvals?.state;

  /// Whether anything is to show.
  bool get hasNotice => approval != null || _toast != null;

  /// Review on the approval notice.
  void reviewApproval(ApprovalNoticeState state) {
    _approvals?.dismiss();
    _onReview?.call(state);
  }

  /// Dismiss (or swipe) on the approval notice.
  void dismissApproval() => _approvals?.dismiss();

  // Where the notice shows.

  final List<Object> _claims = [];
  int _regions = 0;

  /// The header slot that shows the notice, or null when the app root
  /// shows it under the status bar.
  Object? get activeSlot => _claims.isEmpty ? null : _claims.last;

  /// [slot] is (or stops being) on the screen in front. The newest claim
  /// wins.
  void claimSlot(Object slot, {required bool claim}) {
    final before = activeSlot;
    if (claim) {
      if (_claims.contains(slot)) return;
      _claims.add(slot);
    } else if (!_claims.remove(slot)) {
      return;
    }
    if (!identical(before, activeSlot)) notifyListeners();
  }

  /// A place that can show the notice (a slot or the app root) mounted.
  void regionMounted() => _regions++;

  /// [region] unmounted. When the last one goes (the app or a test tore
  /// down), the toast goes with it.
  void regionUnmounted(Object region) {
    final wasActive = identical(activeSlot, region);
    _claims.remove(region);
    _regions = _regions > 0 ? _regions - 1 : 0;
    if (_regions == 0) {
      _toast = null;
    } else if (wasActive) {
      // The root (or another slot) takes over; told once the tree settles.
      scheduleMicrotask(notifyListeners);
    }
  }
}

/// The app's one notice.
final AppNoticeController appNotices = AppNoticeController();

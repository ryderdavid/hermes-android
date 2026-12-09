import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../expressive/menu.dart';
import '../l10n/l10n.dart';
import '../utils/copy_feedback.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The Copy pill on the user's own message bubbles (hmy-35tl).
///
/// A long press anywhere on the bubble opens one small menu holding only
/// Copy. It is the app's Expressive menu ([ExpressiveMenuSurface] and
/// [ExpressiveMenuTransition], as in the thread picker) placed at the
/// bubble's top right, or below it when there is no room above. Nothing
/// else on screen moves or dims. Any touch outside it (including the start
/// of a scroll), Back or Esc closes it.
///
/// The hold that opens it gives a light haptic tick, and so does Copy.
/// Copy puts the message on the clipboard and closes the pill with no
/// in-app confirmation (no notice, toast or label swap): Android 13+ shows
/// its own "Copied". The "Message copied" notice stays behind
/// [kShowCopyConfirmationSnackBar] (off), shared with every message copy.
abstract final class MessageCopyPill {
  static const Key pillKey = Key('message-copy-pill');

  /// Opening is quick and settles without overshoot; closing is quicker.
  static const Duration openDuration = Duration(milliseconds: 200);
  static const Duration closeDuration = Duration(milliseconds: 120);

  /// Space between the bubble and the pill.
  static const double gap = 8;
}

/// Opens the Copy pill next to [bubble], the painted bubble's context.
/// Copy closes the pill and puts [text] on the clipboard verbatim.
Future<void> showMessageCopyPill(BuildContext bubble, {required String text}) {
  final navigator = Navigator.of(bubble, rootNavigator: true);
  final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
  final box = bubble.findRenderObject()! as RenderBox;
  // The long-press hold landed: one light tick as the pill opens.
  unawaited(HapticFeedback.lightImpact());
  return navigator.push(
    _MessageCopyPillRoute(
      anchor: box.localToGlobal(Offset.zero, ancestor: overlay) & box.size,
      text: text,
      label: bubble.l10n.copy,
      barrierLabel: MaterialLocalizations.of(bubble).modalBarrierDismissLabel,
      reducedMotion: MediaQuery.disableAnimationsOf(bubble),
    ),
  );
}

class _MessageCopyPillRoute extends PopupRoute<void> {
  _MessageCopyPillRoute({
    required this.anchor,
    required this.text,
    required this.label,
    required this.barrierLabel,
    required this.reducedMotion,
  });

  final Rect anchor;
  final String text;
  final String label;
  final bool reducedMotion;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration =>
      reducedMotion ? Duration.zero : MessageCopyPill.openDuration;

  @override
  Duration get reverseTransitionDuration =>
      reducedMotion ? Duration.zero : MessageCopyPill.closeDuration;

  void _close() {
    if (isCurrent) navigator?.pop();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final padding = MediaQuery.paddingOf(context);
    final above =
        anchor.top - MessageCopyPill.gap - kMinInteractiveDimension >=
        padding.top + MessageCopyPill.gap;
    return Stack(
      children: [
        // A touch anywhere else closes the pill as it lands, so a drag
        // meant to scroll does not wait for a tap to finish.
        Positioned.fill(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) => _close(),
          ),
        ),
        CustomSingleChildLayout(
          delegate: _PillLayout(anchor: anchor, padding: padding, above: above),
          child: ExpressiveMenuTransition(
            animation: animation,
            reducedMotion: reducedMotion,
            curve: Easing.emphasizedDecelerate,
            reverseCurve: Easing.emphasizedAccelerate,
            alignment: above ? Alignment.bottomRight : Alignment.topRight,
            beginScaleY: 0.8,
            // A menu item fills its menu's width; the menu sizes to it.
            child: IntrinsicWidth(
              child: ExpressiveMenuSurface(
                key: MessageCopyPill.pillKey,
                child: MenuItemButton(
                  leadingIcon: const Icon(HermesIcons.contentCopy),
                  style: MenuItemButton.styleFrom(
                    padding: const EdgeInsetsDirectional.only(
                      start: 16,
                      end: 20,
                    ),
                  ),
                  onPressed: () {
                    unawaited(HapticFeedback.selectionClick());
                    _close();
                    unawaited(copyMessageText(context, text));
                  },
                  child: Text(label),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Right-aligns the pill with the bubble, [MessageCopyPill.gap] above it
/// (or below), kept on screen.
class _PillLayout extends SingleChildLayoutDelegate {
  _PillLayout({
    required this.anchor,
    required this.padding,
    required this.above,
  });

  final Rect anchor;
  final EdgeInsets padding;
  final bool above;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const gap = MessageCopyPill.gap;
    final y = above ? anchor.top - gap - childSize.height : anchor.bottom + gap;
    final minX = padding.left + gap;
    final minY = padding.top + gap;
    final maxX = size.width - padding.right - gap - childSize.width;
    final maxY = size.height - padding.bottom - gap - childSize.height;
    return Offset(
      (anchor.right - childSize.width).clamp(minX, math.max(minX, maxX)),
      y.clamp(minY, math.max(minY, maxY)),
    );
  }

  @override
  bool shouldRelayout(_PillLayout oldDelegate) =>
      anchor != oldDelegate.anchor ||
      padding != oldDelegate.padding ||
      above != oldDelegate.above;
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

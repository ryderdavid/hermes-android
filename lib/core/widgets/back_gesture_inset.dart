import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Keeps a horizontal drag target clear of the system back gesture
/// (placement rule G4).
///
/// The target's touch area is inset by the left and right
/// `MediaQuery.systemGestureInsets`: a pointer that goes down inside either
/// edge zone does not hit [child], so a swipe in from the screen edge stays
/// the system back gesture even where a slider or a sideways-scrolling table
/// reaches that edge. A vertical drag that starts there still reaches the
/// scrolling list behind. The layout is not changed: only where the child
/// can be touched.
class BackGestureInset extends SingleChildRenderObjectWidget {
  const BackGestureInset({required Widget super.child, super.key});

  @override
  RenderBackGestureInset createRenderObject(BuildContext context) =>
      RenderBackGestureInset(
        insets:
            MediaQuery.maybeSystemGestureInsetsOf(context) ?? EdgeInsets.zero,
        viewWidth: MediaQuery.maybeSizeOf(context)?.width ?? double.infinity,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderBackGestureInset renderObject,
  ) {
    renderObject
      ..insets =
          MediaQuery.maybeSystemGestureInsetsOf(context) ?? EdgeInsets.zero
      ..viewWidth = MediaQuery.maybeSizeOf(context)?.width ?? double.infinity;
  }
}

/// The render object of [BackGestureInset]: refuses hits whose position on
/// screen falls inside the left or right system gesture inset.
class RenderBackGestureInset extends RenderProxyBox {
  RenderBackGestureInset({required this.insets, required this.viewWidth});

  /// The system gesture insets; only the left and right ones are used.
  EdgeInsets insets;

  /// The width of the view the insets are measured in.
  double viewWidth;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (insets.left > 0 || insets.right > 0) {
      final x = localToGlobal(position).dx;
      if (x < insets.left || x > viewWidth - insets.right) return false;
    }
    return super.hitTest(result, position: position);
  }
}

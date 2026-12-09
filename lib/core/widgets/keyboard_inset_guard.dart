import 'package:material_ui/material_ui.dart';
import 'package:flutter/widgets.dart';

/// Repairs a stale keyboard inset at the app root.
///
/// On Android 15+ edge-to-edge with `adjustResize`, some OEM builds (seen on
/// Samsung One UI) fail to clear `MediaQuery.viewInsets.bottom` when the IME
/// is dismissed, so the Scaffold keeps reserving the keyboard area and the
/// composer floats mid-screen above a blank gap. The IME can only be visible
/// while an [EditableText] holds primary focus, so an inset with no editable
/// focus is always stale: clamp it to zero here.
///
/// The one hole in the focus signal: dismissing the IME with the system BACK
/// button keeps focus on the field, so the inset looks "live" forever. The
/// guard is therefore also a [WidgetsBindingObserver]: a back press that was
/// not handled by a route dismissed the IME, so the editable is unfocused and
/// the clamp applies.
///
/// The other hole: the app going to the background. Android hides the IME
/// with the window and does not bring it back when the app returns, but the
/// field keeps its focus and caret. On those OEM builds the inset is still
/// reported, so the chat comes back with the composer floating a keyboard's
/// height above the bottom and no keyboard under it (hmy-dfi). When the app
/// resumes after being hidden, an editable that still holds focus is
/// unfocused; tapping the field brings the keyboard back.
///
/// The widget listens to [FocusManager] and provides the sanitized
/// [MediaQuery] to everything below the app root builder.
class KeyboardInsetGuard extends StatefulWidget {
  const KeyboardInsetGuard({required this.child, this.textScaler, super.key});

  final Widget child;

  /// Text scaler the root builder wants applied; kept here so the guard owns
  /// the final [MediaQuery] below it.
  final TextScaler? textScaler;

  @override
  State<KeyboardInsetGuard> createState() => _KeyboardInsetGuardState();
}

class _KeyboardInsetGuardState extends State<KeyboardInsetGuard>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    FocusManager.instance.removeListener(_onFocusChanged);
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async {
    // Binding observers are notified in registration order until one handles
    // the back press. WidgetsApp registered before this guard, so a route pop
    // it handled never reaches us. Reaching this callback with editable focus
    // therefore means back dismissed the IME without popping a route.
    if (_editableHasFocus()) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    return false;
  }

  /// The app was hidden or paused since it was last resumed.
  bool _wasHidden = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _wasHidden = true;
      case AppLifecycleState.resumed:
        if (!_wasHidden) return;
        _wasHidden = false;
        // The IME went away with the window; a focused field would hold a
        // stale inset open with no keyboard under it.
        if (_editableHasFocus()) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  /// True when the primary focus sits on an editable text field, the only
  /// case where the IME can actually be on screen.
  static bool _editableHasFocus() {
    final focus = FocusManager.instance.primaryFocus;
    final context = focus?.context;
    if (context == null) return false;
    return context.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    var viewInsets = data.viewInsets;
    var padding = data.padding;
    if (viewInsets.bottom > 0 && !_editableHasFocus()) {
      viewInsets = viewInsets.copyWith(bottom: 0);
      // The engine derives padding as max(0, viewPadding - viewInsets), so a
      // stale keyboard inset also swallowed the navigation bar / taskbar
      // padding. Restore it with the inset, or SafeArea users (the floating
      // composer) slide under the system navigation (hmy-f7t).
      padding = padding.copyWith(
        bottom: padding.bottom > data.viewPadding.bottom
            ? padding.bottom
            : data.viewPadding.bottom,
      );
    }
    return MediaQuery(
      data: data.copyWith(
        viewInsets: viewInsets,
        padding: padding,
        textScaler: widget.textScaler ?? data.textScaler,
      ),
      child: widget.child,
    );
  }
}

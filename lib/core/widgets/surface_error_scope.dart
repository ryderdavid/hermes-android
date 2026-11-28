import 'package:flutter/widgets.dart';

/// Catches exceptions thrown while the widgets below it build.
///
/// Flutter replaces a widget whose build throws with `ErrorWidget.builder`'s
/// widget, in place. While at least one scope is mounted, that builder is
/// wrapped: an error widget that lands under a scope reports to it and draws
/// nothing, and the scope's owner swaps the subtree for its fallback. Outside
/// a scope the previous builder is used unchanged, and the wrapper is removed
/// when the last scope goes.
class SurfaceErrorScope extends StatefulWidget {
  const SurfaceErrorScope({
    required this.onError,
    required this.child,
    super.key,
  });

  /// Called after the frame in which a descendant failed to build.
  final VoidCallback onError;
  final Widget child;

  @override
  State<SurfaceErrorScope> createState() => _SurfaceErrorScopeState();
}

class _SurfaceErrorScopeState extends State<SurfaceErrorScope> {
  static int _mounted = 0;
  static ErrorWidgetBuilder? _previous;
  static ErrorWidgetBuilder? _installed;

  bool _reported = false;

  @override
  void initState() {
    super.initState();
    if (_mounted++ == 0) {
      final previous = ErrorWidget.builder;
      _previous = previous;
      _installed = (details) => _ScopedErrorWidget(fallback: previous(details));
      ErrorWidget.builder = _installed!;
    }
  }

  @override
  void dispose() {
    if (--_mounted == 0) {
      // Leave a builder someone else installed meanwhile alone.
      if (identical(ErrorWidget.builder, _installed) && _previous != null) {
        ErrorWidget.builder = _previous!;
      }
      _previous = null;
      _installed = null;
    }
    super.dispose();
  }

  void _report() {
    if (_reported) return;
    _reported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onError();
    });
  }

  @override
  Widget build(BuildContext context) =>
      _SurfaceErrorMarker(state: this, child: widget.child);
}

class _SurfaceErrorMarker extends InheritedWidget {
  const _SurfaceErrorMarker({required this.state, required super.child});

  final _SurfaceErrorScopeState state;

  @override
  bool updateShouldNotify(_SurfaceErrorMarker oldWidget) => false;
}

class _ScopedErrorWidget extends StatelessWidget {
  const _ScopedErrorWidget({required this.fallback});

  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final marker = context.getInheritedWidgetOfExactType<_SurfaceErrorMarker>();
    if (marker == null) return fallback;
    marker.state._report();
    return const SizedBox.shrink();
  }
}

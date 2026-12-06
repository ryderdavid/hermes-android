import 'package:flutter/widgets.dart';

import '../trusted_host/trusted_host_controller.dart';

/// Shows the page a [TrustedHostController] owns.
///
/// This is for pages Hermes wrote and bundled with the app (the canvas). It
/// is not `HtmlArtifactPreview`, which shows untrusted documents and has no
/// bridge. Only typed, validated messages for this controller's channel
/// cross between the page and the app.
///
/// The native view lives exactly as long as this widget is in the tree and
/// its controller is not disposed. To keep the page across a layout change,
/// give this widget a `GlobalKey` so it moves instead of being rebuilt.
class TrustedHostView extends StatelessWidget {
  const TrustedHostView({
    required this.controller,
    this.unavailable = const SizedBox.shrink(),
    super.key,
  });

  final TrustedHostController controller;

  /// Shown when the page could not be loaded or its process ended.
  final Widget unavailable;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller.changes,
      builder: (context, _) {
        if (controller.isDisposed) return const SizedBox.shrink();
        if (controller.failed) return unavailable;
        return controller.backend.buildView(context);
      },
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';

/// A test-only renderer that also has a workspace, so the Expand affordance
/// and the workspace host can be exercised before the canvas exists.
class DemoWorkspaceRenderer
    implements SurfaceRenderer, SurfaceWorkspaceRenderer {
  @override
  String get id => 'fake';

  @override
  bool supportsVersion(String version) => version == '1';

  @override
  Widget build(BuildContext context, SurfaceRenderRequest request) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Text('Preview of ${request.envelope.title}'),
    ),
  );

  @override
  Widget buildWorkspace(BuildContext context, SurfaceRenderRequest request) =>
      const DemoWorkspaceBody();
}

/// A workspace body with state of its own: a counter.
class DemoWorkspaceBody extends StatefulWidget {
  const DemoWorkspaceBody({super.key});

  @override
  State<DemoWorkspaceBody> createState() => DemoWorkspaceBodyState();
}

class DemoWorkspaceBodyState extends State<DemoWorkspaceBody> {
  int count = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerLow,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Workspace count $count', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('demo-workspace-increment'),
              onPressed: () => setState(() => count++),
              child: const Text('Add one'),
            ),
          ],
        ),
      ),
    );
  }
}

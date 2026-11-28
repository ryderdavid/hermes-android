import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/workspace/surface_workspace.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import '../support/fake_surfaces.dart';
import '../support/workspace_demo.dart';
import 'golden_harness.dart';

/// The workspace host around a chat stand-in: a card with Expand, and the
/// demo workspace open full screen (phone) and beside the chat (unfolded).
Widget _page(SurfaceWorkspaceController controller) => SurfaceWorkspaceHost(
  controller: controller,
  child: Scaffold(
    appBar: AppBar(title: const Text('Chat')),
    body: ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        SurfaceCard(
          surfaceId: fakeSurfaceId,
          title: 'Release plan',
          fallbackText: 'A plan with four steps.',
          status: SurfaceStatus.ready,
          registry: SurfaceRendererRegistry([DemoWorkspaceRenderer()]),
          envelope: fakeEnvelope(title: 'Release plan'),
          onExpand: () {},
        ),
      ],
    ),
  ),
);

SurfaceWorkspaceController _open() => SurfaceWorkspaceController()
  ..open(
    SurfaceWorkspace(
      id: fakeSurfaceId,
      title: 'Release plan',
      builder: (_) => const DemoWorkspaceBody(),
    ),
  );

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('workspace split ${variant.name}', (tester) async {
      final controller = _open();
      addTearDown(controller.dispose);
      await pumpGolden(
        tester,
        _page(controller),
        variant: variant,
        size: const Size(1000, 700),
      );
      await matchGolden(
        tester,
        'workspace/workspace_split_${variant.name}.png',
      );
    });

    testWidgets('workspace fullscreen ${variant.name}', (tester) async {
      final controller = _open();
      addTearDown(controller.dispose);
      await pumpGolden(tester, _page(controller), variant: variant);
      await matchGolden(
        tester,
        'workspace/workspace_fullscreen_${variant.name}.png',
      );
    });

    testWidgets('workspace expand card ${variant.name}', (tester) async {
      final controller = SurfaceWorkspaceController();
      addTearDown(controller.dispose);
      await pumpGolden(tester, _page(controller), variant: variant);
      await matchGolden(
        tester,
        'workspace/workspace_expand_card_${variant.name}.png',
      );
    });
  }
}

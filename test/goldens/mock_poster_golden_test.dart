import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/mock/mock_binding.dart';
import 'package:hermes_android/core/surfaces/mock/mock_refusal_card.dart';
import 'package:hermes_android/core/surfaces/mock/mock_wire.dart';
import 'package:hermes_android/core/surfaces/surface_renderers.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../mock_studio/fake_mock_gateway.dart';
import '../mock_studio/fake_studio_page.dart';
import 'golden_harness.dart';

/// The mock poster card in the transcript (openspec mock-studio, task 4.1):
/// the poster strip, and the text fallback with Open Studio when the poster
/// worker has nothing to show.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Widget page(ChatMockBinding binding) {
    SurfaceCard card(SurfaceEnvelope envelope) => SurfaceCard(
      surfaceId: envelope.surfaceId,
      title: envelope.title,
      fallbackText: envelope.fallbackText,
      status: envelope.status,
      envelope: envelope,
      registry: defaultSurfaceRenderers(),
      onExpand: () {},
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Mock posters')),
      body: MockScope(
        binding: binding,
        child: ListView(
          children: [
            card(
              mockEnvelope(
                payload: {
                  ...threadsPayload(),
                  'posters': posterRefs(),
                  'poster_status': 'ready',
                },
              ),
            ),
            card(
              mockEnvelope(
                payload: {...threadsPayload(), 'poster_status': 'unavailable'},
              ),
            ),
          ],
        ),
      ),
    );
  }

  for (final variant in goldenMatrix.take(3)) {
    testWidgets('mock poster card ${variant.name}', (tester) async {
      final binding = ChatMockBinding(
        store: SurfaceStore(),
        comments: testCommentStore(),
        openWorkspace: (_) {},
      )..gateway = FakeMockGateway();
      await pumpGolden(tester, page(binding), variant: variant);
      await tester.runAsync(() async {
        for (final element in find.byType(Image).evaluate()) {
          final image = element.widget as Image;
          await precacheImage(image.image, element);
        }
      });
      await tester.pumpAndSettle();
      await matchGolden(
        tester,
        'mock_studio/mock_poster_card_${variant.name}.png',
      );
    });
  }

  // hmy-b9hc.4.6: a refused first render at its mock_render call.
  for (final variant in goldenMatrix.take(3)) {
    testWidgets('mock refusal card ${variant.name}', (tester) async {
      final binding = ChatMockBinding(
        store: SurfaceStore(),
        comments: testCommentStore(),
      )..gateway = FakeMockGateway();
      final key = binding.noteRefusedRender(
        toolCallId: 'call_r1',
        name: 'coordinator-threads',
        title: 'Coordinator threads',
        failures: const [
          MockFinding('SLOP-01', 'No emoji as icons', ['fab']),
          MockFinding('REQ-3', 'A time in the error state', []),
        ],
      );
      await pumpGolden(
        tester,
        Scaffold(
          appBar: AppBar(title: const Text('Mock refused')),
          body: ListView(
            children: [MockRefusalCard(binding: binding, refusalKey: key)],
          ),
        ),
        variant: variant,
      );
      await matchGolden(
        tester,
        'mock_studio/mock_refusal_card_${variant.name}.png',
      );
    });
  }
}

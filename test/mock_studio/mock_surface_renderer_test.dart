import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/mock/mock_studio_protocol.dart';
import 'package:hermes_android/core/surfaces/mock/mock_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';
import 'package:hermes_android/core/widgets/trusted_host_view.dart';

import '../support/l10n_test_utils.dart';
import 'fake_studio_page.dart';

void main() {
  late FakeStudioPage page;
  late TrustedHostController controller;
  late MockSurfaceRenderer renderer;

  setUp(() {
    page = FakeStudioPage();
    renderer = MockSurfaceRenderer(
      newController: () => controller = TrustedHostController(
        backend: page,
        protocol: const MockStudioPageProtocol(),
      ),
    );
  });

  SurfaceRenderRequest request({int revision = 2, List<String>? failures}) =>
      SurfaceRenderRequest(
        envelope: mockEnvelope(revision: revision),
        onFailure: (reason) => failures?.add(reason),
      );

  testWidgets('the transcript shows the text fallback and no WebView', (
    tester,
  ) async {
    await tester.pumpWidget(
      testAppWithL10n(
        Scaffold(
          body: ListView(
            children: [Builder(builder: (c) => renderer.build(c, request()))],
          ),
        ),
      ),
    );
    expect(find.textContaining('Threads list'), findsOneWidget);
    expect(find.byType(TrustedHostView), findsNothing);
  });

  testWidgets('a payload that is not a mock falls back', (tester) async {
    final failures = <String>[];
    await tester.pumpWidget(
      testAppWithL10n(
        Builder(
          builder: (c) => renderer.build(
            c,
            SurfaceRenderRequest(
              envelope: mockEnvelope(payload: {'pack': 'nope', 'tree': []}),
              onFailure: failures.add,
            ),
          ),
        ),
      ),
    );
    expect(failures, ['mock_payload']);
  });

  testWidgets('the workspace hosts the Studio and releases it on close', (
    tester,
  ) async {
    final open = ValueNotifier<bool>(true);
    var revision = 2;
    late StateSetter setRevision;
    await tester.pumpWidget(
      testAppWithL10n(
        Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: open,
            builder: (context, isOpen, _) => isOpen
                ? StatefulBuilder(
                    builder: (c, setState) {
                      setRevision = setState;
                      return SizedBox(
                        width: 700,
                        height: 700,
                        child: renderer.buildWorkspace(
                          c,
                          request(revision: revision),
                        ),
                      );
                    },
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('fake-studio-page')), findsOneWidget);
    expect(page.assetPath, 'assets/mock_studio/index.html');
    page.ready();
    await tester.pump();
    final render = page.of('render').last;
    expect(render['revision'], 2);
    expect((render['view'] as Map)['width_class'], 'medium');
    expect((render['accent'] as Map)['primary'], startsWith('#'));

    setRevision(() => revision = 3);
    await tester.pump();
    expect(page.of('render').last['revision'], 3);

    open.value = false;
    await tester.pump();
    await tester.pump();
    expect(controller.isDisposed, isTrue);
    expect(page.disposed, isTrue);
    expect(find.byKey(const Key('fake-studio-page')), findsNothing);
  });
}

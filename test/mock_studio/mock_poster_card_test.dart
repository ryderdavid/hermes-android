import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/mock/mock_binding.dart';
import 'package:hermes_android/core/surfaces/mock/mock_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/widgets/trusted_host_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../support/l10n_test_utils.dart';
import 'fake_mock_gateway.dart';
import 'fake_studio_page.dart';

void main() {
  late FakeMockGateway gateway;
  late ChatMockBinding binding;
  final opened = <String>[];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    opened.clear();
    gateway = FakeMockGateway();
    binding = ChatMockBinding(
      store: SurfaceStore(),
      comments: testCommentStore(),
      openWorkspace: opened.add,
    )..gateway = gateway;
  });

  SurfaceEnvelope envelope({String status = 'ready', bool posters = true}) =>
      mockEnvelope(
        payload: {
          ...threadsPayload(),
          if (posters) 'posters': posterRefs(),
          'poster_status': status,
        },
      );

  Widget chat(SurfaceEnvelope envelope) => testAppWithL10n(
    Scaffold(
      body: MockScope(
        binding: binding,
        child: ListView(
          key: const Key('chat-list'),
          children: [
            const SizedBox(height: 200),
            Builder(
              builder: (c) => MockSurfaceRenderer().build(
                c,
                SurfaceRenderRequest(envelope: envelope, onFailure: (_) {}),
              ),
            ),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    ),
  );

  testWidgets('the card is a poster strip with no WebView', (tester) async {
    await tester.pumpWidget(chat(envelope()));
    await tester.pump();
    expect(find.byKey(const Key('mock-poster-card')), findsOneWidget);
    expect(find.byType(TrustedHostView), findsNothing);
    expect(find.byType(WebViewWidget), findsNothing);
    // Fetched by reference, the first target pack only.
    expect(
      gateway.calls.map((c) => c.$2['poster_id']),
      containsAll(['p_android-m3e_populated', 'p_android-m3e_empty']),
    );
    // Its height is reserved from the poster aspect before images decode.
    final height = tester.getSize(find.byKey(const Key('mock-poster-card')));
    expect(height.height, greaterThan(height.width / 3 * (892 / 412) - 1));
    expect(find.text('Populated'), findsOneWidget);
    expect(find.text('Error'), findsOneWidget);
  });

  testWidgets('a vertical drag on the card scrolls the chat', (tester) async {
    await tester.pumpWidget(chat(envelope()));
    await tester.pump();
    final list = tester.state<ScrollableState>(find.byType(Scrollable));
    await tester.drag(
      find.byKey(const Key('mock-poster-card')),
      const Offset(0, -150),
    );
    await tester.pump();
    expect(list.position.pixels, greaterThan(100));
    expect(opened, isEmpty);
  });

  testWidgets('a tap opens the Studio', (tester) async {
    await tester.pumpWidget(chat(envelope()));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mock-poster-card')));
    expect(opened, ['s_m0c4d1e5f6a7']);
  });

  testWidgets('TalkBack reads the text fallback on the poster', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(chat(envelope()));
    await tester.pump();
    expect(
      tester.getSemantics(find.byKey(const Key('mock-poster-card'))),
      matchesSemantics(
        label: 'Threads list: five rows, filter chips and a FAB.',
        isImage: true,
        isButton: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  for (final status in ['unavailable', 'pending']) {
    testWidgets('posters $status: text fallback and Open Studio', (
      tester,
    ) async {
      await tester.pumpWidget(chat(envelope(status: status, posters: false)));
      await tester.pump();
      expect(find.byKey(const Key('mock-poster-fallback')), findsOneWidget);
      expect(find.textContaining('Threads list'), findsOneWidget);
      await tester.tap(find.byKey(const Key('mock-open-studio')));
      expect(opened, ['s_m0c4d1e5f6a7']);
    });
  }

  testWidgets('a poster that cannot be fetched falls back to text', (
    tester,
  ) async {
    gateway.postersFail = true; // macOS today: ui.mock.poster.get times out
    await tester.pumpWidget(chat(envelope()));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('mock-poster-fallback')), findsOneWidget);
    expect(find.byKey(const Key('mock-open-studio')), findsOneWidget);
  });

  testWidgets('ui.mock.posters turns a pending card into posters', (
    tester,
  ) async {
    await tester.pumpWidget(chat(envelope(status: 'pending', posters: false)));
    await tester.pump();
    expect(find.byKey(const Key('mock-poster-fallback')), findsOneWidget);
    binding.applyEvent('ui.mock.posters', {
      'surface_id': 's_m0c4d1e5f6a7',
      'revision': 2,
      'posters': posterRefs(),
      'poster_status': 'ready',
    });
    await tester.pump();
    expect(find.byKey(const Key('mock-poster-card')), findsOneWidget);
  });
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/buttons.dart';
import 'package:hermes_android/core/surfaces/mock/mock_wire.dart';

import 'fake_studio_page.dart';
import 'studio_harness.dart';

void main() {
  Future<StudioHarness> studio(
    WidgetTester tester,
    List<String> targets,
  ) async {
    final h = StudioHarness();
    await h.pump(
      tester,
      envelope: mockEnvelope(
        payload: {
          ...threadsPayload(),
          'pack': targets.first,
          'targets': targets,
        },
      ),
    );
    await h.ready(tester);
    return h;
  }

  testWidgets('one target: a single chip opens the platform menu', (
    tester,
  ) async {
    final h = await studio(tester, ['android-m3e']);
    expect(find.byKey(const Key('mock-platform-group')), findsNothing);
    expect(find.byKey(const Key('mock-platform-chip')), findsOneWidget);
    expect(find.text('Android'), findsOneWidget);
    await tester.tap(find.byKey(const Key('mock-platform-chip')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mock-add-platform-ios-26')), findsOneWidget);
    expect(find.byKey(const Key('mock-add-platform-macos-26')), findsOneWidget);
    expect(find.byKey(const Key('mock-add-platform-web-saas')), findsOneWidget);
    expect(h.page.of('render'), hasLength(1));
  });

  testWidgets('two targets: one segment each and More platforms', (
    tester,
  ) async {
    final h = await studio(tester, ['android-m3e', 'web-saas']);
    expect(find.byKey(const Key('mock-platform-group')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('mock-platform-group')),
        matching: find.byType(ConnectedButtonView),
      ),
      findsNWidgets(2),
    );
    expect(find.text('iOS'), findsNothing);
    await tester.tap(find.text('Web'));
    await tester.pump();
    expect(h.page.of('view').last['pack'], 'web-saas');
    expect(find.byKey(const Key('mock-more-platforms')), findsOneWidget);
  });

  testWidgets('four targets: four segments and no menu', (tester) async {
    await studio(tester, mockPacks);
    expect(
      find.descendant(
        of: find.byKey(const Key('mock-platform-group')),
        matching: find.byType(ConnectedButtonView),
      ),
      findsNWidgets(4),
    );
    expect(find.byKey(const Key('mock-more-platforms')), findsNothing);
  });

  testWidgets('an added platform is view state until kept', (tester) async {
    final h = await studio(tester, ['android-m3e']);
    await tester.tap(find.byKey(const Key('mock-platform-chip')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mock-add-platform-macos-26')));
    await tester.pumpAndSettle();
    // Previewed at once, no new revision, nothing stored yet.
    expect(h.page.of('view').last['pack'], 'macos-26');
    expect(h.page.of('render'), hasLength(1));
    expect(find.byKey(const Key('mock-platform-group')), findsOneWidget);
    expect(h.gateway.calls.where((c) => c.$1 == MockRpc.targets), isEmpty);
    await tester.tap(find.byKey(const Key('mock-keep-platforms')));
    await tester.pumpAndSettle();
    expect(h.gateway.calls.singleWhere((c) => c.$1 == MockRpc.targets).$2, {
      'surface_id': 's_m0c4d1e5f6a7',
      'targets': ['android-m3e', 'macos-26'],
    });
    // The next revision carries it: Keep goes away, the segment stays.
    await h.pump(
      tester,
      envelope: mockEnvelope(
        revision: 3,
        payload: {
          ...threadsPayload(),
          'targets': ['android-m3e', 'macos-26'],
        },
      ),
    );
    expect(find.byKey(const Key('mock-keep-platforms')), findsNothing);
    expect(find.text('macOS'), findsOneWidget);
  });
}

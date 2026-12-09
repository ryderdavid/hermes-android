// hmy-b9hc.4.8: the Studio's page is destroyed on memory pressure and
// loaded again on return, and a page whose process died is loaded again
// from the Studio (design MS8; placement rule W5).
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/trusted_host/webview_reclaim.dart';

import 'studio_harness.dart';

Finder _reopen() => find.descendant(
  of: find.byKey(const Key('mock-studio-unavailable')),
  matching: find.text('Open Studio'),
);

void main() {
  setUp(() => WebViewReclaim.instance = WebViewReclaim());
  tearDown(() => WebViewReclaim.instance.dispose());

  Future<void> trim(WidgetTester tester, int level) =>
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        WebViewReclaim.defaultChannel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('trimMemory', level),
        ),
        (_) {},
      );

  testWidgets('trim memory releases the page; Open Studio loads it again', (
    tester,
  ) async {
    final h = StudioHarness();
    await h.pump(tester);
    await h.ready(tester);
    final first = h.page;
    expect(first.of('render'), hasLength(1));

    await trim(tester, 15); // below TRIM_MEMORY_UI_HIDDEN: kept
    expect(first.disposed, isFalse);
    await trim(tester, WebViewReclaim.defaultTrimLevel);
    expect(first.disposed, isTrue);
    await tester.pumpAndSettle();
    // The mock's text and a way back, no page.
    expect(find.byKey(const Key('fake-studio-page')), findsNothing);
    expect(find.byKey(const Key('mock-studio-unavailable')), findsOneWidget);
    expect(find.text(h.envelope.fallbackText), findsOneWidget);

    await tester.tap(_reopen());
    await tester.pumpAndSettle();
    expect(h.pages, hasLength(2));
    expect(find.byKey(const Key('fake-studio-page')), findsOneWidget);
    await h.ready(tester);
    // The new page is given the mock again.
    expect(h.page.of('render').single['revision'], h.envelope.revision);
  });

  testWidgets('the released page is loaded again when the app returns', (
    tester,
  ) async {
    final h = StudioHarness();
    await h.pump(tester);
    await h.ready(tester);
    await trim(tester, WebViewReclaim.defaultTrimLevel);
    await tester.pumpAndSettle();
    expect(h.pages.single.disposed, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(h.pages, hasLength(2));
    await h.ready(tester);
    expect(h.page.of('render'), hasLength(1));
  });

  testWidgets('a page whose process died is loaded again from the Studio', (
    tester,
  ) async {
    final h = StudioHarness();
    await h.pump(tester);
    await h.ready(tester);
    final first = h.page;

    first.crash();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fake-studio-page')), findsNothing);
    expect(find.byKey(const Key('mock-studio-unavailable')), findsOneWidget);

    await tester.tap(_reopen());
    await tester.pumpAndSettle();
    expect(first.disposed, isTrue);
    expect(h.pages, hasLength(2));
    expect(find.byKey(const Key('fake-studio-page')), findsOneWidget);
    await h.ready(tester);
    expect(h.page.of('render').single['revision'], h.envelope.revision);
  });
}

// The Step 0 S0b harness (integration_test/workspace_open_test.dart) off
// device: the same steps in the real ChatScreen with a fake canvas page, so
// a broken step fails here before anyone holds a phone.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../integration_test/support/s0b_chat.dart';
import '../integration_test/support/workspace_open_probe.dart';
import 'support/canvas_chat_drawer_fixture.dart';
import 'support/fake_canvas.dart';

/// A page that says `ready` as soon as it is loaded, as the bundled one does.
class _ReadyPage extends FakeCanvasPage {
  @override
  Future<bool> load({
    required String assetPath,
    required String channelId,
    required List<String> allowedTypes,
    required Map<String, String> query,
  }) async {
    final ok = await super.load(
      assetPath: assetPath,
      channelId: channelId,
      allowedTypes: allowedTypes,
      query: query,
    );
    scheduleMicrotask(ready);
    return ok;
  }
}

Future<List<FakeCanvasPage>> _pumpChat(
  WidgetTester tester, {
  FakeCanvasPage Function() newPage = _ReadyPage.new,
}) async {
  mockCanvasImagePicker();
  final pages = <FakeCanvasPage>[];
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: preferredSupportedLocales(),
      localeListResolutionCallback: resolvePreferredLocale,
      home: s0bChatScreen(
        pageBackend: () {
          final page = newPage();
          pages.add(page);
          return page;
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return pages;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets('opens the canvas cold, warm and within the grace, times each '
      'step, and counts no live WebView once the grace has ended', (
    tester,
  ) async {
    final pages = await _pumpChat(tester);
    expect(countWebViews().live, 0);

    Future<WorkspaceOpenSample> open(String kind) async {
      final sample = await openCanvasWorkspace(tester, kind: kind);
      expect(sample.kind, kind);
      expect(sample.frameMs, greaterThanOrEqualTo(0));
      expect(sample.readyMs, greaterThanOrEqualTo(sample.frameMs));
      // No engine frame timings under a widget test: the UI-thread mark.
      expect(sample.rasterMs, isNull);
      expect(sample.firstFrameMs, sample.frameMs);
      expect(
        sample.toJson().keys,
        containsAll(['frame_ms', 'ready_ms', 'reused']),
      );
      expect(countWebViews().live, 1, reason: 'the open canvas page');
      await closeCanvasWorkspace(tester);
      await tester.pump();
      expect(countWebViews().live, 1, reason: 'kept for the grace');
      expect(pages.last.disposed, isFalse);
      return sample;
    }

    Future<void> pastGrace(String kind) async {
      await tester.pump(t1HostGrace);
      await tester.pump();
      expect(countWebViews().live, 0, reason: 'chat idle after $kind');
      expect(pages.last.disposed, isTrue);
    }

    expect((await open('cold')).reused, isFalse);
    await pastGrace('cold');
    expect((await open('warm')).reused, isFalse);
    expect(pages, hasLength(2), reason: 'after the grace a new page loads');
    expect(pages.last.of('init'), hasLength(1));
    await tester.pump(const Duration(seconds: 2));
    expect((await open('reopen')).reused, isTrue);
    expect(pages, hasLength(2), reason: 'within the grace the page is kept');
    expect(pages.last.of('init'), hasLength(2), reason: 'given the document');
    await pastGrace('reopen');
  });

  testWidgets('says which step failed when the page never loads', (
    tester,
  ) async {
    await _pumpChat(
      tester,
      newPage: () => FakeCanvasPage()..loadResult = false,
    );
    await expectLater(
      openCanvasWorkspace(tester, kind: 'cold'),
      throwsA(
        isA<TestFailure>().having(
          (e) => e.message,
          'message',
          contains('could not be loaded'),
        ),
      ),
    );
  });

  testWidgets('says which step failed when the page never says ready', (
    tester,
  ) async {
    await _pumpChat(tester, newPage: FakeCanvasPage.new);
    await expectLater(
      openCanvasWorkspace(
        tester,
        kind: 'cold',
        timeout: const Duration(seconds: 1),
      ),
      throwsA(
        isA<TestFailure>().having(
          (e) => e.message,
          'message',
          contains('never said ready'),
        ),
      ),
    );
  });

  test('the embedded canvas fixture matches web/canvas/fixtures', () {
    Object? file(String name) =>
        jsonDecode(File('web/canvas/fixtures/$name').readAsStringSync());
    expect(jsonDecode(s0bSampleDocumentJson), file('sample-document.json'));
    expect(jsonDecode(s0bSampleFactsJson), file('sample-facts.json'));
  });

  test('a log line is the prefix and one JSON object', () {
    final lines = <String>[];
    runZoned(
      () => s0bLog('mark', {'phase': 'baseline', 'webviews': 0}),
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => lines.add(line),
      ),
    );
    expect(lines.single, startsWith(s0bLogPrefix));
    expect(jsonDecode(lines.single.substring(s0bLogPrefix.length)), {
      'event': 'mark',
      'phase': 'baseline',
      'webviews': 0,
    });
  });
}

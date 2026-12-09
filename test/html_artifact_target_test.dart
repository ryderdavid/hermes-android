// Placement rule G5 in the expanded HTML view: a plain tap keeps its
// meaning in the page; Target mode, or a long press, picks the element.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/artifact_full_view.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/utils/html_artifact_preview.dart';
import 'package:hermes_android/core/utils/media_tags.dart';
import 'package:hermes_android/core/widgets/targeting_mode.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'support/l10n_test_utils.dart';

/// Taps that reached the page.
int _pageTaps = 0;

class _FakeWebViewPlatform extends WebViewPlatform {
  final List<_FakeController> controllers = [];

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    final controller = _FakeController(params);
    controllers.add(controller);
    return controller;
  }

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => _FakeNavigationDelegate(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _FakeWebViewWidget(params);
}

class _FakeController extends PlatformWebViewController {
  _FakeController(super.params) : super.implementation();

  final scripts = <String>[];

  /// What the page says is under the point: the JSON string, encoded once
  /// more as Android's WebView returns it.
  Object element = jsonEncode(
    jsonEncode({
      'tag': 'button',
      'id': 'buy',
      'classes': ['primary', 'large', 'extra'],
      'label': '',
      'text': '  Buy\n now  ',
    }),
  );

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> enableZoom(bool enabled) async {}

  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async {}

  @override
  Future<void> runJavaScript(String javaScript) async {}

  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async {
    scripts.add(javaScript);
    return element;
  }
}

class _FakeNavigationDelegate extends PlatformNavigationDelegate {
  _FakeNavigationDelegate(super.params) : super.implementation();

  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback onNavigationRequest,
  ) async {}

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {}
}

/// Stands in for the page: it counts the taps that reach it.
class _FakeWebViewWidget extends PlatformWebViewWidget {
  _FakeWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: const Key('fake-page'),
    behavior: HitTestBehavior.opaque,
    onTap: () => _pageTaps++,
    child: const SizedBox.expand(),
  );
}

class _Files implements RemoteFilesDataSource {
  @override
  Future<RemoteDirectory> defaultDirectory() async =>
      throw UnimplementedError();

  @override
  Future<List<RemoteFileEntry>> listDirectory(String path) async =>
      throw UnimplementedError();

  @override
  Future<RemoteTextPreview> readText(String path) async =>
      throw UnimplementedError();

  @override
  Future<RemoteFileDownload> download(String path) async => RemoteFileDownload(
    filename: 'page.html',
    bytes: utf8.encode('<html><body><button id="buy">Buy now</button>'),
  );
}

void main() {
  group('HtmlArtifactTarget', () {
    test('reads the page answer, bounded and on one line', () {
      final target = HtmlArtifactTarget.parse(
        jsonEncode({
          'tag': 'button',
          'id': 'buy',
          'classes': ['primary', 'large', 'extra'],
          'text': '  Buy\n now  ',
        }),
      )!;
      expect(target.classes, ['primary', 'large']);
      expect(target.describe(), '<button#buy.primary.large> "Buy now"');

      // An aria-label names the element before its text.
      expect(
        HtmlArtifactTarget.parse(
          jsonEncode({'tag': 'div', 'label': 'Chart', 'text': '1 2 3'}),
        )!.describe(),
        '<div> "Chart"',
      );
      final long = HtmlArtifactTarget.parse(
        jsonEncode({'tag': 'p', 'text': 'x' * 500}),
      )!;
      expect(long.text.length, 80);
      expect(long.text, endsWith('…'));
    });

    test('names no element for null, junk or a strange tag', () {
      expect(HtmlArtifactTarget.parse(null), isNull);
      expect(HtmlArtifactTarget.parse('null'), isNull);
      expect(HtmlArtifactTarget.parse('not json'), isNull);
      expect(HtmlArtifactTarget.parse(jsonEncode({'tag': '<b>'})), isNull);
    });

    test('the script asks for the point as a share of the view', () {
      final script = artifactElementAtScript(0.25, 1.7);
      expect(script, contains('elementFromPoint'));
      expect(script, contains('0.2500 * w'));
      expect(script, contains('1.0000 * h'));
    });
  });

  group('expanded HTML view', () {
    late _FakeWebViewPlatform platform;
    late TargetingModeController mode;
    late List<HtmlArtifactTarget> picked;

    setUp(() {
      platform = _FakeWebViewPlatform();
      WebViewPlatform.instance = platform;
      mode = TargetingModeController();
      picked = [];
      _pageTaps = 0;
    });
    tearDown(() => mode.dispose());

    Future<void> pump(WidgetTester tester, {bool longPress = false}) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(400, 800);
      addTearDown(tester.view.reset);
      final shown = ValueNotifier(MediaTagRef(path: '/w/page.html'));
      addTearDown(shown.dispose);
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: ArtifactFullViewBody(
              shown: shown,
              filesClient: _Files.new,
              targeting: mode,
              targetByLongPress: longPress,
              onTarget: picked.add,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fake-page')), findsOneWidget);
    }

    List<String> elementScripts() => [
      for (final script in platform.controllers.single.scripts)
        if (script.contains('elementFromPoint')) script,
    ];

    testWidgets('with Target mode off a tap reaches the page', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('fake-page')));
      await tester.pumpAndSettle();
      expect(_pageTaps, 1);
      expect(elementScripts(), isEmpty);
      expect(picked, isEmpty);
    });

    testWidgets('with Target mode on a tap picks the element instead', (
      tester,
    ) async {
      await pump(tester);
      mode.value = true;
      await tester.pump();
      final page = tester.getRect(find.byKey(const Key('fake-page')));
      await tester.tapAt(
        page.topLeft + Offset(page.width / 4, page.height / 2),
      );
      await tester.pumpAndSettle();
      expect(_pageTaps, 0);
      expect(elementScripts(), hasLength(1));
      expect(elementScripts().single, contains('0.2500 * w'));
      expect(elementScripts().single, contains('0.5000 * h'));
      expect(picked.single.describe(), '<button#buy.primary.large> "Buy now"');
    });

    testWidgets('a page that names nothing picks nothing', (tester) async {
      await pump(tester);
      platform.controllers.single.element = 'null';
      mode.value = true;
      await tester.pump();
      await tester.tap(find.byKey(const Key('fake-page')));
      await tester.pumpAndSettle();
      expect(elementScripts(), hasLength(1));
      expect(picked, isEmpty);
    });

    testWidgets('a long press picks with the mode off; a tap still reaches '
        'the page', (tester) async {
      await pump(tester, longPress: true);
      await tester.longPress(find.byKey(const Key('fake-page')));
      await tester.pumpAndSettle();
      expect(picked, hasLength(1));
      expect(_pageTaps, 0);
      await tester.tap(find.byKey(const Key('fake-page')));
      await tester.pumpAndSettle();
      expect(_pageTaps, 1);
      expect(picked, hasLength(1));
    });
  });
}

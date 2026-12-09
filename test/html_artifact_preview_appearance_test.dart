import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/html_poster.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/html_artifact_preview.dart';
import 'package:hermes_android/core/utils/media_tags.dart';
import 'package:hermes_android/core/widgets/html_artifact_preview.dart';
import 'package:hermes_android/core/widgets/media_artifact_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'support/fake_html_posters.dart';

/// Records what the preview asks of the platform WebView, so the
/// host-to-document appearance sync is testable without a real WebView.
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

  final List<String> loadedHtml = [];
  final List<String> scripts = [];
  _FakeNavigationDelegate? navigation;
  bool javaScriptEnabled = false;

  /// The last scheme any script set, or null when none ran.
  String? get lastScriptScheme {
    if (scripts.isEmpty) return null;
    return RegExp("setAttribute\\('data-hermes-color-scheme','(light|dark)'\\)")
        .firstMatch(scripts.last)
        ?.group(1);
  }

  void finishLoad() => navigation?.onPageFinished?.call('about:blank');

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {
    javaScriptEnabled = javaScriptMode == JavaScriptMode.unrestricted;
  }

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {
    navigation = handler as _FakeNavigationDelegate;
  }

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> enableZoom(bool enabled) async {}

  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async {
    loadedHtml.add(html);
  }

  @override
  Future<void> runJavaScript(String javaScript) async {
    scripts.add(javaScript);
  }

  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async =>
      'null';

  @override
  Future<void> addJavaScriptChannel(
    JavaScriptChannelParams javaScriptChannelParams,
  ) async {
    fail('the sandboxed preview must not add a JavaScript bridge');
  }
}

class _FakeNavigationDelegate extends PlatformNavigationDelegate {
  _FakeNavigationDelegate(super.params) : super.implementation();

  NavigationRequestCallback? onNavigationRequest;
  PageEventCallback? onPageFinished;

  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback onNavigationRequest,
  ) async {
    this.onNavigationRequest = onNavigationRequest;
  }

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {
    this.onPageFinished = onPageFinished;
  }
}

class _FakeWebViewWidget extends PlatformWebViewWidget {
  _FakeWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(key: Key('fake-webview'));
}

class _Files implements RemoteFilesDataSource {
  final Map<String, List<int>> files;
  _Files(this.files);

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
  Future<RemoteFileDownload> download(String path) async {
    final bytes = files[path];
    if (bytes == null) throw Exception('no such file: $path');
    return RemoteFileDownload(filename: path.split('/').last, bytes: bytes);
  }
}

const _adaptiveHtml =
    '<!doctype html><html lang="en"><head>'
    '<meta name="color-scheme" content="light dark">'
    '<meta name="hermes-color-scheme" content="adaptive">'
    '<style>:root{color-scheme:light dark}'
    ':root[data-hermes-color-scheme="dark"]{background:#000}</style>'
    '</head><body><button>count</button></body></html>';

const _plainHtml =
    '<!doctype html><html><head>'
    '<meta name="color-scheme" content="light dark">'
    '<style>@media (prefers-color-scheme: dark){body{background:#000}}'
    '</style></head><body>x</body></html>';

Uint8List _bytes(String html) => Uint8List.fromList(utf8.encode(html));

/// Hosts the shared preview under an app theme that the test can flip,
/// independently of the OS brightness the WebView would see.
Future<ValueNotifier<ThemeMode>> _pumpPreview(
  WidgetTester tester, {
  required String html,
  required ThemeMode themeMode,
}) async {
  final mode = ValueNotifier(themeMode);
  addTearDown(mode.dispose);
  await tester.pumpWidget(
    ValueListenableBuilder<ThemeMode>(
      valueListenable: mode,
      builder: (context, value, _) => MaterialApp(
        theme: hermesTheme(Brightness.light),
        darkTheme: hermesTheme(Brightness.dark),
        themeMode: value,
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 240,
            child: HtmlArtifactPreview(
              bytes: _bytes(html),
              backgroundColor: Colors.transparent, // test-only
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return mode;
}

Future<void> _setMode(
  WidgetTester tester,
  ValueNotifier<ThemeMode> mode,
  ThemeMode value,
) async {
  mode.value = value;
  await tester.pumpAndSettle();
}

void main() {
  late _FakeWebViewPlatform platform;

  setUp(() {
    platform = _FakeWebViewPlatform();
    WebViewPlatform.instance = platform;
  });

  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearPlatformBrightnessTestValue();
  });

  group('adaptive document', () {
    testWidgets('loads with the light app theme in its root attribute', (
      tester,
    ) async {
      await _pumpPreview(
        tester,
        html: _adaptiveHtml,
        themeMode: ThemeMode.light,
      );
      final controller = platform.controllers.single;
      final html = controller.loadedHtml.single;
      expect(
        html,
        contains('<html data-hermes-color-scheme="light" lang="en">'),
      );
      expect(html, contains(kArtifactPreviewCsp));
      expect(html, isNot(contains('<html data-hermes-color-scheme="dark"')));
      expect(controller.javaScriptEnabled, isTrue);
    });

    testWidgets('loads dark when the app forces dark over a light OS', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await _pumpPreview(
        tester,
        html: _adaptiveHtml,
        themeMode: ThemeMode.dark,
      );
      final controller = platform.controllers.single;
      expect(
        controller.loadedHtml.single,
        contains('<html data-hermes-color-scheme="dark"'),
      );
      controller.finishLoad();
      expect(controller.lastScriptScheme, 'dark');
    });

    testWidgets('loads light when the app forces light over a dark OS', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await _pumpPreview(
        tester,
        html: _adaptiveHtml,
        themeMode: ThemeMode.light,
      );
      final controller = platform.controllers.single;
      expect(
        controller.loadedHtml.single,
        contains('<html data-hermes-color-scheme="light"'),
      );
      controller.finishLoad();
      expect(controller.lastScriptScheme, 'light');
    });

    testWidgets('an app theme toggle updates the live document in place', (
      tester,
    ) async {
      final mode = await _pumpPreview(
        tester,
        html: _adaptiveHtml,
        themeMode: ThemeMode.light,
      );
      final controller = platform.controllers.single;
      controller.finishLoad();
      expect(controller.lastScriptScheme, 'light');

      await _setMode(tester, mode, ThemeMode.dark);
      expect(controller.lastScriptScheme, 'dark');

      await _setMode(tester, mode, ThemeMode.light);
      expect(controller.lastScriptScheme, 'light');

      // Same WebView and a single load: in-page state is never reset.
      expect(platform.controllers, hasLength(1));
      expect(controller.loadedHtml, hasLength(1));
      expect(
        controller.scripts,
        everyElement(
          anyOf(
            artifactColorSchemeScript(ArtifactColorScheme.light),
            artifactColorSchemeScript(ArtifactColorScheme.dark),
          ),
        ),
      );
    });

    testWidgets('system mode follows an OS brightness change', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await _pumpPreview(
        tester,
        html: _adaptiveHtml,
        themeMode: ThemeMode.system,
      );
      final controller = platform.controllers.single;
      expect(
        controller.loadedHtml.single,
        contains('data-hermes-color-scheme="light"'),
      );

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(controller.lastScriptScheme, 'dark');
      expect(controller.loadedHtml, hasLength(1));
    });

    testWidgets('a toggle during loading is re-applied when the page lands', (
      tester,
    ) async {
      final mode = await _pumpPreview(
        tester,
        html: _adaptiveHtml,
        themeMode: ThemeMode.light,
      );
      final controller = platform.controllers.single;
      // Markup was stamped light; the user switches to dark before the
      // page finishes, so the script may have hit the outgoing document.
      await _setMode(tester, mode, ThemeMode.dark);
      controller.scripts.clear();

      controller.finishLoad();
      expect(controller.lastScriptScheme, 'dark');
      expect(controller.loadedHtml, hasLength(1));
    });
  });

  group('documents without the opt-in are untouched', () {
    testWidgets('no attribute in the markup and no script on toggle', (
      tester,
    ) async {
      final mode = await _pumpPreview(
        tester,
        html: _plainHtml,
        themeMode: ThemeMode.light,
      );
      final controller = platform.controllers.single;
      expect(controller.loadedHtml.single, injectArtifactCsp(_plainHtml));

      controller.finishLoad();
      await _setMode(tester, mode, ThemeMode.dark);
      controller.finishLoad();
      expect(controller.scripts, isEmpty);
    });

    testWidgets('the opt-in only inside a comment or script does not count', (
      tester,
    ) async {
      const lookalike =
          '<!doctype html><!-- <meta name="hermes-color-scheme" '
          'content="adaptive"> --><html><head><script>"<meta '
          'name=hermes-color-scheme content=adaptive>"</script></head>'
          '<body>x</body></html>';
      final mode = await _pumpPreview(
        tester,
        html: lookalike,
        themeMode: ThemeMode.dark,
      );
      final controller = platform.controllers.single;
      expect(controller.loadedHtml.single, injectArtifactCsp(lookalike));

      controller.finishLoad();
      await _setMode(tester, mode, ThemeMode.light);
      expect(controller.scripts, isEmpty);
    });
  });

  group('adaptive document with an implied root', () {
    testWidgets('keeps a commented doctype first and stamps the root', (
      tester,
    ) async {
      const implied =
          '<!-- mock -->\n<!doctype html>'
          '<meta name="hermes-color-scheme" content="adaptive"><p>x</p>';
      await _pumpPreview(tester, html: implied, themeMode: ThemeMode.dark);
      final controller = platform.controllers.single;
      // The doctype stays first; the policy comes before every element.
      expect(
        controller.loadedHtml.single,
        startsWith(
          '<!-- mock -->\n<!doctype html>'
          '<meta http-equiv="Content-Security-Policy"',
        ),
      );
      expect(
        controller.loadedHtml.single,
        contains('<html data-hermes-color-scheme="dark"><meta name='),
      );
      controller.finishLoad();
      expect(controller.lastScriptScheme, 'dark');
    });
  });

  group('chat card', () {
    const plainRef = MediaTagRef(path: '/out/mock-v2.html');
    const ref = plainRef;

    Future<ValueNotifier<ThemeMode>> pumpCard(
      WidgetTester tester, {
      bool allowPreview = true,
      String html = _adaptiveHtml,
      MediaTagRef ref = plainRef,
      HtmlPosterService? posters,
    }) async {
      final mode = ValueNotifier(ThemeMode.light);
      addTearDown(mode.dispose);
      final files = _Files({ref.path: utf8.encode(html)});
      await tester.pumpWidget(
        ValueListenableBuilder<ThemeMode>(
          valueListenable: mode,
          builder: (context, value, _) => MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: hermesTheme(Brightness.light),
            darkTheme: hermesTheme(Brightness.dark),
            themeMode: value,
            home: Scaffold(
              body: SingleChildScrollView(
                child: SizedBox(
                  width: 320,
                  child: MediaArtifactCard(
                    ref: ref,
                    filesClient: () => files,
                    allowPreview: allowPreview,
                    posterService: posters,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return mode;
    }

    testWidgets('the card shows a poster in the app appearance and no live '
        'view; fullscreen follows the theme in place; a theme switch shows '
        'the other poster', (tester) async {
      final capturer = FakePosterCapturer();
      final mode = await pumpCard(
        tester,
        posters: fakePosterService(capturer: capturer),
      );
      expect(platform.controllers, isEmpty);
      expect(
        capturer.requests.single.html,
        contains('data-hermes-color-scheme="light"'),
      );
      expect(capturer.requests.single.html, contains(kArtifactPreviewCsp));

      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      final fullscreen = platform.controllers.single;
      expect(
        fullscreen.loadedHtml.single,
        contains('data-hermes-color-scheme="light"'),
      );

      await _setMode(tester, mode, ThemeMode.dark);
      expect(fullscreen.lastScriptScheme, 'dark');
      expect(fullscreen.loadedHtml, hasLength(1));
      // The card under the dialog now wants the dark poster.
      expect(capturer.requests, hasLength(2));
      expect(
        capturer.requests.last.html,
        contains('data-hermes-color-scheme="dark"'),
      );

      // Closing unloads the live page; only posters remain.
      await tester.tap(find.byKey(const Key('media-card-close-preview')));
      await tester.pumpAndSettle();
      expect(fullscreen.loadedHtml.last, '<!doctype html>');
      expect(HtmlArtifactPreview.debugLiveCount, 0);
      expect(platform.controllers, hasLength(1));
    });

    testWidgets('a streaming message still captures and mounts nothing', (
      tester,
    ) async {
      final capturer = FakePosterCapturer();
      await pumpCard(
        tester,
        allowPreview: false,
        posters: fakePosterService(capturer: capturer),
      );
      expect(platform.controllers, isEmpty);
      expect(capturer.requests, isEmpty);
    });

    testWidgets('a content-height opt-in no longer sizes the card: the poster '
        'keeps 9:8 and its expand button', (tester) async {
      await pumpCard(
        tester,
        html: _adaptiveHtml.replaceFirst(
          '</head>',
          '<meta name="hermes-inline-layout" content="content-height"></head>',
        ),
      );
      expect(platform.controllers, isEmpty);
      final card = find.byKey(Key('media-card-preview-${ref.path}'));
      final window = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(
        tester.getSize(card).height,
        htmlPreviewHeight(width: 320, safeWindowHeight: window.height),
      );
      expect(find.byKey(const Key('media-card-maximize')), findsOneWidget);
    });
  });
}

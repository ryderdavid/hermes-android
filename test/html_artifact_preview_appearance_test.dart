import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/html_artifact_preview.dart';
import 'package:hermes_android/core/utils/media_tags.dart';
import 'package:hermes_android/core/widgets/html_artifact_preview.dart';
import 'package:hermes_android/core/widgets/media_artifact_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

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
  Object measurement = 'null';
  final measurementScripts = <String>[];

  /// The last scheme any script set, or null when none ran.
  String? get lastScriptScheme {
    if (scripts.isEmpty) return null;
    return RegExp(
      "setAttribute\\('data-hermes-color-scheme','(light|dark)'\\)",
    ).firstMatch(scripts.last)?.group(1);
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
  Future<Object> runJavaScriptReturningResult(String javaScript) async {
    measurementScripts.add(javaScript);
    return measurement;
  }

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

void _longPressCard(WidgetTester tester, Finder surface) {
  final detector = find.ancestor(
    of: surface,
    matching: find.byWidgetPredicate(
      (w) => w is GestureDetector && w.onLongPress != null,
    ),
  );
  tester.widget<GestureDetector>(detector.first).onLongPress!();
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
      expect(
        controller.loadedHtml.single,
        startsWith(
          '<!-- mock -->\n<!doctype html>'
          '<html data-hermes-color-scheme="dark">',
        ),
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

    testWidgets('inline and fullscreen previews both follow the app theme', (
      tester,
    ) async {
      final mode = await pumpCard(tester);
      final inline = platform.controllers.single;
      expect(
        inline.loadedHtml.single,
        contains('data-hermes-color-scheme="light"'),
      );

      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      expect(platform.controllers, hasLength(2));
      final fullscreen = platform.controllers.last;
      expect(
        fullscreen.loadedHtml.single,
        contains('data-hermes-color-scheme="light"'),
      );

      await _setMode(tester, mode, ThemeMode.dark);
      expect(inline.lastScriptScheme, 'dark');
      expect(fullscreen.lastScriptScheme, 'dark');
      expect(inline.loadedHtml, hasLength(1));
      expect(fullscreen.loadedHtml, hasLength(1));
    });

    testWidgets('a streaming message still mounts no preview', (tester) async {
      await pumpCard(tester, allowPreview: false);
      expect(platform.controllers, isEmpty);
    });

    testWidgets('a content-height card grows and shrinks without reopening', (
      tester,
    ) async {
      await pumpCard(
        tester,
        html: _adaptiveHtml.replaceFirst('</head>', '$_inlineMeta</head>'),
      );
      final controller = platform.controllers.single;
      final card = find.byKey(Key('media-card-preview-${ref.path}'));
      final expand = find.byKey(const Key('media-card-maximize'));
      final bounded = tester.getSize(card).height;
      controller.measurement = 2.5;
      controller.finishLoad();
      await tester.pumpAndSettle();
      expect(tester.getSize(card).height, greaterThan(bounded));
      expect(tester.getSize(card).height, 802);
      expect(expand, findsNothing);
      final viewport = find.byType(Scrollable);
      final position = tester.state<ScrollableState>(viewport).position;
      await tester.dragFrom(tester.getCenter(card), const Offset(0, -180));
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(0));

      controller.measurement = '0.5';
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(tester.getSize(card).height, 162);
      expect(expand, findsNothing);
      expect(controller.loadedHtml, hasLength(1));

      for (final value in ['NaN', 100]) {
        controller.measurement = value;
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(tester.getSize(card).height, bounded);
        expect(expand, findsOneWidget);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      final reads = controller.measurementScripts.length;
      await tester.pump(const Duration(seconds: 1));
      expect(
        controller.measurementScripts,
        List.filled(reads, artifactContentHeightScript),
      );
    });

    testWidgets('a versioned content-height briefing that fits inline has '
        'no maximize but opens full view from its actions sheet; an '
        'ordinary content-height report gains nothing (acceptance §4.1)', (
      tester,
    ) async {
      const briefing = MediaTagRef(
        path: '/h/.hermes/artifacts/design/proj-1/brief/q3-briefing.r1.html',
      );
      final html = _adaptiveHtml.replaceFirst(
        '</head>',
        '$_inlineMeta<meta name="hermes-artifact" content="project=proj-1;'
            'artifact=brief;revision=od1;n=1;title=Q3 briefing"></head>',
      );
      await pumpCard(tester, html: html, ref: briefing);
      final controller = platform.controllers.single;
      controller.measurement = 1.2;
      controller.finishLoad();
      await tester.pumpAndSettle();
      final card = find.byKey(Key('media-card-preview-${briefing.path}'));
      expect(tester.getSize(card).height, greaterThan(300));
      // No chrome restored on the inline card.
      expect(find.byKey(const Key('media-card-maximize')), findsNothing);

      // The fake WebView is not hit-testable; call the card's own
      // long-press (on a device the platform view forwards to it).
      _longPressCard(tester, card);
      await tester.pumpAndSettle();
      final open = find.byKey(const Key('media-card-menu-open-full-view'));
      expect(open, findsOneWidget);
      expect(find.text('Open in full view'), findsOneWidget);
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-card-fullscreen-document')), findsOne);
      expect(platform.controllers, hasLength(2));
    });

    testWidgets('an ordinary content-height report offers no full view entry', (
      tester,
    ) async {
      await pumpCard(
        tester,
        html: _adaptiveHtml.replaceFirst('</head>', '$_inlineMeta</head>'),
      );
      final controller = platform.controllers.single;
      controller.measurement = 1.2;
      controller.finishLoad();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-card-maximize')), findsNothing);
      _longPressCard(
        tester,
        find.byKey(Key('media-card-preview-${plainRef.path}')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-card-menu-download')), findsOneWidget);
      expect(
        find.byKey(const Key('media-card-menu-open-full-view')),
        findsNothing,
      );
    });

    testWidgets('an ordinary HTML preview is not measured', (tester) async {
      await pumpCard(tester);
      final controller = platform.controllers.single..measurement = 1.5;
      controller.finishLoad();
      await tester.pump(const Duration(seconds: 1));
      expect(controller.measurementScripts, isEmpty);
      expect(find.byKey(const Key('media-card-maximize')), findsOneWidget);
    });
  });

  test('content-height opt-in requires a real meta in the head', () {
    expect(
      artifactOptsIntoInlineContentHeight('<head>$_inlineMeta</head>'),
      isTrue,
    );
    for (final text in [
      '<head><!-- $_inlineMeta --></head>',
      '<head><script>"$_inlineMeta"</script></head>',
      '<head></head><body>$_inlineMeta</body>',
      _adaptiveHtml,
    ]) {
      expect(artifactOptsIntoInlineContentHeight(text), isFalse, reason: text);
    }
  });
}

const _inlineMeta =
    '<meta name="hermes-inline-layout" content="content-height">';

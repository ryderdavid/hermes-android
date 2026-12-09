// HTML artifacts in the transcript are static posters; the live view runs
// only when expanded, one at a time (openspec
// `transcript-placement-and-streaming` tasks 6.1, 6.2, 6.4, 8.2, 8.4;
// rules W1, W4, W5).
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/artifact_full_view.dart';
import 'package:hermes_android/core/artifacts/html_poster.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/trusted_host/trust_tier.dart';
import 'package:hermes_android/core/trusted_host/webview_profile.dart';
import 'package:hermes_android/core/trusted_host/webview_reclaim.dart';
import 'package:hermes_android/core/utils/html_artifact_preview.dart';
import 'package:hermes_android/core/utils/media_tags.dart';
import 'package:hermes_android/core/widgets/html_artifact_preview.dart';
import 'package:hermes_android/core/widgets/media_artifact_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'support/fake_html_posters.dart';

/// Counts the platform WebViews the app creates.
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

  /// Whether the page was unloaded after its document loaded.
  bool get unloaded =>
      loadedHtml.length > 1 && loadedHtml.last == '<!doctype html>';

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
  Future<void> loadHtmlString(String html, {String? baseUrl}) async {
    loadedHtml.add(html);
  }

  @override
  Future<void> runJavaScript(String javaScript) async {}

  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async =>
      'null';
}

/// Records which profile each live view asks for, and how many documents
/// its WebView had loaded by then.
class _RecordingProfiles extends WebViewProfiles {
  final List<(TrustTier, int)> asked = [];

  @override
  Future<bool> use(WebViewController controller, TrustTier tier) async {
    asked.add((
      tier,
      (controller.platform as _FakeController).loadedHtml.length,
    ));
    return true;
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

class _FakeWebViewWidget extends PlatformWebViewWidget {
  _FakeWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(key: Key('fake-webview'));
}

class _Files implements RemoteFilesDataSource {
  _Files(this.files);
  final Map<String, List<int>> files;

  @override
  Future<RemoteFileDownload> download(String path) async {
    final bytes = files[path];
    if (bytes == null) throw Exception('no such file: $path');
    return RemoteFileDownload(filename: path.split('/').last, bytes: bytes);
  }

  @override
  Future<RemoteDirectory> defaultDirectory() => throw UnimplementedError();

  @override
  Future<List<RemoteFileEntry>> listDirectory(String path) =>
      throw UnimplementedError();

  @override
  Future<RemoteTextPreview> readText(String path) => throw UnimplementedError();
}

String _path(int i) => '/out/board-$i.html';
List<int> _html(int i) =>
    utf8.encode('<!doctype html><html><body><h1>Board $i</h1></body></html>');

Finder get _posters => find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.key is ValueKey<String> &&
      (widget.key! as ValueKey<String>).value.startsWith('media-card-poster-'),
);

/// A transcript of [count] HTML artifacts, all built at once.
Future<ValueNotifier<ThemeMode>> _pumpTranscript(
  WidgetTester tester, {
  required HtmlPosterService posters,
  int count = 10,
  List<int>? only,
  bool allowPreview = true,
  ThemeMode themeMode = ThemeMode.light,
}) async {
  final mode = ValueNotifier(themeMode);
  addTearDown(mode.dispose);
  final files = _Files({for (var i = 0; i < count; i++) _path(i): _html(i)});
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
            child: Column(
              children: [
                for (final i in only ?? List.generate(count, (i) => i))
                  SizedBox(
                    width: 320,
                    child: MediaArtifactCard(
                      key: ValueKey(_path(i)),
                      ref: MediaTagRef(path: _path(i)),
                      filesClient: () => files,
                      allowPreview: allowPreview,
                      posterService: posters,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return mode;
}

void main() {
  late _FakeWebViewPlatform platform;
  late _RecordingProfiles profiles;

  setUp(() {
    platform = _FakeWebViewPlatform();
    WebViewPlatform.instance = platform;
    profiles = _RecordingProfiles();
    WebViewProfiles.instance = profiles;
    WebViewReclaim.instance = WebViewReclaim();
  });
  tearDown(() {
    WebViewReclaim.instance.dispose();
    WebViewProfiles.instance = WebViewProfiles();
  });

  group('posters (6.1)', () {
    testWidgets('ten HTML cards show posters, captured one at a time, and '
        'create no WebView', (tester) async {
      final capturer = FakePosterCapturer();
      await _pumpTranscript(
        tester,
        posters: fakePosterService(capturer: capturer),
      );
      expect(_posters, findsNWidgets(10));
      expect(capturer.requests, hasLength(10));
      expect(capturer.maxLive, 1);
      expect(capturer.live, 0);
      expect(platform.controllers, isEmpty);
      expect(find.byType(HtmlArtifactPreview), findsNothing);
      expect(HtmlArtifactPreview.debugLiveCount, 0);

      // Scrolling past them changes nothing.
      await tester.drag(find.byType(Scrollable), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(platform.controllers, isEmpty);
      expect(capturer.requests, hasLength(10));
    });

    testWidgets('each capture draws the served document at the reserved '
        'poster size', (tester) async {
      final capturer = FakePosterCapturer();
      await _pumpTranscript(
        tester,
        count: 1,
        posters: fakePosterService(capturer: capturer),
      );
      final request = capturer.requests.single;
      expect(
        request.html,
        serveArtifactHtml(utf8.decode(_html(0)), ArtifactColorScheme.light),
      );
      expect(request.html, contains(kArtifactPreviewCsp));
      expect(request.html, contains(kArtifactRemoveWebRtcScript));
      expect(request.width, 320);
      final window = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(
        request.height,
        htmlPreviewHeight(width: 320, safeWindowHeight: window.height),
      );
      // The poster fills exactly the space reserved for it.
      expect(
        tester.getSize(find.byKey(Key('media-card-preview-${_path(0)}'))),
        Size(320, request.height),
      );
    });

    testWidgets('three artifacts are captured one after another; the space '
        'is reserved while they wait', (tester) async {
      final single = FakePosterCapturer(hold: Completer<void>());
      final service = fakePosterService(capturer: single);
      final files2 = _Files({for (var i = 0; i < 3; i++) _path(i): _html(i)});
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: hermesTheme(Brightness.light),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  for (var i = 0; i < 3; i++)
                    SizedBox(
                      width: 200,
                      child: MediaArtifactCard(
                        ref: MediaTagRef(path: _path(i)),
                        filesClient: () => files2,
                        allowPreview: true,
                        posterService: service,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump();
      }
      expect(single.requests, hasLength(1));
      expect(single.live, 1);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith(
                'media-card-poster-pending-',
              ),
        ),
        findsNWidgets(3),
      );
      single.hold!.complete();
      await tester.pumpAndSettle();
      expect(single.requests, hasLength(3));
      expect(single.maxLive, 1);
      expect(_posters, findsNWidgets(3));
    });

    testWidgets('a card that goes away before its turn is not captured', (
      tester,
    ) async {
      final capturer = FakePosterCapturer(hold: Completer<void>());
      final service = fakePosterService(capturer: capturer);
      final files = _Files({_path(0): _html(0), _path(1): _html(1)});
      Widget transcript(List<int> shown) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: hermesTheme(Brightness.light),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                for (final i in shown)
                  SizedBox(
                    key: ValueKey(i),
                    width: 200,
                    child: MediaArtifactCard(
                      ref: MediaTagRef(path: _path(i)),
                      filesClient: () => files,
                      allowPreview: true,
                      posterService: service,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpWidget(transcript([0, 1]));
      for (var i = 0; i < 5; i++) {
        await tester.pump();
      }
      expect(capturer.requests, hasLength(1));
      await tester.pumpWidget(transcript([0]));
      capturer.hold!.complete();
      await tester.pumpAndSettle();
      expect(capturer.requests, hasLength(1));
      expect(_posters, findsOneWidget);
    });

    testWidgets('a streaming message captures nothing', (tester) async {
      final capturer = FakePosterCapturer();
      await _pumpTranscript(
        tester,
        count: 3,
        allowPreview: false,
        posters: fakePosterService(capturer: capturer),
      );
      expect(capturer.requests, isEmpty);
      expect(_posters, findsNothing);
      expect(platform.controllers, isEmpty);
    });

    testWidgets('a failed capture shows the plain file card, which still '
        'opens the live document', (tester) async {
      final capturer = FakePosterCapturer(fail: true);
      await _pumpTranscript(
        tester,
        count: 1,
        posters: fakePosterService(capturer: capturer),
      );
      expect(_posters, findsNothing);
      expect(find.text('board-0.html'), findsOneWidget);
      expect(
        find.byKey(Key('media-card-download-${_path(0)}')),
        findsOneWidget,
      );
      expect(platform.controllers, isEmpty);

      await tester.tap(find.byKey(const Key('media-card-maximize')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-card-close-preview')), findsOne);
      expect(platform.controllers, hasLength(1));
      expect(HtmlArtifactPreview.debugLiveCount, 1);

      // Back destroys it; the card is the file card again.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(HtmlArtifactPreview.debugLiveCount, 0);
      expect(platform.controllers.single.unloaded, isTrue);
      expect(find.text('board-0.html'), findsOneWidget);

      // A tap on the card opens it too.
      await tester.tap(find.text('board-0.html'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-card-close-preview')), findsOne);
      // The failure is remembered: no second capture for the same poster.
      expect(capturer.requests, hasLength(1));
    });
  });

  group('poster cache (6.2)', () {
    testWidgets('a reopened chat shows cached posters and creates no '
        'WebView, after a restart too', (tester) async {
      final capturer = FakePosterCapturer();
      final store = MemoryPosterStore();
      final service = fakePosterService(capturer: capturer, store: store);
      await _pumpTranscript(tester, count: 4, posters: service);
      expect(capturer.requests, hasLength(4));

      // Leave the chat and come back.
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpTranscript(tester, count: 4, posters: service);
      expect(_posters, findsNWidgets(4));
      expect(capturer.requests, hasLength(4));

      // A new process: memory is empty, the stored posters remain.
      await tester.pumpWidget(const SizedBox.shrink());
      final fresh = FakePosterCapturer();
      await _pumpTranscript(
        tester,
        count: 4,
        posters: fakePosterService(capturer: fresh, store: store),
      );
      expect(_posters, findsNWidgets(4));
      expect(fresh.requests, isEmpty);
      expect(platform.controllers, isEmpty);
    });

    testWidgets('a theme switch shows the other poster, captured once', (
      tester,
    ) async {
      final capturer = FakePosterCapturer();
      final service = fakePosterService(capturer: capturer);
      final mode = await _pumpTranscript(tester, count: 1, posters: service);
      expect(capturer.requests, hasLength(1));

      mode.value = ThemeMode.dark;
      await tester.pumpAndSettle();
      expect(capturer.requests, hasLength(2));
      expect(_posters, findsOneWidget);

      mode.value = ThemeMode.light;
      await tester.pumpAndSettle();
      mode.value = ThemeMode.dark;
      await tester.pumpAndSettle();
      expect(capturer.requests, hasLength(2));
      // Drawn over each appearance's own surface.
      expect(
        capturer.requests.last.background,
        isNot(capturer.requests.first.background),
      );
    });

    test('keys name the content hash, width bucket and appearance', () {
      final bytes = Uint8List.fromList(_html(1));
      HtmlPosterKey key(double width, ArtifactColorScheme scheme) =>
          HtmlPosterKey.of(
            bytes,
            width: posterWidthBucket(width),
            pixelRatio: 2.625,
            scheme: scheme,
          );
      final light = key(331, ArtifactColorScheme.light);
      expect(key(325, ArtifactColorScheme.light), light);
      expect(key(340, ArtifactColorScheme.light), isNot(light));
      expect(key(331, ArtifactColorScheme.dark), isNot(light));
      expect(
        HtmlPosterKey.of(
          Uint8List.fromList(_html(2)),
          width: 336,
          pixelRatio: 2.625,
          scheme: ArtifactColorScheme.light,
        ),
        isNot(light),
      );
      expect(
        light.fileName,
        matches(RegExp(r'^[0-9a-f]{64}-w336-p263-light\.png$')),
      );
    });
  });

  group('one live view, only when expanded (6.4)', () {
    Widget live(Key key, {double height = 200}) => SizedBox(
      height: height,
      child: HtmlArtifactPreview(
        key: key,
        bytes: Uint8List.fromList(_html(0)),
        backgroundColor: Colors.transparent, // test-only
      ),
    );

    Future<void> pump(WidgetTester tester, List<Widget> children) =>
        tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: Column(children: children)),
          ),
        );

    testWidgets('opening a second live view releases the first', (
      tester,
    ) async {
      await pump(tester, [live(const Key('a'))]);
      await tester.pumpAndSettle();
      expect(HtmlArtifactPreview.debugLiveCount, 1);
      await pump(tester, [live(const Key('a')), live(const Key('b'))]);
      await tester.pumpAndSettle();
      expect(platform.controllers, hasLength(2));
      expect(HtmlArtifactPreview.debugLiveCount, 1);
      expect(platform.controllers.first.unloaded, isTrue);
      expect(find.byKey(const Key('fake-webview')), findsOneWidget);
      expect(find.byKey(const Key('html-artifact-reload')), findsOneWidget);

      // Refresh takes the slot back.
      await tester.tap(find.byKey(const Key('html-artifact-reload')));
      await tester.pumpAndSettle();
      expect(platform.controllers, hasLength(3));
      expect(platform.controllers[1].unloaded, isTrue);
      expect(HtmlArtifactPreview.debugLiveCount, 1);
      expect(find.byKey(const Key('fake-webview')), findsOneWidget);
    });

    testWidgets('background destroys the WebView; returning loads afresh', (
      tester,
    ) async {
      await pump(tester, [live(const Key('a'))]);
      await tester.pumpAndSettle();
      final first = platform.controllers.single;

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      expect(HtmlArtifactPreview.debugLiveCount, 0);
      expect(first.unloaded, isTrue);
      expect(find.byKey(const Key('fake-webview')), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(platform.controllers, hasLength(2));
      expect(
        platform.controllers.last.loadedHtml.single,
        first.loadedHtml.first,
      );
      expect(HtmlArtifactPreview.debugLiveCount, 1);
      expect(find.byKey(const Key('fake-webview')), findsOneWidget);
    });

    /// `MainActivity` forwarding `onTrimMemory` at [level].
    Future<void> trim(WidgetTester tester, int level) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          WebViewReclaim.defaultChannel.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('trimMemory', level),
          ),
          (_) {},
        );

    testWidgets('memory pressure destroys the WebView; Refresh reloads it', (
      tester,
    ) async {
      await pump(tester, [live(const Key('a'))]);
      await tester.pumpAndSettle();
      await trim(tester, WebViewReclaim.defaultTrimLevel);
      await tester.pumpAndSettle();
      expect(HtmlArtifactPreview.debugLiveCount, 0);
      expect(platform.controllers.single.unloaded, isTrue);
      expect(find.byKey(const Key('fake-webview')), findsNothing);
      await tester.tap(find.byKey(const Key('html-artifact-reload')));
      await tester.pumpAndSettle();
      expect(platform.controllers, hasLength(2));
      expect(HtmlArtifactPreview.debugLiveCount, 1);
    });

    testWidgets('it follows the canvas trim level, not its own signal (8.2)', (
      tester,
    ) async {
      await pump(tester, [live(const Key('a'))]);
      await tester.pumpAndSettle();
      // Flutter's own memory-pressure call and trims below the level keep
      // the page.
      tester.binding.handleMemoryPressure();
      await trim(tester, WebViewReclaim.defaultTrimLevel - 1);
      await tester.pumpAndSettle();
      expect(HtmlArtifactPreview.debugLiveCount, 1);
      expect(platform.controllers.single.unloaded, isFalse);
      // The canvas's signal destroys it, at once, without a frame.
      WebViewReclaim.instance.onTrimMemory(WebViewReclaim.defaultTrimLevel);
      expect(HtmlArtifactPreview.debugLiveCount, 0);
      expect(platform.controllers.single.unloaded, isTrue);
    });

    testWidgets('memory pressure while hidden loads afresh on return', (
      tester,
    ) async {
      await pump(tester, [live(const Key('a'))]);
      await tester.pumpAndSettle();
      final first = platform.controllers.single;
      // Hidden comes before paused; the trim can land in between.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await trim(tester, WebViewReclaim.defaultTrimLevel);
      await tester.pumpAndSettle();
      expect(HtmlArtifactPreview.debugLiveCount, 0);
      expect(first.unloaded, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(platform.controllers, hasLength(2));
      expect(HtmlArtifactPreview.debugLiveCount, 1);
      expect(find.byKey(const Key('html-artifact-reload')), findsNothing);
    });

    testWidgets('each live WebView takes the T2 profile before it loads '
        '(W4, 8.4)', (tester) async {
      await pump(tester, [live(const Key('a'))]);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(platform.controllers, hasLength(2));
      expect(profiles.asked, [(TrustTier.t2, 0), (TrustTier.t2, 0)]);
      expect(TrustTier.t2.profileName, isNot(TrustTier.t1.profileName));
    });

    testWidgets('closing the chat full view destroys its WebView', (
      tester,
    ) async {
      final shown = ValueNotifier(MediaTagRef(path: _path(0)));
      addTearDown(shown.dispose);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ArtifactFullViewBody(
              shown: shown,
              filesClient: () => _Files({_path(0): _html(0)}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(HtmlArtifactPreview.debugLiveCount, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(HtmlArtifactPreview.debugLiveCount, 0);
      expect(platform.controllers.single.unloaded, isTrue);
    });
  });
}

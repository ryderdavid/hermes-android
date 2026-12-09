// Placement rule W2 (transcript-placement-and-streaming task 2.2): the
// WebView provider starts once, in the background, when a surface whose
// workspace is a WebView first becomes visible; never at launch.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/services/appearance_preferences.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_preview.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/trusted_host/webview_start_up.dart';
import 'package:hermes_android/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../integration_test/support/s0b_chat.dart';
import 'support/canvas_chat_drawer_fixture.dart';
import 'support/fake_canvas.dart';

const _channel = MethodChannel('test/webview_startup');

/// Answers `startUp` with [answer] and records every call.
List<String> _mockNative({Object? answer = 'started', bool throws = false}) {
  final calls = <String>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_channel, (call) async {
        calls.add(call.method);
        if (throws) throw PlatformException(code: 'boom');
        return answer;
      });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null),
  );
  return calls;
}

/// Makes [WebViewStartUp.instance] a fresh one on the test channel.
List<String> _installInstance() {
  final calls = _mockNative();
  final previous = WebViewStartUp.instance;
  WebViewStartUp.instance = WebViewStartUp(
    channel: _channel,
    supportedPlatform: true,
  );
  addTearDown(() => WebViewStartUp.instance = previous);
  return calls;
}

class _MemoryCredentialStore implements CredentialStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  String? readCached(String key) => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

void main() {
  group('WebViewStartUp', () {
    test('asks the native side once, however often it is called', () async {
      final calls = _mockNative();
      final startUp = WebViewStartUp(
        channel: _channel,
        supportedPlatform: true,
      );
      expect(startUp.requested, isFalse);
      final first = startUp.ensureStarted();
      expect(startUp.requested, isTrue);
      expect(await first, WebViewStartUpResult.started);
      expect(await startUp.ensureStarted(), WebViewStartUpResult.started);
      expect(calls, ['startUp']);
    });

    test('maps the native answers', () async {
      _mockNative(answer: 'failed');
      expect(
        await WebViewStartUp(
          channel: _channel,
          supportedPlatform: true,
        ).ensureStarted(),
        WebViewStartUpResult.failed,
      );
    });

    test('a platform error is a failure, not a crash', () async {
      _mockNative(throws: true);
      expect(
        await WebViewStartUp(
          channel: _channel,
          supportedPlatform: true,
        ).ensureStarted(),
        WebViewStartUpResult.failed,
      );
    });

    test('with no native side it is unsupported', () async {
      expect(
        await WebViewStartUp(
          channel: const MethodChannel('test/webview_startup_absent'),
          supportedPlatform: true,
        ).ensureStarted(),
        WebViewStartUpResult.unsupported,
      );
    });

    test('off Android nothing is sent', () async {
      final calls = _mockNative();
      expect(
        await WebViewStartUp(
          channel: _channel,
          supportedPlatform: false,
        ).ensureStarted(),
        WebViewStartUpResult.unsupported,
      );
      expect(calls, isEmpty);
    });
  });

  group('WebViewWarmUp', () {
    testWidgets('asks once its first frame is drawn, and only once', (
      tester,
    ) async {
      final calls = _mockNative();
      final startUp = WebViewStartUp(
        channel: _channel,
        supportedPlatform: true,
      );
      expect(startUp.requested, isFalse);
      await tester.pumpWidget(
        WebViewWarmUp(startUp: startUp, child: const SizedBox()),
      );
      expect(startUp.requested, isTrue);
      await tester.pump();
      expect(calls, ['startUp']);

      // More previews later in the session send nothing more.
      await tester.pumpWidget(
        Column(
          children: [
            WebViewWarmUp(startUp: startUp, child: const SizedBox()),
            WebViewWarmUp(startUp: startUp, child: const SizedBox()),
          ],
        ),
      );
      await tester.pump();
      expect(calls, ['startUp']);
    });
  });

  group('canvas preview', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({'verbose_mode': false});
      surfacesEnabled.value = true;
    });
    tearDown(() => surfacesEnabled.value = false);

    testWidgets('the first canvas in the chat starts the WebView before any '
        'tap', (tester) async {
      final calls = _installInstance();
      mockCanvasImagePicker();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: preferredSupportedLocales(),
          localeListResolutionCallback: resolvePreferredLocale,
          home: s0bChatScreen(pageBackend: FakeCanvasPage.new),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CanvasPreview), findsOneWidget);
      expect(calls, ['startUp']);
    });

    testWidgets('a canvas that cannot open a workspace here warms nothing', (
      tester,
    ) async {
      final calls = _installInstance();
      final gateway = FakeCanvasGateway(document: pageSampleDocument());
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: preferredSupportedLocales(),
          localeListResolutionCallback: resolvePreferredLocale,
          home: Builder(
            builder: (context) => CanvasSurfaceRenderer().build(
              context,
              SurfaceRenderRequest(
                envelope: gateway.envelope,
                onFailure: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(CanvasPreview), findsOneWidget);
      expect(find.byType(WebViewWarmUp), findsNothing);
      expect(calls, isEmpty);
    });
  });

  testWidgets('launch starts no WebView', (tester) async {
    appearanceSelection.value = const AppearanceSettings();
    final calls = _installInstance();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final manager = await ConnectionManager.create(
      prefs,
      credentialStore: _MemoryCredentialStore(),
    );
    await manager.saveConnection('Home', '127.0.0.1', 18642, 'test-key');
    await prefs.setString(
      'last_connection_id',
      manager.getConnections().single.id,
    );
    await tester.pumpWidget(HermesApp(connManager: manager));
    // The workspace keeps polling, so advance time rather than settle.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(WebViewStartUp.instance.requested, isFalse);
    expect(calls, isEmpty);
  });

  test('androidx.webkit is pinned to 1.17.x and start-up is wired', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('implementation("androidx.webkit:webkit:1.17.'));
    expect(gradle, isNot(contains('androidx.webkit:webkit:1.15')));
    final native = File(
      'android/app/src/main/kotlin/com/hermesagent/hermes_android/'
      'trustedhost/WebViewStartUp.kt',
    ).readAsStringSync();
    expect(native, contains('WebViewCompat.startUpWebView('));
    expect(native, contains(WebViewStartUp.defaultChannel.name));
    // MainActivity only registers the channel; nothing starts at launch.
    final activity = File(
      'android/app/src/main/kotlin/com/hermesagent/hermes_android/'
      'MainActivity.kt',
    ).readAsStringSync();
    expect(activity, contains('WebViewStartUp(this).register('));
    expect(activity, isNot(contains('startUpWebView')));
  });
}

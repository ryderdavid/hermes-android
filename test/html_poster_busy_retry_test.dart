// The HTML poster capture asks again while the native side answers `busy`
// (the Studio poster strip or a Vega-Lite capture holds the capture
// WebView), as the trusted capture does; past the limit it fails and the
// card shows its fallback (hmy-a70o).

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/html_poster.dart';
import 'package:hermes_android/core/utils/html_artifact_preview.dart';

import 'support/fake_html_posters.dart';

const _channel = MethodChannel('com.hermesagent.hermes_android/html_poster');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final calls = <String>[];

  /// Answers `busy` [busyReplies] times, then the fake PNG.
  void nativeSide({required int busyReplies}) {
    var busy = busyReplies;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call.method);
          if (busy > 0) {
            busy--;
            throw PlatformException(code: 'busy');
          }
          return kFakePosterPng;
        });
  }

  setUp(calls.clear);
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null),
  );

  final key = HtmlPosterKey.of(
    Uint8List.fromList([1, 2, 3]),
    width: 320,
    pixelRatio: 2,
    scheme: ArtifactColorScheme.light,
  );
  HtmlPosterService service() => HtmlPosterService(
    capturer: const PlatformHtmlPosterCapturer(busyRetryDelay: Duration.zero),
    store: MemoryPosterStore(),
  );
  HtmlPosterRequest document() => const HtmlPosterRequest(
    html: '<p>hi</p>',
    width: 320,
    height: 240,
    background: Color(0x00000000),
  );

  test('busy, then success, gives a poster', () async {
    nativeSide(busyReplies: 2);
    final posters = service();

    final png = await posters.poster(key, request: document);

    expect(png, kFakePosterPng);
    expect(calls, ['capture', 'capture', 'capture']);
    expect(posters.hasFailed(key), isFalse);
  });

  test('busy past the limit gives the fallback', () async {
    nativeSide(busyReplies: kPosterBusyAttempts);
    final posters = service();

    final png = await posters.poster(key, request: document);

    expect(png, isNull);
    expect(calls, List.filled(kPosterBusyAttempts, 'capture'));
    expect(posters.hasFailed(key), isTrue);
  });

  test('another refusal is not asked again', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call.method);
          throw PlatformException(code: 'bad_args');
        });

    final png = await service().poster(key, request: document);

    expect(png, isNull);
    expect(calls, ['capture']);
  });

  test('the trusted capture shares the retry', () async {
    nativeSide(busyReplies: 1);

    final png =
        await const PlatformHtmlPosterCapturer(
          busyRetryDelay: Duration.zero,
        ).capture(
          const HtmlPosterRequest.trusted(
            trustedPage: TrustedPosterPage(
              assetPath: 'assets/vega_lite/index.html',
              allowedTypes: ['ready', 'rendered'],
              message: {'type': 'render'},
            ),
            width: 320,
            height: 240,
            background: Color(0x00000000),
          ),
        );

    expect(png, kFakePosterPng);
    expect(calls, ['captureTrusted', 'captureTrusted']);
  });
}

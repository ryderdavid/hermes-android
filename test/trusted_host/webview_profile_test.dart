// The live HTML view asks MainActivity for its tier's WebView profile
// (openspec `transcript-placement-and-streaming` 8.4, rule W4).
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/trusted_host/trust_tier.dart';
import 'package:hermes_android/core/trusted_host/webview_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = WebViewProfiles.defaultChannel;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('sends the plugin WebView id and the tier profile name', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return true;
    });
    expect(await WebViewProfiles().useFor(7, TrustTier.t2), isTrue);
    expect(calls.single.method, 'setProfile');
    expect(calls.single.arguments, {'webView': 7, 'profile': 'hermes-t2'});
  });

  test('a refusal or a missing handler leaves the default profile', () async {
    messenger.setMockMethodCallHandler(channel, (_) async => false);
    expect(await WebViewProfiles().useFor(7, TrustTier.t2), isFalse);
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'refused'),
    );
    expect(await WebViewProfiles().useFor(7, TrustTier.t2), isFalse);
    messenger.setMockMethodCallHandler(channel, null);
    expect(await WebViewProfiles().useFor(7, TrustTier.t2), isFalse);
  });
}

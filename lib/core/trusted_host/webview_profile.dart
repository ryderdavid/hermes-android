import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'trust_tier.dart';

/// Puts a `webview_flutter` WebView in its trust tier's storage profile
/// (placement rule W4), so a T2 live view cannot read the T1 host's
/// storage. The T1 host sets its profile natively; this is for views the
/// plugin creates.
///
/// `MainActivity` answers `setProfile` on [defaultChannel] with whether the
/// profile was set. It is not set where the device's WebView lacks
/// multi-profile support, or when the view was already used; the view then
/// stays on the default profile.
class WebViewProfiles {
  WebViewProfiles({MethodChannel? channel})
    : _channel = channel ?? defaultChannel;

  static const MethodChannel defaultChannel = MethodChannel(
    'com.hermesagent.hermes_android/webview_profile',
  );

  /// The app's one instance. Tests replace it.
  static WebViewProfiles instance = WebViewProfiles();

  final MethodChannel _channel;

  /// Moves [controller]'s WebView to [tier]'s profile. Call it before the
  /// view loads anything: a used WebView keeps its profile.
  Future<bool> use(WebViewController controller, TrustTier tier) async {
    final platform = controller.platform;
    if (platform is! AndroidWebViewController) return false;
    return useFor(platform.webViewIdentifier, tier);
  }

  /// Moves the plugin's WebView with identifier [webView] to [tier]'s
  /// profile.
  Future<bool> useFor(int webView, TrustTier tier) async {
    try {
      final set = await _channel.invokeMethod<bool>('setProfile', {
        'webView': webView,
        'profile': tier.profileName,
      });
      return set ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

# Verify the phone-local MCP sign-in

In Android Settings for a paired Desktop Gateway, choose **MCP server sign-in** and enter the configured server name (not a URL). The app opens the authorization page in an external browser. Return to Settings for the gateway-confirmed outcome. No chat or new gateway endpoint is involved.

The gateway must support `mcp.servers.oauth.{start,callback,poll,cancel}`, return the requested `client_redirect_uri` in an HTTPS S256 authorization-code URL, and supply OAuth state. An incompatible fixed-port registration or an open-dashboard-only connection fails closed. The app never registers a redirect scheme or opens a LAN listener. It uses a five-minute in-memory attempt; leaving the dialog, losing the socket, or process death is not a resumable authorization flow. If Android kills the app or the gateway disconnects, start over; the gateway may need to expire the abandoned flow first.

## Local reproduction

Use the repo Flutter toolchain (Flutter 3.44.0, Dart 3.12), Android SDK and JBR. Run in this worktree. Replace `emulator-5582` only with a disposable Android emulator serial, **not** a handset. Integration tests install a test build there. Build the normal app **after** the emulator test so the test entry point is not mistaken for the deliverable.

```sh
export PATH="$HOME/development/flutter/bin:$PATH"
export JAVA_HOME='/Applications/Android Studio.app/Contents/jbr/Contents/Home'
export ANDROID_HOME="$HOME/Library/Android/sdk"
flutter pub get --offline
flutter analyze --no-pub
flutter test --no-pub test/mcp_phone_oauth_test.dart test/mcp_sign_in_dialog_test.dart
flutter test --no-pub -d emulator-5582 integration_test/mcp_phone_oauth_test.dart
flutter build apk --no-pub --debug --split-per-abi --target-platform android-arm64
flutter test --no-pub
apk=build/app/outputs/flutter-apk/app-arm64-v8a-debug.apk
shasum -a 256 "$apk"
"$ANDROID_HOME/build-tools/36.0.0/apksigner" verify --verbose --print-certs "$apk"
"$ANDROID_HOME/build-tools/36.0.0/aapt" dump badging "$apk"
```

Expected package: `com.ryderdavid.hermes_you.dev`, arm64, debug signer. This is a side-by-side QA build, not a release update. Compare the supplied checksum with the supplied APK, not with an independent rebuild using a different local debug key.

The fixture in `test/support/mcp_oauth_fixture.dart` uses only loopback, synthetic credentials and an injected browser launcher. It exercises password login, cookie-authenticated ticket minting, the real WebSocket transport, profile-scoped RPC frames, an actual HTTP callback, gateway outcome polling and listener shutdown. The emulator runs this flow in Android; it does not test an external provider, browser consent UI, real token exchange, or the user's paired phone. APK signature verification is a separate check from this feature test.

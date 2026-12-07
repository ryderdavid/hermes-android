import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/trusted_host/webview_reclaim.dart';

void main() {
  late WebViewReclaim reclaim;
  late List<WebViewReclaimReason> reclaims;
  late int resumes;

  setUp(() {
    reclaim = WebViewReclaim();
    reclaims = [];
    resumes = 0;
  });
  tearDown(() => reclaim.dispose());

  void listen() {
    reclaim.reclaims.listen(reclaims.add);
    reclaim.resumes.listen((_) => resumes++);
  }

  void lifecycle(WidgetTester tester, List<AppLifecycleState> states) {
    for (final state in states) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  Future<void> trim(WidgetTester tester, Object? level) =>
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        WebViewReclaim.defaultChannel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('trimMemory', level),
        ),
        (_) {},
      );

  testWidgets('paused reclaims, at once; inactive and hidden do not', (
    tester,
  ) async {
    listen();
    lifecycle(tester, [AppLifecycleState.inactive]);
    expect(reclaims, isEmpty);
    lifecycle(tester, [AppLifecycleState.hidden]);
    expect(reclaims, isEmpty);
    lifecycle(tester, [AppLifecycleState.paused]);
    expect(reclaims, [WebViewReclaimReason.background]);
    expect(reclaim.foreground, isFalse);
    lifecycle(tester, [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    expect(resumes, 1);
    expect(reclaim.foreground, isTrue);
  });

  testWidgets('trim memory reclaims from TRIM_MEMORY_UI_HIDDEN up', (
    tester,
  ) async {
    listen();
    for (final level in [5, 10, 15]) {
      await trim(tester, level);
    }
    expect(reclaims, isEmpty);
    await trim(tester, 'not a level');
    expect(reclaims, isEmpty);
    for (final level in [20, 40, 80]) {
      await trim(tester, level);
    }
    expect(reclaims, List.filled(3, WebViewReclaimReason.trimMemory));
  });

  testWidgets('nothing is installed until something listens', (tester) async {
    await trim(tester, 80);
    lifecycle(tester, [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    listen();
    expect(reclaims, isEmpty);
    lifecycle(tester, [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    expect(resumes, 1);
  });
}

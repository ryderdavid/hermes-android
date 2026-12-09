// Step 0 S0b (openspec surface-guardrails-and-baseline, GB-D7, task 0.3):
// opens the canvas workspace cold (first open after process start) and warm
// (second open), times both, and counts live WebViews with the chat idle.
//
// A closed workspace's page is kept for a 60 s grace (placement rule W3,
// transcript-placement P9), so each open is followed by a wait past the
// grace: `warm` is a new page in a started WebView provider (W6's warm), and
// `idle_*` counts WebViews once the grace has ended (W1: zero). Then a
// third open, `reopen`, comes 2 s after a close and shows the kept page
// with no page load; `kept_warm` is the count during that grace (one).
//
// One process gives one cold, one warm and one reopen. The host script
// `scripts/s0b_workspace_bench.py` starts the app five times, reads the
// `S0B {...}` lines from the device log, and samples renderer memory with
// `dumpsys meminfo` at each `mark` while this test holds the screen still.
//
// Build in profile mode; debug timings are not representative:
//   flutter build apk --profile -t integration_test/workspace_open_test.dart
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/s0b_chat.dart';
import 'support/workspace_open_probe.dart';

/// How long each mark holds the screen for the host's memory sample.
const _holdMs = int.fromEnvironment('S0B_HOLD_MS', defaultValue: 5000);

/// Lets the chat finish loading and an open page finish drawing.
const _settle = Duration(seconds: 2);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Every frame the app asks for is drawn, as in normal use.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('S0b: canvas workspace open, cold then warm', (tester) async {
    final run = Random().nextInt(1 << 32).toRadixString(16);
    final hold = Duration(milliseconds: _holdMs);
    s0bLog('start', {'run': run, 'hold_ms': _holdMs});
    Future<void> mark(String phase) async {
      s0bLog('mark', {'run': run, 'phase': phase, ...countWebViews().toJson()});
      await s0bHold(tester, hold);
    }

    try {
      SharedPreferences.setMockInitialValues({'verbose_mode': false});
      surfacesEnabled.value = true;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: preferredSupportedLocales(),
          localeListResolutionCallback: resolvePreferredLocale,
          home: s0bChatScreen(),
        ),
      );
      await s0bHold(tester, _settle);
      await mark('baseline');

      final samples = <Map<String, Object?>>[];
      Future<void> open(String kind) async {
        final sample = await openCanvasWorkspace(tester, kind: kind);
        samples.add(sample.toJson());
        s0bLog('sample', {'run': run, ...sample.toJson()});
        await s0bHold(tester, _settle);
        await mark('open_$kind');
        await closeCanvasWorkspace(tester);
      }

      await open('cold');
      await s0bHold(tester, t1HostGrace + _settle);
      await mark('idle_cold');
      await open('warm');
      await s0bHold(tester, _settle);
      await mark('kept_warm');
      await open('reopen');
      await s0bHold(tester, t1HostGrace + _settle);
      await mark('idle_warm');
      binding.reportData = {'run': run, 'samples': samples};
      s0bLog('done', {'run': run});
    } catch (error) {
      s0bLog('error', {'run': run, 'message': '$error'});
      rethrow;
    } finally {
      surfacesEnabled.value = false;
    }
  });
}

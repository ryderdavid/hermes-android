import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/widgets/reply_footer.dart';

import 'golden_harness.dart';

/// The reply footer with each action held down (hermes-agent-4x0): row n
/// presses action n at its target's centre, so the image shows where each
/// press glow lands relative to its glyph.
void main() {
  testWidgets('reply footer press glow', (tester) async {
    const variant = GoldenVariant(
      'light_blue',
      Brightness.light,
      goldenBlueSeed,
    );
    Widget row() => ReplyFooter(
      onCopy: () {},
      onBranch: () {},
      onReply: () {},
      timestamp: DateTime(2026, 11, 29, 9, 30),
      now: () => DateTime(2026, 11, 29, 12),
    );
    await pumpGolden(
      tester,
      Theme(
        // A fixed sparkle seed keeps the pressed frame deterministic.
        data: variant.theme.copyWith(
          splashFactory: InkSparkle.constantTurbulenceSeedSplashFactory,
        ),
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [row(), row(), row()],
            ),
          ),
        ),
      ),
      variant: variant,
      size: const Size(260, 200),
    );
    final keys = [
      ReplyFooter.copyKey,
      ReplyFooter.branchKey,
      ReplyFooter.replyKey,
    ];
    final gestures = <TestGesture>[];
    for (var i = 0; i < keys.length; i++) {
      final target = find.byKey(keys[i]).at(i);
      gestures.add(
        await tester.startGesture(tester.getCenter(target), pointer: i + 1),
      );
    }
    // Tap-down waits out the press timeout; then the highlight fades in.
    await tester.pump(kPressTimeout);
    await tester.pump(const Duration(milliseconds: 300));
    await matchGolden(tester, 'reply_footer/pressed_light_blue.png');
    for (final gesture in gestures) {
      await gesture.up();
    }
    await tester.pumpAndSettle();
  });
}

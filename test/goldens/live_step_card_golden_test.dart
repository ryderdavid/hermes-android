import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/widgets/live_step_card.dart';

import 'golden_harness.dart';

/// One live card per step (hmy-gz1l.1): a running step, the same step with
/// its rail opened, and a stalled step. Motion is off so frames are fixed.
void main() {
  final t0 = DateTime.utc(2026, 12, 4, 10);
  const sentence = "Comparing the app's request with what the gateway sends";
  const s = ToolStepInfo(id: '2', text: sentence, calls: 4);

  ChatActivityStep call(
    String id,
    String name,
    String purpose,
    String done, {
    bool running = false,
    int start = 0,
    double? took,
  }) => ChatActivityStep.tool(
    id: id,
    activity: GatewayToolActivity(
      name: name,
      toolId: id,
      phase: running
          ? GatewayToolActivityPhase.running
          : GatewayToolActivityPhase.completed,
      purpose: purpose,
      purposeDone: done,
      step: s,
      startedAt: t0.add(Duration(seconds: start)),
      durationSeconds: took,
    ),
  );

  final item = ChatLiveStepItem(
    id: 'live-step:2',
    text: sentence,
    total: 4,
    calls: [
      call(
        'a',
        'read_file',
        'Reading project_board_client.dart',
        'Read project_board_client.dart',
        took: 4,
      ),
      call(
        'b',
        'search_files',
        'Searching for callers of projects.beads',
        'Searched for callers of projects.beads',
        start: 5,
        took: 2,
      ),
      call(
        'c',
        'terminal',
        'Running the board widget tests',
        'Ran the board widget tests',
        running: true,
        start: 74,
      ),
    ],
  );

  for (final variant in goldenMatrix.where(
    (v) => v.name == 'light_blue' || v.name == 'dark_blue',
  )) {
    testWidgets('live step card ${variant.name}', (tester) async {
      stalledNow = DateTime.utc(2026, 12, 4, 10, 2, 0);
      await pumpGolden(
        tester,
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LiveStepCard(
                    item: item,
                    clock: () => t0.add(const Duration(seconds: 92)),
                  ),
                  const SizedBox(height: 16),
                  LiveStepCard(
                    key: const ValueKey('open'),
                    item: item,
                    clock: () => t0.add(const Duration(seconds: 92)),
                  ),
                  const SizedBox(height: 16),
                  LiveStepCard(
                    key: const ValueKey('stalled'),
                    item: item,
                    clock: () => stalledNow,
                  ),
                ],
              ),
            ),
          ),
        ),
        variant: variant,
        size: const Size(412, 680),
        settle: false,
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('open')),
          matching: find.byKey(LiveStepCard.railKey),
        ),
      );
      stalledNow = stalledNow.add(const Duration(minutes: 3));
      await tester.pump(const Duration(seconds: 1));
      await matchGolden(
        tester,
        'components/live_step_card_${variant.name}.png',
      );
    });
  }
}

DateTime stalledNow = DateTime.utc(2026, 12, 4, 10, 2, 0);

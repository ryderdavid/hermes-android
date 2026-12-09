import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/widgets/now_line.dart';

import 'golden_harness.dart';

/// The live "Now" line under a running turn (hmy-gz1l.1): a model-written
/// step with time and tools, a long step cut to two lines, and the bare
/// "Working" state before the first tool.
void main() {
  final start = DateTime.utc(2026, 12, 4, 10);
  DateTime clock() => DateTime.utc(2026, 12, 4, 10, 2, 14);
  late DateTime stalledNow;
  for (final variant in goldenMatrix.where(
    (v) => v.name == 'light_blue' || v.name == 'dark_blue',
  )) {
    testWidgets('now line ${variant.name}', (tester) async {
      stalledNow = start.add(const Duration(minutes: 4));
      await pumpGolden(
        tester,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NowLine(
                  state: NowLineState(
                    step: 'Reading the gateway log to find the 401 loop.',
                    startedAt: start,
                    toolCount: 12,
                  ),
                  clock: clock,
                ),
                const SizedBox(height: 16),
                NowLine(
                  state: NowLineState(
                    step:
                        'Running the epic-runner gate against the new commit '
                        'so the deploy can go through without a refusal, '
                        'then checking the dashboard comes back up.',
                    startedAt: start,
                    toolCount: 31,
                  ),
                  clock: clock,
                ),
                const SizedBox(height: 16),
                NowLine(
                  state: NowLineState(startedAt: start),
                  clock: () => start.add(const Duration(seconds: 4)),
                ),
                const SizedBox(height: 16),
                NowLine(
                  state: NowLineState(
                    step: 'Waiting for LM Studio to finish reading',
                    startedAt: start,
                    toolCount: 7,
                  ),
                  clock: () => stalledNow,
                ),
              ],
            ),
          ),
        ),
        variant: variant,
        size: const Size(412, 380),
        settle: false,
      );
      // The last line has not moved for three minutes.
      stalledNow = stalledNow.add(const Duration(minutes: 3));
      await tester.pump(const Duration(seconds: 1));
      await matchGolden(tester, 'components/now_line_${variant.name}.png');
    });
  }
}

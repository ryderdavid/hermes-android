import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/model_progress.dart';
import 'package:hermes_android/core/widgets/model_progress_line.dart';

import 'golden_harness.dart';

/// Local model progress (hmy-zl8d): the status line in the reply's place
/// (loading with a percent, then an indeterminate read with the history
/// size and no percent) and the timing lines
/// under finished replies (cold and warm).
void main() {
  for (final variant in goldenMatrix) {
    testWidgets('model progress ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        const Scaffold(
          body: Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ModelProgressLine(
                  progress: ModelProgress(
                    phase: ModelProgressPhase.load,
                    progress: 0.65,
                    model: 'Gemma 4 26B',
                  ),
                ),
                SizedBox(height: 16),
                ModelProgressLine(
                  progress: ModelProgress(
                    phase: ModelProgressPhase.read,
                    progress: 0,
                  ),
                  historyTokens: 58200,
                ),
                SizedBox(height: 24),
                ModelTimingLine(
                  timings: ModelTurnTimings(
                    loadSeconds: 18,
                    readSeconds: 9,
                    tokensPerSecond: 24,
                    coldStart: true,
                    model: 'Gemma 4 26B',
                  ),
                ),
                SizedBox(height: 8),
                ModelTimingLine(
                  timings: ModelTurnTimings(
                    readSeconds: 1,
                    tokensPerSecond: 26,
                  ),
                ),
              ],
            ),
          ),
        ),
        variant: variant,
        size: const Size(412, 300),
        // The read wave travels; capture a fixed frame.
        settle: false,
      );
      await matchGolden(
        tester,
        'components/model_progress_${variant.name}.png',
      );
    });
  }
}

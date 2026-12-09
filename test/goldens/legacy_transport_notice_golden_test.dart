import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/utils/turn_recovery_fallback.dart';
import 'package:hermes_android/core/widgets/legacy_transport_notice.dart';

import 'golden_harness.dart';

/// The chat's legacy-transport note (hmy-wst5): one calm, dismissible line
/// over the transcript, in both wordings, at the cover-screen width.
void main() {
  for (final variant in goldenMatrix.where(
    (v) => v.name == 'light_blue' || v.name == 'dark_blue',
  )) {
    testWidgets('legacy transport notice ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        const Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 8),
              LegacyTransportNoticeRow(notice: LegacyTransportNotice.liveOnly),
              Divider(),
              LegacyTransportNoticeRow(
                notice: LegacyTransportNotice.unavailable,
              ),
            ],
          ),
        ),
        variant: variant,
        size: const Size(360, 140),
      );
      await matchGolden(
        tester,
        'components/legacy_transport_notice_${variant.name}.png',
      );
    });
  }
}

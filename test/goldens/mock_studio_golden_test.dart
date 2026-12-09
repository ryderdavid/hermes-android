import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../mock_studio/fake_studio_page.dart';
import '../mock_studio/studio_harness.dart';
import 'golden_harness.dart';

/// The MockStudio chrome around a mock (openspec mock-studio, tasks 4.3,
/// 4.4, 4.6, 4.7, 4.8). The page itself is a fake (blank) view; the mock
/// content follows its pack and is covered by the page's own goldens.
void main() {
  Future<void> shoot(WidgetTester tester, String name) async {
    debugDisableShadows = false;
    try {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('mock_studio/$name.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  }

  Future<StudioHarness> studio(
    WidgetTester tester,
    GoldenVariant variant, {
    Size size = goldenPhoneSize,
    double textScale = 1,
    List<String> targets = const ['android-m3e', 'ios-26'],
  }) async {
    final h = StudioHarness();
    h.envelope = mockEnvelope(
      revision: 4,
      payload: {
        ...threadsPayload(),
        'targets': targets,
        'ops': [
          {'op': 'replace_text', 'mid': 'row_2', 'value': 'Rotate the key'},
        ],
        'comments': [
          {
            'n': 1,
            'element_id': 'row_1',
            'label': 'Fix the flaky test',
            'status': 'done',
            'reply': 'Shortened to two words.',
          },
          {
            'n': 2,
            'element_id': 'row_3',
            'label': 'Ship the build',
            'status': 'open',
          },
        ],
        'next_comment': 3,
        'waivers': [
          {'rule': 'SLOP-01', 'reason': 'the emoji is the brand', 'at': ''},
        ],
      },
    );
    await h.pump(
      tester,
      size: size,
      textScale: textScale,
      theme: variant.theme,
    );
    await h.ready(tester);
    await tester.pumpAndSettle();
    return h;
  }

  for (final variant in goldenMatrix.take(3)) {
    testWidgets('studio chrome and tray ${variant.name}', (tester) async {
      final h = await studio(tester, variant);
      final comments = h.binding.commentsFor(h.envelope.surfaceId);
      comments.add(mid: 'row_2', label: 'Rotate the key', text: 'move up');
      comments.add(mid: 'fab', label: 'New thread', text: 'smaller');
      await h.commentMode(tester);
      await tester.pumpAndSettle();
      await shoot(tester, 'studio_chrome_${variant.name}');
    });

    testWidgets('studio inspector ${variant.name}', (tester) async {
      final h = await studio(tester, variant);
      h.binding.applyEvent('ui.mock.refused', {
        'surface_id': h.envelope.surfaceId,
        'failures': [
          {
            'rule': 'SLOP-03',
            'text': 'No placeholder or famous-fake data',
            'mids': ['row_4'],
          },
          {'rule': 'REQ-3', 'text': 'The error state shows a time', 'mids': []},
        ],
      });
      await tester.pump();
      await tester.tap(find.byKey(const Key('mock-findings')));
      await tester.pumpAndSettle();
      await shoot(tester, 'studio_inspector_${variant.name}');
    });

    testWidgets('studio review ${variant.name}', (tester) async {
      final h = await studio(tester, variant);
      h.binding
          .commentsFor(h.envelope.surfaceId)
          .add(mid: 'row_2', label: 'Rotate the key', text: 'move this up');
      await tester.pump();
      await tester.tap(find.byKey(const Key('mock-tray-review')));
      await tester.pumpAndSettle();
      await shoot(tester, 'studio_review_${variant.name}');
    });
  }

  for (final (name, targets) in [
    ('one', ['android-m3e']),
    ('two', ['android-m3e', 'web-saas']),
    ('four', ['android-m3e', 'ios-26', 'macos-26', 'web-saas']),
  ]) {
    testWidgets('studio targets $name at 360dp 200% text', (tester) async {
      await studio(
        tester,
        goldenMatrix.first,
        size: const Size(360, 800),
        textScale: 2,
        targets: targets,
      );
      expect(tester.takeException(), isNull);
      await shoot(tester, 'studio_targets_${name}_360_200');
    });
  }

  // Icon-only switchers (hmy-b9hc.4.9) in the dark theme too.
  testWidgets('studio targets four at 360dp 200% text dark', (tester) async {
    await studio(
      tester,
      goldenMatrix[1],
      size: const Size(360, 800),
      textScale: 2,
      targets: const ['android-m3e', 'ios-26', 'macos-26', 'web-saas'],
    );
    expect(tester.takeException(), isNull);
    await shoot(tester, 'studio_targets_four_360_200_dark');
  });
}

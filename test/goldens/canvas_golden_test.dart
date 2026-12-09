import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_document.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_preview.dart';

import '../support/fake_canvas.dart';
import 'golden_harness.dart';

/// The canvas preview as it sits in the transcript: the page's sample
/// document (every kind, an unknown kind, a fresh card, a stale card and a
/// card never read), and an empty canvas.
Widget _page(List<Widget> previews) => Scaffold(
  appBar: AppBar(title: const Text('Canvas preview')),
  body: ListView(
    padding: const EdgeInsets.all(16),
    children: [
      for (final preview in previews) ...[preview, const SizedBox(height: 16)],
    ],
  ),
);

// Times are shown as written, whatever zone the tests run in.
DateTime _asWritten(DateTime utc) =>
    DateTime(utc.year, utc.month, utc.day, utc.hour, utc.minute);

Widget _sample() {
  final document = CanvasDocument.parse(pageSampleDocument())!;
  return CanvasPreview(
    document: document,
    facts: pageSampleFacts(),
    editedAt: DateTime(2026, 11, 28, 9, 14),
    summary: canvasSummary('Release plan', document),
    toLocal: _asWritten,
    onOpen: () {},
  );
}

Widget _empty() => CanvasPreview(
  document: CanvasDocument.empty(),
  facts: const {},
  summary: canvasSummary('New canvas', CanvasDocument.empty()),
  onOpen: () {},
);

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('canvas preview ${variant.name}', (tester) async {
      await pumpGolden(tester, _page([_sample(), _empty()]), variant: variant);
      await matchGolden(tester, 'canvas/canvas_preview_${variant.name}.png');
    });
  }

  testWidgets('canvas preview large text', (tester) async {
    await pumpGolden(
      tester,
      _page([_sample()]),
      variant: goldenMatrix.first,
      textScale: 1.5,
    );
    await matchGolden(tester, 'canvas/canvas_preview_large_text.png');
  });

  testWidgets('canvas preview wide', (tester) async {
    await pumpGolden(
      tester,
      _page([_sample()]),
      variant: goldenMatrix[1],
      size: const Size(900, 700),
    );
    await matchGolden(tester, 'canvas/canvas_preview_wide.png');
  });
}

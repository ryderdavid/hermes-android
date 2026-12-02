import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/kanban_board_screen.dart';
import 'package:hermes_android/core/services/kanban_board_source.dart';

import 'golden_harness.dart';

// The Kanban execution board on synthetic fixture data: a cover screen
// (one column) and a Fold-class unfolded screen (list-detail).
const _cover = Size(380, 820);
const _unfolded = Size(720, 840);

/// Reduced motion keeps the running card's mark still, so the frame is
/// stable for comparison.
Widget _board(KanbanBoardSource source) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: KanbanBoardScreen(source: source),
  ),
);

Future<void> _open(WidgetTester tester, String id) async {
  final card = find.byKey(KanbanBoardScreen.cardKey(id), skipOffstage: false);
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
}

void main() {
  const light = GoldenVariant('light_blue', Brightness.light, goldenBlueSeed);
  const dark = GoldenVariant('dark_blue', Brightness.dark, goldenBlueSeed);

  for (final variant in [light, dark]) {
    testWidgets('cover screen list, ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _board(SyntheticKanbanBoardSource()),
        variant: variant,
        size: _cover,
      );
      await matchGolden(
        tester,
        'kanban_board/kanban_board_cover_list_${variant.name}.png',
      );
    });

    testWidgets('unfolded list-detail, ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _board(SyntheticKanbanBoardSource()),
        variant: variant,
        size: _unfolded,
      );
      await _open(tester, 'fixture-t07');
      await matchGolden(
        tester,
        'kanban_board/kanban_board_unfolded_detail_${variant.name}.png',
      );
    });
  }

  testWidgets('cover screen detail of a blocked card, dark_blue', (
    tester,
  ) async {
    await pumpGolden(
      tester,
      _board(SyntheticKanbanBoardSource()),
      variant: dark,
      size: _cover,
    );
    await _open(tester, 'fixture-t07');
    await matchGolden(
      tester,
      'kanban_board/kanban_board_cover_detail_dark_blue.png',
    );
  });

  testWidgets('unfolded with nothing selected: A2UI summary, light_blue', (
    tester,
  ) async {
    await pumpGolden(
      tester,
      _board(SyntheticKanbanBoardSource()),
      variant: light,
      size: _unfolded,
    );
    await matchGolden(
      tester,
      'kanban_board/kanban_board_unfolded_summary_light_blue.png',
    );
  });

  testWidgets('cover screen, board unavailable, light_blue', (tester) async {
    await pumpGolden(
      tester,
      _board(
        SyntheticKanbanBoardSource(scenario: KanbanPreviewScenario.unavailable),
      ),
      variant: light,
      size: _cover,
    );
    await matchGolden(
      tester,
      'kanban_board/kanban_board_cover_unavailable_light_blue.png',
    );
  });
}

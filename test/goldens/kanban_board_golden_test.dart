import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/kanban_board.dart';
import 'package:hermes_android/core/screens/kanban_board_screen.dart';
import 'package:hermes_android/core/services/kanban_board_source.dart';

import 'golden_harness.dart';

// The Kanban execution board on synthetic fixture data: a cover screen
// (one column) and a Fold-class unfolded screen (list-detail).
const _cover = Size(380, 820);
const _unfolded = Size(720, 840);

// The same unfolded screen turned to landscape: status columns.
const _landscape = Size(840, 720);

// A book-posture fold down the middle of the landscape screen.
const _halfOpenFold = DisplayFeature(
  bounds: Rect.fromLTWH(420, 0, 0, 720),
  type: DisplayFeatureType.fold,
  state: DisplayFeatureState.postureHalfOpened,
);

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

  for (final variant in [light, dark]) {
    testWidgets('unfolded landscape status columns, ${variant.name}', (
      tester,
    ) async {
      await pumpGolden(
        tester,
        _board(SyntheticKanbanBoardSource()),
        variant: variant,
        size: _landscape,
      );
      expect(find.byKey(KanbanBoardScreen.columnsKey), findsOneWidget);
      await matchGolden(
        tester,
        'kanban_board/kanban_board_landscape_columns_${variant.name}.png',
      );
    });

    testWidgets('unfolded landscape card details, ${variant.name}', (
      tester,
    ) async {
      await pumpGolden(
        tester,
        _board(SyntheticKanbanBoardSource()),
        variant: variant,
        size: _landscape,
      );
      await _open(tester, 'fixture-t07');
      expect(find.byKey(KanbanBoardScreen.detailSheetKey), findsOneWidget);
      await matchGolden(
        tester,
        'kanban_board/kanban_board_landscape_detail_${variant.name}.png',
      );
    });
  }

  testWidgets('unfolded landscape, Queued lane opened into its columns, '
      'light_blue', (tester) async {
    await pumpGolden(
      tester,
      _board(SyntheticKanbanBoardSource()),
      variant: light,
      size: _landscape,
    );
    await tester.tap(
      find.byKey(KanbanBoardScreen.laneKey(KanbanLaneFilter.queued)),
    );
    await tester.pumpAndSettle();
    await matchGolden(
      tester,
      'kanban_board/kanban_board_landscape_queued_light_blue.png',
    );
  });

  testWidgets('landscape across a half-open fold: lanes on each side, '
      'light_blue', (tester) async {
    tester.view.displayFeatures = const [_halfOpenFold];
    await pumpGolden(
      tester,
      _board(SyntheticKanbanBoardSource()),
      variant: light,
      size: _landscape,
    );
    await matchGolden(
      tester,
      'kanban_board/kanban_board_landscape_hinge_light_blue.png',
    );
  });

  testWidgets('landscape across a half-open fold: details fill the right '
      'side, light_blue', (tester) async {
    tester.view.displayFeatures = const [_halfOpenFold];
    await pumpGolden(
      tester,
      _board(SyntheticKanbanBoardSource()),
      variant: light,
      size: _landscape,
    );
    await _open(tester, 'fixture-t03');
    await matchGolden(
      tester,
      'kanban_board/kanban_board_landscape_hinge_detail_light_blue.png',
    );
  });
}

// Task 5.1 (P6): content that arrives or grows never moves the line being
// read, unless the transcript follows its end.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/chat_view_restoration.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/workspace/surface_workspace.dart';
import 'package:hermes_android/core/utils/reader_anchor.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_surfaces.dart';

/// A transcript of plain rows (each [rowHeight] high) with one card at
/// [cardIndex] and the paragraph being read right after it.
class _Transcript {
  _Transcript({this.rows = 30});

  final int rows;
  final int cardIndex = 10;
  final double rowHeight = 80;
  bool hold = true;

  /// What the card shows so far: 0 nothing, 1 a header, 2..6 rows 1..5,
  /// 7 a chart as well.
  final stage = ValueNotifier<int>(0);

  /// The heights of other rows that change by themselves (posters, size
  /// hints), by index.
  final heights = ValueNotifier<Map<int, double>>({});
  final count = ValueNotifier<int>(0);

  late final controller = ReaderAnchorScrollController(holdReader: () => hold);

  int get paragraph => cardIndex + 1;

  Widget _card() => ValueListenableBuilder<int>(
    valueListenable: stage,
    builder: (_, stage, _) => Column(
      key: const Key('card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        if (stage >= 1) const SizedBox(height: 40, child: Text('Header')),
        for (var row = 1; row <= 5 && stage > row; row++)
          SizedBox(height: 32, child: Text('Row $row')),
        if (stage >= 7) const SizedBox(height: 180, child: Text('Chart')),
      ],
    ),
  );

  Widget _row(int index) => ValueListenableBuilder<Map<int, double>>(
    valueListenable: heights,
    builder: (_, heights, _) => SizedBox(
      key: ValueKey('row-$index'),
      height: heights[index] ?? rowHeight,
      child: Text(index == paragraph ? 'The paragraph being read' : '$index'),
    ),
  );

  Widget build({double? width}) => Directionality(
    textDirection: TextDirection.ltr,
    child: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: width ?? 400,
        height: 600,
        child: ValueListenableBuilder<int>(
          valueListenable: count,
          builder: (_, extra, _) => ListView.builder(
            controller: controller,
            itemCount: rows + extra,
            itemBuilder: (_, index) =>
                index == cardIndex ? _card() : _row(index),
          ),
        ),
      ),
    ),
  );
}

Finder _row(int index) => find.byKey(ValueKey('row-$index'));

double _top(WidgetTester tester, Finder finder) => tester.getTopLeft(finder).dy;

/// A paragraph of [words] words, so its height follows the list's width.
String _words(int index, int words) =>
    List.generate(words, (word) => 'w$index.$word').join(' ');

void main() {
  testWidgets('a card above the read paragraph streams a header, five rows '
      'and a chart: the paragraph moves 0px', (tester) async {
    final transcript = _Transcript();
    await tester.pumpWidget(transcript.build());
    // The card's top is above the view; the paragraph is near the top.
    transcript.controller.jumpTo(
      transcript.cardIndex * transcript.rowHeight + 20,
    );
    await tester.pump();
    final paragraph = _row(transcript.paragraph);
    final before = _top(tester, paragraph);
    expect(before, inInclusiveRange(0, 200));

    for (var stage = 1; stage <= 7; stage++) {
      transcript.stage.value = stage;
      await tester.pump();
      expect(_top(tester, paragraph), before, reason: 'stage $stage');
    }
    // The card did grow: header, five rows and the chart.
    expect(
      tester.getSize(find.byKey(const Key('card'))).height,
      24 + 40 + 160 + 180,
    );
  });

  testWidgets('a card wholly in view above the read paragraph grows upward '
      'until its top meets the top of the view, and only then pushes the '
      'paragraph down', (tester) async {
    final transcript = _Transcript();
    await tester.pumpWidget(transcript.build());
    // Row 9 is cut at the top, the card starts 40px into the view, then the
    // paragraph.
    transcript.controller.jumpTo(9 * transcript.rowHeight + 40);
    await tester.pump();
    final paragraph = _row(transcript.paragraph);
    final card = find.byKey(const Key('card'));
    final cardTop = _top(tester, card);
    expect(cardTop, 40);
    final before = _top(tester, paragraph);
    final startHeight = tester.getSize(card).height;

    for (var stage = 1; stage <= 7; stage++) {
      transcript.stage.value = stage;
      await tester.pump();
      final grown = tester.getSize(card).height - startHeight;
      // The first 40px of growth go upward, the rest downward.
      expect(
        _top(tester, card),
        grown < cardTop ? cardTop - grown : 0,
        reason: 'stage $stage',
      );
      expect(
        _top(tester, paragraph),
        grown < cardTop ? before : before + grown - cardTop,
        reason: 'stage $stage',
      );
    }
  });

  testWidgets('at the start of the list, the first row grows downward', (
    tester,
  ) async {
    final transcript = _Transcript();
    await tester.pumpWidget(transcript.build());
    transcript.heights.value = {0: 120};
    await tester.pump();
    expect(_top(tester, _row(0)), 0);
    expect(transcript.controller.position.pixels, 0);
  });

  testWidgets('a poster or size hint above the reader resolves its height, '
      'larger then smaller: the paragraph moves 0px', (tester) async {
    final transcript = _Transcript();
    await tester.pumpWidget(transcript.build());
    transcript.controller.jumpTo(transcript.cardIndex * transcript.rowHeight);
    await tester.pump();
    final paragraph = _row(transcript.paragraph);
    final before = _top(tester, paragraph);

    // Row 9 is partly in view, row 8 just above it (in the list's cache).
    for (final heights in [
      {9: 320.0},
      {9: 320.0, 8: 250.0},
      {9: 120.0, 8: 40.0},
    ]) {
      transcript.heights.value = heights;
      await tester.pump();
      expect(_top(tester, paragraph), before, reason: '$heights');
    }
  });

  testWidgets('streamed text and live cards arriving below leave the read '
      'paragraph where it is, also while a card above grows', (tester) async {
    final transcript = _Transcript();
    await tester.pumpWidget(transcript.build());
    // The card's top is just above the view.
    transcript.controller.jumpTo(
      transcript.cardIndex * transcript.rowHeight + 10,
    );
    await tester.pump();
    final paragraph = _row(transcript.paragraph);
    final before = _top(tester, paragraph);

    // A row below in view grows (a live card), new rows arrive at the end.
    transcript.heights.value = {transcript.paragraph + 2: 400};
    transcript.count.value = 3;
    await tester.pump();
    expect(_top(tester, paragraph), before);

    // Both at once: a card above streams while rows below grow.
    transcript.stage.value = 4;
    transcript.heights.value = {transcript.paragraph + 2: 520};
    await tester.pump();
    expect(_top(tester, paragraph), before);
  });

  testWidgets('while the transcript follows its end, nothing is held', (
    tester,
  ) async {
    final transcript = _Transcript()..hold = false;
    await tester.pumpWidget(transcript.build());
    transcript.controller.jumpTo(transcript.cardIndex * transcript.rowHeight);
    await tester.pump();
    final paragraph = _row(transcript.paragraph);
    final before = _top(tester, paragraph);
    final pixels = transcript.controller.position.pixels;

    transcript.stage.value = 7;
    await tester.pump();
    expect(transcript.controller.position.pixels, pixels);
    expect(_top(tester, paragraph), greaterThan(before + 100));
  });

  testWidgets('scrolling up into rows that changed height out of view '
      'lands as it does without anchoring (the list\'s own corrections are '
      'not applied twice)', (tester) async {
    Future<List<(int, double)>> scrollUp(bool hold) async {
      final transcript = _Transcript(rows: 80)..hold = hold;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(transcript.build());
      transcript.controller.jumpTo(60 * transcript.rowHeight);
      await tester.pump();
      // Rows far above, not laid out, are taller than the list thinks.
      transcript.heights.value = {for (var i = 0; i < 50; i++) i: 120};
      await tester.pump();
      final seen = <(int, double)>[];
      final position = transcript.controller.position;
      while (position.pixels > 0) {
        position.jumpTo((position.pixels - 250).clamp(0, double.infinity));
        await tester.pump();
        for (var i = 0; i < 80; i++) {
          final finder = _row(i);
          if (finder.evaluate().isEmpty) continue;
          final top = _top(tester, finder);
          if (top + 1 > 0) {
            seen.add((i, top));
            break;
          }
        }
      }
      return seen;
    }

    final plain = await scrollUp(false);
    final anchored = await scrollUp(true);
    expect(plain.length, greaterThan(10));
    expect(anchored, plain);
    expect(tester.takeException(), isNull);
  });

  group('the list changes width (fold, unfold, rotation)', () {
    Widget wordy(
      ReaderAnchorScrollController controller, {
      required double width,
      double height = 600,
    }) => Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          height: height,
          child: ListView.builder(
            controller: controller,
            itemCount: 40,
            itemBuilder: (_, index) => Text(
              _words(index, 30 + (index % 4) * 20),
              key: ValueKey('row-$index'),
              style: const TextStyle(fontSize: 14, height: 1.5),
            ),
          ),
        ),
      ),
    );

    testWidgets('the row at the top keeps the same part of it at the top', (
      tester,
    ) async {
      final controller = ReaderAnchorScrollController(holdReader: () => true);
      await tester.pumpWidget(wordy(controller, width: 400));
      controller.jumpTo(2000);
      await tester.pump();

      // The row cut by the top of the view, and how far into it the top is.
      int? reading;
      var part = 0.0;
      for (var i = 0; i < 40; i++) {
        final finder = _row(i);
        if (finder.evaluate().isEmpty) continue;
        final rect = tester.getRect(finder);
        if (rect.top <= 0 && rect.bottom > 0) {
          reading = i;
          part = -rect.top / rect.height;
          break;
        }
      }
      expect(reading, isNotNull);
      expect(part, greaterThan(0.05));

      Future<void> expectSamePart(double width, {double height = 600}) async {
        await tester.pumpWidget(
          wordy(controller, width: width, height: height),
        );
        final rect = tester.getRect(_row(reading!));
        expect(
          -rect.top,
          moreOrLessEquals(part * rect.height, epsilon: 2),
          reason: 'width $width',
        );
      }

      await expectSamePart(820); // unfold
      await expectSamePart(400); // fold
      await expectSamePart(700, height: 380); // rotate to landscape
      await expectSamePart(400); // and back
    });
  });

  testWidgets('a restored chat holds the line being read when rows above it '
      'grow after it is put back', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 892);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const RootRestorationScope(
        restorationId: 'root',
        child: MaterialApp(restorationScopeId: 'app', home: _RestoredChat()),
      ),
    );
    var chat = _RestoredChatState.current!;
    final max = chat.scroll.position.maxScrollExtent;
    chat.scroll.jumpTo(max - 1500);
    await tester.pumpAndSettle();
    final top = chat.scroll.position.pixels;

    await tester.restartAndRestore();
    await tester.pumpAndSettle();
    chat = _RestoredChatState.current!;
    expect(chat.scroll.position.pixels, moreOrLessEquals(top, epsilon: 1));
    final reading = find.text('Row ${(top / 100).ceil() + 1}');
    final before = tester.getTopLeft(reading).dy;

    // The cards above it are read from the gateway again and grow.
    final first = (top / 100).floor();
    chat.heights.value = {first: 340, first - 1: 260};
    await tester.pump();
    expect(tester.getTopLeft(reading).dy, before);
  });
}

/// One run of a chat with view restoration, as in the chat screen.
class _RestoredChat extends StatefulWidget {
  const _RestoredChat();

  @override
  State<_RestoredChat> createState() => _RestoredChatState();
}

class _RestoredChatState extends State<_RestoredChat> {
  static _RestoredChatState? current;
  final workspace = SurfaceWorkspaceController();
  final scroll = ReaderAnchorScrollController(holdReader: () => true);
  final heights = ValueNotifier<Map<int, double>>({});
  late final ChatSurfacesBinding binding = ChatSurfacesBinding(
    gateway: FakeSurfacesGateway(),
    localState: SurfaceLocalStateStore(
      scope: 'reader-anchor-test',
      preferences: SharedPreferences.getInstance(),
    ),
  );

  @override
  void initState() {
    super.initState();
    current = this;
  }

  @override
  void dispose() {
    binding.dispose();
    workspace.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChatViewRestoration(
    restorationId: 'chat-view',
    workspace: workspace,
    store: binding.store,
    scrollController: scroll,
    openSurface: (_) {},
    child: Scaffold(
      body: ListView.builder(
        controller: scroll,
        itemCount: 60,
        itemBuilder: (_, i) => ValueListenableBuilder<Map<int, double>>(
          valueListenable: heights,
          builder: (_, heights, _) =>
              SizedBox(height: heights[i] ?? 100, child: Text('Row $i')),
        ),
      ),
    ),
  );
}

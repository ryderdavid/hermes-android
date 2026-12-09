import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/loading.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/chat_header.dart';
import 'package:hermes_android/core/widgets/chat_scope_pill.dart';
import 'package:hermes_android/core/widgets/chat_title_block.dart';
import 'package:hermes_android/core/widgets/thread_state.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/animation_settle.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

Widget _app({
  required Widget home,
  double textScale = 1,
  bool reduceMotion = false,
  Brightness brightness = Brightness.light,
}) {
  return MaterialApp(
    theme: hermesTheme(brightness),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: reduceMotion,
      ),
      child: child!,
    ),
    home: home,
  );
}

Future<void> _pump(
  WidgetTester tester, {
  HeaderConnection connection = HeaderConnection.normal,
  ThreadCounts? counts,
  double width = 600,
  double textScale = 1,
  bool reduceMotion = false,
  String chatName = 'Release planning',
  String? project = 'Hermes',
  VoidCallback? onTap,
}) async {
  await tester.pumpWidget(
    _app(
      textScale: textScale,
      reduceMotion: reduceMotion,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            child: ChatTitleBlock(
              chatName: chatName,
              project: project,
              connection: connection,
              counts: counts,
              onTap: onTap,
            ),
          ),
        ),
      ),
    ),
  );
  // A Working counter spins forever: step frames instead of settling.
  await settle(tester);
}

/// The chat app bar at phone width, as `ChatScreen` lays it out: back
/// button, the 40dp mark and a 12dp gap, the title block, one action.
Future<void> _pumpBar(
  WidgetTester tester, {
  required ThreadCounts? counts,
  double width = 320,
  double textScale = 1,
  bool reduceMotion = false,
  String? project = 'Unassigned project',
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 720);
  addTearDown(tester.view.reset);
  var toolbarHeight = ChatTitleBlock.baseToolbarHeight;
  await tester.pumpWidget(
    _app(
      textScale: textScale,
      reduceMotion: reduceMotion,
      home: StatefulBuilder(
        builder: (context, setState) => Scaffold(
          appBar: AppBar(
            leading: const BackButton(),
            centerTitle: false,
            titleSpacing: 0,
            toolbarHeight: toolbarHeight,
            title: Row(
              children: [
                const SizedBox.square(dimension: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: ChatTitleBlock(
                    chatName: 'Evaluate open source agentic chat visuals',
                    project: project,
                    connection: HeaderConnection.normal,
                    counts: counts,
                    onTap: () {},
                    onToolbarHeightChanged: (height) {
                      if (height == toolbarHeight) return;
                      setState(() => toolbarHeight = height);
                    },
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: () {},
                icon: const Icon(HermesIcons.moreVert),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await settle(tester);
}

const _kinds = ['working', 'needs-you', 'failed', 'finished'];

Finder _pair(String kind) => find.byKey(ValueKey('chat-thread-counter-$kind'));
Finder _count(String kind) =>
    find.byKey(ValueKey('chat-thread-counter-$kind-count'));
Finder _icon(String kind) =>
    find.byKey(ValueKey('chat-thread-counter-$kind-icon'));

/// Every visible counter is whole: icon and number share a row, the number
/// is drawn at its full measured width and nothing leaves the title block.
void _expectAtomicCounters(WidgetTester tester, Map<String, int> expected) {
  final block = tester.getRect(find.byKey(const Key('chat-title-block')));
  for (final kind in _kinds) {
    if (!expected.containsKey(kind)) {
      expect(_pair(kind), findsNothing, reason: '$kind is zero');
      continue;
    }
    expect(_pair(kind), findsOneWidget, reason: kind);
    final count = tester.widget<Text>(_count(kind));
    expect(count.data, '${expected[kind]}');
    final pair = tester.getRect(_pair(kind));
    expect(pair.left, greaterThanOrEqualTo(block.left - 0.5), reason: kind);
    expect(pair.right, lessThanOrEqualTo(block.right + 0.5), reason: kind);
    final icon = tester.getRect(_icon(kind));
    final text = tester.getRect(_count(kind));
    expect(icon.center.dy, moreOrLessEquals(text.center.dy, epsilon: 2));
    expect(text.left, greaterThanOrEqualTo(icon.right));
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: _count(kind), matching: find.byType(RichText)),
    );
    final painter = TextPainter(
      text: paragraph.text,
      textDirection: TextDirection.ltr,
      textScaler: paragraph.textScaler,
      maxLines: 1,
    )..layout();
    expect(
      paragraph.size.width,
      greaterThanOrEqualTo(painter.width - 0.5),
      reason: '$kind count is not truncated',
    );
    painter.dispose();
  }
}

void main() {
  const mixed = ThreadCounts(
    total: 10,
    running: 3,
    needYou: 1,
    failed: 1,
    done: 5,
  );
  const finishedOnly = ThreadCounts(total: 10, done: 10);
  const queuedOrStoppedOnly = ThreadCounts(total: 2);

  for (final connection in HeaderConnection.values) {
    testWidgets('${connection.name}: line one and the project stay', (
      tester,
    ) async {
      await _pump(tester, connection: connection, counts: mixed);
      final context = tester.element(find.byType(ChatTitleBlock));
      final tokens = HermesTokens.of(context);

      expect(find.text('Release planning'), findsOneWidget);
      final name = tester.getRect(find.byKey(const Key('chat-title-name')));
      final project = tester.getRect(
        find.byKey(const Key('chat-title-project')),
      );
      expect(project.top, greaterThanOrEqualTo(name.bottom - 0.5));
      // The project is a pill (chat-header-scope-pill), no folder glyph.
      final pill = tester.getRect(find.byKey(ChatScopePill.pillKey));
      expect(pill.left, lessThan(project.left));
      expect(find.byIcon(HermesIcons.folder), findsNothing);
      if (connection == HeaderConnection.normal) {
        expect(find.byKey(const Key('chat-title-status')), findsNothing);
      } else {
        final status = tester.widget<Text>(
          find.byKey(const Key('chat-title-status')),
        );
        expect(
          status.data,
          connection == HeaderConnection.reconnecting
              ? 'Reconnecting'
              : 'Disconnected',
        );
        expect(
          status.style?.color,
          connection == HeaderConnection.reconnecting
              ? tokens.warning
              : tokens.danger,
        );
      }
      // The counters follow the project pill with the plain project gap.
      final working = tester.getRect(_pair('working'));
      expect(
        working.left - pill.right,
        moreOrLessEquals(ChatTitleBlock.projectGroupGap, epsilon: 0.5),
      );
      expect(
        working.center.dy,
        moreOrLessEquals(project.center.dy, epsilon: 2),
      );
      // No hub glyph, no words, no separators, no denominator.
      expect(find.byIcon(HermesIcons.hub), findsNothing);
      expect(find.textContaining('thread'), findsNothing);
      expect(find.textContaining('need you'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('chat-thread-summary')),
          matching: find.textContaining(RegExp('[•/]')),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('counters run working, needs you, failed, finished', (
    tester,
  ) async {
    await _pump(tester, counts: mixed);
    final context = tester.element(find.byType(ChatTitleBlock));
    final scheme = Theme.of(context).colorScheme;
    final tokens = HermesTokens.of(context);

    _expectAtomicCounters(tester, {
      'working': 3,
      'needs-you': 1,
      'failed': 1,
      'finished': 5,
    });
    final lefts = [for (final kind in _kinds) tester.getRect(_pair(kind)).left];
    for (var i = 1; i < lefts.length; i += 1) {
      expect(lefts[i], greaterThan(lefts[i - 1]));
    }
    // The caret follows the last counter.
    final caret = tester.getRect(
      find.byKey(const Key('chat-thread-summary-caret')),
    );
    expect(
      caret.left,
      greaterThanOrEqualTo(tester.getRect(_pair('finished')).right),
    );

    // Glyphs reuse the thread-state icons and theme roles.
    final mark = tester.widget<ExpressiveLoadingIndicator>(
      find.descendant(
        of: _icon('working'),
        matching: find.byType(ExpressiveLoadingIndicator),
      ),
    );
    expect(mark.color, scheme.primary);
    Icon icon(String kind) => tester.widget<Icon>(
      find.descendant(of: _icon(kind), matching: find.byType(Icon)),
    );
    expect(icon('needs-you').icon, HermesIcons.help);
    expect(icon('needs-you').color, tokens.warning);
    expect(icon('failed').icon, HermesIcons.error);
    expect(icon('failed').color, tokens.danger);
    expect(icon('finished').icon, HermesIcons.checkCircle);
    expect(icon('finished').color, tokens.success);
    // Counts are neutral text.
    for (final kind in _kinds) {
      expect(tester.widget<Text>(_count(kind)).style?.color, scheme.onSurface);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('zero counters are omitted', (tester) async {
    await _pump(
      tester,
      counts: const ThreadCounts(total: 3, running: 1, failed: 2),
    );
    _expectAtomicCounters(tester, {'working': 1, 'failed': 2});

    await _pump(tester, counts: finishedOnly);
    _expectAtomicCounters(tester, {'finished': 10});
    expect(tester.takeException(), isNull);
  });

  testWidgets('queued or stopped threads alone keep caret-only access', (
    tester,
  ) async {
    var taps = 0;
    await _pump(tester, counts: queuedOrStoppedOnly, onTap: () => taps += 1);
    for (final kind in _kinds) {
      expect(_pair(kind), findsNothing);
    }
    final caret = find.byKey(const Key('chat-thread-summary-caret'));
    expect(caret, findsOneWidget);
    final project = tester.getRect(find.byKey(const Key('chat-title-project')));
    expect(tester.getRect(caret).left, greaterThanOrEqualTo(project.right));
    expect(
      tester.getRect(caret).center.dy,
      moreOrLessEquals(project.center.dy, epsilon: 2),
    );
    await tester.tap(find.byKey(const Key('chat-title-block')));
    expect(taps, 1);
    final semantics = tester.ensureSemantics();
    final node = tester.getSemantics(find.byKey(const Key('chat-title-block')));
    expect(node.getSemanticsData().flagsCollection.isButton, isTrue);
    expect(
      node.getSemanticsData().label,
      'Release planning, Project Hermes, Show threads',
    );
    semantics.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty roster has no thread affordance', (tester) async {
    var taps = 0;
    await _pump(tester, counts: null, onTap: () => taps += 1);
    expect(find.byKey(const Key('chat-thread-summary')), findsNothing);
    expect(find.byKey(const Key('chat-thread-summary-caret')), findsNothing);
    for (final kind in _kinds) {
      expect(_pair(kind), findsNothing);
    }
    await tester.tap(find.byKey(const Key('chat-title-block')));
    expect(taps, 0);
    final semantics = tester.ensureSemantics();
    final node = tester.getSemantics(find.byKey(const Key('chat-title-block')));
    expect(node.getSemanticsData().flagsCollection.isButton, isFalse);
    expect(node.getSemanticsData().label, 'Release planning, Project Hermes');
    semantics.dispose();
  });

  testWidgets('one 48dp target carries the counts label and tap action', (
    tester,
  ) async {
    var taps = 0;
    await _pump(tester, counts: mixed, onTap: () => taps += 1);
    final semantics = tester.ensureSemantics();
    const label =
        'Release planning, Project Hermes, 3 working, 1 needs you, '
        '1 failed, 5 finished, Show threads';
    expect(find.bySemanticsLabel(label), findsOneWidget);
    final node = tester.getSemantics(find.bySemanticsLabel(label));
    final data = node.getSemanticsData();
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    // The counters add no semantics nodes of their own.
    expect(find.bySemanticsLabel(RegExp(r'^\d+$')), findsNothing);
    final rect = tester.getRect(find.byKey(const Key('chat-title-block')));
    expect(rect.height, greaterThanOrEqualTo(48));
    tester.semantics.tap(find.semantics.byLabel(label));
    await tester.pump();
    expect(taps, 1);
    await tester.tap(_pair('failed'));
    expect(taps, 2, reason: 'counters sit inside the one title target');
    semantics.dispose();
  });

  testWidgets('3/1/1/5 fits atomically in a 320dp app bar', (tester) async {
    await _pumpBar(tester, counts: mixed);
    _expectAtomicCounters(tester, {
      'working': 3,
      'needs-you': 1,
      'failed': 1,
      'finished': 5,
    });
    // One row: all four counters share line two.
    final top = tester.getRect(_pair('working')).center.dy;
    for (final kind in _kinds) {
      expect(tester.getRect(_pair(kind)).center.dy, moreOrLessEquals(top));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('finished-only 10 fits with the project at 320dp', (
    tester,
  ) async {
    await _pumpBar(tester, counts: finishedOnly);
    _expectAtomicCounters(tester, {'finished': 10});
    expect(find.byKey(ChatScopePill.pillKey), findsOneWidget);
    expect(find.byKey(const Key('chat-title-project')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.3, 2.0]) {
    testWidgets('${scale}x text wraps whole counters at 320dp', (tester) async {
      await _pumpBar(tester, counts: mixed, textScale: scale);
      _expectAtomicCounters(tester, {
        'working': 3,
        'needs-you': 1,
        'failed': 1,
        'finished': 5,
      });
      // Reading order survives a wrap: each counter starts right of the
      // previous one on its row, or on a lower row.
      for (var i = 1; i < _kinds.length; i += 1) {
        final previous = tester.getRect(_pair(_kinds[i - 1]));
        final current = tester.getRect(_pair(_kinds[i]));
        expect(
          current.left > previous.left || current.top >= previous.bottom - 0.5,
          isTrue,
          reason: '${_kinds[i]} follows ${_kinds[i - 1]}',
        );
      }
      final bar = tester.getRect(find.byType(AppBar));
      final summary = tester.getRect(
        find.byKey(const Key('chat-thread-summary')),
      );
      expect(summary.bottom, lessThanOrEqualTo(bar.bottom + 0.5));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the Working mark morphs and is static under reduced motion', (
    tester,
  ) async {
    await _pump(tester, counts: mixed);
    Finder inWorking(Finder matching) =>
        find.descendant(of: _icon('working'), matching: matching);
    final morph = inWorking(find.byType(ExpressiveLoadingIndicator));
    final still = inWorking(find.byKey(ThreadRunningMark.staticKey));
    final ring = inWorking(find.byType(CircularProgressIndicator));
    final size = tester.getSize(_icon('working'));
    expect(size, const Size.square(ChatTitleBlock.counterIconSize));
    expect(morph, findsOneWidget);
    expect(still, findsNothing);
    expect(ring, findsNothing);
    expect(tester.binding.hasScheduledFrame, isTrue);

    await _pump(tester, counts: mixed, reduceMotion: true);
    expect(still, findsOneWidget);
    expect(morph, findsNothing);
    expect(ring, findsNothing);
    expect(tester.getSize(_icon('working')), size);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('counters follow live status changes', (tester) async {
    late StateSetter update;
    var counts = const ThreadCounts(total: 1, running: 1);
    await tester.pumpWidget(
      _app(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return ChatTitleBlock(
                chatName: 'Release planning',
                project: 'Hermes',
                connection: HeaderConnection.normal,
                counts: counts,
                onTap: () {},
              );
            },
          ),
        ),
      ),
    );
    await settle(tester);
    _expectAtomicCounters(tester, {'working': 1});

    update(() => counts = const ThreadCounts(total: 2, running: 1, needYou: 1));
    await settle(tester);
    _expectAtomicCounters(tester, {'working': 1, 'needs-you': 1});

    update(() => counts = const ThreadCounts(total: 2, done: 1, failed: 1));
    await settle(tester);
    _expectAtomicCounters(tester, {'failed': 1, 'finished': 1});

    update(() => counts = const ThreadCounts(total: 2));
    await settle(tester);
    _expectAtomicCounters(tester, {});
    expect(find.byKey(const Key('chat-thread-summary-caret')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unassigned chat shows an Unassigned pill on line two', (
    tester,
  ) async {
    await _pump(tester, project: null);
    expect(find.byKey(const Key('chat-title-project')), findsNothing);
    final label = tester.widget<Text>(
      find.byKey(const Key('chat-title-unassigned')),
    );
    expect(label.data, 'Unassigned');
    expect(find.byKey(ChatScopePill.pillKey), findsOneWidget);
    expect(find.byIcon(HermesIcons.folder), findsNothing);
    expect(find.textContaining('•'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long chat name gets the whole first line', (tester) async {
    const name = 'A very long release planning chat title that runs on';
    await _pump(tester, width: 600, chatName: name, project: 'Hermes');
    final nameText = tester.getRect(find.byKey(const Key('chat-title-name')));
    final block = tester.getRect(find.byKey(const Key('chat-title-block')));
    expect(nameText.width, greaterThan(block.width - 24));
    expect(tester.takeException(), isNull);
  });

  testWidgets('without threads a long project ellipsizes but stays', (
    tester,
  ) async {
    const project = 'A very long project name that must give way first';
    await _pump(tester, width: 120, chatName: 'Release', project: project);
    final text = tester.widget<Text>(
      find.byKey(const Key('chat-title-project')),
    );
    expect(text.overflow, TextOverflow.ellipsis);
    expect(
      tester.getRect(find.byKey(const Key('chat-title-project'))).right,
      lessThanOrEqualTo(
        tester.getRect(find.byKey(const Key('chat-title-block'))).right,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('disconnected status never truncates', (tester) async {
    await _pump(tester, width: 260, connection: HeaderConnection.disconnected);
    final status = tester.widget<Text>(
      find.byKey(const Key('chat-title-status')),
    );
    expect(status.data, 'Disconnected');
    expect(status.overflow, TextOverflow.visible);
    expect(tester.takeException(), isNull);
  });

  for (final connection in [
    HeaderConnection.reconnecting,
    HeaderConnection.disconnected,
  ]) {
    testWidgets('${connection.name}: status sits right after a short name', (
      tester,
    ) async {
      await _pump(tester, connection: connection, width: 600);
      final name = tester.getRect(find.byKey(const Key('chat-title-name')));
      final trailing = tester.getRect(
        find.byKey(const Key('chat-title-status')),
      );
      final separator = tester.getRect(find.text(' • '));
      expect(separator.left, moreOrLessEquals(name.right, epsilon: 0.5));
      expect(trailing.left, moreOrLessEquals(separator.right, epsilon: 0.5));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('line two drops caret, then project, then wraps whole '
      'counters', (tester) async {
    await _pump(tester, counts: mixed, width: 600);
    expect(find.byKey(const Key('chat-thread-summary-caret')), findsOneWidget);
    final originalHeight = tester
        .getRect(find.byKey(const Key('chat-thread-summary')))
        .height;
    var sawCaretDrop = false;
    var sawProjectDrop = false;
    var sawWrap = false;
    for (var width = 300.0; width >= 60; width -= 10) {
      await _pump(tester, counts: mixed, width: width);
      final caret = find.byKey(const Key('chat-thread-summary-caret'));
      final height = tester
          .getRect(find.byKey(const Key('chat-thread-summary')))
          .height;
      if (caret.evaluate().isEmpty) sawCaretDrop = true;
      if (find.byKey(const Key('chat-title-project')).evaluate().isEmpty) {
        expect(sawCaretDrop, isTrue);
        expect(find.byKey(ChatScopePill.pillKey), findsNothing);
        sawProjectDrop = true;
      }
      if (height > originalHeight + 0.5) {
        sawWrap = true;
        expect(sawCaretDrop, isTrue);
        expect(sawProjectDrop, isTrue);
        _expectAtomicCounters(tester, {
          'working': 3,
          'needs-you': 1,
          'failed': 1,
          'finished': 5,
        });
        break;
      }
    }
    expect(sawCaretDrop, isTrue);
    expect(sawProjectDrop, isTrue);
    expect(sawWrap, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('1.3x text grows the app bar instead of overflowing', (
    tester,
  ) async {
    await _pumpBar(tester, counts: mixed, width: 412, textScale: 1.3);
    expect(
      tester.getRect(find.byType(AppBar)).height,
      greaterThanOrEqualTo(ChatTitleBlock.baseToolbarHeight),
    );
    expect(tester.takeException(), isNull);
  });
}

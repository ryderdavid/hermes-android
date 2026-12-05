import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/loading.dart';
import 'package:hermes_android/core/expressive/shapes.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/thread_cards.dart';
import 'package:hermes_android/core/widgets/thread_state.dart';
import 'package:hermes_android/core/widgets/wavy_rail.dart';

final _now = DateTime.utc(2026, 11, 29, 12);

AgentThread _thread(String id, AgentThreadState state) => AgentThread(
  id: id,
  goal: 'Thread $id',
  state: state,
  startedAt: _now.subtract(const Duration(minutes: 2)),
);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool reducedMotion = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
        child: child!,
      ),
      home: Scaffold(body: ListView(children: [child])),
    ),
  );
  await tester.pump(const Duration(milliseconds: 16));
}

Finder _row(String id) => find.byKey(ValueKey<String>('started-thread-$id'));

void main() {
  final threads = [
    _thread('run', AgentThreadState.running),
    _thread('done', AgentThreadState.done),
    _thread('fail', AgentThreadState.failed),
  ];

  testWidgets('each row is the thread\'s own mark: the running one turns, '
      'a finished one takes its badge', (tester) async {
    final opened = <String>[];
    await _pump(
      tester,
      ThreadsStartedCard(
        threads: threads,
        now: _now,
        onOpenThread: (thread) => opened.add(thread.id),
      ),
    );
    ShapeMark markOf(String id) => tester.widget<ShapeMark>(
      find.descendant(of: _row(id), matching: find.byType(ShapeMark)),
    );
    expect(markOf('run').busy, isTrue);
    expect(markOf('done').busy, isFalse);
    expect(
      find.descendant(
        of: _row('done'),
        matching: find.byIcon(Icons.check_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _row('fail'),
        matching: find.byIcon(Icons.priority_high_rounded),
      ),
      findsOneWidget,
    );
    for (final icon in [Icons.check_rounded, Icons.priority_high_rounded]) {
      expect(
        find.descendant(of: _row('run'), matching: find.byIcon(icon)),
        findsNothing,
      );
    }
    await tester.tap(_row('run'));
    expect(opened, ['run']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a titled running thread shows its title, its step\'s sentence '
      'over the step\'s rail, and a finished one its result', (tester) async {
    await _pump(
      tester,
      ThreadsStartedCard(
        threads: [
          _thread('run', AgentThreadState.running).copyWith(
            goal:
                'In the Hermes Android app, add a long-press popup with '
                'Copy message and Select text for the user\'s own bubbles',
            title: 'Long-press copy menu for your messages',
            step: const AgentThreadStep(
              id: '3',
              text: 'Wiring the menu into the bubble',
              calls: 3,
            ),
            runningPurpose: 'Running the bubble tests',
          ),
          _thread('done', AgentThreadState.done).copyWith(
            title: 'Cut a signed Fold8 release',
            resultLine: 'Built and signed you.77; the zip is in handoffs.',
          ),
        ],
        now: _now,
        onOpenThread: (_) {},
      ),
    );
    String textIn(String id, Key key) => tester
        .widget<Text>(find.descendant(of: _row(id), matching: find.byKey(key)))
        .data!;
    expect(
      textIn('run', StartedThreadRow.titleKey),
      'Long-press copy menu for your messages',
    );
    expect(find.text('Wiring the menu into the bubble'), findsOneWidget);
    expect(
      find.descendant(
        of: _row('run'),
        matching: find.byKey(StartedThreadRow.railKey),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _row('run'), matching: find.byType(RailWorm)),
      findsOneWidget,
      reason:
          'the step does not say which call runs: a worm, not done '
          'segments',
    );
    expect(
      find.descendant(of: _row('run'), matching: find.byType(RailSquiggle)),
      findsNothing,
    );
    expect(
      find.text('Built and signed you.77; the zip is in handoffs.'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _row('done'),
        matching: find.byKey(StartedThreadRow.railKey),
      ),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('without a title the goal stands in, and nothing is asked', (
    tester,
  ) async {
    await _pump(
      tester,
      ThreadsStartedCard(
        threads: [_thread('run', AgentThreadState.running)],
        now: _now,
        onOpenThread: (_) {},
      ),
    );
    expect(find.text('Thread run'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reduced motion holds every mark still and schedules no '
      'frames', (tester) async {
    await _pump(
      tester,
      ThreadsStartedCard(
        threads: [
          for (final thread in threads)
            thread.copyWith(
              step: const AgentThreadStep(id: '1', calls: 2),
              runningPurpose: 'Reading the file',
            ),
        ],
        now: _now,
        onOpenThread: (_) {},
      ),
      reducedMotion: true,
    );
    expect(find.textContaining('Running'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('other surfaces keep the stock ring', (tester) async {
    await _pump(tester, ThreadStateIcon(AgentThreadState.running, size: 20));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

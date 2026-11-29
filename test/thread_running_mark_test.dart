import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/loading.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/thread_cards.dart';
import 'package:hermes_android/core/widgets/thread_state.dart';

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

  testWidgets('only the running row has the Expressive mark; others keep '
      'their icons', (tester) async {
    final opened = <String>[];
    await _pump(
      tester,
      ThreadsStartedCard(
        threads: threads,
        now: _now,
        onOpenThread: (t) => opened.add(t.id),
      ),
    );

    expect(
      find.descendant(
        of: _row('run'),
        matching: find.byType(ExpressiveLoadingIndicator),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _row('run'),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsNothing,
    );
    for (final id in ['done', 'fail']) {
      expect(
        find.descendant(
          of: _row(id),
          matching: find.byKey(ThreadRunningMark.markKey),
        ),
        findsNothing,
      );
    }
    expect(
      find.descendant(
        of: _row('done'),
        matching: find.byIcon(Icons.check_circle_outline),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _row('fail'),
        matching: find.byIcon(Icons.error_outline),
      ),
      findsOneWidget,
    );
    // The Running label stays, and the row still opens its thread.
    expect(
      find.descendant(
        of: _row('run'),
        matching: find.textContaining('Running'),
      ),
      findsOneWidget,
    );
    await tester.tap(_row('run'));
    expect(opened, ['run']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the mark keeps the 18dp footprint and row geometry', (
    tester,
  ) async {
    await _pump(
      tester,
      ThreadsStartedCard(threads: threads, now: _now, onOpenThread: (_) {}),
    );
    final mark = tester.getSize(find.byKey(ThreadRunningMark.markKey));
    expect(mark, const Size.square(18));
    final indicator = tester.getSize(find.byType(ExpressiveLoadingIndicator));
    expect(indicator.width, closeTo(11.3, 0.2));
    // Same height as a row with a static icon.
    expect(
      tester.getSize(_row('run')).height,
      tester.getSize(_row('done')).height,
    );
    final leadingRun = tester.getTopLeft(find.byKey(ThreadRunningMark.markKey));
    final leadingDone = tester.getTopLeft(
      find.descendant(
        of: _row('done'),
        matching: find.byIcon(Icons.check_circle_outline),
      ),
    );
    expect(leadingRun.dx, leadingDone.dx);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reduced motion shows one still shape and schedules no frames', (
    tester,
  ) async {
    await _pump(
      tester,
      ThreadsStartedCard(threads: threads, now: _now, onOpenThread: (_) {}),
      reducedMotion: true,
    );
    expect(find.byKey(ThreadRunningMark.staticKey), findsOneWidget);
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
    expect(find.textContaining('Running'), findsOneWidget);
    // Nothing animates: settling completes immediately.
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

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/thread_tray.dart';

final _now = DateTime.utc(2026, 12, 4, 16);
const _chat = 'tray\u0000chat';
final _roundStart = _now.subtract(const Duration(minutes: 5));
final _earlier = _now.subtract(const Duration(minutes: 30));

AgentThread _thread(
  String id,
  AgentThreadState state, {
  String? question,
  List<String> options = const [],
  String? resultLine,
  DateTime? startedAt,
}) => AgentThread(
  id: id,
  goal: 'Goal $id',
  title: 'Title $id',
  state: state,
  startedAt: startedAt ?? _now.subtract(const Duration(minutes: 1)),
  pendingQuestion: question == null
      ? null
      : AgentThreadQuestion(
          questionId: 'q-$id',
          text: question,
          options: options,
        ),
  resultLine: resultLine,
  step: state == AgentThreadState.running
      ? const AgentThreadStep(id: '1', text: 'Working on it', calls: 2)
      : null,
);

/// A summary where every thread was first seen running, so ended ones are
/// news.
ThreadComposerSummary _summary(List<AgentThread> threads) {
  ThreadSeenStore.observe(_chat, [
    for (final thread in threads)
      AgentThread(id: thread.id, goal: '', state: AgentThreadState.running),
  ]);
  return ThreadComposerSummary.of(_chat, threads);
}

Future<void> _pump(WidgetTester tester, Widget tray) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: MediaQuery(
        data: MediaQueryData.fromView(
          tester.view,
        ).copyWith(disableAnimations: true),
        child: Scaffold(
          body: Align(alignment: Alignment.bottomCenter, child: tray),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUp(ThreadSeenStore.reset);

  group('Threads tray', () {
    testWidgets('Mixed states: the question first, then the failure, then '
        'the running threads, then the folded finished row', (tester) async {
      final threads = [
        _thread('r1', AgentThreadState.running),
        _thread('f', AgentThreadState.failed, resultLine: 'Key not found'),
        _thread('q', AgentThreadState.needsYou, question: 'Push now?'),
        _thread('r2', AgentThreadState.running),
      ];
      await _pump(
        tester,
        ThreadComposerTray(
          summary: _summary(threads),
          finished: [_thread('d', AgentThreadState.done, startedAt: _earlier)],
          roundStart: _roundStart,
          now: _now,
          onClose: () {},
          onOpen: (_) {},
          onAnswer: (_) {},
          onRetry: (_) {},
        ),
      );

      expect(find.text('This round · 4 threads'), findsOneWidget);
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('NEEDS YOU  1'), lessThan(top('FAILED  1')));
      expect(top('FAILED  1'), lessThan(top('RUNNING  2')));
      expect(find.text('Key not found'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('thread-retry')),
        findsOneWidget,
      );
      expect(find.text('Earlier in this chat · 1 finished'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('thread-row-d')), findsNothing);
      await tester.ensureVisible(find.byKey(ThreadComposerTray.finishedKey));
      await tester.pump();
      await tester.tap(find.byKey(ThreadComposerTray.finishedKey));
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('thread-row-d')),
      );
      expect(
        find.byKey(const ValueKey<String>('thread-row-d')),
        findsOneWidget,
      );
    });

    testWidgets('This round only (artboard 29): threads started since the '
        'latest message, plus older active or unseen-failed ones; the rest '
        'fold into Earlier', (tester) async {
      final round = [
        _thread('old-run', AgentThreadState.running, startedAt: _earlier),
        _thread('old-fail', AgentThreadState.failed, startedAt: _earlier),
        for (var i = 1; i <= 4; i++)
          _thread('d$i', AgentThreadState.done, resultLine: 'Result $i'),
      ];
      await _pump(
        tester,
        ThreadComposerTray(
          summary: _summary(round),
          finished: [
            for (var i = 1; i <= 3; i++)
              _thread('e$i', AgentThreadState.done, startedAt: _earlier),
          ],
          roundStart: _roundStart,
          now: _now,
          onClose: () {},
          onOpen: (_) {},
        ),
      );
      expect(find.text('This round · 6 threads'), findsOneWidget);
      expect(find.text('1 failed · 1 running · 4 done'), findsOneWidget);
      expect(find.text('DONE  4'), findsOneWidget);
      // Two finished rows, then +2 more.
      expect(find.text('Result 1'), findsOneWidget);
      expect(find.text('Result 2'), findsOneWidget);
      expect(find.text('Result 3'), findsNothing);
      await tester.ensureVisible(find.byKey(ThreadComposerTray.moreDoneKey));
      await tester.pump();
      expect(find.text('+2 more'), findsOneWidget);
      await tester.tap(find.byKey(ThreadComposerTray.moreDoneKey));
      await tester.pump();
      expect(find.text('Result 4'), findsOneWidget);
      expect(find.text('Earlier in this chat · 3 finished'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('thread-row-e1')), findsNothing);
    });

    testWidgets('Question options: each option is a button that replies, '
        'beside Reply…', (tester) async {
      final replies = <String>[];
      final answered = <String>[];
      await _pump(
        tester,
        ThreadComposerTray(
          summary: _summary([
            _thread(
              'q',
              AgentThreadState.needsYou,
              question: 'Push to origin, or keep it local?',
              options: ['Push now', 'Keep local'],
            ),
          ]),
          finished: const [],
          now: _now,
          onClose: () {},
          onAnswer: (thread) => answered.add(thread.id),
          onReply: (thread, text) => replies.add('${thread.id}:$text'),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('thread-option-Keep local')),
      );
      expect(replies, ['q:Keep local']);
      await tester.tap(find.byKey(const ValueKey<String>('thread-reply-more')));
      expect(answered, ['q']);
    });

    testWidgets('Retry: a failed row retries through the callback', (
      tester,
    ) async {
      final retried = <String>[];
      await _pump(
        tester,
        ThreadComposerTray(
          summary: _summary([
            _thread('f', AgentThreadState.failed, resultLine: 'Key not found'),
          ]),
          finished: const [],
          now: _now,
          onClose: () {},
          onOpen: (_) {},
          onRetry: (thread) => retried.add(thread.id),
        ),
      );
      await tester.tap(find.byKey(const ValueKey<String>('thread-retry')));
      expect(retried, ['f']);
      expect(
        threadRetryInstruction(
          _thread('f', AgentThreadState.failed, resultLine: 'Key not found'),
        ),
        'Your last attempt failed: Key not found. '
        'Try again from where you stopped.',
      );
    });

    testWidgets('Retry unavailable: failed rows offer Open only', (
      tester,
    ) async {
      await _pump(
        tester,
        ThreadComposerTray(
          summary: _summary([_thread('f', AgentThreadState.failed)]),
          finished: const [],
          now: _now,
          onClose: () {},
          onOpen: (_) {},
        ),
      );
      expect(find.byKey(const ValueKey<String>('thread-retry')), findsNothing);
      expect(find.text('Open thread'), findsOneWidget);
    });

    testWidgets('Many threads: two-line rows, capped at two-thirds of the '
        'screen, and a handle that opens the full sheet', (tester) async {
      var expanded = 0;
      await _pump(
        tester,
        ThreadComposerTray(
          summary: _summary([
            for (var i = 0; i < 8; i++)
              _thread('r$i', AgentThreadState.running),
          ]),
          finished: const [],
          now: _now,
          onClose: () {},
          onOpen: (_) {},
          onExpand: () => expanded++,
        ),
      );
      expect(find.byType(ThreadCompactRow), findsWidgets);
      final height = tester
          .getSize(find.byKey(ThreadComposerTray.trayKey))
          .height;
      final screen =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(height, lessThanOrEqualTo(screen * 0.66 + 0.5));
      await tester.tap(find.byKey(ThreadComposerTray.handleKey));
      expect(expanded, 1);
    });
  });
}

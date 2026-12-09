import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/thread_tray.dart';

final _now = DateTime.utc(2026, 12, 4, 16);

AgentThread _thread(
  String id,
  AgentThreadState state, {
  String? title,
  AgentThreadQuestion? question,
  String? resultLine,
  AgentThreadStep? step,
}) => AgentThread(
  id: id,
  goal: 'Goal $id',
  title: title,
  state: state,
  startedAt: _now.subtract(const Duration(minutes: 2, seconds: 4)),
  durationSeconds: state.isFinished ? 124 : null,
  pendingQuestion: question,
  resultLine: resultLine,
  step: step,
);

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Scaffold(body: ListView(children: [child])),
      ),
    ),
  );
  await tester.pump();
}

String _line(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(ThreadMarker.lineKey)).data!;

void main() {
  setUp(ThreadGroupMarker.resetFoldChoices);

  group('Thread markers where threads start', () {
    testWidgets('One thread: one line with its mark, title and state, and '
        'tapping it opens the thread', (tester) async {
      final opened = <String>[];
      final thread = _thread(
        'a',
        AgentThreadState.running,
        title: 'Cut a signed Fold8 release',
        step: const AgentThreadStep(id: '2', text: 'Signing the APK', calls: 2),
      );
      await _pump(
        tester,
        ThreadMarker(
          thread: thread,
          now: _now,
          onOpen: () => opened.add(thread.id),
        ),
      );

      expect(
        tester.widget<Text>(find.byKey(ThreadMarker.titleKey)).data,
        'Started a thread: Cut a signed Fold8 release',
      );
      expect(_line(tester), 'Running · Signing the APK');
      expect(find.byType(ThreadMark), findsOneWidget);
      await tester.tap(find.byType(ThreadMarker));
      expect(opened, ['a']);
    });

    testWidgets('Several threads from one call: one marker with four marks, '
        '+4 and an eight-segment state bar that opens eight rows', (
      tester,
    ) async {
      final threads = [
        _thread(
          'n1',
          AgentThreadState.needsYou,
          question: const AgentThreadQuestion(questionId: 'q', text: 'Push?'),
        ),
        _thread(
          'n2',
          AgentThreadState.needsYou,
          question: const AgentThreadQuestion(questionId: 'q2', text: 'Key?'),
        ),
        _thread('f', AgentThreadState.failed, resultLine: 'Key not found'),
        for (var i = 0; i < 4; i++) _thread('r$i', AgentThreadState.running),
        _thread('d', AgentThreadState.done),
      ];
      final answered = <String>[];
      await _pump(
        tester,
        ThreadGroupMarker(
          id: 'm',
          threads: threads,
          now: _now,
          onOpen: (_) {},
          onAnswer: (thread) => answered.add(thread.id),
        ),
      );

      expect(find.text('Started 8 threads'), findsOneWidget);
      expect(find.text('+4'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith(
                'thread-state-segment-',
              ),
        ),
        findsNWidgets(8),
      );
      // Every segment is drawn at the bar's full height.
      expect(
        tester
            .getSize(
              find.byKey(const ValueKey<String>('thread-state-segment-n1')),
            )
            .height,
        6,
      );
      expect(find.byType(ThreadCompactRow), findsNothing);

      await tester.tap(find.byKey(ThreadGroupMarker.headerKey));
      await tester.pump();
      expect(find.byType(ThreadCompactRow), findsNWidgets(8));
      // Rows keep their start order.
      final rows = tester
          .widgetList<ThreadCompactRow>(find.byType(ThreadCompactRow))
          .map((row) => row.thread.id)
          .toList();
      expect(rows, ['n1', 'n2', 'f', 'r0', 'r1', 'r2', 'r3', 'd']);
      await tester.tap(find.byKey(ThreadAnswerButton.buttonKey).first);
      expect(answered, ['n1']);
    });

    testWidgets('the state bar reads its counts', (tester) async {
      await _pump(
        tester,
        ThreadStateBar(
          threads: [
            _thread('a', AgentThreadState.needsYou),
            _thread('b', AgentThreadState.failed),
            _thread('c', AgentThreadState.running),
            _thread('d', AgentThreadState.done),
          ],
        ),
      );
      expect(
        find.bySemanticsLabel('1 needs you, 1 failed, 1 running, 1 done'),
        findsOneWidget,
      );
    });

    testWidgets('Marker states: needs you, failed, running, done, stopped', (
      tester,
    ) async {
      Future<String> lineOf(AgentThread thread, {bool answer = false}) async {
        await _pump(
          tester,
          ThreadMarker(
            thread: thread,
            now: _now,
            onOpen: () {},
            onAnswer: answer ? () {} : null,
          ),
        );
        return _line(tester);
      }

      expect(
        await lineOf(
          _thread(
            'a',
            AgentThreadState.needsYou,
            question: const AgentThreadQuestion(
              questionId: 'q',
              text: 'Push to origin, or keep it local?',
            ),
          ),
          answer: true,
        ),
        'Needs you: Push to origin, or keep it local?',
      );
      expect(find.byKey(ThreadAnswerButton.buttonKey), findsOneWidget);
      // Compact to look at (32 dp), 48 dp to touch.
      expect(
        tester.getSize(find.byKey(ThreadAnswerButton.buttonKey)).height,
        48,
      );
      final shape = tester.getSize(
        find.descendant(
          of: find.byKey(ThreadAnswerButton.buttonKey),
          matching: find.byType(Material),
        ),
      );
      expect(shape.height, 32);

      expect(
        await lineOf(
          _thread('b', AgentThreadState.failed, resultLine: 'Key not found'),
        ),
        'Failed: Key not found',
      );
      final failedColor = tester
          .widget<Text>(find.byKey(ThreadMarker.lineKey))
          .style!
          .color;
      expect(
        failedColor,
        Theme.of(tester.element(find.byType(ThreadMarker))).colorScheme.error,
      );

      expect(
        await lineOf(_thread('c', AgentThreadState.running)),
        'Running · 2m 4s',
      );
      expect(await lineOf(_thread('d', AgentThreadState.done)), 'Done · 2m 4s');
      expect(
        await lineOf(_thread('e', AgentThreadState.stopped)),
        'Stopped by you · 2m 4s',
      );
      expect(find.byKey(ThreadAnswerButton.buttonKey), findsNothing);
    });
  });

  testWidgets('the +N count sits after the stacked marks, never over them', (
    tester,
  ) async {
    await _pump(
      tester,
      Align(
        alignment: Alignment.centerLeft,
        child: ThreadMarkStack(
          threads: [
            for (var i = 0; i < 10; i++) _thread('d$i', AgentThreadState.done),
          ],
          max: 2,
          size: 24,
          background: Colors.white,
          ink: Colors.black,
        ),
      ),
    );
    final more = tester.getRect(
      find.byKey(const ValueKey<String>('thread-stack-more')),
    );
    final marks = tester
        .widgetList<ThreadMark>(find.byType(ThreadMark))
        .map((mark) => tester.getRect(find.byWidget(mark)))
        .toList();
    expect(find.text('+8'), findsOneWidget);
    for (final mark in marks) {
      expect(more.left, greaterThanOrEqualTo(mark.right));
    }
  });
}

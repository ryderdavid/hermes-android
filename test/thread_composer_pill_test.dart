import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/shapes.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/thread_tray.dart';

final _now = DateTime.utc(2026, 12, 4, 16);
const _chat = 'conn\u0000chat';

AgentThread _thread(
  String id,
  AgentThreadState state, {
  String? question,
  String? resultLine,
  String? step,
}) => AgentThread(
  id: id,
  goal: 'Goal $id',
  title: 'Title $id',
  state: state,
  startedAt: _now.subtract(const Duration(minutes: 1)),
  pendingQuestion: question == null
      ? null
      : AgentThreadQuestion(questionId: 'q-$id', text: question),
  resultLine: resultLine,
  step: step == null ? null : AgentThreadStep(id: '1', text: step, calls: 1),
);

Future<void> _pump(
  WidgetTester tester,
  ThreadComposerSummary summary, {
  ValueChanged<AgentThread>? onAnswer,
  VoidCallback? onTap,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: summary.isEmpty
                ? const SizedBox.shrink()
                : ThreadComposerPill(
                    summary: summary,
                    onTap: onTap ?? () {},
                    onAnswer: onAnswer,
                  ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

String _text(WidgetTester tester, Key key) =>
    tester.widget<Text>(find.byKey(key)).data!;

Color _pillColor(WidgetTester tester) =>
    tester.widget<Material>(find.byKey(ThreadComposerPill.pillKey)).color!;

ColorScheme _scheme(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold))).colorScheme;

void main() {
  setUp(ThreadSeenStore.reset);

  group('Composer pill', () {
    testWidgets('All running: primary container, count and newest step, three '
        'turning marks', (tester) async {
      final summary = ThreadComposerSummary.of(_chat, [
        _thread('a', AgentThreadState.running, step: 'Reading notes'),
        _thread('b', AgentThreadState.running, step: 'Signing the APK'),
        _thread('c', AgentThreadState.running, step: 'Running the tests'),
      ]);
      await _pump(tester, summary);
      expect(
        _text(tester, ThreadComposerPill.firstLineKey),
        '3 threads running',
      );
      expect(
        _text(tester, ThreadComposerPill.secondLineKey),
        'Running the tests',
      );
      expect(_pillColor(tester), _scheme(tester).primaryContainer);
      expect(find.byType(ThreadMark), findsNWidgets(3));
    });

    testWidgets('Needs you outranks the rest: warning container, question and '
        'Answer', (tester) async {
      final answered = <String>[];
      final summary = ThreadComposerSummary.of(_chat, [
        _thread('a', AgentThreadState.running),
        _thread(
          'q',
          AgentThreadState.needsYou,
          question: 'Push or keep local?',
        ),
        _thread('b', AgentThreadState.running),
      ]);
      await _pump(tester, summary, onAnswer: (t) => answered.add(t.id));
      expect(
        _text(tester, ThreadComposerPill.firstLineKey),
        'Needs you · 2 running',
      );
      expect(
        _text(tester, ThreadComposerPill.secondLineKey),
        'Push or keep local?',
      );
      final scheme = _scheme(tester);
      final warning = HermesTokens.of(tester.element(find.byType(Scaffold)))
          .warning;
      expect(_pillColor(tester), Color.lerp(warning, scheme.surface, 0.78));
      await tester.tap(find.byKey(ThreadAnswerButton.buttonKey));
      expect(answered, ['q']);
    });

    testWidgets('A failure persists until its thread is opened', (
      tester,
    ) async {
      var threads = [
        _thread('f', AgentThreadState.failed, resultLine: 'Key not found'),
        _thread('b', AgentThreadState.running),
      ];
      // First seen while running, so the failure is news.
      ThreadSeenStore.observe(_chat, [
        _thread('f', AgentThreadState.running),
        _thread('b', AgentThreadState.running),
      ]);
      await _pump(tester, ThreadComposerSummary.of(_chat, threads));
      expect(
        _text(tester, ThreadComposerPill.firstLineKey),
        '1 failed · 1 running',
      );
      expect(_pillColor(tester), _scheme(tester).errorContainer);

      // The other finishes; the tray opening does not clear a failure.
      threads = [threads.first, _thread('b', AgentThreadState.done)];
      ThreadSeenStore.markEndedSeen(_chat, threads);
      await _pump(tester, ThreadComposerSummary.of(_chat, threads));
      expect(_pillColor(tester), _scheme(tester).errorContainer);
      expect(_text(tester, ThreadComposerPill.secondLineKey), 'Key not found');

      ThreadSeenStore.markSeen(_chat, 'f');
      expect(ThreadComposerSummary.of(_chat, threads).isEmpty, isTrue);
    });

    testWidgets('All finished: neutral, "N threads done", hides after the tray '
        'opens or the next message', (tester) async {
      ThreadSeenStore.observe(_chat, [
        _thread('a', AgentThreadState.running),
        _thread('b', AgentThreadState.running),
      ]);
      final threads = [
        _thread('a', AgentThreadState.done, resultLine: 'Notes written'),
        _thread('b', AgentThreadState.done, resultLine: 'Built you.82'),
      ];
      await _pump(tester, ThreadComposerSummary.of(_chat, threads));
      expect(_text(tester, ThreadComposerPill.firstLineKey), '2 threads done');
      expect(_text(tester, ThreadComposerPill.secondLineKey), 'Built you.82');
      expect(_pillColor(tester), _scheme(tester).surfaceContainerHighest);

      ThreadSeenStore.markEndedSeen(_chat, threads);
      expect(ThreadComposerSummary.of(_chat, threads).isEmpty, isTrue);
    });

    testWidgets('Eight threads: three marks, +5, count line and an '
        'eight-segment state bar', (tester) async {
      ThreadSeenStore.observe(_chat, [_thread('f', AgentThreadState.running)]);
      final summary = ThreadComposerSummary.of(_chat, [
        _thread('n1', AgentThreadState.needsYou, question: 'Push?'),
        _thread('n2', AgentThreadState.needsYou, question: 'Key?'),
        _thread('f', AgentThreadState.failed),
        for (var i = 0; i < 4; i++) _thread('r$i', AgentThreadState.running),
        _thread('d', AgentThreadState.running),
      ]);
      await _pump(tester, summary);
      expect(find.text('+5'), findsOneWidget);
      expect(
        _text(tester, ThreadComposerPill.firstLineKey),
        '2 need you · 8 threads',
      );
      expect(find.byType(ThreadStateBar), findsOneWidget);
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
    });

    test('No threads: nothing to show; old finished work stays quiet', () {
      expect(ThreadComposerSummary.of(_chat, const []).isEmpty, isTrue);
      // Finished before the chat first showed it: already seen.
      expect(
        ThreadComposerSummary.of('other', [
          _thread('old', AgentThreadState.done),
          _thread('old2', AgentThreadState.failed),
        ]).isEmpty,
        isTrue,
      );
    });

    testWidgets('Screen reader: the pill reads as one button with its lines '
        'and hint', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        ThreadComposerSummary.of(_chat, [
          _thread('a', AgentThreadState.running, step: 'Reading notes'),
        ]),
      );
      expect(
        tester.getSemantics(find.byKey(ThreadComposerPill.pillKey).first),
        isNotNull,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^1 thread running\. Reading notes$')),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('Motion and accessibility for threads on the composer', () {
    testWidgets('Reduced motion: no mark turns and the pill appears without '
        'spring motion', (tester) async {
      final summary = ThreadComposerSummary.of(_chat, [
        _thread('a', AgentThreadState.running, step: 'Reading notes'),
      ]);
      Widget slot(Widget? child) => MaterialApp(
        theme: hermesTheme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ThreadComposerSlot(child: child),
            ),
          ),
        ),
      );
      await tester.pumpWidget(slot(null));
      await tester.pumpWidget(
        slot(ThreadComposerPill(summary: summary, onTap: () {})),
      );
      // Only a fade: no size transition while it appears.
      expect(find.byType(SizeTransition), findsNothing);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('1 thread running'), findsOneWidget);
      final marks = tester.widgetList<ShapeMark>(find.byType(ShapeMark));
      expect(marks.every((mark) => !mark.busy), isTrue);
    });

    test('a new question or failure is announced once', () {
      final running = _thread('a', AgentThreadState.running);
      ThreadSeenStore.observe(_chat, [running]);
      expect(ThreadSeenStore.takeAnnouncements(_chat, [running]), isEmpty);
      final asks = _thread('a', AgentThreadState.needsYou, question: 'Push?');
      expect(ThreadSeenStore.takeAnnouncements(_chat, [asks]).single.id, 'a');
      expect(ThreadSeenStore.takeAnnouncements(_chat, [asks]), isEmpty);
      final failed = _thread('a', AgentThreadState.failed);
      expect(ThreadSeenStore.takeAnnouncements(_chat, [failed]), hasLength(1));
      expect(ThreadSeenStore.takeAnnouncements(_chat, [failed]), isEmpty);
      // An old failure, first seen already failed, is not news.
      final old = _thread('old', AgentThreadState.failed);
      ThreadSeenStore.observe(_chat, [old]);
      expect(ThreadSeenStore.takeAnnouncements(_chat, [old]), isEmpty);
    });
  });
}

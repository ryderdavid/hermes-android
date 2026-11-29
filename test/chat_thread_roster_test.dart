import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/chat_context_header.dart';
import 'package:hermes_android/core/widgets/chat_thread_roster.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

const _pill = Key('chat-threads-pill');
const _panel = Key('chat-thread-roster');
const _previous = Key('chat-threads-previous');
const _next = Key('chat-threads-next');
const _threads = [
  AgentThread(
    id: 'wait',
    goal: 'Input investigation',
    state: AgentThreadState.needsYou,
  ),
  AgentThread(
    id: 'run',
    goal: 'Model picker layout',
    state: AgentThreadState.running,
  ),
  AgentThread(
    id: 'done',
    goal: 'Chat spacing audit',
    state: AgentThreadState.done,
  ),
  AgentThread(
    id: 'queue',
    goal: 'Review notes',
    state: AgentThreadState.queued,
  ),
  AgentThread(id: 'fail', goal: 'Build audit', state: AgentThreadState.failed),
  AgentThread(
    id: 'stop',
    goal: 'Review design',
    state: AgentThreadState.stopped,
  ),
];

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(420, 800),
  double textScale = 1,
  bool paused = false,
  bool compact = false,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final focus = FocusNode();
  addTearDown(focus.dispose);
  var expanded = false;
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: StatefulBuilder(
        builder: (context, setState) {
          void toggle() {
            if (expanded) focus.requestFocus();
            setState(() => expanded = !expanded);
          }

          return Scaffold(
            body: Column(
              children: [
                ChatContextHeader(
                  projectName:
                      'A long project name that fills the metadata space',
                  model: 'A long model name',
                  reasoningEffort: 'high',
                  connectionLabel: 'Home',
                  connectionStatus: ChatConnectionStatus.connected,
                  threadsPill: ChatThreadsPill(
                    threads: _threads,
                    expanded: expanded,
                    paused: paused,
                    focusNode: focus,
                    onToggle: toggle,
                  ),
                ),
                if (expanded)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: compact ? 140 : 350),
                    child: ChatThreadRoster(
                      threads: _threads,
                      paused: paused,
                      compact: compact,
                      onOpenThread: (_) {},
                      onManage: () {},
                      onCollapse: toggle,
                    ),
                  ),
                const Expanded(child: Text('Transcript')),
              ],
            ),
          );
        },
      ),
    ),
  );
}

void main() {
  testWidgets('pinned and tappable at narrow width and large text', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, size: const Size(280, 640), textScale: 2);
    final pill = find.byKey(_pill);
    final bounds = tester.getRect(pill);
    expect(bounds.height, greaterThanOrEqualTo(48));
    expect(bounds.width, greaterThanOrEqualTo(48));
    final facts = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );
    await tester.drag(facts, const Offset(-400, 0));
    expect(tester.getRect(pill), bounds);
    expect(tester.getRect(find.text('Transcript')).top, bounds.bottom);
    final node = tester.getSemantics(pill);
    expect(node.label, '6 threads');
    expect(node.value, '1 working');
    expect(
      node.getSemanticsData().flagsCollection.isExpanded,
      Tristate.isFalse,
    );
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    node.owner!.performAction(node.id, SemanticsAction.tap);
    await tester.pump();
    expect(
      tester.getSemantics(pill).getSemanticsData().flagsCollection.isExpanded,
      Tristate.isTrue,
    );
    expect(find.byKey(_panel), findsOneWidget);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets(
    'waiting is first; only working has motion; finished remains reachable',
    (tester) async {
      await _pump(tester, paused: true);
      await tester.tap(find.byKey(_pill));
      await tester.pump();
      final panel = find.byKey(_panel);
      Finder row(String id) => find.byKey(ValueKey('thread-row-$id'));
      expect(
        tester.getTopLeft(row('wait')).dy,
        lessThan(tester.getTopLeft(row('run')).dy),
      );
      expect(find.text('1 working · Paused'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Input investigation, Needs you'),
        findsOneWidget,
      );
      final scheme = Theme.of(tester.element(panel)).colorScheme;
      expect(
        tester
            .widget<Material>(
              find.descendant(of: row('wait'), matching: find.byType(Material)),
            )
            .color,
        scheme.tertiaryContainer,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        find.descendant(
          of: row('run'),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(find.text('Done'), findsOneWidget);
      await tester.drag(
        find.descendant(of: panel, matching: find.byType(ListView)),
        const Offset(0, -320),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(row('stop').hitTestable(), findsOneWidget);
    },
  );

  testWidgets('short viewport pages one at a time and reopens on the first', (
    tester,
  ) async {
    await _pump(tester, size: const Size(320, 360), compact: true);
    await tester.tap(find.byKey(_pill));
    await tester.pump();
    expect(find.text('1 of 6'), findsOneWidget);
    expect(tester.widget<IconButton>(find.byKey(_previous)).onPressed, isNull);
    expect(find.text('Input investigation'), findsOneWidget);
    expect(find.text('Model picker layout'), findsNothing);
    await tester.tap(find.byKey(_next));
    await tester.pump();
    expect(find.text('2 of 6'), findsOneWidget);
    expect(find.text('Working'), findsOneWidget);
    expect(find.text('Input investigation'), findsNothing);
    await tester.tap(find.byKey(_previous));
    await tester.pump();
    expect(find.text('Needs you'), findsOneWidget);
    await tester.tap(find.byKey(_next));
    await tester.pump();
    final ink = tester.widget<InkWell>(
      find.descendant(of: find.byKey(_pill), matching: find.byType(InkWell)),
    );
    ink.focusNode!.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.byKey(_panel), findsNothing);
    await tester.tap(find.byKey(_pill));
    await tester.pump();
    expect(find.text('1 of 6'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

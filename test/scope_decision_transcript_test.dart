// The project access request (scope decision) card is a transcript item at
// the turn that asked (hmy-06un): placed like approval and question cards,
// scrolling with the chat, and settling to a one-line receipt.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/thread_chat_harness.dart';

const _requestId = 'sd_bind_1';

final _history = <Map<String, dynamic>>[
  {'id': 'row-1', 'role': 'user', 'content': 'Audit the audio bridge'},
  {'id': 'row-2', 'role': 'assistant', 'content': 'Looking at the bridge.'},
];

Map<String, dynamic> _request({
  List<String> allowed = const ['deny', 'allow_once', 'bind'],
}) => {
  'request_id': _requestId,
  'session_id': 'rt-1',
  'stored_session_id': 'stored-1',
  'revision': 1,
  'current_scope': {'mode': 'unscoped'},
  'destination': {
    'project_id': 'p_hermes',
    'project_name': 'Hermes Android',
    'root': '/projects/hermes-android',
  },
  'actor': 'parent',
  'operation': 'read_file',
  'access_mode': 'read',
  'target_path': '/projects/hermes-android/README.md',
  'allowed_decisions': allowed,
};

Finder get _card => find.byKey(const Key('scope-decision-card-$_requestId'));
Finder get _receipt =>
    find.byKey(const Key('scope-decision-receipt-$_requestId'));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
  });

  testWidgets('the card is a transcript item directly below the tool call '
      'that asked, after the earlier turn', (tester) async {
    // Tall enough for the earlier turn and the card to share the screen.
    tester.view.physicalSize = const Size(1080, 4800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final chat = await pumpThreadChat(tester, messages: _history);
    await chat.send(tester, 'Read the Hermes README');
    chat.remote.emit('message.delta', {'text': 'Reading the README.'});
    chat.remote.emit('tool.start', {
      'tool_id': 'call-read',
      'name': 'read_file',
      'args': {'path': '/projects/hermes-android/README.md'},
    });
    await threadFrames(tester);
    chat.remote.emit('scope_decision.request', _request());
    await threadFrames(tester);

    expect(_card, findsOneWidget);
    // Inside the transcript list, not the header column above it.
    expect(
      find.descendant(of: find.byType(ListView), matching: _card),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(_card).dy,
      greaterThan(tester.getBottomLeft(find.text('Looking at the bridge.')).dy),
    );
    final tool = find.byKey(const ValueKey<String>('activity-tool:call-read'));
    expect(tool, findsOneWidget);
    final cardTop = tester.getTopLeft(_card).dy;
    final toolBottom = tester.getBottomLeft(tool).dy;
    expect(cardTop, greaterThanOrEqualTo(toolBottom));
    expect(cardTop - toolBottom, lessThan(16));
  });

  testWidgets('the card scrolls away with the transcript', (tester) async {
    final history = <Map<String, dynamic>>[
      for (var i = 0; i < 30; i++)
        {
          'id': 'row-$i',
          'role': i.isEven ? 'user' : 'assistant',
          'content': 'Message number $i with enough words to take a line.',
        },
    ];
    final chat = await pumpThreadChat(tester, messages: history);
    chat.emit('scope_decision.request', _request());
    await threadFrames(tester);

    expect(_card, findsOneWidget);
    final before = tester.getTopLeft(_card).dy;

    // Towards older messages: the card moves down with the list and leaves.
    await tester.drag(find.byType(ListView), const Offset(0, 300));
    await threadFrames(tester);
    if (_card.evaluate().isNotEmpty) {
      expect(tester.getTopLeft(_card).dy, greaterThan(before + 200));
    }
    await tester.fling(find.byType(ListView), const Offset(0, 3000), 3000);
    await threadFrames(tester, 40);
    final screen = tester.getSize(find.byType(MaterialApp));
    final gone =
        _card.evaluate().isEmpty ||
        tester.getTopLeft(_card).dy >= screen.height;
    expect(gone, isTrue, reason: 'the card left the screen with the chat');
  });

  testWidgets('a decision settles the card to a compact receipt', (
    tester,
  ) async {
    final submitted = <(String, String, String?)>[];
    final chat = await pumpThreadChat(
      tester,
      messages: _history,
      scopeDecisionSubmit: (request, decision, {chosenProjectId}) async {
        submitted.add((request.requestId, decision, chosenProjectId));
      },
    );
    chat.emit('scope_decision.request', _request());
    await threadFrames(tester);

    expect(find.text('Project access request'), findsOneWidget);
    expect(find.byKey(const Key('scope-decision-btn-bind')), findsOneWidget);
    final liveHeight = tester.getSize(_card).height;

    await tester.tap(find.byKey(const Key('scope-decision-btn-bind')));
    await threadFrames(tester, 30);

    expect(submitted, [(_requestId, 'bind', 'p_hermes')]);
    expect(_receipt, findsOneWidget);
    expect(
      find.descendant(
        of: _receipt,
        matching: find.text('Bound to Hermes Android'),
      ),
      findsOneWidget,
    );
    // The details and the choices fold away; the item stays in place.
    expect(find.textContaining('Current scope:'), findsNothing);
    expect(find.byKey(const Key('scope-decision-btn-bind')), findsNothing);
    expect(find.byKey(const Key('scope-decision-btn-deny')), findsNothing);
    expect(tester.getSize(_card).height, lessThan(liveHeight / 2));
    expect(
      find.bySemanticsLabel('Project access request: Bound to Hermes Android'),
      findsOneWidget,
    );
  });

  testWidgets('deny and allow once read as their receipts', (tester) async {
    for (final (decision, label) in [
      ('deny', 'Denied'),
      ('allow_once', 'Allowed once'),
    ]) {
      final chat = await pumpThreadChat(
        tester,
        messages: _history,
        scopeDecisionSubmit: (request, decision, {chosenProjectId}) async {},
      );
      chat.emit('scope_decision.request', _request());
      await threadFrames(tester);
      await tester.tap(find.byKey(Key('scope-decision-btn-$decision')));
      await threadFrames(tester, 30);
      expect(
        find.descendant(of: _receipt, matching: find.text(label)),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
      await threadFrames(tester);
    }
  });
}

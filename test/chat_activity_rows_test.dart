import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/models/gateway_insight.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/gateway_notice_store.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/widgets/activity_detail_sheet.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';
import 'package:hermes_android/core/widgets/improvement_bubble.dart';
import 'package:hermes_android/core/widgets/turn_fold.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Activity rows, turn folding and the detail sheet driven through the real
/// `ChatScreen`: live gateway events in, list order out.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
  });

  group('live order (D2)', () {
    testWidgets('text, tool, text: the row sits between the two messages', (
      tester,
    ) async {
      final remote = await _startRemoteTurn(tester, 'text-tool-text');

      remote.emit('message.delta', {'text': 'Looking at it'});
      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('message.delta', {'text': 'Found it'});
      await _frames(tester);

      expect(_order(tester), ['bot:Looking at it', 'row', 'bot:Found it']);
      expect(tester.takeException(), isNull);

      remote.emit('tool.complete', {..._terminal('call-1'), 'duration_s': 1});
      remote.emit('message.complete', {'text': 'Found it'});
      remote.finish();
      await tester.pumpAndSettle();

      // The finished turn folds; the final answer stays.
      expect(_order(tester), ['fold', 'bot:Found it']);
      expect(_bubble('Looking at it'), findsNothing);
    });

    testWidgets('a tool before any text sits above the text that follows', (
      tester,
    ) async {
      final remote = await _startRemoteTurn(tester, 'tool-first');

      remote.emit('tool.start', _terminal('call-1'));
      await _frames(tester);
      expect(_order(tester), ['row']);

      remote.emit('message.delta', {'text': 'Here is what I found'});
      await _frames(tester);
      expect(_order(tester), ['row', 'bot:Here is what I found']);
    });

    testWidgets('two tools, an interim message, a third tool; '
        'unfolding the finished turn shows the same order', (tester) async {
      final remote = await _startRemoteTurn(tester, 'spec-order');

      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('tool.complete', _terminal('call-1'));
      remote.emit('tool.start', _terminal('call-2'));
      remote.emit('tool.complete', _terminal('call-2'));
      remote.emit('message.delta', {'text': 'Halfway there'});
      remote.emit('message.interim', {
        'text': 'Halfway there',
        'already_streamed': true,
      });
      remote.emit('tool.start', _readFile('call-3'));
      await _frames(tester);
      expect(_order(tester), ['row', 'row', 'bot:Halfway there', 'row']);

      remote.emit('tool.complete', _readFile('call-3'));
      remote.emit('message.delta', {'text': 'All done'});
      remote.emit('message.complete', {'text': 'All done'});
      remote.finish();
      await tester.pumpAndSettle();
      expect(_order(tester), ['fold', 'bot:All done']);

      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(_order(tester), [
        'fold',
        'row', // "Ran 2 commands"
        'bot:Halfway there',
        'row',
        'bot:All done',
      ]);
      expect(find.text('Ran 2 commands'), findsOneWidget);

      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(_order(tester), ['fold', 'bot:All done']);
    });

    testWidgets('a tool that is still being written is anchored, and its '
        'start closes the message that streamed meanwhile', (tester) async {
      final remote = await _startRemoteTurn(tester, 'generating');

      remote.emit('tool.generating', {'tool_id': 'call-1', 'name': 'terminal'});
      remote.emit('message.delta', {'text': 'Let me check'});
      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('message.delta', {'text': 'Checked'});
      await _frames(tester);

      expect(_order(tester), ['bot:Let me check', 'row', 'bot:Checked']);
    });

    testWidgets('an interim event for text a tool start already closed does '
        'not repeat it', (tester) async {
      final remote = await _startRemoteTurn(tester, 'late-interim');

      remote.emit('message.delta', {'text': 'Looking at it'});
      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('message.interim', {
        'text': 'Looking at it',
        'already_streamed': true,
      });
      await _frames(tester);
      expect(_order(tester), ['bot:Looking at it', 'row']);

      remote.emit('tool.complete', _terminal('call-1'));
      remote.emit('message.delta', {'text': 'Found it'});
      remote.emit('message.complete', {'text': 'Found it'});
      remote.finish();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(_order(tester), [
        'fold',
        'bot:Looking at it',
        'row',
        'bot:Found it',
      ]);
    });

    testWidgets('a previewed completion still settles on the interim it '
        'matches after a tool start closed that interim', (tester) async {
      final remote = await _startRemoteTurn(tester, 'previewed');

      remote.emit('message.delta', {'text': 'The answer is 7'});
      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('tool.complete', _terminal('call-1'));
      remote.emit('message.complete', {
        'text': 'The answer is 7',
        'response_previewed': true,
      });
      remote.finish();
      await tester.pumpAndSettle();

      expect(_bubble('The answer is 7'), findsOneWidget);
      expect(find.byTooltip('Send'), findsOneWidget);
    });

    testWidgets('reasoning before a tool stays above its row', (tester) async {
      final remote = await _startRemoteTurn(tester, 'reasoning-order');

      remote.emit('reasoning.delta', {'text': 'Checking the service binding'});
      await _frames(tester);
      expect(find.text('Checking the service binding'), findsOneWidget);

      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('reasoning.available', {
        'text': 'Checking the service binding first.',
      });
      remote.emit('reasoning.delta', {'text': 'Now reading the output'});
      await _frames(tester);

      final rows = tester.widgetList<ActivityRow>(find.byType(ActivityRow));
      expect(rows.map((row) => row.activity?.name ?? row.label), [
        'Checking the service binding first.',
        'terminal',
        'Now reading the output',
      ]);
    });

    testWidgets('REST: text, tool, text keeps the row between the messages', (
      tester,
    ) async {
      final client = _ControlledChatHttpClient(const []);
      await _pumpChat(tester, client: client, id: 'rest-order');
      await tester.enterText(find.byType(TextField), 'go');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      await client.postStarted.future;

      client.emitToken('Looking at it');
      await _frames(tester);
      client.emitToolProgress({'tool': 'terminal', 'label': 'flutter test'});
      await _frames(tester);
      client.emitToken('Found it');
      await _frames(tester);
      expect(_order(tester), ['bot:Looking at it', 'row', 'bot:Found it']);

      // The finished frame of the same call must not move its row below the
      // text that streamed while it ran.
      client.emitToolProgress({
        'tool': 'terminal',
        'label': 'flutter test',
        'status': 'completed',
      });
      await _frames(tester);
      expect(_order(tester), ['bot:Looking at it', 'row', 'bot:Found it']);

      client.finish([
        {'id': 1, 'role': 'user', 'content': 'go'},
        {'id': 2, 'role': 'assistant', 'content': 'Looking at it'},
        {'id': 3, 'role': 'tool', 'name': 'terminal', 'content': 'ok'},
        {'id': 4, 'role': 'assistant', 'content': 'Found it'},
      ]);
      await tester.pumpAndSettle();
      expect(_order(tester), ['fold', 'bot:Found it']);
    });
  });

  group('handoff to stored history', () {
    testWidgets('stored order takes over after a refresh, and the turn '
        'stays unfolded', (tester) async {
      final client = _ControlledChatHttpClient(const []);
      final remote = await _startRemoteTurn(tester, 'handoff', client: client);
      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('tool.complete', _terminal('call-1'));
      remote.emit('message.delta', {'text': 'Halfway there'});
      remote.emit('tool.start', _readFile('call-2'));
      remote.emit('tool.complete', _readFile('call-2'));
      remote.emit('message.delta', {'text': 'All done'});
      remote.emit('message.complete', {'text': 'All done'});
      remote.finish();
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      const live = ['fold', 'row', 'bot:Halfway there', 'row', 'bot:All done'];
      expect(_order(tester), live);
      expect(_fold(tester).unfolded, isTrue);

      client.serverMessages = [
        {'id': 1, 'role': 'user', 'content': 'go', 'timestamp': 1792544000},
        _storedTool(2, 'call-1', 'terminal'),
        {'id': 3, 'role': 'assistant', 'content': 'Halfway there'},
        _storedTool(4, 'call-2', 'read_file'),
        {
          'id': 5,
          'role': 'assistant',
          'content': 'All done',
          'timestamp': 1792544144,
        },
      ];
      await tester.tap(find.byTooltip('Chat actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Refresh'));
      await tester.pumpAndSettle();

      // Same sequence from the stored rows, the choice carried from the
      // tool id to the stored user message, and the stored duration.
      expect(_order(tester), live);
      expect(_fold(tester).unfolded, isTrue);
      expect(find.text('Worked for 2m 24s'), findsOneWidget);
    });

    testWidgets('a form stopped with its turn reads Stopped after the chat '
        'is reopened, not Completed (stored ui_ask result)', (tester) async {
      final client = _ControlledChatHttpClient([
        {
          'id': 1,
          'role': 'user',
          'content': 'plan it',
          'timestamp': 1792544000,
        },
        {
          'id': 2,
          'role': 'tool',
          'name': 'ui_ask',
          'tool_call_id': 'call-form',
          'content': jsonEncode({
            'answered': false,
            'reason': 'interrupted',
            'message': 'The turn was stopped before the user answered.',
          }),
        },
        _storedTool(3, 'call-2', 'terminal'),
        {'id': 4, 'role': 'assistant', 'content': 'Stopped here.'},
      ]);
      await _pumpChat(tester, client: client, id: 'stored-stopped-form');
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      final rows = tester
          .widgetList<ActivityRow>(find.byType(ActivityRow))
          .map((row) => row.activity)
          .whereType<GatewayToolActivity>()
          .toList();
      final form = rows.singleWhere((a) => a.name == 'ui_ask');
      expect(form.stopped, isTrue);
      expect(form.isFailed, isFalse);
      expect(find.textContaining('Stopped: '), findsOneWidget);
      // The terminal call that finished is still Completed.
      expect(rows.singleWhere((a) => a.name == 'terminal').stopped, isFalse);
    });

    testWidgets('stored tool rows keep their summary from the joined '
        'assistant tool_call args', (tester) async {
      final client = _ControlledChatHttpClient(const []);
      final remote = await _startRemoteTurn(
        tester,
        'stored-summary',
        client: client,
      );
      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('tool.complete', _terminal('call-1'));
      remote.emit('message.delta', {'text': 'All done'});
      remote.emit('message.complete', {'text': 'All done'});
      remote.finish();
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(find.text('Running the test suite'), findsOneWidget);

      client.serverMessages = [
        {'id': 1, 'role': 'user', 'content': 'go', 'timestamp': 1792544000},
        {
          'id': 2,
          'role': 'assistant',
          'content': '',
          'tool_calls': [
            {
              'id': 'call-1',
              'function': {
                'name': 'terminal',
                'arguments': jsonEncode({'command': 'flutter test'}),
              },
            },
          ],
        },
        _storedTool(3, 'call-1', 'terminal'),
        {
          'id': 4,
          'role': 'assistant',
          'content': 'All done',
          'timestamp': 1792544144,
        },
      ];
      await tester.tap(find.byTooltip('Chat actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Refresh'));
      await tester.pumpAndSettle();

      // The stored row has no args of its own; the summary comes from the
      // assistant message's tool_call joined by tool_call_id.
      expect(find.text('Running the test suite'), findsOneWidget);
    });

    testWidgets('a turn loaded from history starts folded', (tester) async {
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient([
          {'id': 1, 'role': 'user', 'content': 'go'},
          _storedTool(2, 'call-1', 'terminal'),
          _storedTool(3, 'call-2', 'terminal'),
          {'id': 4, 'role': 'assistant', 'content': 'All done'},
        ]),
        id: 'from-history',
      );
      expect(_order(tester), ['fold', 'bot:All done']);
      // No timestamps: the line states the step count.
      expect(find.text('Worked through 2 steps'), findsOneWidget);
    });

    testWidgets('reconnect mid-turn: the detached reply lands once, in '
        'stored order', (tester) async {
      final client = _ControlledChatHttpClient(const []);
      final hook = TestDesktopConnectionHook();
      final submitted = Completer<void>();
      StreamCallback? events;
      await _pumpChat(
        tester,
        client: client,
        id: 'reconnect',
        connectionHook: hook,
        remoteSubmit:
            ({
              required sessionId,
              required text,
              required onEvent,
              required onSent,
            }) {
              events = onEvent;
              onSent();
              return submitted.future;
            },
      );
      hook.handler?.call(DesktopConnectionState.connected);
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'go');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      await tester.pump();

      events!(StreamEvent(type: 'message.delta', data: {'text': 'Looking'}));
      events!(StreamEvent(type: 'tool.start', data: _terminal('call-1')));
      await _frames(tester);
      expect(_order(tester), ['bot:Looking', 'row']);

      hook.handler?.call(DesktopConnectionState.reconnecting);
      await tester.pump();
      submitted.completeError(
        JsonRpcError('prompt.submit', 'Desktop gateway connection closed'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      client.serverMessages = [
        {'id': 1, 'role': 'user', 'content': 'go'},
        {'id': 2, 'role': 'assistant', 'content': 'Looking'},
        _storedTool(3, 'call-1', 'terminal'),
        {'id': 4, 'role': 'assistant', 'content': 'Detached final reply'},
      ];
      hook.handler?.call(DesktopConnectionState.connected);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 100));

      expect(_bubble('Detached final reply'), findsOneWidget);
      expect(_order(tester), ['fold', 'bot:Detached final reply']);
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(_order(tester), [
        'fold',
        'bot:Looking',
        'row',
        'bot:Detached final reply',
      ]);
      expect(tester.takeException(), isNull);
    });
  });

  group('folding (D6)', () {
    testWidgets('an unfolded turn stays unfolded after it scrolls off screen', (
      tester,
    ) async {
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient([
          {'id': 1, 'role': 'user', 'content': 'first question'},
          _storedTool(2, 'call-1', 'terminal'),
          _storedTool(3, 'call-2', 'read_file'),
          {'id': 4, 'role': 'assistant', 'content': 'first answer'},
          for (var index = 0; index < 24; index++)
            {
              'id': 10 + index,
              'role': index.isEven ? 'user' : 'assistant',
              'content':
                  'message $index\n${List.filled(5, 'filler').join('\n')}',
            },
        ]),
        id: 'scroll-away',
      );
      final controller = _listController(tester);
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(find.byType(ActivityRow), findsNWidgets(2));

      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.byType(TurnFoldLine), findsNothing);
      expect(find.byType(ActivityRow), findsNothing);

      controller.jumpTo(0);
      await tester.pumpAndSettle();
      expect(_fold(tester).unfolded, isTrue);
      expect(find.byType(ActivityRow), findsNWidgets(2));
    });

    testWidgets('the final answer is in view after the automatic fold', (
      tester,
    ) async {
      final remote = await _startRemoteTurn(
        tester,
        'auto-fold',
        client: _ControlledChatHttpClient([
          for (var index = 0; index < 24; index++)
            {
              'role': index.isEven ? 'user' : 'assistant',
              'content':
                  'message $index\n${List.filled(5, 'filler').join('\n')}',
            },
        ]),
      );
      for (var call = 0; call < 12; call++) {
        remote.emit('tool.start', _terminal('call-$call'));
        remote.emit('tool.complete', _terminal('call-$call'));
      }
      remote.emit('message.delta', {'text': 'Interim note'});
      remote.emit('tool.start', _readFile('call-last'));
      remote.emit('tool.complete', _readFile('call-last'));
      remote.emit('message.delta', {'text': 'The final answer'});
      await _frames(tester);
      expect(find.byType(ActivityRow), findsWidgets);

      remote.emit('message.complete', {'text': 'The final answer'});
      remote.finish();
      await tester.pumpAndSettle();

      expect(find.byType(ActivityRow), findsNothing);
      expect(find.byType(TurnFoldLine), findsOneWidget);
      final controller = _listController(tester);
      expect(controller.position.pixels, controller.position.maxScrollExtent);
      final answer = tester.getRect(_bubble('The final answer'));
      final viewport = tester.getRect(find.byType(ListView).first);
      expect(answer.top, greaterThanOrEqualTo(viewport.top));
      expect(answer.bottom, lessThanOrEqualTo(viewport.bottom));
    });

    testWidgets('a turn stopped before a final answer keeps its rows', (
      tester,
    ) async {
      final remote = await _startRemoteTurn(tester, 'interrupted');
      remote.emit('message.delta', {'text': 'Looking at it'});
      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('tool.complete', _terminal('call-1'));
      remote.finish();
      await tester.pumpAndSettle();

      expect(find.byType(TurnFoldLine), findsNothing);
      expect(_order(tester), ['bot:Looking at it', 'row']);
    });
  });

  group('Stop', () {
    testWidgets('a call still running when the turn is stopped stops '
        'spinning', (tester) async {
      final remote = await _startRemoteTurn(tester, 'stopped-ask');
      remote.emit('tool.start', {'tool_id': 'call-ask', 'name': 'ui_ask'});
      await _frames(tester);
      ActivityRow row() => tester.widget<ActivityRow>(find.byType(ActivityRow));
      expect(row().activity!.isTerminal, isFalse);

      await tester.tap(find.byTooltip('Stop response'));
      await _frames(tester);

      expect(row().activity!.isTerminal, isTrue);
      // Stopped on purpose: the row says so, and does not read "Failed".
      expect(row().activity!.isFailed, isFalse);
      expect(row().activity!.stopped, isTrue);
      expect(find.textContaining('Stopped: '), findsOneWidget);
      expect(find.textContaining('Failed'), findsNothing);
      expect(tester.takeException(), isNull);
      remote.finish();
      await tester.pumpAndSettle();
    });
  });

  group('detail sheet', () {
    testWidgets('tapping a row opens the sheet; closing it leaves the draft '
        'and the scroll offset alone', (tester) async {
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient([
          for (var index = 0; index < 12; index++)
            {
              'id': 1 + index,
              'role': index.isEven ? 'user' : 'assistant',
              'content':
                  'message $index\n${List.filled(5, 'filler').join('\n')}',
            },
          {'id': 101, 'role': 'user', 'content': 'go'},
          {
            'id': 102,
            'role': 'assistant',
            'content': '',
            'tool_calls': [
              {
                'id': 'call-1',
                'function': {
                  'name': 'terminal',
                  'arguments': jsonEncode({'command': 'flutter test'}),
                },
              },
            ],
          },
          {
            'id': 103,
            'role': 'tool',
            'name': 'terminal',
            'tool_call_id': 'call-1',
            'content': 'All tests passed!',
          },
          {'id': 104, 'role': 'assistant', 'content': 'All done'},
        ]),
        id: 'sheet',
      );
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'an unsent draft');
      final controller = _listController(tester);
      controller.jumpTo(controller.position.maxScrollExtent - 40);
      await tester.pumpAndSettle();
      final offset = controller.position.pixels;

      await tester.tap(find.byType(ActivityRow));
      await tester.pumpAndSettle();
      final sheet = find.byType(ActivityDetailSheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('Terminal')),
        findsOneWidget,
      );
      // Read from the stored tool call and result when the sheet opened.
      expect(find.text('flutter test'), findsOneWidget);
      expect(find.text('All tests passed!'), findsOneWidget);

      Navigator.of(tester.element(find.byType(ActivityDetailSheet))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(ActivityDetailSheet), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'an unsent draft',
      );
      expect(controller.position.pixels, closeTo(offset, 0.01));
    });

    testWidgets('tapping a group row lists each call', (tester) async {
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient([
          {'id': 1, 'role': 'user', 'content': 'go'},
          {
            ..._storedTool(2, 'call-1', 'terminal'),
            'args': {'command': 'flutter analyze'},
          },
          {
            ..._storedTool(3, 'call-2', 'terminal'),
            'args': {'command': 'flutter test'},
          },
          {'id': 4, 'role': 'assistant', 'content': 'All done'},
        ]),
        id: 'group-sheet',
      );
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ran 2 commands'));
      await tester.pumpAndSettle();

      expect(find.text('Command executions'), findsOneWidget);
      expect(find.text('flutter analyze'), findsOneWidget);
      expect(find.text('flutter test'), findsOneWidget);
    });
  });

  group('message metadata setting (D9)', () {
    final history = [
      {'id': 1, 'role': 'user', 'content': 'go'},
      _storedTool(2, 'call-1', 'terminal'),
      {
        'id': 3,
        'role': 'assistant',
        'content': 'Halfway there',
        '_gateway_reasoning': 'Checking the binding',
      },
      _storedTool(4, 'call-2', 'read_file'),
      {'id': 5, 'role': 'assistant', 'content': 'All done'},
    ];

    /// Every row the list built, by kind, with what each one shows.
    List<String> items(WidgetTester tester) => [
      for (final element
          in find
              .descendant(
                of: find.byType(ListView).first,
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is ActivityRow ||
                      widget is TurnFoldLine ||
                      widget is MessageBubble,
                ),
              )
              .evaluate())
        switch (element.widget) {
          final ActivityRow row => 'row:${row.activity?.name ?? row.label}',
          final TurnFoldLine fold => 'fold:${fold.unfolded}:${fold.stepCount}',
          final MessageBubble bubble => 'bubble:${bubble.content}',
          _ => '',
        },
    ];

    testWidgets('a finished turn has the same items with the setting on '
        'and off, and metadata shows only when on', (tester) async {
      // Tall enough that metadata lines do not push rows out of the viewport.
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 2400);
      addTearDown(tester.view.reset);
      final byMode = <bool, List<List<String>>>{};
      for (final verbose in [false, true]) {
        SharedPreferences.setMockInitialValues({'verbose_mode': verbose});
        await tester.pumpWidget(const SizedBox.shrink());
        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(history),
          id: 'metadata-$verbose',
        );
        final folded = items(tester);
        expect(
          find.textContaining('role: assistant'),
          verbose ? findsWidgets : findsNothing,
        );

        await tester.tap(find.byType(TurnFoldLine));
        await tester.pumpAndSettle();
        byMode[verbose] = [folded, items(tester)];
      }

      expect(byMode[true], byMode[false]);
      expect(byMode[false]!.first, [
        'bubble:go',
        'fold:false:3',
        'bubble:All done',
      ]);
      expect(byMode[false]!.last, [
        'bubble:go',
        'fold:true:3',
        'row:terminal',
        'row:Checking the binding',
        'bubble:Halfway there',
        'row:read_file',
        'bubble:All done',
      ]);
    });
  });

  group('improvement bubbles (hmy-ksqj.7)', () {
    const firstReview =
        "💾 Self-improvement review: Skill 'hermes-android' patched · "
        'Memory updated';
    const secondReview = '💾 Self-improvement review: Memory updated';

    testWidgets('live: one tinted line between the tool rows it arrived '
        'among, aligned with them; a tap unfolds the gateway facts in place', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 2400);
      addTearDown(tester.view.reset);
      final events = TestDesktopAsyncEventHook();
      final remote = await _startRemoteTurn(
        tester,
        'improvement-live',
        asyncEvents: events,
      );

      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('tool.complete', _terminal('call-1'));
      _review(events, firstReview);
      remote.emit('tool.start', _readFile('call-2'));
      remote.emit('tool.complete', _readFile('call-2'));
      await _frames(tester);

      expect(_transcript(tester), [
        'user:go',
        'row',
        "improvement:Skill 'hermes-android' patched · Memory updated",
        'row',
      ]);
      expect(find.byType(ImprovementBubble), findsOneWidget);
      // No review row of the old kind anywhere, above the composer included.
      expect(
        find.byWidgetPredicate(
          (w) => w is ActivityRow && (w.label ?? '').startsWith('Hermes'),
        ),
        findsNothing,
      );

      // Icon and text start where the tool rows' do.
      final bubble = find.byType(ImprovementBubble);
      final toolIcon = tester.getRect(find.byIcon(HermesIcons.terminal).first);
      final bubbleIcon = tester.getRect(
        find.descendant(
          of: bubble,
          matching: find.byIcon(ImprovementBubble.icon),
        ),
      );
      expect(bubbleIcon.left, toolIcon.left);
      expect(bubbleIcon.width, toolIcon.width);
      final toolText = tester.getRect(
        find
            .descendant(
              of: find.byType(ActivityRow).first,
              matching: find.byType(RichText),
            )
            .first,
      );
      final bubbleText = tester.getRect(
        find.descendant(of: bubble, matching: find.byType(RichText)).first,
      );
      expect(bubbleText.left, toolText.left);
      expect(
        tester
            .getSize(
              find.descendant(of: bubble, matching: find.byType(InkWell)),
            )
            .height,
        ImprovementBubble.lineMinHeight,
      );

      final semantics = tester.ensureSemantics();
      final line = find.descendant(of: bubble, matching: find.byType(InkWell));
      expect(
        tester.getSemantics(line),
        isSemantics(
          label: "Improvement: Skill 'hermes-android' patched · Memory updated",
          isButton: true,
          hasTapAction: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );

      await tester.tap(bubble);
      await _frames(tester);
      expect(find.byType(ActivityDetailSheet), findsNothing);
      expect(find.text("Skill 'hermes-android' patched"), findsOneWidget);
      expect(find.text('Memory updated'), findsOneWidget);
      expect(find.text('Self-improvement review'), findsOneWidget);
      expect(tester.getSemantics(line), isSemantics(isExpanded: true));
      // Still in its slot after opening.
      expect(_transcript(tester)[2], startsWith('improvement:'));

      await tester.tap(line);
      await _frames(tester);
      expect(find.text('Self-improvement review'), findsNothing);
      semantics.dispose();
    });

    testWidgets('two interleaved reviews keep their original slots through '
        'later turns, scrolling, a replayed frame and reopening', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 1000);
      addTearDown(tester.view.reset);
      final client = _ControlledChatHttpClient(const []);
      final events = TestDesktopAsyncEventHook();
      final remote = await _startRemoteTurn(
        tester,
        'improvement-order',
        client: client,
        asyncEvents: events,
      );

      // Turn 1: tool A, the first review, tool B, the answer.
      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('tool.complete', _terminal('call-1'));
      _review(events, firstReview);
      remote.emit('tool.start', _readFile('call-2'));
      remote.emit('tool.complete', _readFile('call-2'));
      remote.emit('message.delta', {'text': 'All done'});
      remote.emit('message.complete', {'text': 'All done'});
      remote.finish();
      await tester.pumpAndSettle();
      final turnOne = [
        {'id': 1, 'role': 'user', 'content': 'go', 'timestamp': 1792544000},
        _storedTool(2, 'call-1', 'terminal'),
        _storedTool(3, 'call-2', 'read_file'),
        {
          'id': 4,
          'role': 'assistant',
          'content': 'All done',
          'timestamp': 1792544144,
        },
      ];
      client.serverMessages = turnOne;
      await _refresh(tester);

      // The second review lands while the chat is idle, then the user's
      // next message (B) and a later turn follow.
      _review(events, secondReview);
      await _frames(tester);
      final longAnswer = List.filled(40, 'Second turn line.').join('\n\n');
      await tester.enterText(find.byType(TextField), 'next');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      remote.emit('tool.start', _terminal('call-3'));
      remote.emit('tool.complete', _terminal('call-3'));
      remote.emit('message.delta', {'text': longAnswer});
      remote.emit('message.complete', {'text': longAnswer});
      remote.finish();
      await tester.pumpAndSettle();
      final history = [
        ...turnOne,
        {'id': 5, 'role': 'user', 'content': 'next', 'timestamp': 1792544300},
        _storedTool(6, 'call-3', 'terminal'),
        {
          'id': 7,
          'role': 'assistant',
          'content': longAnswer,
          'timestamp': 1792544400,
        },
      ];
      client.serverMessages = history;
      await _refresh(tester);

      const expected = [
        'user:go',
        'fold',
        "improvement:Skill 'hermes-android' patched · Memory updated",
        'bot:All done',
        'improvement:Memory updated',
        'user:next',
        'fold',
        'bot:Second turn line.',
      ];
      Future<void> expectOrder(String reason) async {
        final controller = _listController(tester);
        controller.jumpTo(0);
        await tester.pumpAndSettle();
        expect(_transcript(tester), expected, reason: reason);
        expect(find.byType(ImprovementBubble), findsNWidgets(2));
      }

      await expectOrder('after the later turn');

      // Open the older review: it opens where it is.
      final older = find.byType(ImprovementBubble).first;
      final before = tester.getTopLeft(older);
      await tester.tap(older);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(older), before);
      expect(find.text("Skill 'hermes-android' patched"), findsOneWidget);

      // Scroll it out of view and back: still open, still in place, and
      // nothing stays pinned above the composer meanwhile.
      final controller = _listController(tester);
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.byType(ImprovementBubble), findsNothing);
      await expectOrder('after scrolling away and back');
      expect(find.text("Skill 'hermes-android' patched"), findsOneWidget);

      // A replayed frame of the newest review changes nothing.
      _review(events, secondReview);
      await tester.pumpAndSettle();
      await expectOrder('after a replayed frame');

      // Reopen the chat: same slots, one bubble per review.
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient(history),
        id: 'improvement-order',
        asyncEvents: events,
      );
      await expectOrder('after reopening');
      _review(events, secondReview);
      await tester.pumpAndSettle();
      await expectOrder('after a replay into the reopened chat');
    });

    testWidgets('gateway seq is the identity: identical wording with a new '
        'seq is a second review; the same seq replayed after later turns '
        'and after reopening stays one row', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 1000);
      addTearDown(tester.view.reset);
      final client = _ControlledChatHttpClient(const []);
      final events = TestDesktopAsyncEventHook();
      final remote = await _startRemoteTurn(
        tester,
        'improvement-seq',
        client: client,
        asyncEvents: events,
      );

      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('tool.complete', _terminal('call-1'));
      _review(events, firstReview, seq: 10);
      remote.emit('message.delta', {'text': 'All done'});
      remote.emit('message.complete', {'text': 'All done'});
      remote.finish();
      await tester.pumpAndSettle();
      final turnOne = [
        {'id': 1, 'role': 'user', 'content': 'go', 'timestamp': 1792544000},
        _storedTool(2, 'call-1', 'terminal'),
        {
          'id': 3,
          'role': 'assistant',
          'content': 'All done',
          'timestamp': 1792544144,
        },
      ];
      client.serverMessages = turnOne;
      await _refresh(tester);

      // A second, legitimate review with the very same wording in the same
      // turn (a later gateway event: new seq). Text alone must not merge it.
      _review(events, firstReview, seq: 11);
      await _frames(tester);
      expect(find.byType(ImprovementBubble), findsNWidgets(2));

      // A later turn.
      await tester.enterText(find.byType(TextField), 'next');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      remote.emit('message.delta', {'text': 'Later'});
      remote.emit('message.complete', {'text': 'Later'});
      remote.finish();
      await tester.pumpAndSettle();
      final history = [
        ...turnOne,
        {'id': 4, 'role': 'user', 'content': 'next', 'timestamp': 1792544300},
        {
          'id': 5,
          'role': 'assistant',
          'content': 'Later',
          'timestamp': 1792544400,
        },
      ];
      client.serverMessages = history;
      await _refresh(tester);

      const summary = "Skill 'hermes-android' patched · Memory updated";
      const expected = [
        'user:go',
        'fold',
        'improvement:$summary',
        'bot:All done',
        'improvement:$summary',
        'user:next',
        'bot:Later',
      ];
      expect(_transcript(tester), expected);

      // The gateway replays both frames (same seq) after the later turn:
      // each is still one row, in its original slot.
      _review(events, firstReview, seq: 10);
      _review(events, firstReview, seq: 11);
      await tester.pumpAndSettle();
      expect(_transcript(tester), expected, reason: 'replay after later turn');

      // Reopen and replay again.
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient(history),
        id: 'improvement-seq',
        asyncEvents: events,
      );
      expect(_transcript(tester), expected, reason: 'after reopening');
      _review(events, firstReview, seq: 11);
      _review(events, firstReview, seq: 10);
      await tester.pumpAndSettle();
      expect(_transcript(tester), expected, reason: 'replay after reopening');

      // A genuinely new review event with the same wording after the later
      // turn is drawn, in the new slot.
      _review(events, firstReview, seq: 12);
      await tester.pumpAndSettle();
      expect(_transcript(tester), [...expected, 'improvement:$summary']);
    });

    testWidgets('upstream limit: without a gateway seq, identical wording in '
        'one turn cannot be told from a replay and shows once', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 2400);
      addTearDown(tester.view.reset);
      final events = TestDesktopAsyncEventHook();
      final remote = await _startRemoteTurn(
        tester,
        'improvement-unstamped',
        asyncEvents: events,
      );
      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('tool.complete', _terminal('call-1'));
      _review(events, secondReview);
      _review(events, secondReview);
      await _frames(tester);
      // Documented, tracked limit (no identity on the frame): one row.
      expect(find.byType(ImprovementBubble), findsOneWidget);
      // Different wording is never merged.
      _review(events, firstReview);
      await _frames(tester);
      expect(find.byType(ImprovementBubble), findsNWidgets(2));
    });

    testWidgets('after an app restart the saved reviews come back in their '
        'slots', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 2400);
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'verbose_mode': false});
      final store = await GatewayNoticeStore.open();
      await store.save(
        connectionIdentity: 'http://fixture.example:8642||',
        sessionId: 'improvement-cold',
        notices: [
          const GatewayNotice(
            kind: GatewayNoticeKind.review,
            text: firstReview,
            anchorMessageId: 'call:call-1',
          ),
          const GatewayNotice(
            kind: GatewayNoticeKind.review,
            text: secondReview,
            anchorMessageId: 'message:3',
          ),
        ],
      );
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient([
          {'id': 1, 'role': 'user', 'content': 'go'},
          _storedTool(2, 'call-1', 'terminal'),
          {'id': 3, 'role': 'assistant', 'content': 'All done'},
          {'id': 4, 'role': 'user', 'content': 'next'},
          {'id': 5, 'role': 'assistant', 'content': 'Later'},
        ]),
        id: 'improvement-cold',
      );
      expect(_transcript(tester), [
        'user:go',
        'fold',
        "improvement:Skill 'hermes-android' patched · Memory updated",
        'bot:All done',
        'improvement:Memory updated',
        'user:next',
        'bot:Later',
      ]);
    });

    testWidgets('text the user or the model wrote in the review format is '
        'never an improvement', (tester) async {
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient([
          {'id': 1, 'role': 'user', 'content': secondReview},
          {'id': 2, 'role': 'assistant', 'content': secondReview},
        ]),
        id: 'improvement-user-text',
      );
      expect(find.byType(ImprovementBubble), findsNothing);
      expect(_transcript(tester), ['user:$secondReview', 'bot:$secondReview']);
    });
  });

  group('semantic tool rows (semantic-tool-activity 3.1)', () {
    const lookup = 'Checking for an existing bug report (Terminal)';
    const filing = 'Filing a bug report (Terminal)';

    Finder rowWith(String text) => find.ancestor(
      of: find.text(text, findRichText: true),
      matching: find.byType(ActivityRow),
    );

    testWidgets('live default row, purpose on completion and a late '
        'display-only frame, then history and a reopen: one row, same slot, '
        'same wording and icon', (tester) async {
      final client = _ControlledChatHttpClient(const []);
      final remote = await _startRemoteTurn(
        tester,
        'semantic-live',
        client: client,
      );

      remote.emit('message.delta', {'text': 'Let me check'});
      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('message.delta', {'text': 'Nothing filed yet'});
      await _frames(tester);
      // The honest default before any purpose arrives.
      expect(find.text('Running the test suite'), findsOneWidget);
      expect(_order(tester), [
        'bot:Let me check',
        'row',
        'bot:Nothing filed yet',
      ]);

      remote.emit('tool.complete', {
        ..._terminal('call-1'),
        'purpose': 'checking for a bug report',
        'action_category': 'search',
      });
      await _frames(tester);
      expect(
        find.text('Checking for a bug report (Terminal)', findRichText: true),
        findsOneWidget,
      );
      // A late display-only frame refines the wording in place and never
      // moves the finished call back to running.
      remote.emit('tool.purpose', {
        'tool_id': 'call-1',
        'name': 'terminal',
        'purpose': 'checking for an existing bug report',
      });
      // A display-only frame for an unknown call adds nothing.
      remote.emit('tool.purpose', {
        'tool_id': 'call-unknown',
        'name': 'terminal',
        'purpose': 'ghost',
      });
      await _frames(tester);
      expect(find.byType(ActivityRow), findsOneWidget);
      expect(find.textContaining('ghost', findRichText: true), findsNothing);
      expect(rowWith(lookup), findsOneWidget);
      expect(
        tester.widget<ActivityRow>(rowWith(lookup)).activity!.isTerminal,
        isTrue,
      );
      expect(
        find.descendant(
          of: rowWith(lookup),
          matching: find.byIcon(HermesIcons.manageSearch),
        ),
        findsOneWidget,
      );
      expect(_order(tester), [
        'bot:Let me check',
        'row',
        'bot:Nothing filed yet',
      ]);

      remote.emit('message.complete', {'text': 'Nothing filed yet'});
      remote.finish();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      const unfolded = [
        'fold',
        'bot:Let me check',
        'row',
        'bot:Nothing filed yet',
      ];
      expect(_order(tester), unfolded);

      // History persisted by the gateway carries the chosen label.
      final history = [
        {'id': 1, 'role': 'user', 'content': 'go', 'timestamp': 1792544000},
        {
          'id': 2,
          'role': 'assistant',
          'content': 'Let me check',
          'tool_calls': [
            {
              'id': 'call-1',
              'function': {
                'name': 'terminal',
                'arguments': jsonEncode({'command': 'bd list --status open'}),
              },
            },
          ],
        },
        {
          ..._storedTool(3, 'call-1', 'terminal'),
          'purpose': 'checking for an existing bug report',
          'action_category': 'search',
        },
        {
          'id': 4,
          'role': 'assistant',
          'content': 'Nothing filed yet',
          'timestamp': 1792544144,
        },
      ];
      client.serverMessages = history;
      await _refresh(tester);
      expect(_order(tester), unfolded);
      expect(rowWith(lookup), findsOneWidget);
      expect(find.byType(ActivityRow), findsOneWidget);

      // A history read that has not stored the label yet keeps the wording
      // seen live for the same call instead of reverting it.
      client.serverMessages = [
        for (final message in history)
          if (message['id'] == 3)
            _storedTool(3, 'call-1', 'terminal')
          else
            message,
      ];
      await _refresh(tester);
      expect(rowWith(lookup), findsOneWidget);

      // Reopen: the same label and icon, from the stored record alone.
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient(history),
        id: 'semantic-reopen',
      );
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(_order(tester), unfolded);
      expect(rowWith(lookup), findsOneWidget);
      expect(
        find.descendant(
          of: rowWith(lookup),
          matching: find.byIcon(HermesIcons.manageSearch),
        ),
        findsOneWidget,
      );

      // Tap: the exact tool, the purpose and the receipt.
      await tester.tap(rowWith(lookup));
      await tester.pumpAndSettle();
      final sheet = find.byType(ActivityDetailSheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('Tool: terminal')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Checking for an existing bug report'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.textContaining('output of call-1', findRichText: true),
        ),
        findsWidgets,
      );
    });

    testWidgets('a tracker lookup then a filing: the lookup reads as a '
        'search, the filing as an attempt until confirmed, a failed filing '
        'as failed', (tester) async {
      final remote = await _startRemoteTurn(tester, 'semantic-filing');
      remote.emit('tool.start', {
        ..._terminal('call-1'),
        'purpose': 'checking for an existing bug report',
        'action_category': 'search',
      });
      remote.emit('tool.complete', _terminal('call-1'));
      remote.emit('tool.start', {
        ..._terminal('call-2'),
        'purpose': 'filing a bug report',
        'action_category': 'file_bug',
      });
      await _frames(tester);

      final semantics = tester.ensureSemantics();
      expect(tester.getSemantics(rowWith(lookup)).label, endsWith('Completed'));
      expect(
        tester.getSemantics(rowWith(filing)).label,
        'Filing a bug report, Terminal, Running',
      );
      expect(
        find.descendant(
          of: rowWith(filing),
          matching: find.byIcon(HermesIcons.bugReport),
        ),
        findsOneWidget,
      );

      remote.emit('tool.complete', {
        ..._terminal('call-2'),
        'error': 'bd: database locked',
      });
      await _frames(tester);
      final failed = rowWith('Failed: Filing a bug report (Terminal)');
      expect(failed, findsOneWidget);
      expect(tester.getSemantics(failed).label, endsWith('Failed'));
      semantics.dispose();
    });

    testWidgets('an older gateway: reading a skill and examining a '
        'screenshot still use the book and magnifier, named by action', (
      tester,
    ) async {
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient([
          {'id': 1, 'role': 'user', 'content': 'why', 'timestamp': 1792544000},
          {
            'id': 2,
            'role': 'assistant',
            'content': '',
            'tool_calls': [
              {
                'id': 'call-s',
                'function': {
                  'name': 'skill_view',
                  'arguments': jsonEncode({'name': 'hermes-android'}),
                },
              },
              {
                'id': 'call-v',
                'function': {
                  'name': 'vision_analyze',
                  'arguments': jsonEncode({'image_url': '/tmp/shot.png'}),
                },
              },
            ],
          },
          _storedTool(3, 'call-s', 'skill_view'),
          _storedTool(4, 'call-v', 'vision_analyze'),
          {'id': 5, 'role': 'assistant', 'content': 'Found it'},
        ]),
        id: 'semantic-legacy',
      );
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(find.byIcon(HermesIcons.menuBook), findsOneWidget);
      expect(find.byIcon(HermesIcons.imageSearch), findsOneWidget);
      expect(find.textContaining('Read skill'), findsOneWidget);
      expect(find.textContaining('Inspect image'), findsOneWidget);
      expect(find.textContaining('Skill view'), findsNothing);
      await tester.tap(
        find.ancestor(
          of: find.byIcon(HermesIcons.menuBook),
          matching: find.byType(ActivityRow),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tool: skill_view'), findsOneWidget);
    });
  });

  group('described improvements (semantic-tool-activity 3.2)', () {
    const receipt =
        "💾 Self-improvement review: Skill 'repo-agent-workflow' patched";
    const headline = 'Name your fork as the merge destination';
    const explanation =
        'Handoffs now name ryderdavid/hermes-android and its target branch. '
        'Naming upstream sent a merge to the wrong repository.';

    void described(
      TestDesktopAsyncEventHook events, {
      required String id,
      int? seq,
      String text = receipt,
      String? title = headline,
      String? body = explanation,
      Object? anchor,
    }) => events.handler!(
      StreamEvent(
        type: 'review.summary',
        data: {
          'text': text,
          'review_id': id,
          'headline': ?title,
          'explanation': ?body,
          'anchor_message_id': ?anchor,
        },
        seq: seq,
      ),
    );

    Finder line(String text) =>
        find.text('Improvement: $text', findRichText: true);

    testWidgets('a described review keeps one slot through replays, a later '
        'turn and a reopen, with the same expandable text', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 2400);
      addTearDown(tester.view.reset);
      final client = _ControlledChatHttpClient(const []);
      final events = TestDesktopAsyncEventHook();
      final remote = await _startRemoteTurn(
        tester,
        'described-review',
        client: client,
        asyncEvents: events,
      );
      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('tool.complete', _terminal('call-1'));
      described(events, id: 'rev-1', seq: 10);
      remote.emit('tool.start', _readFile('call-2'));
      remote.emit('tool.complete', _readFile('call-2'));
      await _frames(tester);
      expect(line(headline), findsOneWidget);
      expect(find.byType(ImprovementBubble), findsOneWidget);
      final slot = _transcript(tester);
      expect(slot, [
        'user:go',
        'row',
        "improvement:Skill 'repo-agent-workflow' patched",
        'row',
      ]);

      // The same review re-delivered (new seq, receipt-only copy): no
      // second card, and the description is not lost.
      described(events, id: 'rev-1', seq: 11, title: null, body: null);
      await _frames(tester);
      expect(find.byType(ImprovementBubble), findsOneWidget);
      expect(line(headline), findsOneWidget);

      remote.emit('message.delta', {'text': 'All done'});
      remote.emit('message.complete', {'text': 'All done'});
      remote.finish();
      await tester.pumpAndSettle();
      final history = [
        {'id': 1, 'role': 'user', 'content': 'go', 'timestamp': 1792544000},
        _storedTool(2, 'call-1', 'terminal'),
        _storedTool(3, 'call-2', 'read_file'),
        {
          'id': 4,
          'role': 'assistant',
          'content': 'All done',
          'timestamp': 1792544144,
        },
      ];
      client.serverMessages = history;
      await _refresh(tester);

      // Open it: explanation, then the receipt once.
      await tester.tap(find.byType(ImprovementBubble));
      await tester.pumpAndSettle();
      expect(find.text(explanation), findsOneWidget);
      expect(find.text("Skill 'repo-agent-workflow' patched"), findsOneWidget);
      final expectedOrder = [
        'user:go',
        'fold',
        "improvement:Skill 'repo-agent-workflow' patched",
        'bot:All done',
      ];
      expect(_transcript(tester), expectedOrder);

      // Replayed after the turn ended: still one, still open, same slot.
      described(events, id: 'rev-1', seq: 10);
      await tester.pumpAndSettle();
      expect(find.byType(ImprovementBubble), findsOneWidget);
      expect(find.text(explanation), findsOneWidget);
      expect(_transcript(tester), expectedOrder);

      // Reopen: the saved record, once, in place, with its text.
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient(history),
        id: 'described-review',
        asyncEvents: events,
      );
      expect(_transcript(tester), expectedOrder);
      expect(line(headline), findsOneWidget);
      described(events, id: 'rev-1', seq: 12);
      await tester.pumpAndSettle();
      expect(find.byType(ImprovementBubble), findsOneWidget);
      await tester.tap(find.byType(ImprovementBubble));
      await tester.pumpAndSettle();
      expect(find.text(explanation), findsOneWidget);
    });

    testWidgets('two reviews with identical wording but distinct ids, '
        'separated by a message, stay two cards in their own slots', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 2400);
      addTearDown(tester.view.reset);
      final events = TestDesktopAsyncEventHook();
      final remote = await _startRemoteTurn(
        tester,
        'described-twins',
        asyncEvents: events,
      );
      remote.emit('tool.start', _terminal('call-1'));
      remote.emit('tool.complete', _terminal('call-1'));
      described(events, id: 'rev-a');
      remote.emit('message.delta', {'text': 'Between'});
      remote.emit('message.interim', {
        'text': 'Between',
        'already_streamed': true,
      });
      remote.emit('tool.start', _readFile('call-2'));
      remote.emit('tool.complete', _readFile('call-2'));
      described(events, id: 'rev-b');
      await _frames(tester);
      expect(find.byType(ImprovementBubble), findsNWidgets(2));
      expect(_transcript(tester), [
        'user:go',
        'row',
        "improvement:Skill 'repo-agent-workflow' patched",
        'bot:Between',
        'row',
        "improvement:Skill 'repo-agent-workflow' patched",
      ]);
    });

    testWidgets('the gateway anchor places a late review after the message '
        'it names; an unknown anchor falls back to arrival', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 2400);
      addTearDown(tester.view.reset);
      final events = TestDesktopAsyncEventHook();
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient([
          {'id': 1, 'role': 'user', 'content': 'first'},
          {'id': 2, 'role': 'assistant', 'content': 'Reply one'},
          {'id': 3, 'role': 'user', 'content': 'second'},
          {'id': 4, 'role': 'assistant', 'content': 'Reply two'},
        ]),
        id: 'described-anchor',
        asyncEvents: events,
      );
      described(events, id: 'rev-1', anchor: 2);
      described(
        events,
        id: 'rev-2',
        anchor: 'missing',
        title: 'Second lesson',
        text: '💾 Self-improvement review: Memory updated',
      );
      await tester.pumpAndSettle();
      expect(_transcript(tester), [
        'user:first',
        'bot:Reply one',
        "improvement:Skill 'repo-agent-workflow' patched",
        'user:second',
        'bot:Reply two',
        'improvement:Memory updated',
      ]);
    });
  });

  group('backend contract (tool.purpose, review_summary rows)', () {
    const receipt =
        "💾 Self-improvement review: Skill 'repo-agent-workflow' patched";
    const headline = 'Name your fork as the merge destination';
    const explanation =
        'Handoffs now name ryderdavid/hermes-android and its target branch. '
        'Naming upstream sent a merge to the wrong repository.';
    const refined = 'Checking the test suite status (Terminal)';

    // The record exactly as agent/review_lesson.py builds it: the live
    // review.summary payload and the stored row's display_metadata.
    Map<String, dynamic> record(String id) => {
      'review_id': id,
      'text': receipt,
      'receipt': ["Skill 'repo-agent-workflow' patched"],
      'headline': headline,
      'explanation': explanation,
    };

    void liveReview(TestDesktopAsyncEventHook events, String id, int seq) =>
        events.handler!(
          StreamEvent(type: 'review.summary', data: record(id), seq: seq),
        );

    // A raw REST /api/sessions/{id}/messages page: the tool row carries the
    // persisted enrichment only under display_metadata.tool_activity, and
    // the review is a display-only assistant row whose metadata is JSON text.
    List<Map<String, dynamic>> history({
      required bool enriched,
      bool review = true,
      bool legacyReview = false,
    }) => [
      {'id': 1, 'role': 'user', 'content': 'go', 'timestamp': 1792544000},
      {
        'id': 2,
        'role': 'assistant',
        'content': '',
        'tool_calls': [
          {
            'id': 'call-1',
            'function': {
              'name': 'terminal',
              'arguments': jsonEncode({'command': 'flutter test'}),
            },
          },
        ],
      },
      {
        ..._storedTool(3, 'call-1', 'terminal'),
        if (enriched)
          'display_metadata': {
            'tool_activity': {
              'purpose': 'Checking the test suite status',
              'action_category': 'search',
            },
          },
      },
      {
        'id': 4,
        'role': 'assistant',
        'content': 'All done',
        'timestamp': 1792544144,
      },
      if (review)
        {
          'id': 5,
          'role': 'assistant',
          'content': receipt,
          'timestamp': 1792544200,
          'display_kind': 'review_summary',
          if (!legacyReview) 'display_metadata': jsonEncode(record('rev-1')),
        },
    ];

    Finder rowWith(String text) => find.ancestor(
      of: find.text(text, findRichText: true),
      matching: find.byType(ActivityRow),
    );

    testWidgets('a tool.purpose after message.complete arrives on the async '
        'channel only and still updates the row; the stored review row is one '
        'card, never a reply, through refresh, reconnect replay and a fresh '
        'client', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 2400);
      addTearDown(tester.view.reset);
      final client = _ControlledChatHttpClient(const []);
      final events = TestDesktopAsyncEventHook();
      final remote = await _startRemoteTurn(
        tester,
        'contract-live',
        client: client,
        asyncEvents: events,
      );
      // tool.start / tool.complete as tui_gateway/tool_progress.py sends
      // them for an ambiguous command: a category, no purpose yet.
      remote.emit('tool.start', {
        ..._terminal('call-1'),
        'action_category': 'command',
      });
      remote.emit('tool.complete', {
        ..._terminal('call-1'),
        'action_category': 'command',
      });
      remote.emit('message.delta', {'text': 'All done'});
      remote.emit('message.complete', {'text': 'All done'});
      client.serverMessages = history(enriched: false, review: false);
      remote.finish();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(find.byType(ActivityRow), findsOneWidget);
      expect(rowWith(refined), findsNothing);

      // The refinement lands after the turn: no prompt listener is left, so
      // only the async copy reaches the chat.
      final purpose = StreamEvent(
        type: 'tool.purpose',
        data: {
          'tool_id': 'call-1',
          'name': 'terminal',
          'purpose': 'Checking the test suite status',
          'action_category': 'search',
        },
      );
      events.handler!(purpose);
      events.handler!(purpose);
      await tester.pumpAndSettle();
      expect(find.byType(ActivityRow), findsOneWidget);
      expect(rowWith(refined), findsOneWidget);
      expect(
        find.descendant(
          of: rowWith(refined),
          matching: find.byIcon(HermesIcons.manageSearch),
        ),
        findsOneWidget,
      );

      // The background review follows, live.
      liveReview(events, 'rev-1', 40);
      await tester.pumpAndSettle();
      final expected = [
        'user:go',
        'fold',
        'row',
        'bot:All done',
        "improvement:Skill 'repo-agent-workflow' patched",
      ];
      expect(_transcript(tester), expected);

      // History now holds the enrichment and the stored review row: the
      // row keeps its wording, the review stays one card in the same slot,
      // and the receipt never becomes a reply bubble.
      client.serverMessages = history(enriched: true);
      await _refresh(tester);
      expect(_transcript(tester), expected);
      expect(rowWith(refined), findsOneWidget);
      expect(find.byType(ImprovementBubble), findsOneWidget);

      // A reconnect replays the frame (new seq): still one, no reply.
      liveReview(events, 'rev-1', 41);
      await tester.pumpAndSettle();
      expect(_transcript(tester), expected);

      // A fresh client with no phone cache: history alone.
      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient(history(enriched: true)),
        id: 'contract-fresh',
        asyncEvents: events,
      );
      expect(_transcript(tester), [
        'user:go',
        'fold',
        'bot:All done',
        "improvement:Skill 'repo-agent-workflow' patched",
      ]);
      expect(
        find.text('Improvement: $headline', findRichText: true),
        findsOneWidget,
      );
      await tester.tap(find.byType(ImprovementBubble));
      await tester.pumpAndSettle();
      expect(find.text(explanation), findsOneWidget);
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(rowWith(refined), findsOneWidget);
      // The replay the fresh socket gets adds nothing.
      liveReview(events, 'rev-1', 42);
      await tester.pumpAndSettle();
      expect(find.byType(ImprovementBubble), findsOneWidget);
      expect(find.textContaining('💾', findRichText: true), findsNothing);
    });

    testWidgets('a legacy review_summary row without metadata renders its '
        'receipt as the card', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 2400);
      addTearDown(tester.view.reset);
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient(
          history(enriched: false, legacyReview: true),
        ),
        id: 'contract-legacy',
      );
      expect(_transcript(tester), [
        'user:go',
        'fold',
        'bot:All done',
        "improvement:Skill 'repo-agent-workflow' patched",
      ]);
      expect(
        find.text(
          "Improvement: Skill 'repo-agent-workflow' patched",
          findRichText: true,
        ),
        findsOneWidget,
      );
    });
  });

  // Recorded from the real backend by scripts/semantic_activity_contract.py:
  // the TUI gateway's own frames (tool.purpose after message.complete, the
  // real review.summary) and every history read of the same stored chat.
  group('recorded backend contract', () {
    final contract =
        jsonDecode(
              File(
                'test/fixtures/semantic_activity_contract.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    List<Map<String, dynamic>> rows(String key) => [
      for (final row in contract[key] as List) Map<String, dynamic>.from(row),
    ];
    final frames = [
      for (final frame in contract['frames'] as List)
        (
          frame['type'] as String,
          Map<String, dynamic>.from(frame['data'] as Map),
        ),
    ];
    Map<String, dynamic> frame(String type) =>
        frames.firstWhere((f) => f.$1 == type).$2;
    final review = frame('review.summary');
    final headline = review['headline'] as String;
    final reply = frame('message.complete')['text'] as String;
    const refined = 'Checking for an existing bug report (Terminal)';
    final card = 'improvement:${(review['receipt'] as List).single}';

    Finder rowWith(String text) => find.ancestor(
      of: find.text(text, findRichText: true),
      matching: find.byType(ActivityRow),
    );

    void async(TestDesktopAsyncEventHook events, String type, {int? seq}) =>
        events.handler!(StreamEvent(type: type, data: frame(type), seq: seq));

    testWidgets('live frames, then each history read Android may get, then '
        'fresh clients: one row with the refined purpose, one card, never a '
        'receipt reply', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 2400);
      addTearDown(tester.view.reset);
      final client = _ControlledChatHttpClient(const []);
      final events = TestDesktopAsyncEventHook();
      final remote = await _startRemoteTurn(
        tester,
        'recorded-live',
        client: client,
        asyncEvents: events,
      );
      remote.emit('tool.start', frame('tool.start'));
      remote.emit('tool.complete', frame('tool.complete'));
      remote.emit('message.delta', {'text': reply});
      remote.emit('message.complete', frame('message.complete'));
      client.serverMessages = rows('api_before_refinement');
      remote.finish();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(rowWith(refined), findsNothing);

      // After message.complete only the async channel is left.
      async(events, 'tool.purpose');
      await tester.pumpAndSettle();
      expect(find.byType(ActivityRow), findsOneWidget);
      expect(rowWith(refined), findsOneWidget);

      async(events, 'review.summary', seq: 7);
      await tester.pumpAndSettle();
      expect(
        find.text('Improvement: $headline', findRichText: true),
        findsOneWidget,
      );
      final expected = ['fold', 'row', 'bot:$reply', card];
      List<String> order() => [
        for (final entry in _transcript(tester))
          if (!entry.startsWith('user:')) entry,
      ];
      expect(order(), expected);

      // Android's history read (API server, default page): since
      // hermes-agent-11r it carries the tool purpose and the review row with
      // its metadata; the live copies and the read merge to one row and card.
      client.serverMessages = rows('api');
      await _refresh(tester);
      expect(order(), expected);
      expect(rowWith(refined), findsOneWidget);

      // With compacted display rows the review row (and its metadata) takes
      // the live copy's place: still one card.
      client.serverMessages = rows('api_include_compacted');
      await _refresh(tester);
      expect(order(), expected);
      async(events, 'review.summary', seq: 8);
      await tester.pumpAndSettle();
      expect(order(), expected);
      expect(find.textContaining('💾', findRichText: true), findsNothing);

      // Fresh clients, no phone cache.
      Future<List<String>> fresh(String key, String id) async {
        await tester.pumpWidget(const SizedBox.shrink());
        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(rows(key)),
          id: id,
          asyncEvents: events,
        );
        expect(find.textContaining('💾', findRichText: true), findsNothing);
        return order();
      }

      // The API server default page restores the review card once with its
      // lesson, without compacted model turns (hermes-agent-11r).
      expect(await fresh('api', 'recorded-fresh-api'), [
        'fold',
        'bot:$reply',
        card,
      ]);
      expect(
        find.text('Improvement: $headline', findRichText: true),
        findsOneWidget,
      );
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(rowWith(refined), findsOneWidget);
      expect(await fresh('api_include_compacted', 'recorded-fresh-compacted'), [
        'fold',
        'bot:$reply',
        card,
      ]);
      // The dashboard read carries the full record and the enrichment.
      expect(await fresh('dashboard', 'recorded-fresh-dashboard'), [
        'fold',
        'bot:$reply',
        card,
      ]);
      expect(
        find.text('Improvement: $headline', findRichText: true),
        findsOneWidget,
      );
      await tester.tap(find.byType(TurnFoldLine));
      await tester.pumpAndSettle();
      expect(rowWith(refined), findsOneWidget);
      async(events, 'review.summary', seq: 9);
      await tester.pumpAndSettle();
      expect(find.byType(ImprovementBubble), findsOneWidget);
    });

    test('the session.resume projection reads the same purpose and review', () {
      final resume = rows('resume');
      final display = toolCallDisplayById(resume)['call-1']!;
      expect(display.purpose, 'Checking for an existing bug report');
      expect(display.category, ToolActionCategory.search);
      final stored = resume
          .map(GatewayNotice.fromStoredReviewRow)
          .whereType<GatewayNotice>()
          .single;
      final live = GatewayNotice.fromGatewayEvent('review.summary', review)!;
      expect(stored.identity, live.identity);
      expect(stored.headline, live.headline);
      expect(stored.explanation, live.explanation);
    });
  });
}

void _review(TestDesktopAsyncEventHook events, String text, {int? seq}) =>
    events.handler!(
      StreamEvent(type: 'review.summary', data: {'text': text}, seq: seq),
    );

Future<void> _refresh(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Chat actions'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Refresh'));
  await tester.pumpAndSettle();
}

/// The visible transcript from top to bottom: user and assistant bubbles
/// (first line), activity rows, fold lines and improvement bubbles.
List<String> _transcript(WidgetTester tester) {
  final entries = <(double, String)>[];
  void collect(Finder finder, String Function(Widget widget) label) {
    for (final element in finder.evaluate()) {
      final box = element.renderObject! as RenderBox;
      entries.add((box.localToGlobal(Offset.zero).dy, label(element.widget)));
    }
  }

  collect(find.byType(ActivityRow), (_) => 'row');
  collect(find.byType(TurnFoldLine), (_) => 'fold');
  collect(
    find.byType(ImprovementBubble),
    (widget) =>
        'improvement:${(widget as ImprovementBubble).notice.reviewSummary}',
  );
  collect(find.byType(MessageBubble), (widget) {
    final bubble = widget as MessageBubble;
    return '${bubble.isUser ? 'user' : 'bot'}:'
        '${bubble.content.split('\n').first}';
  });
  entries.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final entry in entries) entry.$2];
}

Map<String, dynamic> _terminal(String id) => {
  'tool_id': id,
  'name': 'terminal',
  'args': {'command': 'flutter test'},
};

Map<String, dynamic> _readFile(String id) => {
  'tool_id': id,
  'name': 'read_file',
  'args': {'path': 'lib/main.dart'},
};

Map<String, dynamic> _storedTool(int id, String callId, String name) => {
  'id': id,
  'role': 'tool',
  'name': name,
  'tool_call_id': callId,
  'content': 'output of $callId',
};

Finder _bubble(String text) => find.text(text, findRichText: true);

ScrollController _listController(WidgetTester tester) =>
    tester.widget<ListView>(find.byType(ListView).first).controller!;

TurnFoldLine _fold(WidgetTester tester) =>
    tester.widget<TurnFoldLine>(find.byType(TurnFoldLine));

/// Two frames: one for the event's setState, one for the follow-scroll.
Future<void> _frames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

/// The chat list's activity rows, fold lines and assistant bubbles from top
/// to bottom. User bubbles are left out.
List<String> _order(WidgetTester tester) {
  final entries = <(double, String)>[];
  void collect(Finder finder, String Function(Widget widget) label) {
    for (final element in finder.evaluate()) {
      final box = element.renderObject! as RenderBox;
      entries.add((box.localToGlobal(Offset.zero).dy, label(element.widget)));
    }
  }

  collect(find.byType(ActivityRow), (_) => 'row');
  collect(find.byType(TurnFoldLine), (_) => 'fold');
  collect(
    find.byWidgetPredicate(
      (widget) => widget is MessageBubble && !widget.isUser,
    ),
    (widget) => 'bot:${(widget as MessageBubble).content}',
  );
  entries.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final entry in entries) entry.$2];
}

Future<_ControlledRemotePrompt> _startRemoteTurn(
  WidgetTester tester,
  String id, {
  _ControlledChatHttpClient? client,
  TestDesktopAsyncEventHook? asyncEvents,
}) async {
  final remote = _ControlledRemotePrompt();
  await _pumpChat(
    tester,
    client: client ?? _ControlledChatHttpClient(const []),
    id: id,
    remoteSubmit: remote.submit,
    asyncEvents: asyncEvents,
  );
  await tester.enterText(find.byType(TextField), 'go');
  await tester.tap(find.byTooltip('Send'));
  await tester.pump();
  await remote.started.future;
  return remote;
}

Future<void> _pumpChat(
  WidgetTester tester, {
  required _ControlledChatHttpClient client,
  required String id,
  TestRemotePromptSubmit? remoteSubmit,
  TestDesktopConnectionHook? connectionHook,
  TestDesktopAsyncEventHook? asyncEvents,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChatScreen(
        connection: SavedConnection(
          id: id,
          label: 'Fixture',
          host: 'fixture.example',
          port: 8642,
          apiKey: 'synthetic-test-key',
        ),
        session: Session(
          id: id,
          title: 'Fixture chat',
          model: 'fixture-model',
          source: 'test',
          messageCount: client.serverMessages.length,
          isActive: true,
          preview: '',
          startedAt: 1,
        ),
        testApiClient: ApiClient(
          baseUrl: 'http://fixture.example',
          apiKey: 'synthetic-test-key',
          httpClient: client,
        ),
        testRemotePromptSubmit: remoteSubmit,
        testDesktopConnectionHook: connectionHook,
        testDesktopAsyncEventHook: asyncEvents,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _ControlledRemotePrompt {
  final Completer<void> started = Completer<void>();
  Completer<void>? _completion;
  StreamCallback? _onEvent;

  Future<void> submit({
    required String sessionId,
    required String text,
    required StreamCallback onEvent,
    required void Function() onSent,
  }) async {
    onSent();
    _onEvent = onEvent;
    _completion = Completer<void>();
    if (!started.isCompleted) started.complete();
    await _completion!.future;
  }

  void emit(String type, Map<String, dynamic> data) {
    _onEvent!(StreamEvent(type: type, data: data));
  }

  void finish() => _completion!.complete();
}

class _ControlledChatHttpClient extends http.BaseClient {
  _ControlledChatHttpClient(List<Map<String, dynamic>> messages)
    : serverMessages = List<Map<String, dynamic>>.from(messages);

  List<Map<String, dynamic>> serverMessages;
  final Completer<void> postStarted = Completer<void>();
  StreamController<List<int>>? _completionStream;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.method == 'GET' && request.url.path.endsWith('/messages')) {
      return _json({'data': serverMessages});
    }
    if (request.method == 'POST' &&
        request.url.path.endsWith('/v1/chat/completions')) {
      _completionStream = StreamController<List<int>>();
      if (!postStarted.isCompleted) postStarted.complete();
      return http.StreamedResponse(
        _completionStream!.stream,
        200,
        headers: {'content-type': 'text/event-stream'},
      );
    }
    return _json({'error': 'unexpected request'}, statusCode: 404);
  }

  void emitToken(String token) => _completionStream!.add(
    utf8.encode(
      'data: ${jsonEncode({
        'choices': [
          {
            'delta': {'content': token},
          },
        ],
      })}\n\n',
    ),
  );

  void emitToolProgress(Map<String, dynamic> progress) =>
      _completionStream!.add(
        utf8.encode(
          'event: hermes.tool.progress\ndata: ${jsonEncode(progress)}\n\n',
        ),
      );

  void finish(List<Map<String, dynamic>> finalMessages) {
    serverMessages = List<Map<String, dynamic>>.from(finalMessages);
    _completionStream!
      ..add(utf8.encode('data: [DONE]\n\n'))
      ..close();
  }

  http.StreamedResponse _json(Object body, {int statusCode = 200}) =>
      http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode(body))),
        statusCode,
        headers: {'content-type': 'application/json'},
      );
}

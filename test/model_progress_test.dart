import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/loading.dart';
import 'package:hermes_android/core/models/context_window.dart';
import 'package:hermes_android/core/models/gateway_turn_contract.dart';
import 'package:hermes_android/core/services/model_progress.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/model_progress_line.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/thread_chat_harness.dart';

/// Local model progress in the chat (hmy-zl8d).
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/image_picker'),
          (_) async => null,
        );
    modelProgress.reset();
  });

  Map<String, dynamic> progress(String phase, double value) => {
    'session_id': 'chat-1',
    'phase': phase,
    'progress': value,
    'model': 'Gemma 4 26B',
  };

  final line = find.byKey(ModelProgressLine.lineKey);
  final timing = find.byKey(ModelTimingLine.lineKey);

  group('parsing', () {
    test('model.progress payloads', () {
      final parsed = ModelProgress.fromPayload(progress('load', 0.654));
      expect(parsed?.phase, ModelProgressPhase.load);
      expect(parsed?.percent, 65);
      expect(parsed?.model, 'Gemma 4 26B');
      expect(parsed?.sessionId, 'chat-1');
      expect(parsed?.hasPercent, isTrue);
      // A read has a percent only once it is above 0 (hmy-i8xn).
      expect(ModelProgress.fromPayload(progress('read', 0))?.hasPercent, false);
      expect(
        ModelProgress.fromPayload(progress('read', 0.3))?.hasPercent,
        true,
      );
      expect(ModelProgress.fromPayload({'phase': 'warm', 'progress': 1}), null);
      expect(ModelProgress.fromPayload({'phase': 'read'}), null);
      expect(
        ModelProgress.fromPayload({'phase': 'read', 'progress': 3})?.progress,
        1,
      );
    });

    test('message.complete timings', () {
      expect(ModelTurnTimings.fromComplete({'text': 'x'}), null);
      expect(
        ModelTurnTimings.fromComplete({
          'timings': {
            'load_seconds': null,
            'read_seconds': null,
            'tokens_per_second': null,
            'cold_start': false,
          },
        }),
        null,
      );
      final timings = ModelTurnTimings.fromComplete({
        'timings': {
          'load_seconds': 18.2,
          'read_seconds': 9,
          'tokens_per_second': 24.4,
          'cold_start': true,
        },
      }, model: 'Gemma 4 26B');
      expect(timings?.loadSeconds, 18.2);
      expect(timings?.readSeconds, 9);
      expect(timings?.coldStart, isTrue);
      expect(timings?.model, 'Gemma 4 26B');
    });

    test('the recovery contract accepts model.progress and timings', () {
      Map<String, dynamic> envelope(
        String type,
        Map<String, dynamic> payload, {
        String? messageId = 'm-1',
      }) => {
        'turn_id': 't-1',
        'seq': 1,
        'message_id': ?messageId,
        'type': type,
        'payload': payload,
      };
      expect(
        GatewayTurnEvent.fromWire(
          envelope('model.progress', progress('read', 0.4), messageId: null),
        )?.type,
        'model.progress',
      );
      expect(
        GatewayTurnEvent.fromWire(
          envelope('model.progress', {'phase': 'nap', 'progress': 0.4}),
        ),
        null,
      );
      expect(
        GatewayTurnEvent.fromWire(
          envelope('message.complete', {
            'text': 'done',
            'status': 'completed',
            'timings': {'read_seconds': 1.0, 'cold_start': false},
          }),
        )?.type,
        'message.complete',
      );
      expect(
        GatewayTurnEvent.fromWire(
          envelope('message.complete', {
            'text': 'done',
            'status': 'completed',
            'extra': 1,
          }),
        ),
        null,
      );
    });
  });

  group('registry', () {
    test('a chat known by two ids shares one report; its first text '
        'clears it', () {
      final registry = ModelProgressRegistry();
      registry.record([
        'runtime-1',
      ], ModelProgress.fromPayload(progress('load', 0.2))!);
      expect(registry.of('chat-1')?.percent, 20);
      expect(registry.of('runtime-1')?.percent, 20);
      registry.noteEvent(
        StreamEvent(
          type: 'message.delta',
          data: const {'text': ''},
          sessionId: 'runtime-1',
        ),
      );
      expect(registry.of('chat-1'), isNotNull);
      registry.noteEvent(
        StreamEvent(
          type: 'message.delta',
          data: const {'text': 'Egg'},
          sessionId: 'runtime-1',
        ),
      );
      expect(registry.of('chat-1'), isNull);
    });

    test('a report goes stale', () {
      var now = DateTime(2026, 12, 3, 12);
      final registry = ModelProgressRegistry(now: () => now);
      registry.noteEvent(
        StreamEvent(type: 'model.progress', data: progress('load', 0.5)),
      );
      expect(registry.of('chat-1'), isNotNull);
      now = now.add(const Duration(minutes: 6));
      expect(registry.of('chat-1'), isNull);
    });
  });

  group('timing line text', () {
    Future<String?> textOf(WidgetTester tester, ModelTurnTimings t) async {
      String? result;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              result = ModelTimingLine.textOf(context, t);
              return const SizedBox();
            },
          ),
        ),
      );
      return result;
    }

    testWidgets('cold, warm and partial', (tester) async {
      expect(
        await textOf(
          tester,
          const ModelTurnTimings(
            loadSeconds: 18.2,
            readSeconds: 9,
            tokensPerSecond: 24.4,
            coldStart: true,
            model: 'Gemma 4 26B',
          ),
        ),
        'Gemma 4 26B · loaded in 18 s · read in 9 s · 24 tokens/s',
      );
      expect(
        await textOf(
          tester,
          const ModelTurnTimings(readSeconds: 1.2, tokensPerSecond: 26),
        ),
        'already loaded · read in 1 s · 26 tokens/s',
      );
      expect(
        await textOf(
          tester,
          const ModelTurnTimings(readSeconds: 0.42, coldStart: false),
        ),
        'already loaded · read in 0.4 s',
      );
      expect(
        await textOf(
          tester,
          const ModelTurnTimings(tokensPerSecond: 30, coldStart: true),
        ),
        '30 tokens/s',
      );
      expect(await textOf(tester, const ModelTurnTimings()), isNull);
    });
  });

  group('in the chat', () {
    testWidgets('cold start: loading, then reading with the history size, '
        'replaced by the first token; then the timing line', (tester) async {
      final chat = await pumpThreadChat(
        tester,
        contextWindow: ValueNotifier(
          const ContextWindowSample(used: 31840, max: 131072),
        ),
      );
      await chat.send(tester, 'What can I make tonight?');
      expect(line, findsNothing);

      chat.remote.emit('model.progress', progress('load', 0));
      await tester.pump();
      expect(line, findsOneWidget);
      expect(find.text('Loading Gemma 4 26B'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      // Stop stays on the send button.
      expect(find.byTooltip('Stop response'), findsOneWidget);

      chat.remote.emit('model.progress', progress('load', 0.65));
      await tester.pump();
      expect(find.text('65%'), findsOneWidget);
      expect(modelProgress.of('chat-1')?.percent, 65);

      // A read opens at 0: no percent yet, the wave travels.
      chat.remote.emit('model.progress', progress('read', 0));
      await tester.pump();
      expect(find.text('Reading your message'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      expect(
        tester
            .widget<WavyProgressIndicator>(
              find.descendant(
                of: line,
                matching: find.byType(WavyProgressIndicator),
              ),
            )
            .value,
        isNull,
      );
      expect(find.text('31,840 tokens of chat history'), findsOneWidget);
      expect(find.bySemanticsLabel('Reading your message'), findsOneWidget);

      // LM Studio's log reports how far it has read (hmy-i8xn): a percent and
      // a determinate wave.
      chat.remote.emit('model.progress', progress('read', 0.42));
      await tester.pump();
      expect(find.text('42%'), findsOneWidget);
      expect(
        tester
            .widget<WavyProgressIndicator>(
              find.descendant(
                of: line,
                matching: find.byType(WavyProgressIndicator),
              ),
            )
            .value,
        0.42,
      );
      expect(find.text('31,840 tokens of chat history'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Reading your message · 42%'),
        findsOneWidget,
      );

      chat.remote.emit('message.delta', {'text': 'Egg fried rice.'});
      await tester.pump();
      expect(line, findsNothing);
      expect(find.text('Egg fried rice.'), findsOneWidget);
      expect(modelProgress.of('chat-1'), isNull);

      chat.remote.emit('message.complete', {
        'text': 'Egg fried rice.',
        'timings': {
          'load_seconds': 18.0,
          'read_seconds': 9.0,
          'tokens_per_second': 24.0,
          'cold_start': true,
        },
      });
      chat.remote.finish('Egg fried rice.');
      await threadFrames(tester);
      expect(timing, findsOneWidget);
      expect(
        find.text('Gemma 4 26B · loaded in 18 s · read in 9 s · 24 tokens/s'),
        findsOneWidget,
      );
    });

    testWidgets('warm: reading only, "already loaded"', (tester) async {
      final chat = await pumpThreadChat(tester);
      await chat.send(tester, 'And the chicken?');
      chat.remote.emit('model.progress', progress('read', 0.1));
      await tester.pump();
      expect(find.text('Loading Gemma 4 26B'), findsNothing);
      expect(find.text('Reading your message'), findsOneWidget);
      // No history size known: no caption.
      expect(find.textContaining('tokens of chat history'), findsNothing);
      chat.remote.emit('message.delta', {'text': 'Yes.'});
      chat.remote.emit('message.complete', {
        'text': 'Yes.',
        'timings': {
          'load_seconds': null,
          'read_seconds': 1.0,
          'tokens_per_second': 26.0,
          'cold_start': false,
        },
      });
      chat.remote.finish('Yes.');
      await threadFrames(tester);
      expect(line, findsNothing);
      expect(
        find.text('already loaded · read in 1 s · 26 tokens/s'),
        findsOneWidget,
      );
    });

    testWidgets('a read after a tool call shows nothing again', (tester) async {
      final chat = await pumpThreadChat(tester);
      await chat.send(tester, 'Check the weather');
      chat.remote.emit('model.progress', progress('read', 0));
      await tester.pump();
      expect(line, findsOneWidget);
      chat.remote.emit('model.progress', progress('read', 1));
      await tester.pump();
      expect(line, findsOneWidget, reason: 'until the reply starts');
      chat.remote.emit('tool.start', {
        'tool_id': 'call-1',
        'name': 'web_search',
        'context': 'weather',
      });
      await tester.pump();
      expect(line, findsNothing);
      // The next model call in the same turn reads again.
      chat.remote.emit('model.progress', progress('read', 0));
      await tester.pump();
      expect(line, findsNothing);
      chat.remote.finish('Sunny.');
      await threadFrames(tester);
      expect(line, findsNothing);
    });

    testWidgets('an interrupted load (no closing 1) ends on a turn error', (
      tester,
    ) async {
      final chat = await pumpThreadChat(tester);
      await chat.send(tester, 'Hello');
      chat.remote.emit('model.progress', progress('load', 0.3));
      await tester.pump();
      expect(find.text('30%'), findsOneWidget);
      chat.remote.emit('turn.error', {'message': 'model crashed'});
      await tester.pump();
      expect(line, findsNothing);
    });

    testWidgets('no events: nothing is shown', (tester) async {
      final chat = await pumpThreadChat(tester);
      await chat.send(tester, 'Hello');
      await tester.pump();
      expect(line, findsNothing);
      chat.remote.emit('message.delta', {'text': 'Hi.'});
      chat.remote.finish('Hi.');
      await threadFrames(tester);
      expect(line, findsNothing);
      expect(timing, findsNothing);
    });

    testWidgets('the line leaves when the turn ends without text', (
      tester,
    ) async {
      final chat = await pumpThreadChat(tester);
      await chat.send(tester, 'Hello');
      chat.remote.emit('model.progress', progress('load', 0.3));
      await tester.pump();
      expect(line, findsOneWidget);
      chat.remote.finish('');
      await threadFrames(tester);
      expect(line, findsNothing);
    });
  });

  group('chat list', () {
    testWidgets('a ring around the mark and "Loading … · N%" while the '
        'model loads; "Reading … · N%" once the read has a percent', (
      tester,
    ) async {
      final registry = ModelProgressRegistry();
      await tester.pumpWidget(
        MaterialApp(
          theme: hermesTheme(Brightness.dark),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Row(
              children: [
                ModelLoadingRing(
                  sessionId: 'chat-1',
                  size: 44,
                  registry: registry,
                  child: const SizedBox.square(dimension: 44),
                ),
                Expanded(
                  child: ModelLoadingSubtitle(
                    sessionId: 'chat-1',
                    registry: registry,
                    child: const Text('Pushed. The release started.'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.byKey(ModelLoadingRing.ringKey), findsNothing);
      expect(find.text('Pushed. The release started.'), findsOneWidget);

      registry.record([
        'chat-1',
      ], ModelProgress.fromPayload(progress('load', 0.65))!);
      await tester.pump();
      expect(find.byKey(ModelLoadingRing.ringKey), findsOneWidget);
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .value,
        0.65,
      );
      expect(find.text('Loading Gemma 4 26B · 65%'), findsOneWidget);
      expect(find.text('Pushed. The release started.'), findsNothing);

      // A read at 0 has no percent yet: the row is as usual.
      registry.record([
        'chat-1',
      ], ModelProgress.fromPayload(progress('read', 0))!);
      await tester.pump();
      expect(find.byKey(ModelLoadingRing.ringKey), findsNothing);
      expect(find.text('Pushed. The release started.'), findsOneWidget);

      registry.record([
        'chat-1',
      ], ModelProgress.fromPayload(progress('read', 0.2))!);
      await tester.pump();
      expect(find.byKey(ModelLoadingRing.ringKey), findsOneWidget);
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .value,
        0.2,
      );
      expect(find.text('Reading your message · 20%'), findsOneWidget);
    });
  });
}

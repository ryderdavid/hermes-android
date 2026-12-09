import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart'
    show M3EExtendedFab;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hermes_android/core/models/attachment_draft.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/widgets/chat_composer.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/utils/chat_history_scroll.dart';
import 'package:hermes_android/core/widgets/chat_end_affordance.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';
import 'package:hermes_android/core/widgets/activity_detail_sheet.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';
import 'package:hermes_android/core/widgets/transcript_edge_fade.dart';
import 'package:hermes_android/core/widgets/turn_fold.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
  });

  group('REST history', () {
    test('stays chronological and appends the current prompt exactly once', () {
      final history = buildRestChatHistory([
        {'role': 'user', 'content': 'oldest question'},
        {'role': 'assistant', 'content': 'middle answer'},
      ]);

      final requestMessages = GatewayChatClient.buildChatCompletionMessages(
        message: 'current question',
        history: history,
      );

      expect(requestMessages, [
        {'role': 'user', 'content': 'oldest question'},
        {'role': 'assistant', 'content': 'middle answer'},
        {'role': 'user', 'content': 'current question'},
      ]);
      expect(
        requestMessages.where(
          (message) => message['content'] == 'current question',
        ),
        hasLength(1),
      );
    });
  });

  group('scroll coordinator', () {
    test('normal opening exposes only one end alignment', () {
      final coordinator = ChatScrollCoordinator();

      final first = coordinator.consumeInitialEndAlignment();
      final second = coordinator.consumeInitialEndAlignment();

      expect(first, isA<ChatScrollTarget>());
      expect(second, isNull);
      expect(coordinator.initialEndAlignmentConsumed, isTrue);
    });

    for (final transport in const ['REST', 'Remote']) {
      test(
        '$transport completion follows only when streaming started at end',
        () {
          final following = ChatScrollCoordinator();
          following.beginStreaming(isNearEnd: true);
          expect(following.streamingContentChanged(), isNotNull);
          expect(following.endStreaming(), isNotNull);

          final readingHistory = ChatScrollCoordinator();
          readingHistory.beginStreaming(isNearEnd: false);
          expect(readingHistory.streamingContentChanged(), isNull);
          expect(readingHistory.endStreaming(), isNull);
        },
      );
    }

    test('direct user scrolling disables and can resume sticky follow', () {
      final coordinator = ChatScrollCoordinator();
      coordinator.beginStreaming(isNearEnd: true);

      coordinator.updateFromUserScroll(isNearEnd: false);
      expect(coordinator.streamingContentChanged(), isNull);

      coordinator.updateFromUserScroll(isNearEnd: true);
      expect(coordinator.streamingContentChanged(), isNotNull);
    });
  });

  group('end affordance controller', () {
    test('visibility uses distance while unread clears only at actual end', () {
      final controller = ChatEndAffordanceController(
        showThreshold: 200,
        endTolerance: 1,
      );

      controller.updatePosition(pixels: 400, maxScrollExtent: 1000);
      expect(controller.isVisible, isTrue);
      expect(controller.isAtEnd, isFalse);
      expect(controller.registerMaterializedMessage(willFollow: false), isTrue);
      expect(controller.newMessageCount, 1);

      // Near the end it still shows while something new waits below
      // (hmy-cf2g)...
      controller.updatePosition(pixels: 850, maxScrollExtent: 1000);
      expect(controller.isVisible, isTrue);
      expect(controller.newMessageCount, 1);

      // ...but not within the follow threshold, where new content is
      // followed anyway.
      controller.updatePosition(pixels: 960, maxScrollExtent: 1000);
      expect(controller.isVisible, isFalse);
      expect(controller.newMessageCount, 1);

      controller.updatePosition(pixels: 998, maxScrollExtent: 1000);
      expect(controller.isAtEnd, isFalse);
      expect(controller.newMessageCount, 1);

      controller.updatePosition(pixels: 999.5, maxScrollExtent: 1000);
      expect(controller.isAtEnd, isTrue);
      expect(controller.newMessageCount, 0);
    });

    test('new activity below a reader shows the button until the end', () {
      final controller = ChatEndAffordanceController();
      controller.updatePosition(pixels: 900, maxScrollExtent: 1000);
      expect(controller.isVisible, isFalse);

      expect(controller.registerActivity(willFollow: true), isFalse);
      expect(controller.registerActivity(willFollow: false), isTrue);
      expect(controller.hasNewActivity, isTrue);
      expect(controller.isVisible, isTrue);
      // Once is enough.
      expect(controller.registerActivity(willFollow: false), isFalse);

      controller.updatePosition(pixels: 1000, maxScrollExtent: 1000);
      expect(controller.hasNewActivity, isFalse);
      expect(controller.isVisible, isFalse);

      // Within the follow threshold nothing counts as new.
      controller.updatePosition(pixels: 970, maxScrollExtent: 1000);
      expect(controller.registerActivity(willFollow: false), isFalse);
    });

    test('a turn that is already streaming keeps its follow choice', () {
      final coordinator = ChatScrollCoordinator();
      coordinator.beginStreaming(isNearEnd: true);
      // A later update of the same turn, after a live card grew the list.
      coordinator.continueStreaming(isNearEnd: false);
      expect(coordinator.streamingContentChanged(), isNotNull);

      coordinator.updateFromUserScroll(isNearEnd: false);
      expect(coordinator.streamingContentChanged(), isNull);
      // The end button follows again.
      coordinator.resumeFollowing();
      expect(coordinator.streamingContentChanged(), isNotNull);
    });

    test('the follow threshold is about two lines', () {
      final coordinator = ChatScrollCoordinator();
      expect(coordinator.isNearEnd(pixels: 960, maxScrollExtent: 1000), isTrue);
      expect(
        coordinator.isNearEnd(pixels: 900, maxScrollExtent: 1000),
        isFalse,
      );
    });

    test('unread clears within the follow threshold of the end', () {
      final controller = ChatEndAffordanceController();
      controller.updatePosition(pixels: 400, maxScrollExtent: 1000);
      controller.registerMaterializedMessage(willFollow: false);
      expect(controller.isVisible, isTrue);

      // Back within two lines of the end the owner has seen it: later
      // growth does not bring "1 new" back.
      controller.updatePosition(pixels: 970, maxScrollExtent: 1000);
      expect(controller.isAtEnd, isTrue);
      expect(controller.newMessageCount, 0);
      controller.updatePosition(pixels: 970, maxScrollExtent: 1100);
      expect(controller.isVisible, isFalse);
    });

    test('the button stays hidden while the transcript follows to its end', () {
      final controller = ChatEndAffordanceController();
      // A big piece arrived; the follow has not caught up yet.
      controller.updatePosition(
        pixels: 500,
        maxScrollExtent: 1000,
        following: true,
      );
      expect(controller.isVisible, isFalse);
      // The owner scrolled away: it shows.
      controller.updatePosition(pixels: 500, maxScrollExtent: 1000);
      expect(controller.isVisible, isTrue);
    });

    test('followed messages never create transient unread state', () {
      final controller = ChatEndAffordanceController();
      controller.updatePosition(pixels: 500, maxScrollExtent: 1000);

      expect(controller.registerMaterializedMessage(willFollow: true), isFalse);
      expect(controller.newMessageCount, 0);
    });
  });

  group('ChatScreen integration', () {
    testWidgets(
      'composer stays overflow-free at font scale 200% on compact screens',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        for (final width in [320.0, 360.0]) {
          tester.view.physicalSize = Size(width, 640);
          await _pumpChat(
            tester,
            client: _ControlledChatHttpClient(const []),
            connectionId: 'compact-$width',
            sessionId: 'compact-$width',
            textScale: 2,
          );

          for (final label in const [
            'Add attachment',
            'Message',
            'Start voice input',
            'Send message',
          ]) {
            expect(find.bySemanticsLabel(label), findsOneWidget);
          }
          // 44dp tonal controls in the floating composer, each inside a
          // padded 48dp touch target.
          for (final tooltip in const [
            'Attach image or file',
            'Speak to Hermes',
            'Send',
          ]) {
            expect(tester.getSize(find.byTooltip(tooltip)), const Size(44, 44));
          }
          final semantics = tester.ensureSemantics();
          for (final label in const [
            'Add attachment',
            'Start voice input',
            'Send message',
          ]) {
            final rect = tester.getSemantics(find.bySemanticsLabel(label)).rect;
            expect(rect.width, greaterThanOrEqualTo(48), reason: label);
            expect(rect.height, greaterThanOrEqualTo(48), reason: label);
          }
          semantics.dispose();
          final messageField = tester.widget<TextField>(
            find.descendant(
              of: find.bySemanticsLabel('Message'),
              matching: find.byType(TextField),
            ),
          );
          expect(messageField.minLines, 1);
          expect(messageField.maxLines, 5);
          expect(messageField.decoration?.hintText, 'Message Hermes…');
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'opens a materialized long history at end after stable layout',
      (tester) async {
        final historyGate = Completer<void>();
        final client = _ControlledChatHttpClient(
          _longHistory(),
          historyGate: historyGate,
        );

        await _pumpChat(
          tester,
          client: client,
          connectionId: 'delayed-opening',
          sessionId: 'delayed-opening',
          settle: false,
        );
        await tester.pump();
        expect(find.byType(ListView), findsNothing);

        historyGate.complete();
        await tester.pumpAndSettle();

        final controller = _chatListController(tester);
        expect(controller.position.maxScrollExtent, greaterThan(0));
        expect(controller.position.pixels, controller.position.maxScrollExtent);
        expect(find.bySemanticsLabel('Go to end'), findsNothing);
      },
    );

    testWidgets(
      'the header edge fade sits under the header, scrolled away from the '
      'start only (hmy-sjz.3)',
      (tester) async {
        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(_longHistory()),
          connectionId: 'header-fade',
          sessionId: 'header-fade',
        );
        final controller = _chatListController(tester);
        expect(controller.position.pixels, controller.position.maxScrollExtent);

        final header = tester.getRect(find.byType(AppBar));
        final fadeFinder = find.byKey(ChatHeaderEdgeFade.fadeKey);
        expect(fadeFinder, findsOneWidget);
        final fade = tester.getRect(fadeFinder);
        expect(fade.top, header.bottom);
        expect(fade.height, TranscriptEdgeFade.defaultFadeExtent);
        expect(fade.width, header.width);
        final painted = tester.widget<TranscriptEdgeFade>(fadeFinder);
        expect(painted.edge, TranscriptEdge.top);
        expect(painted.opacity, 1);
        expect(
          painted.color,
          effectiveAppBarBackground(
            tester.element(find.byType(AppBar)),
            scrolledUnder: true,
          ),
        );

        // At the start of history the first message is unfaded, and the
        // header keeps its size either way.
        controller.jumpTo(0);
        await tester.pumpAndSettle();
        expect(fadeFinder, findsNothing);
        expect(tester.getRect(find.byType(AppBar)), header);
        expect(find.textContaining('message 0'), findsOneWidget);
      },
    );

    testWidgets('reopening ignores an old position and returns to end', (
      tester,
    ) async {
      final messages = _longHistory();
      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient(messages),
        connectionId: 'no-restore',
        sessionId: 'no-restore',
      );
      final firstController = _chatListController(tester);
      firstController.jumpTo(320);
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient(messages),
        connectionId: 'no-restore',
        sessionId: 'no-restore',
      );
      final reopenedController = _chatListController(tester);

      expect(
        reopenedController.position.pixels,
        reopenedController.position.maxScrollExtent,
      );
      expect(reopenedController.position.pixels, isNot(closeTo(320, 0.01)));
    });

    testWidgets('sends chronological REST history through the real screen', (
      tester,
    ) async {
      final initialMessages = [
        {'role': 'user', 'content': 'oldest question'},
        {'role': 'assistant', 'content': 'middle answer'},
      ];
      final client = _ControlledChatHttpClient(initialMessages);

      await _pumpChat(
        tester,
        client: client,
        connectionId: 'integration-history',
        sessionId: 'history-session',
      );
      await tester.enterText(find.byType(TextField), 'current question');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      await client.postStarted.future;

      final request =
          jsonDecode(client.lastRequestBody!) as Map<String, dynamic>;
      expect(request['messages'], [
        {'role': 'user', 'content': 'oldest question'},
        {'role': 'assistant', 'content': 'middle answer'},
        {'role': 'user', 'content': 'current question'},
      ]);

      client.finish([
        ...initialMessages,
        {'role': 'user', 'content': 'current question'},
        {'role': 'assistant', 'content': 'final answer'},
      ]);
      await tester.pumpAndSettle();
    });

    testWidgets(
      'REST follows at end but preserves history through refresh and completion',
      (tester) async {
        final initialMessages = _longHistory();
        final client = _ControlledChatHttpClient(initialMessages);

        await _pumpChat(
          tester,
          client: client,
          connectionId: 'rest-scroll',
          sessionId: 'rest-scroll',
        );
        final controller = _chatListController(tester);
        expect(controller.position.pixels, controller.position.maxScrollExtent);

        controller.jumpTo(80);
        await tester.pump();
        await tester.tap(find.byTooltip('Chat actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Refresh'));
        await tester.pumpAndSettle();
        expect(controller.position.pixels, closeTo(80, 0.01));

        await tester.enterText(find.byType(TextField), 'stay in history');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();
        await client.postStarted.future;

        client.emitToken('first materialized delta');
        await tester.pump();
        await tester.pump();
        final historyPosition = controller.position.pixels;
        expect(_indicatorText(tester), '1 new');
        expect(_goToEndSemantics(tester).value, '1 new message');

        client.emitToken(' and a second delta of the same message');
        await tester.pump();
        await tester.pump();
        expect(controller.position.pixels, closeTo(historyPosition, 0.01));
        expect(_indicatorText(tester), '1 new');

        client.finish([
          ...initialMessages,
          {'role': 'user', 'content': 'stay in history'},
          {
            'role': 'assistant',
            'content': 'first materialized delta and a second delta of the same message',
          },
        ]);
        await tester.pumpAndSettle();
        expect(controller.position.pixels, closeTo(historyPosition, 0.01));
        expect(_indicatorText(tester), '1 new');

        await tester.tap(find.bySemanticsLabel('Go to end'));
        await tester.pumpAndSettle();
        expect(controller.position.pixels, controller.position.maxScrollExtent);
        expect(find.bySemanticsLabel('Go to end'), findsNothing);
      },
    );

    testWidgets(
      'REST streaming at end follows content growth before completion',
      (tester) async {
        final initialMessages = _longHistory();
        final client = _ControlledChatHttpClient(initialMessages);
        await _pumpChat(
          tester,
          client: client,
          connectionId: 'rest-follow',
          sessionId: 'rest-follow',
        );
        final controller = _chatListController(tester);

        await tester.enterText(find.byType(TextField), 'follow this');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();
        await client.postStarted.future;
        client.emitToken(List.filled(60, 'growing response').join('\n'));
        await tester.pump();
        await tester.pump();

        expect(controller.position.pixels, controller.position.maxScrollExtent);
        expect(find.bySemanticsLabel('Go to end'), findsNothing);

        client.finish([
          ...initialMessages,
          {'role': 'user', 'content': 'follow this'},
          {'role': 'assistant', 'content': 'done'},
        ]);
        await tester.pumpAndSettle();
        expect(controller.position.pixels, controller.position.maxScrollExtent);
      },
    );

    testWidgets(
      'Remote completion preserves history and counts each new message once',
      (tester) async {
        final remote = _ControlledRemotePrompt();
        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(_longHistory()),
          connectionId: 'remote-history',
          sessionId: 'remote-history',
          remoteSubmit: remote.submit,
        );
        final controller = _chatListController(tester);
        controller.jumpTo(80);
        await tester.pump();

        await tester.enterText(find.byType(TextField), 'remote response');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();
        await remote.started.future;

        remote.emit('message.delta', {'text': 'first'});
        await tester.pump();
        await tester.pump();
        final historyPosition = controller.position.pixels;
        expect(_indicatorText(tester), '1 new');

        remote.emit('message.delta', {'text': ' second delta'});
        await tester.pump();
        await tester.pump();
        expect(_indicatorText(tester), '1 new');
        expect(controller.position.pixels, closeTo(historyPosition, 0.01));

        remote.emit('message.interim', {
          'text': ' interim',
          'already_streamed': false,
        });
        remote.emit('message.delta', {'text': 'second message'});
        await tester.pump();
        await tester.pump();
        expect(_indicatorText(tester), '2 new');
        expect(_goToEndSemantics(tester).value, '2 new messages');

        remote.emit('message.complete', {'rendered': 'second message final'});
        remote.finish();
        await tester.pumpAndSettle();
        expect(controller.position.pixels, closeTo(historyPosition, 0.01));
        expect(_indicatorText(tester), '2 new');

        await _dragToEnd(tester, controller);
        expect(controller.position.pixels, controller.position.maxScrollExtent);
        expect(find.bySemanticsLabel('Go to end'), findsNothing);
      },
    );

    testWidgets(
      'Remote previewed or reused completion appears once per turn, not once per chat',
      (tester) async {
        _useTallView(tester);
        final remote = _ControlledRemotePrompt();
        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(const []),
          connectionId: 'previewed-completion',
          sessionId: 'previewed-completion',
          remoteSubmit: remote.submit,
        );

        for (var turn = 1; turn <= 2; turn++) {
          remote.started = Completer<void>();
          await tester.enterText(find.byType(TextField), '3+4');
          await tester.tap(find.byTooltip('Send'));
          await tester.pump();
          await remote.started.future;

          remote.emit('message.start', {});
          remote.emit('message.delta', {'text': 'Computing.'});
          remote.emit('message.interim', {
            'text': 'Computing.',
            'already_streamed': true,
          });
          remote.emit('message.delta', {'text': '7'});
          remote.emit('message.interim', {
            'text': '7',
            'already_streamed': true,
          });
          remote.emit('message.complete', {
            'text': '7',
            (turn == 1 ? 'response_previewed' : 'response_reused'): true,
            'status': 'complete',
          });
          remote.finish();
          await tester.pumpAndSettle();

          expect(find.text('7', findRichText: true), findsNWidgets(turn));
          expect(
            find.text('Computing.', findRichText: true),
            findsNWidgets(turn),
          );
          expect(find.byTooltip('Send'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'Remote distinct transformed completion preserves commentary and a new message stays distinct',
      (tester) async {
        final remote = _ControlledRemotePrompt();
        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(const []),
          connectionId: 'rewritten-completion',
          sessionId: 'rewritten-completion',
          remoteSubmit: remote.submit,
        );
        await tester.enterText(find.byType(TextField), 'Rewrite the preview');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();
        await remote.started.future;

        remote.emit('message.delta', {'text': 'Unfiltered preview'});
        remote.emit('message.interim', {
          'text': 'Unfiltered preview',
          'already_streamed': true,
        });
        remote.emit('message.complete', {
          'text': 'Final answer',
          'response_transformed': true,
        });
        await tester.pump();
        expect(
          find.text('Unfiltered preview', findRichText: true),
          findsOneWidget,
        );
        expect(find.text('Final answer', findRichText: true), findsOneWidget);

        remote.finish();
        await tester.pumpAndSettle();
        remote.started = Completer<void>();
        await tester.enterText(find.byType(TextField), 'A separate reply');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();
        await remote.started.future;
        remote.emit('message.delta', {'text': 'Earlier interim'});
        remote.emit('message.interim', {
          'text': 'Earlier interim',
          'already_streamed': true,
        });
        remote.emit('message.start', {});
        remote.emit('message.complete', {
          'text': 'Distinct reply',
          'response_previewed': true,
        });
        remote.finish();
        await tester.pumpAndSettle();
        expect(find.text('Final answer', findRichText: true), findsOneWidget);
        expect(
          find.text('Earlier interim', findRichText: true),
          findsOneWidget,
        );
        expect(find.text('Distinct reply', findRichText: true), findsOneWidget);

        remote.started = Completer<void>();
        await tester.enterText(find.byType(TextField), 'Two separate replies');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();
        await remote.started.future;
        remote.emit('message.delta', {'text': 'Repeated reply'});
        remote.emit('message.interim', {
          'text': 'Repeated reply',
          'already_streamed': true,
        });
        remote.emit('message.start', {});
        remote.emit('message.complete', {
          'text': 'Repeated reply',
          'response_reused': true,
        });
        remote.finish();
        await tester.pumpAndSettle();
        expect(
          find.text('Repeated reply', findRichText: true),
          findsNWidgets(2),
        );
      },
    );

    testWidgets(
      'Remote previewed completion matches an earlier interim without discarding later commentary',
      (tester) async {
        final remote = _ControlledRemotePrompt();
        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(const []),
          connectionId: 'earlier-interim-preview',
          sessionId: 'earlier-interim-preview',
          remoteSubmit: remote.submit,
        );
        await tester.enterText(find.byType(TextField), 'Explain the result');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();
        await remote.started.future;

        remote.emit('message.start', {});
        remote.emit('message.delta', {'text': 'First answer'});
        remote.emit('message.interim', {
          'text': 'First answer',
          'already_streamed': true,
        });
        remote.emit('message.delta', {'text': 'Later commentary'});
        remote.emit('message.interim', {
          'text': 'Later commentary',
          'already_streamed': true,
        });
        // No message.start between the interims and completion: the gateway
        // only sends it at turn start, so this exercises the real boundary.
        remote.emit('message.complete', {
          'text': 'First answer',
          'response_previewed': true,
        });
        remote.finish();
        await tester.pumpAndSettle();
        expect(find.text('First answer', findRichText: true), findsOneWidget);
        expect(
          find.text('Later commentary', findRichText: true),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Remote rendered completion matches raw interim text, then displays rendered text',
      (tester) async {
        final remote = _ControlledRemotePrompt();
        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(const []),
          connectionId: 'rendered-interim-preview',
          sessionId: 'rendered-interim-preview',
          remoteSubmit: remote.submit,
        );
        await tester.enterText(find.byType(TextField), 'Render the result');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();
        await remote.started.future;
        remote.emit('message.delta', {'text': 'Raw answer'});
        remote.emit('message.interim', {
          'text': 'Raw answer',
          'already_streamed': true,
        });
        remote.emit('message.complete', {
          'text': 'Raw answer',
          'rendered': 'Rendered answer',
          'response_previewed': true,
        });
        remote.finish();
        await tester.pumpAndSettle();
        expect(find.text('Raw answer', findRichText: true), findsNothing);
        expect(
          find.text('Rendered answer', findRichText: true),
          findsOneWidget,
        );
      },
    );

    for (final event in ['reasoning.delta', 'reasoning.available']) {
      testWidgets(
        'Remote completed preview preserves late $event in its reasoning row',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(800, 1200);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final remote = _ControlledRemotePrompt();
          await _pumpChat(
            tester,
            client: _ControlledChatHttpClient(const []),
            connectionId: 'late-$event',
            sessionId: 'late-$event',
            remoteSubmit: remote.submit,
          );
          await tester.enterText(find.byType(TextField), 'Explain $event');
          await tester.tap(find.byTooltip('Send'));
          await tester.pump();
          await remote.started.future;
          remote.emit('message.delta', {'text': 'Answer for $event'});
          remote.emit('reasoning.delta', {'text': 'Partial reasoning. '});
          remote.emit('message.interim', {
            'text': 'Answer for $event',
            'already_streamed': true,
          });
          remote.emit(event, {'text': 'Reasoning for $event'});
          await tester.pump(const Duration(milliseconds: 300));
          // While the turn runs, each reasoning block is its own row.
          expect(find.text('Partial reasoning.'), findsOneWidget);
          expect(find.text('Reasoning for $event'), findsOneWidget);

          remote.emit('message.complete', {
            'text': 'Answer for $event',
            'response_previewed': true,
          });
          remote.finish();
          await tester.pumpAndSettle();
          final completedReasoning = event == 'reasoning.available'
              ? 'Reasoning for $event'
              : 'Partial reasoning. Reasoning for $event';

          // The finished turn folds its reasoning above the answer.
          expect(find.byType(ActivityRow), findsNothing);
          await tester.tap(find.byType(TurnFoldLine));
          await tester.pumpAndSettle();
          expect(find.byType(ActivityRow), findsOneWidget);
          expect(find.text(completedReasoning), findsOneWidget);

          await tester.tap(find.byType(ActivityRow));
          await tester.pumpAndSettle();
          expect(
            find.descendant(
              of: find.byType(ActivityDetailSheet),
              matching: find.text(completedReasoning),
            ),
            findsOneWidget,
          );
          expect(find.text('Partial reasoning. '), findsNothing);
          expect(
            find.text('Answer for $event', findRichText: true),
            findsOneWidget,
          );
        },
      );
    }

    testWidgets(
      'five more tool calls do not move what the user scrolled up to read',
      (tester) async {
        final remote = _ControlledRemotePrompt();
        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(_longHistory()),
          connectionId: 'no-jump',
          sessionId: 'no-jump',
          remoteSubmit: remote.submit,
        );
        await tester.enterText(find.byType(TextField), 'run a long turn');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();
        await remote.started.future;
        Map<String, dynamic> call(int index) => {
          'tool_id': 'call-$index',
          'name': 'terminal',
          'args': {'command': 'flutter test'},
        };
        remote.emit('message.delta', {'text': 'Starting the work'});
        remote.emit('tool.start', call(0));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Scroll up to read earlier text, as a user dragging the list would.
        final controller = _chatListController(tester);
        await tester.drag(find.byType(ListView).first, const Offset(0, 600));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          controller.position.pixels,
          lessThan(controller.position.maxScrollExtent - 200),
        );
        final reading = find.textContaining('message 1', findRichText: true);
        final firstVisible = reading.first;
        final before = tester.getTopLeft(firstVisible);
        final offset = controller.position.pixels;
        for (var index = 1; index <= 5; index++) {
          remote.emit('tool.complete', call(index - 1));
          remote.emit('tool.start', call(index));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
        }

        expect(controller.position.pixels, closeTo(offset, 0.01));
        expect(tester.getTopLeft(firstVisible), before);
        // The jump-to-latest control is there for the new activity.
        expect(find.bySemanticsLabel('Go to end'), findsOneWidget);

        // Each call added exactly one row at the end. The list lays rows out
        // lazily, so reaching its real end takes a few jumps.
        for (var attempt = 0; attempt < 6; attempt++) {
          controller.jumpTo(controller.position.maxScrollExtent);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(find.byType(ActivityRow), findsNWidgets(6));

        remote.emit('tool.complete', call(5));
        remote.emit('message.complete', {'text': 'Finished'});
        remote.finish();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'the end button hides back at the end, after the owner scrolls down by '
      'hand and after the turn ends, and never covers the newest line',
      (tester) async {
        final remote = _ControlledRemotePrompt();
        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(_longHistory()),
          connectionId: 'end-hides',
          sessionId: 'end-hides',
          remoteSubmit: remote.submit,
        );
        await tester.enterText(find.byType(TextField), 'run a long turn');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();
        await remote.started.future;
        Map<String, dynamic> call(int index) => {
          'tool_id': 'call-$index',
          'name': 'terminal',
          'args': {'command': 'flutter test'},
        };
        Future<void> settleFrames() async {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
        }

        remote.emit('message.delta', {'text': 'Starting the work'});
        remote.emit('tool.start', call(0));
        await settleFrames();
        final controller = _chatListController(tester);
        final goToEnd = find.bySemanticsLabel('Go to end');

        // The owner scrolls up to read; new activity arrives below.
        await tester.drag(find.byType(ListView).first, const Offset(0, 600));
        await settleFrames();
        for (var index = 1; index <= 3; index++) {
          remote.emit('tool.complete', call(index - 1));
          remote.emit('tool.start', call(index));
          await settleFrames();
        }
        expect(goToEnd, findsOneWidget);

        // While it shows, the list's end makes room for it: just short of
        // where it hides, the newest row sits clear above the button. The
        // list sizes its end lazily, so lay the end out first, from a
        // little above it.
        for (var attempt = 0; attempt < 3; attempt++) {
          controller.jumpTo(controller.position.maxScrollExtent - 300);
          await settleFrames();
        }
        controller.jumpTo(
          controller.position.maxScrollExtent -
              ChatScrollCoordinator.followThreshold -
              2,
        );
        await settleFrames();
        expect(goToEnd, findsOneWidget);
        final button = tester.getRect(find.byKey(ChatEndAffordance.buttonKey));
        final newest = tester.getRect(find.byType(ActivityRow).last);
        expect(newest.bottom, lessThanOrEqualTo(button.top));

        // Back down by hand: the button hides at the end.
        for (var attempt = 0; attempt < 6; attempt++) {
          await tester.drag(find.byType(ListView).first, const Offset(0, -400));
          await settleFrames();
        }
        expect(
          controller.position.pixels,
          closeTo(controller.position.maxScrollExtent, 1),
        );
        expect(goToEnd, findsNothing);

        // What streams in next is followed; the button stays hidden.
        remote.emit('tool.complete', call(3));
        remote.emit('message.delta', {
          'text': ' and more text arrives at the end of the turn',
        });
        await settleFrames();
        expect(goToEnd, findsNothing);

        // The finished reply is longer than what streamed; the transcript
        // stays at its end and the button stays hidden.
        remote.emit('message.complete', {
          'text':
              'Starting the work and more text arrives at the end of the '
              'turn\n\n${List.filled(8, 'A finished line.').join('\n')}',
        });
        remote.finish();
        await tester.pumpAndSettle();
        expect(
          controller.position.pixels,
          closeTo(controller.position.maxScrollExtent, 1),
        );
        expect(goToEnd, findsNothing);
      },
    );

    testWidgets(
      'end action stays above compact composer, IME, and attachment panel',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 720);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(_longHistory()),
          connectionId: 'compact-end-action',
          sessionId: 'compact-end-action',
          viewInsets: const EdgeInsets.only(bottom: 220),
          initialDrafts: [_fixtureDraft('one'), _fixtureDraft('two')],
        );
        final controller = _chatListController(tester);
        controller.jumpTo(0);
        await tester.pumpAndSettle();

        final button = find.byKey(ChatEndAffordance.buttonKey);
        final inputBar = find.byKey(const Key('chat-input-bar'));
        expect(button, findsOneWidget);
        expect(find.bySemanticsLabel('Attachment drafts'), findsOneWidget);
        expect(
          tester.getRect(button).bottom,
          lessThanOrEqualTo(tester.getRect(inputBar).top),
        );
        expect(tester.getRect(button).bottom, lessThanOrEqualTo(500));
        expect(tester.takeException(), isNull);
      },
    );
    // chat-review-and-compose D7: the composer folds to one row while the
    // field does not have focus; its height change keeps the end.
    testWidgets(
      'folding and expanding the composer at the end keep the transcript '
      'at its end, just above the card',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 892);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(_longHistory()),
          connectionId: 'fold-at-end',
          sessionId: 'fold-at-end',
        );
        final controller = _chatListController(tester);
        final preview = find.byKey(ComposerTextField.foldedPreviewKey);
        final card = find.byKey(ChatComposer.cardKey);
        final field = find.byKey(const Key('chat-message-composer'));
        Rect lastBubble() =>
            tester.getRect(find.byKey(const Key('message-bubble')).last);
        double? endGap;
        void expectAtEndAboveCard(String reason) {
          expect(
            controller.position.pixels,
            moreOrLessEquals(controller.position.maxScrollExtent),
            reason: reason,
          );
          // The last message keeps its place relative to the card (its
          // reply footer sits between them).
          final gap = tester.getRect(card).top - lastBubble().bottom;
          expect(gap, greaterThanOrEqualTo(0), reason: reason);
          endGap ??= gap;
          expect(gap, moreOrLessEquals(endGap!, epsilon: 1), reason: reason);
        }

        expect(preview, findsOneWidget);
        final foldedHeight = tester.getSize(card).height;
        expectAtEndAboveCard('folded at open');

        await tester.tap(field);
        await tester.pumpAndSettle();
        expect(preview, findsNothing);
        expect(tester.getSize(card).height, greaterThan(foldedHeight));
        expectAtEndAboveCard('expanded');

        // A tap on blank transcript just above the card, clear of the reply
        // footer's actions at the start of the row.
        await tester.tapAt(Offset(380, tester.getRect(card).top - 12));
        await tester.pumpAndSettle();
        expect(
          tester
              .state<EditableTextState>(find.byType(EditableText))
              .widget
              .focusNode
              .hasFocus,
          isFalse,
        );
        expect(preview, findsOneWidget);
        expect(tester.getSize(card).height, foldedHeight);
        expectAtEndAboveCard('folded again');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a tap between messages folds the composer', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 892);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient(_longHistory()),
        connectionId: 'fold-on-tap',
        sessionId: 'fold-on-tap',
      );
      final preview = find.byKey(ComposerTextField.foldedPreviewKey);
      bool focused() => tester
          .state<EditableTextState>(find.byType(EditableText))
          .widget
          .focusNode
          .hasFocus;

      // Away from the end, so two bubbles sit clear of the composer.
      await tester.drag(find.byType(ListView).first, const Offset(0, 300));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat-message-composer')));
      await tester.pumpAndSettle();
      expect(focused(), isTrue);
      expect(preview, findsNothing);

      // A tap on the blank space between two messages gives it up. (Taps on
      // selectable message text go to the selection first and keep it.)
      final bubbles = find.byKey(const Key('message-bubble'));
      final upper = tester.getRect(bubbles.at(1));
      final lower = tester.getRect(bubbles.at(2));
      expect(lower.top - upper.bottom, greaterThan(4));
      await tester.tapAt(Offset(206, (upper.bottom + lower.top) / 2));
      await tester.pumpAndSettle();
      expect(focused(), isFalse);
      expect(preview, findsOneWidget);
    });

    testWidgets('dragging the transcript folds the composer; automatic '
        'movement does not, and a tap opens it again (hmy-x1qy)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 892);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);

      await _pumpChat(
        tester,
        client: _ControlledChatHttpClient(_longHistory()),
        connectionId: 'fold-on-drag',
        sessionId: 'fold-on-drag',
        viewInsets: null,
      );
      final preview = find.byKey(ComposerTextField.foldedPreviewKey);
      final field = find.byKey(const Key('chat-message-composer'));
      final card = find.byKey(ChatComposer.cardKey);
      bool focused() => tester
          .state<EditableTextState>(find.byType(EditableText))
          .widget
          .focusNode
          .hasFocus;
      TextEditingController text() =>
          tester.widget<TextField>(find.byType(TextField)).controller!;
      final controller = _chatListController(tester);
      expect(controller.position.maxScrollExtent, greaterThan(600));

      /// A point on message text that is clear of the composer card.
      Offset onMessageText() {
        for (var index = 23; index >= 0; index--) {
          final words = find.textContaining(
            'message $index',
            findRichText: true,
          );
          if (words.evaluate().isEmpty) continue;
          final center = tester.getCenter(words.first);
          if (center.dy > 150 && center.dy < tester.getRect(card).top - 40) {
            return center;
          }
        }
        fail('no message text on screen');
      }

      // An empty draft opens folded.
      expect(focused(), isFalse);
      expect(preview, findsOneWidget);

      // An explicit tap opens it before anything is typed.
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(focused(), isTrue);
      expect(preview, findsNothing);

      // Movement the owner did not make keeps it open: jumps, the end
      // alignment's animation, and the keyboard coming and going.
      controller.jumpTo(controller.position.maxScrollExtent - 400);
      await tester.pumpAndSettle();
      unawaited(
        controller.animateTo(
          controller.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.linear,
        ),
      );
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 340);
      await tester.pumpAndSettle();
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(focused(), isTrue);
      expect(preview, findsNothing);

      // The owner's own drag, starting on message text, folds it.
      final before = controller.position.pixels;
      await tester.dragFrom(onMessageText(), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(controller.position.pixels, lessThan(before));
      expect(focused(), isFalse);
      expect(preview, findsOneWidget);

      // The next tap opens it again.
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(focused(), isTrue);
      expect(preview, findsNothing);

      // A draft folds to its first line and keeps text and selection.
      await tester.enterText(field, 'First line\nsecond line');
      const selection = TextSelection(baseOffset: 0, extentOffset: 5);
      text().selection = selection;
      await tester.pump();
      await tester.dragFrom(onMessageText(), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(focused(), isFalse);
      expect(find.text('First line…', findRichText: true), findsOneWidget);
      expect(text().text, 'First line\nsecond line');
      expect(text().selection, selection);

      await tester.pump(const Duration(seconds: 1));
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(focused(), isTrue);
      expect(text().text, 'First line\nsecond line');
      expect(text().selection, selection);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'opening the keyboard short of the end keeps the composer focused '
      '(hmy-j89)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 892);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetViewInsets);

        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(_longHistory()),
          connectionId: 'keyboard-short-of-end',
          sessionId: 'keyboard-short-of-end',
          viewInsets: null,
        );
        final controller = _chatListController(tester);
        // A little short of the end: the end button is still hidden.
        controller.jumpTo(controller.position.maxScrollExtent - 100);
        await tester.pumpAndSettle();
        final button = find.byKey(ChatEndAffordance.buttonKey);
        expect(button, findsNothing);

        await tester.tap(find.byKey(const Key('chat-message-composer')));
        await tester.pump();
        final field = find.byType(EditableText);
        final fieldState = tester.state<EditableTextState>(field);
        expect(fieldState.widget.focusNode.hasFocus, isTrue);

        // The keyboard opens: the list is now far from its end and the end
        // button appears over it.
        tester.view.viewInsets = const FakeViewPadding(bottom: 340);
        await tester.pumpAndSettle();
        expect(button, findsOneWidget);

        // The field was not rebuilt and still holds the focus, so the
        // keyboard it asked for stays open.
        expect(tester.state<EditableTextState>(field), same(fieldState));
        expect(fieldState.widget.focusNode.hasFocus, isTrue);
        expect(
          tester.getRect(find.byKey(const Key('chat-input-bar'))).bottom,
          892 - 340,
        );

        // Closing it again (the button goes away) keeps the field as well.
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        expect(tester.state<EditableTextState>(field), same(fieldState));
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'transcript scrolls under the floating composer; the end clears it',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 892);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(_longHistory()),
          connectionId: 'floating-composer',
          sessionId: 'floating-composer',
        );
        final controller = _chatListController(tester);
        expect(controller.position.pixels, controller.position.maxScrollExtent);

        final overlay = tester.getRect(
          find.byKey(const Key('chat-composer-overlay')),
        );
        final card = tester.getRect(find.byKey(ChatComposer.cardKey));
        final list = tester.getRect(find.byType(ListView).first);

        // A detached card: 12dp side gutters, 12dp above the bottom edge.
        expect(card.left, ChatComposer.sideMargin);
        expect(412 - card.right, ChatComposer.sideMargin);
        expect(892 - card.bottom, ChatComposer.bottomMargin);

        // The transcript runs underneath the card...
        expect(list.bottom, greaterThan(card.top));
        // ...and pads its end by the whole composer region.
        final padding =
            tester.widget<ListView>(find.byType(ListView).first).padding!
                as EdgeInsets;
        expect(padding.bottom, greaterThanOrEqualTo(overlay.height));

        // At the end, the last message sits above the card.
        final last = find.ancestor(
          of: find.textContaining('message 23', findRichText: true),
          matching: find.byType(MessageBubble),
        );
        expect(last, findsWidgets);
        expect(tester.getRect(last.first).bottom, lessThanOrEqualTo(card.top));

        // A taller draft grows the card; the list padding follows and the
        // transcript stays at its end.
        await tester.enterText(
          find.byType(TextField),
          List.generate(4, (i) => 'draft line $i').join('\n'),
        );
        await tester.pumpAndSettle();
        final grownOverlay = tester.getRect(
          find.byKey(const Key('chat-composer-overlay')),
        );
        expect(grownOverlay.height, greaterThan(overlay.height));
        final grownPadding =
            tester.widget<ListView>(find.byType(ListView).first).padding!
                as EdgeInsets;
        expect(grownPadding.bottom, greaterThanOrEqualTo(grownOverlay.height));
        expect(controller.position.pixels, controller.position.maxScrollExtent);
        expect(
          tester.getRect(last.first).bottom,
          lessThanOrEqualTo(
            tester.getRect(find.byKey(ChatComposer.cardKey)).top,
          ),
        );
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'server file picker inserts an @file reference in the composer',
      (tester) async {
        await _pumpChat(
          tester,
          client: _ControlledChatHttpClient(const []),
          connectionId: 'server-file',
          sessionId: 'server-file',
          serverFilePicker: () async => '/srv/project/README.md',
        );

        await tester.tap(find.bySemanticsLabel('Add attachment'));
        await tester.pumpAndSettle();
        expect(find.text('Browse server files'), findsOneWidget);

        await tester.tap(find.text('Browse server files'));
        await tester.pumpAndSettle();

        final composer = tester.widget<TextField>(find.byType(TextField));
        expect(composer.controller!.text, '@file /srv/project/README.md ');
      },
    );
  });
}

Future<void> _pumpChat(
  WidgetTester tester, {
  required _ControlledChatHttpClient client,
  required String connectionId,
  required String sessionId,
  double textScale = 1,
  // Null leaves the test view's own insets in place, so a test can move the
  // keyboard with `tester.view.viewInsets`.
  EdgeInsets? viewInsets = EdgeInsets.zero,
  TestRemotePromptSubmit? remoteSubmit,
  Future<String?> Function()? serverFilePicker,
  List<AttachmentDraft> initialDrafts = const [],
  bool settle = true,
}) async {
  final apiClient = ApiClient(
    baseUrl: 'http://fixture.example',
    apiKey: 'synthetic-test-key',
    httpClient: client,
  );
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          viewInsets: viewInsets,
        ),
        child: child!,
      ),
      home: ChatScreen(
        connection: SavedConnection(
          id: connectionId,
          label: 'Fixture',
          host: 'fixture.example',
          port: 8642,
          apiKey: 'synthetic-test-key',
        ),
        session: Session(
          id: sessionId,
          title: 'Fixture chat',
          model: 'fixture-model',
          source: 'test',
          messageCount: client.serverMessages.length,
          isActive: true,
          preview: '',
          startedAt: 1,
        ),
        testApiClient: apiClient,
        testRemotePromptSubmit: remoteSubmit,
        testServerFilePicker: serverFilePicker,
        testInitialAttachmentDrafts: initialDrafts,
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

ScrollController _chatListController(WidgetTester tester) {
  return tester.widget<ListView>(find.byType(ListView).first).controller!;
}

String? _indicatorText(WidgetTester tester) {
  return tester
      .widget<M3EExtendedFab>(find.byKey(ChatEndAffordance.buttonKey))
      .label;
}

SemanticsNode _goToEndSemantics(WidgetTester tester) {
  return tester.getSemantics(find.bySemanticsLabel('Go to end'));
}

Future<void> _dragToEnd(
  WidgetTester tester,
  ScrollController controller,
) async {
  for (
    var attempt = 0;
    attempt < 12 &&
        controller.position.pixels < controller.position.maxScrollExtent - 1;
    attempt++
  ) {
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
  }
}

AttachmentDraft _fixtureDraft(String id) {
  return AttachmentDraft(
    id: id,
    cachedPath: 'C:/synthetic/$id.txt',
    name: '$id.txt',
    byteLength: 4,
    mediaType: 'text/plain',
    kind: AttachmentDraftKind.genericFile,
  );
}

List<Map<String, dynamic>> _longHistory() {
  return [
    for (var index = 0; index < 24; index++)
      {
        'role': index.isEven ? 'user' : 'assistant',
        'content':
            'message $index\n${List.filled(5, 'history line').join('\n')}',
      },
  ];
}

class _ControlledRemotePrompt {
  Completer<void> started = Completer<void>();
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

  void finish() {
    _completion!.complete();
  }
}

class _ControlledChatHttpClient extends http.BaseClient {
  List<Map<String, dynamic>> serverMessages;
  final Completer<void> postStarted = Completer<void>();
  final Completer<void>? historyGate;
  StreamController<List<int>>? _completionStream;
  String? lastRequestBody;

  _ControlledChatHttpClient(
    List<Map<String, dynamic>> messages, {
    this.historyGate,
  }) : serverMessages = List<Map<String, dynamic>>.from(messages);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.method == 'GET' && request.url.path.endsWith('/messages')) {
      await historyGate?.future;
      return _jsonResponse({'data': serverMessages});
    }
    if (request.method == 'POST' &&
        request.url.path.endsWith('/v1/chat/completions')) {
      lastRequestBody = (request as http.Request).body;
      _completionStream = StreamController<List<int>>();
      if (!postStarted.isCompleted) postStarted.complete();
      return http.StreamedResponse(
        _completionStream!.stream,
        200,
        headers: {'content-type': 'text/event-stream'},
      );
    }
    return _jsonResponse({'error': 'unexpected request'}, statusCode: 404);
  }

  void emitToken(String token) {
    _completionStream!.add(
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
  }

  void finish(List<Map<String, dynamic>> finalMessages) {
    serverMessages = List<Map<String, dynamic>>.from(finalMessages);
    _completionStream!
      ..add(utf8.encode('data: [DONE]\n\n'))
      ..close();
  }

  http.StreamedResponse _jsonResponse(Object body, {int statusCode = 200}) {
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      statusCode,
      headers: {'content-type': 'application/json'},
    );
  }
}

/// A view tall enough for every row of these short chats: each finished
/// reply carries its footer, and the transcript only builds visible rows.
void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

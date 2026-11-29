import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/chat_icons/chat_mark.dart';
import 'package:hermes_android/core/expressive/shapes.dart';
import 'package:hermes_android/core/models/chat_connection_status.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/animation_settle.dart';
import 'support/fake_voice_composer_adapter.dart';

class _EmptyHistoryClient extends http.BaseClient {
  _EmptyHistoryClient([this.gate]);

  final Completer<void>? gate;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    await gate?.future;
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode({'data': <Object>[]}))),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

Future<void> _pumpChat(
  WidgetTester tester, {
  ChatConnectionStatus status = ChatConnectionStatus.connected,
  TestRemotePromptSubmit? remoteSubmit,
  Completer<void>? historyGate,
  bool disableAnimations = false,
}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: disableAnimations),
          child: ChatScreen(
            connection: SavedConnection(
              id: 'header-fixture',
              label: 'Header fixture',
              host: 'header.fixture',
              port: 8642,
              apiKey: 'fixtu...ey',
            ),
            session: const Session(
              id: 'header-session',
              title: 'Header chat',
              model: 'fixture-model',
              source: 'test',
              messageCount: 0,
              isActive: true,
              preview: '',
              startedAt: 1,
            ),
            projectName: 'Hermes',
            testApiClient: ApiClient(
              baseUrl: 'http://header.fixture',
              apiKey: 'fixtu...ey',
              httpClient: _EmptyHistoryClient(historyGate),
            ),
            testRemotePromptSubmit: remoteSubmit,
            testChatConnectionStatus: status,
            testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
          ),
        ),
      ),
    ),
  );
  await settle(tester);
}

ChatMark _chatMark(WidgetTester tester) =>
    tester.widget<ChatMark>(find.byType(ChatMark));

ShapeMark _shapeMark(WidgetTester tester) => tester.widget<ShapeMark>(
  find.descendant(of: find.byType(ChatMark), matching: find.byType(ShapeMark)),
);

Color _staticFill(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find.descendant(
      of: find.byType(ShapeMark),
      matching: find.byType(DecoratedBox),
    ),
  );
  return (box.decoration as ShapeDecoration).color!;
}

Finder _morphPaints() => find.descendant(
  of: find.byType(ChatMark),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is CustomPaint && widget.painter is ExpressiveMorphPainter,
  ),
);

Finder _fadeTransitions() => find.descendant(
  of: find.byType(ChatMark),
  matching: find.byType(FadeTransition),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'verbose_mode': false}));

  testWidgets('first connect uses the same normal static fill as connected', (
    tester,
  ) async {
    final gate = Completer<void>();
    await _pumpChat(
      tester,
      status: ChatConnectionStatus.connecting,
      historyGate: gate,
    );
    final scheme = Theme.of(tester.element(find.byType(ChatMark))).colorScheme;
    final expected = MarkStyle.forKey('Hermes').colors(scheme).$1;

    expect(_chatMark(tester).colors, isNull);
    expect(_chatMark(tester).motion, isNull);
    expect(_staticFill(tester), expected);
    expect(_morphPaints(), findsNothing);

    gate.complete();
    await _pumpChat(tester, historyGate: gate);
    expect(_chatMark(tester).colors, isNull);
    expect(_chatMark(tester).motion, isNull);
    expect(_staticFill(tester), expected);
    expect(_morphPaints(), findsNothing);
  });

  for (final reducedMotion in [false, true]) {
    testWidgets(
      'reconnecting uses warning fill and ${reducedMotion ? 'pulse' : 'morph'}',
      (tester) async {
        await _pumpChat(
          tester,
          status: ChatConnectionStatus.reconnecting,
          disableAnimations: reducedMotion,
        );

        final context = tester.element(find.byType(ChatMark));
        final scheme = Theme.of(context).colorScheme;
        final tokens = HermesTokens.of(context);
        expect(_chatMark(tester).colors, (tokens.warning, scheme.surface));
        expect(
          _chatMark(tester).motion,
          reducedMotion ? MarkMotion.pulse : MarkMotion.morph,
        );
        expect(_shapeMark(tester).colors, (tokens.warning, scheme.surface));
        if (reducedMotion) {
          expect(_fadeTransitions(), findsOneWidget);
          expect(_morphPaints(), findsNothing);
        } else {
          expect(_morphPaints(), findsOneWidget);
          expect(_fadeTransitions(), findsNothing);
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await settle(tester);
      },
    );
  }

  testWidgets('disconnected wins over a streaming turn and paints on-error', (
    tester,
  ) async {
    final submission = Completer<void>();
    await _pumpChat(
      tester,
      remoteSubmit:
          ({
            required sessionId,
            required text,
            required onEvent,
            required onSent,
          }) {
            onSent();
            return submission.future;
          },
    );
    await tester.enterText(find.byType(TextField), 'Keep running');
    await tester.tap(find.byTooltip('Send'));
    await settle(tester, maxFrames: 3);
    await _pumpChat(
      tester,
      status: ChatConnectionStatus.offline,
      remoteSubmit:
          ({
            required sessionId,
            required text,
            required onEvent,
            required onSent,
          }) {
            onSent();
            return submission.future;
          },
    );

    final context = tester.element(find.byType(ChatMark));
    final scheme = Theme.of(context).colorScheme;
    expect(_chatMark(tester).busy, isTrue);
    expect(_chatMark(tester).colors, (scheme.error, scheme.onError));
    expect(_chatMark(tester).motion, MarkMotion.none);
    expect(_staticFill(tester), scheme.error);
    expect(tester.widget<Text>(find.text('H')).style?.color, scheme.onError);
    expect(_morphPaints(), findsNothing);
    expect(_fadeTransitions(), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await settle(tester);
  });

  testWidgets('a list ChatMark keeps its normal colours', (tester) async {
    final theme = hermesTheme(Brightness.light);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const ChatMark(
          sessionId: 'header-session',
          title: 'Header chat',
          letterStyle: MarkStyle.unassigned,
        ),
      ),
    );
    expect(_chatMark(tester).colors, isNull);
    expect(_chatMark(tester).motion, isNull);
    expect(
      _staticFill(tester),
      MarkStyle.unassigned.colors(theme.colorScheme).$1,
    );
  });
}

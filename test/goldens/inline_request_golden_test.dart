// Inline question and secret cards (hmy-v3iy): pending and settled, in the
// approval card's shell. Reviewed against the approved 2026-12-03 mock
// (Question, Secret and Thread boards), and the thread card's inline
// reply, pending and replied.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_clarify.dart';
import 'package:hermes_android/core/models/gateway_sensitive_prompt.dart';
import 'package:hermes_android/core/models/inline_request.dart';
import 'package:hermes_android/core/widgets/gateway_clarify_card.dart';
import 'package:hermes_android/core/services/agent_credential_service.dart';
import 'package:hermes_android/core/services/agent_threads_controller.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/widgets/agent_credential_card.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/widgets/gateway_secret_card.dart';
import 'package:hermes_android/core/widgets/thread_cards.dart';

import 'golden_harness.dart';

final _question = GatewayClarifyRequest.fromEventData({
  'request_id': 'clarify-golden',
  'question':
      'Which Google account should I sign in with for the Antigravity login?',
  'choices': [
    'Your Google AI Pro account (Recommended)',
    'Another account, I’ll tell you which',
    'Help me find my Google accounts',
  ],
})!;

final _secret = GatewaySensitivePromptRequest.fromEventData(
  kind: GatewaySensitivePromptKind.secret,
  data: {
    'request_id': 'secret-golden',
    'env_var': 'FASTMAIL_API_TOKEN',
    'prompt': 'Fastmail rejects the connection with 401: no token is set.',
  },
)!;

/// A local wall-clock time, so "by you · 7:05 PM" renders the same in every
/// time zone.
final _decidedAt = DateTime(2026, 12, 3, 19, 5);

Widget _screen(Widget card) => Scaffold(
  body: SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: Padding(padding: const EdgeInsets.only(top: 24), child: card),
    ),
  ),
);

class _MemStore implements CredentialStore {
  final Map<String, String> values = {};

  @override
  String? readCached(String key) => values[key];

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// Thread cards live in the chat's list, where their height is unbounded.
Widget _listScreen(Widget card) => Scaffold(
  body: SafeArea(
    child: ListView(padding: const EdgeInsets.only(top: 24), children: [card]),
  ),
);

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('question card pending ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _screen(
          GatewayClarifyCard(
            request: _question,
            phase: InlineRequestPhase.live,
            onRespond: (_) {},
          ),
        ),
        variant: variant,
      );
      await tester.tap(find.byKey(GatewayClarifyCard.choiceKey(0)));
      await tester.pumpAndSettle();
      await matchGolden(
        tester,
        'screens/question_card_pending_${variant.name}.png',
      );
    });

    testWidgets('secret card pending ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _screen(
          GatewaySecretCard(
            request: _secret,
            phase: InlineRequestPhase.live,
            onSubmit: (_) {},
            onSkip: () {},
          ),
        ),
        variant: variant,
      );
      await matchGolden(
        tester,
        'screens/secret_card_pending_${variant.name}.png',
      );
    });
  }

  final lightDark = goldenMatrix.where(
    (variant) => variant.name == 'light_blue' || variant.name == 'dark_blue',
  );
  for (final variant in lightDark) {
    testWidgets('question card answered ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _screen(
          GatewayClarifyCard(
            request: _question,
            phase: InlineRequestPhase.answered,
            answer: 'Your Google AI Pro account',
            decidedAt: _decidedAt,
            onRespond: (_) {},
          ),
        ),
        variant: variant,
      );
      await matchGolden(
        tester,
        'screens/question_card_answered_${variant.name}.png',
      );
    });

    testWidgets('question card skipped ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _screen(
          GatewayClarifyCard(
            request: _question,
            phase: InlineRequestPhase.skipped,
            decidedAt: _decidedAt,
            onRespond: (_) {},
          ),
        ),
        variant: variant,
      );
      await matchGolden(
        tester,
        'screens/question_card_skipped_${variant.name}.png',
      );
    });

    testWidgets('secret card saved ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _screen(
          GatewaySecretCard(
            request: _secret,
            phase: InlineRequestPhase.answered,
            decidedAt: _decidedAt,
            onSubmit: (_) {},
            onSkip: () {},
          ),
        ),
        variant: variant,
      );
      await matchGolden(
        tester,
        'screens/secret_card_saved_${variant.name}.png',
      );
    });
  }

  const threadQuestion = ThreadMessageAnnotation(
    messageId: 'm1',
    kind: ThreadMessageKind.question,
    subagentId: 'flights',
    goal: 'Flights',
    questionId: 'q1',
    text:
        'Two options for Friday: 6:40 am nonstop (\$312) or 11:15 am with a '
        'stop (\$248). Which should I hold?',
  );
  for (final variant in lightDark) {
    testWidgets('thread question inline reply ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _listScreen(
          ThreadMessageCard(
            message: threadQuestion,
            question: const ThreadQuestionRecord(
              subagentId: 'flights',
              state: ThreadQuestionState.pending,
            ),
            onReply: (_) {},
            onLetCoordinatorDecide: () {},
            onOpenThread: () {},
          ),
        ),
        variant: variant,
      );
      await matchGolden(
        tester,
        'threads/thread_question_inline_reply_${variant.name}.png',
      );
    });

    testWidgets('thread question replied ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _listScreen(
          ThreadMessageCard(
            message: threadQuestion,
            question: ThreadQuestionRecord(
              subagentId: 'flights',
              state: ThreadQuestionState.answered,
              answer: "Hold the nonstop, I'd rather be there by noon.",
              answeredBy: ThreadAnsweredBy.user,
              answeredAt: _decidedAt,
            ),
            onOpenThread: () {},
          ),
        ),
        variant: variant,
      );
      await matchGolden(
        tester,
        'threads/thread_question_replied_${variant.name}.png',
      );
    });
  }

  for (final variant in lightDark) {
    testWidgets('sudo password save form inline ${variant.name}', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final service = AgentCredentialService(
        store: _MemStore(),
        preferences: preferences,
      );
      await pumpGolden(
        tester,
        _listScreen(
          AgentCredentialCard(
            connection: SavedConnection(
              id: 'c1',
              label: 'Mac Studio',
              host: 'fixture.invalid',
              port: 8642,
              apiKey: 'k',
            ),
            serviceFactory: () async => service,
          ),
        ),
        variant: variant,
      );
      await tester.tap(find.text('Save SUDO password'));
      await tester.pumpAndSettle();
      await matchGolden(
        tester,
        'screens/sudo_password_save_inline_${variant.name}.png',
      );
    });
  }
}

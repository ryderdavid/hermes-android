import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_clarify.dart';
import 'package:hermes_android/core/models/inline_request.dart';
import 'package:hermes_android/core/widgets/gateway_clarify_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

void main() {
  group('GatewayClarifyRequest', () {
    test(
      'parses the official question and normalizes choices like Desktop',
      () {
        final request = GatewayClarifyRequest.fromEventData({
          'request_id': 'clarify-123',
          'question': 'Which interface?',
          'choices': [
            'Compact',
            '',
            42,
            'two\nlines',
            'Detailed',
            List.filled(201, 'x').join(),
          ],
        });

        expect(request, isNotNull);
        expect(request!.requestId, 'clarify-123');
        expect(request.question, 'Which interface?');
        expect(request.choices, ['Compact', 'Detailed']);
        expect(request.multiSelect, isFalse);
      },
    );

    test('honors multi_select only when usable choices exist', () {
      final multiple = GatewayClarifyRequest.fromEventData({
        'request_id': 'clarify-multi',
        'question': 'Choose several',
        'choices': ['Compact', 'Detailed'],
        'multi_select': true,
      });
      final freeText = GatewayClarifyRequest.fromEventData({
        'request_id': 'clarify-free',
        'question': 'Describe it',
        'multi_select': true,
      });

      expect(multiple!.multiSelect, isTrue);
      expect(freeText!.multiSelect, isFalse);
    });

    test('ignores a request without request_id', () {
      expect(
        GatewayClarifyRequest.fromEventData({
          'question': 'Missing correlation ID',
        }),
        isNull,
      );
    });

    test('expands a batch questions[] payload into per-question prompts', () {
      final requests = GatewayClarifyRequest.fromEventDataList({
        'request_id': 'clarify-batch-1',
        'questions': [
          {
            'qid': 'q1',
            'question': 'Which interface?',
            'choices': ['Compact', 'Detailed'],
            'multi_select': false,
          },
          {
            'qid': 'q2',
            'question': 'Which features matter?',
            'choices': ['Voice', 'Notifications'],
            'multi_select': true,
          },
        ],
      });

      expect(requests, hasLength(2));
      expect(requests[0].requestId, 'clarify-batch-1');
      expect(requests[0].questionId, 'q1');
      expect(requests[0].question, 'Which interface?');
      expect(requests[0].choices, ['Compact', 'Detailed']);
      expect(requests[0].multiSelect, isFalse);
      expect(requests[0].identityKey, 'clarify-batch-1::q1');
      expect(requests[1].questionId, 'q2');
      expect(requests[1].multiSelect, isTrue);
      expect(requests[1].identityKey, 'clarify-batch-1::q2');
    });

    test('maps a single-question batch onto the legacy prompt shape', () {
      final requests = GatewayClarifyRequest.fromEventDataList({
        'request_id': 'clarify-batch-1',
        'questions': [
          {
            'qid': 'q1',
            'question': 'Which product?',
            'choices': ['A', 'B', 'C'],
            'multi_select': false,
          },
        ],
      });

      expect(requests, hasLength(1));
      expect(requests.single.questionId, 'q1');
      expect(requests.single.question, 'Which product?');
      expect(requests.single.choices, ['A', 'B', 'C']);
    });

    test('falls back to the flat payload when questions is absent', () {
      final requests = GatewayClarifyRequest.fromEventDataList({
        'request_id': 'clarify-flat-1',
        'question': 'Which interface?',
        'choices': ['Compact', 'Detailed'],
      });

      expect(requests, hasLength(1));
      expect(requests.single.questionId, isNull);
      expect(requests.single.identityKey, 'clarify-flat-1');
      expect(requests.single.question, 'Which interface?');
    });

    test('drops batch questions without a usable qid', () {
      final requests = GatewayClarifyRequest.fromEventDataList({
        'request_id': 'clarify-batch-2',
        'questions': [
          {
            'qid': '  ',
            'question': 'Unanswerable',
            'choices': ['X'],
          },
          {
            'qid': 'q2',
            'question': 'Answerable',
            'choices': ['Y'],
          },
        ],
      });

      expect(requests, hasLength(1));
      expect(requests.single.questionId, 'q2');
    });

    test('returns nothing for an empty questions list', () {
      expect(
        GatewayClarifyRequest.fromEventDataList({
          'request_id': 'clarify-batch-3',
          'questions': <Object>[],
        }),
        isEmpty,
      );
    });
  });

  group('recommended choice', () {
    test('a choice ending in (Recommended) is marked and shown plain', () {
      final requests = GatewayClarifyRequest.fromEventDataList({
        'request_id': 'r',
        'questions': [
          {
            'qid': 'q1',
            'question': 'Which account?',
            'choices': ['Work', 'Personal (Recommended)', 'Other'],
          },
        ],
      });
      expect(requests.single.choices, ['Work', 'Personal', 'Other']);
      expect(requests.single.recommendedIndex, 1);
    });

    test('a recommended field names the choice by index or text', () {
      expect(
        GatewayClarifyRequest.fromEventData({
          'request_id': 'r',
          'question': 'Q',
          'choices': ['A', 'B'],
          'recommended': 0,
        })!.recommendedIndex,
        0,
      );
      expect(
        GatewayClarifyRequest.fromEventData({
          'request_id': 'r',
          'question': 'Q',
          'choices': ['A', 'B'],
          'recommended': 'B',
        })!.recommendedIndex,
        1,
      );
      expect(
        GatewayClarifyRequest.fromEventData({
          'request_id': 'r',
          'question': 'Q',
          'choices': ['A', 'B'],
        })!.recommendedIndex,
        isNull,
      );
    });
  });

  group('GatewayClarifyCard', () {
    Widget host(Widget card) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: ListView(children: [card])),
    );

    testWidgets('stages a choice and sends it only after Continue', (
      tester,
    ) async {
      String? sentAnswer;
      await tester.pumpWidget(
        host(
          GatewayClarifyCard(
            request: GatewayClarifyRequest.fromEventData({
              'request_id': 'clarify-123',
              'question': 'Which interface?',
              'choices': ['Compact', 'Balanced'],
            })!,
            phase: InlineRequestPhase.live,
            onRespond: (answer) => sentAnswer = answer,
          ),
        ),
      );

      expect(find.byType(AlertDialog), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('clarify-continue')))
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const Key('clarify-choice-1')));
      await tester.pump();
      expect(sentAnswer, isNull);

      await tester.tap(find.byKey(const Key('clarify-continue')));
      await tester.pump();
      expect(sentAnswer, 'Balanced');
    });

    testWidgets('typing an Other answer enables Continue and replaces the '
        'choice', (tester) async {
      String? sentAnswer;
      await tester.pumpWidget(
        host(
          GatewayClarifyCard(
            request: GatewayClarifyRequest.fromEventData({
              'request_id': 'clarify-123',
              'question': 'Which interface?',
              'choices': ['Compact', 'Balanced'],
            })!,
            phase: InlineRequestPhase.live,
            onRespond: (answer) => sentAnswer = answer,
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('clarify-choice-0')));
      await tester.enterText(
        find.byKey(const Key('clarify-other-field')),
        'Something else',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('clarify-continue')));
      expect(sentAnswer, 'Something else');
    });

    testWidgets('combines multiple choices in source order with Other', (
      tester,
    ) async {
      String? sentAnswer;
      await tester.pumpWidget(
        host(
          GatewayClarifyCard(
            request: GatewayClarifyRequest.fromEventData({
              'request_id': 'clarify-multi',
              'question': 'Choose several',
              'choices': ['Compact', 'Balanced', 'Detailed'],
              'multi_select': true,
            })!,
            phase: InlineRequestPhase.live,
            onRespond: (answer) => sentAnswer = answer,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('clarify-choice-2')));
      await tester.tap(find.byKey(const Key('clarify-choice-0')));
      await tester.enterText(
        find.byKey(const Key('clarify-other-field')),
        'Large text',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('clarify-continue')));
      await tester.pump();

      expect(sentAnswer, 'Compact, Detailed, Large text');
    });

    testWidgets('Skip sends the official empty answer', (tester) async {
      String? sentAnswer;
      await tester.pumpWidget(
        host(
          GatewayClarifyCard(
            request: GatewayClarifyRequest.fromEventData({
              'request_id': 'clarify-free',
              'question': 'Describe the desired interface',
            })!,
            phase: InlineRequestPhase.live,
            onRespond: (answer) => sentAnswer = answer,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('clarify-skip')));
      await tester.pump();
      expect(sentAnswer, '');
    });

    testWidgets('marks the suggested choice', (tester) async {
      await tester.pumpWidget(
        host(
          GatewayClarifyCard(
            request: GatewayClarifyRequest.fromEventData({
              'request_id': 'r',
              'question': 'Which account?',
              'choices': ['Work (Recommended)', 'Personal'],
            })!,
            phase: InlineRequestPhase.live,
            onRespond: (_) {},
          ),
        ),
      );
      expect(find.text('Hermes is asking'), findsOneWidget);
      expect(find.text('Suggested'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('clarify-choice-0')),
          matching: find.byKey(GatewayClarifyCard.suggestedKey),
        ),
        findsOneWidget,
      );
      expect(find.text('Work'), findsOneWidget);
    });

    testWidgets('a sending card offers nothing and sends nothing more', (
      tester,
    ) async {
      final sent = <String>[];
      await tester.pumpWidget(
        host(
          GatewayClarifyCard(
            request: GatewayClarifyRequest.fromEventData({
              'request_id': 'r',
              'question': 'Q?',
              'choices': ['A'],
            })!,
            phase: InlineRequestPhase.sending,
            onRespond: sent.add,
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('clarify-choice-0')));
      await tester.tap(find.byKey(const Key('clarify-skip')));
      await tester.pump();
      expect(sent, isEmpty);
    });

    testWidgets('shows the error the screen reports, inside the card', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          GatewayClarifyCard(
            request: GatewayClarifyRequest.fromEventData({
              'request_id': 'clarify-error',
              'question': 'What should Hermes do?',
            })!,
            phase: InlineRequestPhase.live,
            error: 'Hermes could not accept the answer.',
            onRespond: (_) {},
          ),
        ),
      );
      expect(find.byKey(const Key('clarify-error')), findsOneWidget);
      expect(find.byKey(const Key('clarify-question')), findsOneWidget);
    });

    testWidgets('settled: the card stays, outlined, with the answer and '
        'by you', (tester) async {
      await tester.pumpWidget(
        host(
          GatewayClarifyCard(
            request: GatewayClarifyRequest.fromEventData({
              'request_id': 'r',
              'question': 'Which account?',
              'choices': ['Work', 'Personal'],
            })!,
            phase: InlineRequestPhase.answered,
            answer: 'Personal',
            decidedAt: DateTime(2026, 12, 3, 19, 5),
            onRespond: (_) {},
          ),
        ),
      );
      expect(find.text('Which account?'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(GatewayClarifyCard.outcomeKey),
          matching: find.text('Personal'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(GatewayClarifyCard.decidedByKey), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(GatewayClarifyCard.decidedByKey)).data,
        startsWith('by you · '),
      );
      expect(find.byKey(const Key('clarify-continue')), findsNothing);
      expect(find.byKey(const Key('clarify-other-field')), findsNothing);
      final surface = tester.widget<DecoratedBox>(
        find.byKey(GatewayClarifyCard.surfaceKey),
      );
      expect((surface.decoration as ShapeDecoration).color, isNull);
    });

    testWidgets('settled by Skip says Skipped', (tester) async {
      await tester.pumpWidget(
        host(
          GatewayClarifyCard(
            request: GatewayClarifyRequest.fromEventData({
              'request_id': 'r',
              'question': 'Q?',
            })!,
            phase: InlineRequestPhase.skipped,
            decidedAt: DateTime(2026, 12, 3, 19, 5),
            onRespond: (_) {},
          ),
        ),
      );
      expect(find.text('Skipped'), findsOneWidget);
      expect(find.byKey(GatewayClarifyCard.decidedByKey), findsOneWidget);
    });
  });
}

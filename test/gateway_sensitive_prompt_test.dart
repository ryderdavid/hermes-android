import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_sensitive_prompt.dart';
import 'package:hermes_android/core/models/inline_request.dart';
import 'package:hermes_android/core/widgets/gateway_secret_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

void main() {
  group('GatewaySensitivePromptRequest', () {
    test('parses an official sudo request', () {
      final request = GatewaySensitivePromptRequest.fromEventData(
        kind: GatewaySensitivePromptKind.sudo,
        data: {'request_id': 'sudo-123'},
      );

      expect(request, isNotNull);
      expect(request!.requestId, 'sudo-123');
      expect(request.kind, GatewaySensitivePromptKind.sudo);
      expect(request.fieldLabel, 'Sudo password');
    });

    test('parses the secret label and prompt without retaining a value', () {
      final request = GatewaySensitivePromptRequest.fromEventData(
        kind: GatewaySensitivePromptKind.secret,
        data: {
          'request_id': 'secret-123',
          'env_var': 'FIXTURE_API_TOKEN',
          'prompt': 'Enter a synthetic token',
        },
      );

      expect(request, isNotNull);
      expect(request!.title, 'FIXTURE_API_TOKEN');
      expect(request.description, 'Enter a synthetic token');
    });

    test('ignores a request without request_id', () {
      expect(
        GatewaySensitivePromptRequest.fromEventData(
          kind: GatewaySensitivePromptKind.secret,
          data: {'env_var': 'MISSING_ID'},
        ),
        isNull,
      );
    });
  });

  group('GatewaySecretCard', () {
    Widget host(Widget card) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: ListView(children: [card])),
    );

    GatewaySensitivePromptRequest secret() =>
        GatewaySensitivePromptRequest.fromEventData(
          kind: GatewaySensitivePromptKind.secret,
          data: {'request_id': 'secret-123', 'env_var': 'FIXTURE_API_TOKEN'},
        )!;

    testWidgets('obscures input, shows it on request, and hands over a '
        'non-empty secret once, clearing the field', (tester) async {
      final sent = <String>[];
      await tester.pumpWidget(
        host(
          GatewaySecretCard(
            request: secret(),
            phase: InlineRequestPhase.live,
            onSubmit: sent.add,
            onSkip: () {},
          ),
        ),
      );

      expect(find.text('Hermes needs a secret'), findsOneWidget);
      TextField field() => tester.widget<TextField>(
        find.byKey(const Key('sensitive-prompt-field')),
      );
      expect(field().obscureText, isTrue);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('sensitive-prompt-send')),
            )
            .onPressed,
        isNull,
      );

      await tester.enterText(
        find.byKey(const Key('sensitive-prompt-field')),
        'synthetic-secret',
      );
      await tester.pump();
      await tester.tap(find.byKey(GatewaySecretCard.visibilityKey));
      await tester.pump();
      expect(field().obscureText, isFalse);

      await tester.tap(find.byKey(const Key('sensitive-prompt-send')));
      await tester.pump();

      expect(sent, ['synthetic-secret']);
      expect(field().controller!.text, isEmpty);
      // Masked again for whatever is typed next.
      expect(field().obscureText, isTrue);
    });

    testWidgets('Skip sends nothing typed', (tester) async {
      var skipped = 0;
      final sent = <String>[];
      await tester.pumpWidget(
        host(
          GatewaySecretCard(
            request: GatewaySensitivePromptRequest.fromEventData(
              kind: GatewaySensitivePromptKind.sudo,
              data: {'request_id': 'sudo-123'},
            )!,
            phase: InlineRequestPhase.live,
            onSubmit: sent.add,
            onSkip: () => skipped++,
          ),
        ),
      );
      await tester.enterText(
        find.byKey(const Key('sensitive-prompt-field')),
        'typed-then-skipped',
      );
      await tester.tap(find.byKey(const Key('sensitive-prompt-cancel')));
      await tester.pump();
      expect(skipped, 1);
      expect(sent, isEmpty);
      expect(find.text('typed-then-skipped'), findsNothing);
    });

    testWidgets('shows a generic error without exposing the entered value', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          GatewaySecretCard(
            request: secret(),
            phase: InlineRequestPhase.live,
            error: 'Hermes did not accept the response. Please try again.',
            onSubmit: (_) {},
            onSkip: () {},
          ),
        ),
      );
      expect(find.byKey(const Key('sensitive-prompt-error')), findsOneWidget);
    });

    testWidgets('settled: "Saved, hidden" and the time, never a field', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          GatewaySecretCard(
            request: secret(),
            phase: InlineRequestPhase.answered,
            decidedAt: DateTime(2026, 12, 3, 19, 12),
            onSubmit: (_) {},
            onSkip: () {},
          ),
        ),
      );
      expect(find.text('Saved, hidden'), findsOneWidget);
      expect(find.byKey(GatewaySecretCard.decidedByKey), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(EditableText), findsNothing);
    });

    testWidgets('a sudo password settles as "Sent, hidden"', (tester) async {
      await tester.pumpWidget(
        host(
          GatewaySecretCard(
            request: GatewaySensitivePromptRequest.fromEventData(
              kind: GatewaySensitivePromptKind.sudo,
              data: {'request_id': 'sudo-123'},
            )!,
            phase: InlineRequestPhase.answered,
            decidedAt: DateTime(2026, 12, 3, 19, 12),
            onSubmit: (_) {},
            onSkip: () {},
          ),
        ),
      );
      expect(find.text('Sent, hidden'), findsOneWidget);
    });
  });
}

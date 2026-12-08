// Chat error rows and route notes for the Gemini routes (openspec
// gemini-chat-routes task 6.4, GR11, GR15, GR4).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_insight.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';
import 'package:hermes_android/core/widgets/route_error_row.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// `message.complete`'s error_surface for a route A failure, as
/// agent/error_surface.py builds it from antigravity_failures.route_error.
const _notSignedIn = {
  'layer': 'provider',
  'code': 'antigravity_not_signed_in',
  'retryable': true,
  'provider': 'antigravity',
  'model': 'gemini-4-neon',
  'message':
      'Antigravity is not signed in. Run `agy` once on the Mac to sign in.',
  'actions': ['retry', 'change_model'],
};

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: hermesTheme(Brightness.light),
    home: Scaffold(body: child),
  ),
);

void main() {
  group('RouteErrorSurface.tryParse', () {
    test('a route row with message and actions', () {
      final error = RouteErrorSurface.tryParse(_notSignedIn)!;
      expect(error.code, 'antigravity_not_signed_in');
      expect(error.offersRetry, isTrue);
      expect(error.offersChangeModel, isTrue);
      expect(
        RouteErrorSurface.tryParse(error.toJson())!.message,
        error.message,
      );
    });

    test('an ordinary error surface is not a route row', () {
      expect(
        RouteErrorSurface.tryParse({
          'layer': 'provider',
          'code': 'rate_limit',
          'retryable': true,
        }),
        isNull,
      );
      expect(RouteErrorSurface.tryParse(null), isNull);
      expect(
        RouteErrorSurface.tryParse({
          'message': 'x',
          'actions': ['unknown'],
        }),
        isNull,
      );
    });

    test('the row replaces a reply that is only the error copy', () {
      final error = RouteErrorSurface.tryParse(_notSignedIn)!;
      expect(error.coversReply(''), isTrue);
      expect(error.coversReply('${error.message}\nDetails: -32000'), isTrue);
      expect(error.coversReply('Here is half an answer'), isFalse);
    });
  });

  testWidgets('Retry and Change model call back', (tester) async {
    var retried = 0;
    var changed = 0;
    await _pump(
      tester,
      RouteErrorRow(
        error: RouteErrorSurface.tryParse(_notSignedIn)!,
        onRetry: () => retried++,
        onChangeModel: () => changed++,
      ),
    );
    expect(
      find.text(
        'Antigravity is not signed in. Run `agy` once on the Mac to sign in.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(RouteErrorRow.retryKey));
    await tester.tap(find.byKey(RouteErrorRow.changeModelKey));
    expect((retried, changed), (1, 1));
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Change model'), findsOneWidget);
  });

  testWidgets('buttons meet the 48 dp target', (tester) async {
    await _pump(
      tester,
      RouteErrorRow(
        error: RouteErrorSurface.tryParse(_notSignedIn)!,
        onRetry: () {},
        onChangeModel: () {},
      ),
    );
    for (final key in [RouteErrorRow.retryKey, RouteErrorRow.changeModelKey]) {
      expect(tester.getSize(find.byKey(key)).height, greaterThanOrEqualTo(48));
    }
  });

  group('route notes', () {
    test('fresh session and budget notices become route notes', () {
      for (final text in [
        "Antigravity started a fresh session and was given this chat's recent messages.",
        r'Gemini API budget: $32.00 of $40.00 used this month (estimate).',
        'Gemini API budget reached; this chat now uses gemini-4-neon',
      ]) {
        final notice = GatewayNotice.fromGatewayEvent('status.update', {
          'kind': 'warn',
          'text': text,
        });
        expect(notice?.kind, GatewayNoticeKind.route, reason: text);
        expect(notice!.text, text);
        // Saved and restored with the chat's other notices.
        expect(GatewayNotice.fromJson(notice.toJson())?.kind, notice.kind);
      }
    });

    test('other status lines stay transient', () {
      expect(
        GatewayNotice.fromGatewayEvent('status.update', {
          'kind': 'status',
          'text': 'Thinking…',
        }),
        isNull,
      );
    });

    testWidgets('a route note is one line with no title', (tester) async {
      const note = GatewayNotice(
        kind: GatewayNoticeKind.route,
        text:
            "Antigravity started a fresh session and was given this chat's recent messages.",
      );
      await _pump(tester, ActivityRow.notice(notice: note));
      expect(
        find.textContaining('Antigravity started a fresh session'),
        findsOneWidget,
      );
      expect(find.textContaining(' — '), findsNothing);
      expect(find.byIcon(HermesIcons.altRoute), findsOneWidget);
    });
  });
}

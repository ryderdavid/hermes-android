import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/services/mcp_phone_oauth.dart';
import 'package:hermes_android/core/widgets/mcp_sign_in_dialog.dart';

class _Flow extends Fake implements McpPhoneOAuth {
  final outcome = Completer<McpSignInResult>();
  String? started;
  bool cancelled = false;
  @override
  Future<McpSignInResult> run(String name) {
    started = name;
    return outcome.future;
  }

  @override
  void cancel() {
    cancelled = true;
    if (!outcome.isCompleted) outcome.complete(McpSignInResult.cancelled);
  }
}

void main() {
  Future<_Flow> start(WidgetTester t) async {
    final f = _Flow();
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => McpSignInDialog(createAttempt: () => f),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await t.enterText(find.byType(TextField), 'test-server');
    await t.pump();
    await t.tap(find.byType(FilledButton));
    await t.pump();
    expect(f.started, 'test-server');
    expect(find.byType(FilledButton), findsNothing);
    return f;
  }

  testWidgets('starts only by user action and shows gateway-confirmed result', (
    t,
  ) async {
    final f = await start(t);
    f.outcome.complete(McpSignInResult.approved);
    await t.pumpAndSettle();
    expect(find.text('The gateway confirmed sign-in.'), findsOneWidget);
  });
  testWidgets('dismissal cancels in-flight attempt', (t) async {
    final f = await start(t);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(f.cancelled, true);
    expect(find.byType(McpSignInDialog), findsNothing);
  });
  testWidgets('older gateway gives actionable nonsecret feedback', (t) async {
    final f = await start(t);
    f.outcome.complete(McpSignInResult.unsupported);
    await t.pumpAndSettle();
    expect(
      find.text('This gateway or server does not support phone-local OAuth.'),
      findsOneWidget,
    );
    expect(find.byType(FilledButton), findsOneWidget);
  });
}

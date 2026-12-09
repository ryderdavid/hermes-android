// The Gemini page (openspec gemini-chat-routes tasks 6.2 and 6.6,
// gemini-route-settings): both groups and their labels, Antigravity's
// status, the switch without a reference, the key Test, the budget meter at
// 0%, 80% and 100%, the "Use the Gemini API for" switches, and German.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gemini_routes.dart';
import 'package:hermes_android/core/screens/gemini_settings_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/gemini_routes_client.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/route_labels.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fake_gemini_routes.dart';

Future<FakeGeminiRoutesSource> _pump(
  WidgetTester tester,
  Map<String, dynamic> routes, {
  GeminiKeyTestResult? test,
  Locale locale = const Locale('en'),
}) async {
  tester.view.physicalSize = const Size(412, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final source = FakeGeminiRoutesSource(routes, test: test);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: GeminiSettingsScreen(source: source),
    ),
  );
  await tester.pumpAndSettle();
  return source;
}

SwitchListTile _switch(WidgetTester tester, Key key) =>
    tester.widget<SwitchListTile>(find.byKey(key));

Color? _meterColor(WidgetTester tester) => tester
    .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
    .color;

ColorScheme _scheme(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(GeminiSettingsScreen))).colorScheme;

void main() {
  testWidgets('both groups carry their labels as text', (tester) async {
    await _pump(tester, geminiRoutesJson());
    expect(find.text('Antigravity'), findsWidgets);
    expect(find.text('Gemini API'), findsOneWidget);
    expect(find.text('Subscription'), findsOneWidget);
    expect(find.text('Experimental'), findsOneWidget);
    expect(find.text('Metered'), findsOneWidget);
    expect(
      find.textContaining('Paid per call from your Google developer credit'),
      findsOneWidget,
    );
    expect(find.textContaining("Hermes’ estimate"), findsOneWidget);
  });

  group('Antigravity status', () {
    testWidgets('ready', (tester) async {
      await _pump(tester, geminiRoutesJson());
      expect(find.text('Ready'), findsOneWidget);
      expect(find.text('agy 1.5.21'), findsOneWidget);
    });

    testWidgets('not signed in shows the sign-in instruction', (tester) async {
      await _pump(tester, geminiRoutesJson(signedIn: false));
      expect(find.text('Not signed in'), findsOneWidget);
      expect(find.text('Run `agy` once on the Mac to sign in'), findsOneWidget);
    });

    testWidgets('not installed', (tester) async {
      await _pump(tester, geminiRoutesJson(agyFound: false, signedIn: null));
      expect(find.text('Not installed'), findsOneWidget);
      expect(find.text('Install Antigravity CLI on the Mac'), findsOneWidget);
    });

    testWidgets('not yet known', (tester) async {
      await _pump(tester, geminiRoutesJson(signedIn: null));
      expect(find.text('Not checked yet'), findsOneWidget);
    });
  });

  testWidgets('turning on with no reference keeps the switch off', (
    tester,
  ) async {
    final source = await _pump(
      tester,
      geminiRoutesJson(enabled: false, keyRef: ''),
    );
    expect(_switch(tester, GeminiSettingsScreen.apiSwitchKey).value, isFalse);
    await tester.tap(find.byKey(GeminiSettingsScreen.apiSwitchKey));
    await tester.pumpAndSettle();
    expect(source.sets, isEmpty);
    expect(_switch(tester, GeminiSettingsScreen.apiSwitchKey).value, isFalse);
    expect(find.text('Enter the key’s 1Password reference first'), findsOne);
  });

  testWidgets('a pasted key is refused before anything is sent', (
    tester,
  ) async {
    final source = await _pump(
      tester,
      geminiRoutesJson(enabled: false, keyRef: ''),
    );
    await tester.enterText(
      find.byKey(GeminiSettingsScreen.keyRefFieldKey),
      'AIzaSyFAKEFAKEFAKEFAKEFAKEFAKEFAKE00',
    );
    await tester.tap(find.byKey(GeminiSettingsScreen.apiSwitchKey));
    await tester.pumpAndSettle();
    expect(source.sets, isEmpty);
    expect(
      find.text(
        'A reference starts with op://. The key itself is never accepted.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('turning on with a reference sends it with the switch', (
    tester,
  ) async {
    final source = await _pump(
      tester,
      geminiRoutesJson(enabled: false, keyRef: ''),
    );
    await tester.enterText(
      find.byKey(GeminiSettingsScreen.keyRefFieldKey),
      'op://HomeAgentic/item/credential',
    );
    await tester.tap(find.byKey(GeminiSettingsScreen.apiSwitchKey));
    await tester.pumpAndSettle();
    expect(source.sets, [
      {
        'gemini_api': {
          'key_ref': 'op://HomeAgentic/item/credential',
          'enabled': true,
        },
      },
    ]);
    expect(_switch(tester, GeminiSettingsScreen.apiSwitchKey).value, isTrue);
  });

  group('Test', () {
    testWidgets('refused key shows the inline error', (tester) async {
      final source = await _pump(
        tester,
        geminiRoutesJson(),
        test: const GeminiKeyTestResult(
          ok: false,
          state: GeminiKeyState.refused,
          message: 'The Gemini API key from 1Password was refused',
        ),
      );
      await tester.tap(find.byKey(GeminiSettingsScreen.testKey));
      await tester.pumpAndSettle();
      expect(source.tests, 1);
      expect(
        find.text('The Gemini API key from 1Password was refused'),
        findsOneWidget,
      );
    });

    testWidgets('working key says so', (tester) async {
      await _pump(tester, geminiRoutesJson());
      await tester.tap(find.byKey(GeminiSettingsScreen.testKey));
      await tester.pumpAndSettle();
      expect(find.text('Key works'), findsOneWidget);
    });

    testWidgets('Connect unreachable', (tester) async {
      await _pump(
        tester,
        geminiRoutesJson(),
        test: const GeminiKeyTestResult(
          ok: false,
          state: GeminiKeyState.unreachable,
          message: 'Cannot reach 1Password Connect',
        ),
      );
      await tester.tap(find.byKey(GeminiSettingsScreen.testKey));
      await tester.pumpAndSettle();
      expect(find.text('Cannot reach 1Password Connect'), findsOneWidget);
    });
  });

  group('budget meter', () {
    testWidgets('0% in the primary role', (tester) async {
      await _pump(tester, geminiRoutesJson(spent: 0));
      expect(find.text(r'$0.00 of $40.00 this month (estimate)'), findsOne);
      expect(_meterColor(tester), _scheme(tester).primary);
      expect(find.text('Budget reached'), findsNothing);
    });

    testWidgets('80% in the warning role, spoken with the numbers', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, geminiRoutesJson(spent: 32));
      expect(find.text(r'$32.00 of $40.00 this month (estimate)'), findsOne);
      expect(_meterColor(tester), _scheme(tester).tertiary);
      expect(find.text('80% of this month’s budget used'), findsOneWidget);
      expect(
        tester.getSemantics(find.byKey(GeminiBudgetMeter.meterKey)),
        matchesSemantics(
          label:
              r'Gemini API budget, $32.00 of $40.00 used this month (estimate)',
          value: '80%',
        ),
      );
      semantics.dispose();
    });

    testWidgets('100% in the error role with Budget reached', (tester) async {
      await _pump(tester, geminiRoutesJson(spent: 40));
      expect(find.text(r'$40.00 of $40.00 this month (estimate)'), findsOne);
      expect(_meterColor(tester), _scheme(tester).error);
      expect(find.text('Budget reached'), findsOneWidget);
    });

    testWidgets('tokens and calls this month', (tester) async {
      await _pump(tester, geminiRoutesJson());
      expect(find.text('160000 tokens · 42 calls this month'), findsOneWidget);
    });
  });

  group('Use the Gemini API for', () {
    testWidgets('defaults: chats on, delegated and background off', (
      tester,
    ) async {
      await _pump(tester, geminiRoutesJson());
      expect(find.text('Use the Gemini API for'), findsOneWidget);
      expect(
        _switch(tester, GeminiSettingsScreen.allowKey('chat')).value,
        true,
      );
      expect(
        _switch(tester, GeminiSettingsScreen.allowKey('delegation')).value,
        false,
      );
      expect(
        _switch(tester, GeminiSettingsScreen.allowKey('background')).value,
        false,
      );
    });

    testWidgets('disabled while the route is off', (tester) async {
      await _pump(tester, geminiRoutesJson(enabled: false));
      for (final use in ['chat', 'delegation', 'background']) {
        expect(
          _switch(tester, GeminiSettingsScreen.allowKey(use)).onChanged,
          isNull,
          reason: use,
        );
      }
    });

    testWidgets('turning on delegated tasks stores the choice', (tester) async {
      final source = await _pump(tester, geminiRoutesJson());
      await tester.tap(find.byKey(GeminiSettingsScreen.allowKey('delegation')));
      await tester.pumpAndSettle();
      expect(source.sets.single, {
        'gemini_api': {
          'allow': {'delegation': true},
        },
      });
      expect(
        _switch(tester, GeminiSettingsScreen.allowKey('delegation')).value,
        isTrue,
      );
    });
  });

  testWidgets('Stop / Fall back sends the choice', (tester) async {
    final source = await _pump(tester, geminiRoutesJson());
    expect(
      find.text('Fall back moves the chat to gemini-4-neon (antigravity)'),
      findsOneWidget,
    );
    await tester.tap(find.text('Fall back'));
    await tester.pumpAndSettle();
    expect(source.sets.single, {
      'gemini_api': {'at_limit': 'fallback'},
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('meets the tap-target, label and contrast guidelines '
        '(${brightness.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(412, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: hermesTheme(brightness),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: GeminiSettingsScreen(
            source: FakeGeminiRoutesSource(geminiRoutesJson(spent: 32)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }

  testWidgets('the page shows the reference, never a key', (tester) async {
    await _pump(tester, geminiRoutesJson());
    final field = tester.widget<TextField>(
      find.byKey(GeminiSettingsScreen.keyRefFieldKey),
    );
    expect(field.controller!.text, 'op://HomeAgentic/gemini-item/credential');
  });

  testWidgets('German shows no English fallback strings', (tester) async {
    await _pump(
      tester,
      geminiRoutesJson(spent: 32),
      locale: const Locale('de'),
    );
    for (final english in [
      'Subscription',
      'Metered',
      'Experimental',
      'Ready',
      'Use the Gemini API',
      'Use the Gemini API for',
      'Delegated tasks',
      'Background tasks',
      'At the limit',
      'Default model',
    ]) {
      expect(find.text(english), findsNothing, reason: english);
    }
    expect(find.text('Abo'), findsOneWidget);
    expect(find.text('Nach Verbrauch'), findsOneWidget);
  });

  group('DashboardGeminiRoutesSource', () {
    DashboardClient client(MockClient http) =>
        DashboardClient(host: 'gateway.test', proxied: true, httpClient: http);

    test('reads, writes and tests through /api/gemini', () async {
      final calls = <String>[];
      final source = DashboardGeminiRoutesSource(
        client(
          MockClient((request) async {
            calls.add('${request.method} ${request.url.path}');
            if (request.url.path == '/api/gemini/key/test') {
              return http.Response(
                jsonEncode({
                  'ok': true,
                  'state': 'works',
                  'message': 'Key works',
                }),
                200,
              );
            }
            if (request.method == 'PUT') {
              expect(jsonDecode(request.body), {
                'gemini_api': {'enabled': false},
              });
            }
            return http.Response(jsonEncode(geminiRoutesJson()), 200);
          }),
        ),
      );
      final routes = await source.getRoutes();
      expect(routes.geminiApi.labels, [RouteLabel.metered]);
      expect(routes.geminiApi.budget!.spentUsd, 12);
      await source.setRoutes({
        'gemini_api': {'enabled': false},
      });
      expect((await source.testKey()).ok, isTrue);
      expect(calls, [
        'GET /api/gemini/routes',
        'PUT /api/gemini/routes',
        'POST /api/gemini/key/test',
      ]);
    });

    test('a refused change carries the gateway reason', () async {
      final source = DashboardGeminiRoutesSource(
        client(
          MockClient(
            (request) async => http.Response(
              jsonEncode({
                'detail':
                    "Link the Gemini API key's 1Password reference in Settings",
              }),
              400,
            ),
          ),
        ),
      );
      await expectLater(
        source.setRoutes({
          'gemini_api': {'enabled': true},
        }),
        throwsA(
          isA<GeminiRoutesError>().having(
            (e) => e.message,
            'message',
            "Link the Gemini API key's 1Password reference in Settings",
          ),
        ),
      );
    });
  });

  test('isOnePasswordReference', () {
    expect(isOnePasswordReference('op://vault/item/field'), isTrue);
    expect(isOnePasswordReference('op://vault/item/section/field'), isTrue);
    expect(isOnePasswordReference('op://vault/item'), isFalse);
    expect(isOnePasswordReference('AIzaSyFAKE'), isFalse);
    expect(isOnePasswordReference(''), isFalse);
  });
}

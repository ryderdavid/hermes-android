import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/screens/cron_screen.dart';
import 'package:hermes_android/core/screens/workspace_screen.dart';
import 'package:hermes_android/core/screens/settings_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';
import 'package:hermes_android/core/widgets/turn_fold.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:hermes_android/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/composer_harness.dart';
import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/catalog_payloads.dart';
import 'support/fake_voice_composer_adapter.dart';
import 'support/fixture_gateway.dart';

/// Android accessibility guidelines checked on real screens, in light and
/// dark, for the fallback blue scheme and Hermes gold.
final _schemes = <String, ThemeData>{
  for (final brightness in Brightness.values)
    for (final (name, seed) in [
      ('blue', HermesSeeds.fallback),
      ('gold', HermesSeeds.hermesGold),
    ])
      '${brightness.name} $name': hermesTheme(
        brightness,
        colorScheme: hermesColorScheme(brightness, seed: seed),
      ),
};

final _fixture = SavedConnection(
  id: 'fixture',
  label: 'Miniserver',
  host: 'fixture.example',
  port: 8642,
  apiKey: 'fixture-key',
);

final _offline = SavedConnection(
  id: 'offline-dashboard',
  label: 'Offline dashboard',
  host: '127.0.0.1',
  port: 8642,
  dashboardPortOverride: 1,
  apiKey: 'test-only',
);

Future<void> _expectGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

Future<void> _pump(WidgetTester tester, ThemeData theme, Widget home) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: theme,
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/image_picker'),
          (_) async => null,
        );
  });

  for (final MapEntry(key: name, value: theme) in _schemes.entries) {
    testWidgets('composer meets Android guidelines ($name)', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        theme,
        ComposerScaffold(host: ComposerHost(text: 'Hello Hermes')),
      );
      await _expectGuidelines(tester);
      handle.dispose();
    });

    testWidgets('error state meets Android guidelines ($name)', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, theme, CronScreen(connection: _offline));
      await _expectGuidelines(tester);
      handle.dispose();
    });
  }

  for (final MapEntry(key: name, value: theme) in _schemes.entries) {
    testWidgets('activity rows meet Android guidelines ($name)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      GatewayToolActivity tool(GatewayToolActivityPhase phase) =>
          GatewayToolActivity(
            name: 'terminal',
            phase: phase,
            summary: 'checking the current window state',
          );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: theme,
          home: Scaffold(
            body: ListView(
              children: [
                TurnFoldLine(
                  duration: const Duration(minutes: 2, seconds: 24),
                  stepCount: 5,
                  failureCount: 1,
                  unfolded: true,
                  onTap: () {},
                ),
                ActivityRow.group(
                  first: tool(GatewayToolActivityPhase.completed),
                  count: 2,
                  onTap: () {},
                ),
                ActivityRow.reasoning(
                  headline: 'Checking the service binding',
                  onTap: () {},
                ),
                ActivityRow.tool(
                  activity: tool(GatewayToolActivityPhase.completed),
                  onTap: () {},
                ),
                ActivityRow.tool(
                  activity: tool(GatewayToolActivityPhase.failed),
                  onTap: () {},
                ),
                ActivityRow.tool(
                  activity: tool(GatewayToolActivityPhase.running),
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      );
      // The running row spins, so the tree never settles.
      await tester.pump(const Duration(milliseconds: 300));
      await _expectGuidelines(tester);
      handle.dispose();
    });
  }

  for (final MapEntry(key: name, value: theme) in _schemes.entries) {
    testWidgets('loaded chat meets Android guidelines ($name)', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: theme,
          home: ChatScreen(
            connection: _fixture,
            session: const Session(
              id: 'chat-0',
              title: 'Nightly backup',
              model: 'gpt-oss-20b',
              source: 'gateway',
              messageCount: 3,
              isActive: false,
              preview: '',
              startedAt: 1,
            ),
            testApiClient: ApiClient(
              baseUrl: 'http://fixture.example',
              apiKey: 'fixture-key',
              httpClient: FixtureGateway(),
            ),
            testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _expectGuidelines(tester);
      handle.dispose();
    });

    testWidgets('Chats list meets Android guidelines ($name)', (tester) async {
      final handle = tester.ensureSemantics();
      final repository = await fixtureProjects('a11y');
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: theme,
          home: WorkspaceScreen(
            connection: _fixture,
            repositoryFactory: (_) => repository,
            testSessionsHttpClient: FixtureGateway(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.chat_bubble_outline).last);
      await tester.pumpAndSettle();
      await _expectGuidelines(tester);
      handle.dispose();
    });
  }

  for (final mode in ['light', 'dark']) {
    testWidgets('Settings meets Android guidelines ($mode)', (tester) async {
      SharedPreferences.setMockInitialValues({'theme_mode': mode});
      final handle = tester.ensureSemantics();
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(HermesApp(connManager: ConnectionManager(prefs)));
      await tester.pumpAndSettle();
      unawaited(
        Navigator.of(tester.element(find.byType(HomeScreen))).push(
          MaterialPageRoute<void>(
            builder: (_) => SettingsScreen(connection: _offline),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _expectGuidelines(tester);
      handle.dispose();
    });
  }

  for (final mode in ['light', 'dark']) {
    testWidgets('Appearance meets Android guidelines ($mode)', (tester) async {
      SharedPreferences.setMockInitialValues({'theme_mode': mode});
      final handle = tester.ensureSemantics();
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(HermesApp(connManager: ConnectionManager(prefs)));
      await tester.pumpAndSettle();
      unawaited(
        Navigator.of(tester.element(find.byType(HomeScreen))).push(
          MaterialPageRoute<void>(
            builder: (_) => SettingsScreen(connection: _offline),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-appearance')));
      await tester.pumpAndSettle();
      await _expectGuidelines(tester);
      handle.dispose();
    });
  }

  // UI surfaces, drawn by the real renderer: a metrics card, a form, a chart
  // and an option comparison. Tap targets of 48dp, labelled targets and
  // text contrast, in every scheme.
  final surfaces = <String, SurfaceEnvelope Function()>{
    'metrics card': () => a2uiEnvelope(a2uiMetricsCard(), title: 'Homelab'),
    'form': () => a2uiEnvelope(
      a2uiForm(name: 'Nightly'),
      title: 'Nightly vault backup',
      actions: const ['not_now', 'submit_backup'],
      status: SurfaceStatus.waiting,
    ),
    'form held back by a check': () => a2uiEnvelope(
      a2uiForm(),
      title: 'Nightly vault backup',
      actions: const ['not_now', 'submit_backup'],
      status: SurfaceStatus.waiting,
    ),
    'chart': lineChartSurface,
    'pie chart': pieChartSurface,
    'option comparison': optionCompareSurface,
    'decision card': decisionCardSurface,
    'data': tableSurface,
    'content and toggle': contentSurface,
  };
  for (final MapEntry(key: name, value: theme) in _schemes.entries) {
    for (final MapEntry(key: surfaceName, value: build) in surfaces.entries) {
      testWidgets('surface: $surfaceName meets Android guidelines ($name)', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _pump(
          tester,
          theme,
          Scaffold(
            body: ListView(
              children: [a2uiSurfaceCard(build(), probe: A2uiProbe())],
            ),
          ),
        );
        expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
        await _expectGuidelines(tester);
        handle.dispose();
      });
    }
  }

  testWidgets('composer actions have TalkBack labels', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      _schemes.values.first,
      ComposerScaffold(host: ComposerHost()),
    );
    for (final label in [
      'Add attachment',
      'Message',
      'Start voice input',
      'Send message',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    handle.dispose();
  });
}

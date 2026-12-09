import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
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
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/composer_harness.dart';
import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/catalog_payloads.dart';
import 'support/sequence_payloads.dart';
import 'support/fake_surfaces.dart';
import 'support/fake_voice_composer_adapter.dart';
import 'support/fixture_gateway.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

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

/// A phone-sized view (412dp wide, tall enough for the longest surface).
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(412 * 3, 2400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> _pumpSurface(
  WidgetTester tester,
  ThemeData theme,
  SurfaceEnvelope envelope, {
  bool settle = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: theme,
      home: Scaffold(
        body: ListView(
          children: [a2uiSurfaceCard(envelope, probe: A2uiProbe())],
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// A basic-catalog `Modal`: a button that opens a sheet with details.
SurfaceEnvelope _modalSurface() => catalogSurface(
  's_modal',
  'Backup',
  [
    a2uiCard('root', 'col'),
    a2uiColumn('col', ['summary', 'modal']),
    a2uiText('summary', 'Nightly vault backup'),
    {
      'id': 'modal',
      'component': 'Modal',
      'trigger': 'open',
      'content': 'details',
    },
    a2uiButton('open', 'open_label', {
      'event': {'name': 'details', 'context': <String, dynamic>{}},
    }, variant: 'borderless'),
    a2uiText('open_label', 'Show details'),
    a2uiText('details', 'Runs at 02:30 and keeps 7 days.'),
  ],
  actions: const ['details'],
);

/// The chat history for one turn that drew the A2UI surface
/// [a2uiSurfaceId] between two replies.
http.Client _surfaceHistory() => MockClient((request) async {
  if (!request.url.path.endsWith('/messages')) {
    return http.Response(
      '{}',
      200,
      headers: {'content-type': 'application/json'},
    );
  }
  return http.Response(
    jsonEncode({
      'data': [
        {'id': 1, 'role': 'user', 'content': 'How is the homelab?'},
        {
          'id': 2,
          'role': 'assistant',
          'content': 'Checking it now.',
          'tool_calls': [
            {
              'id': 'call_1',
              'type': 'function',
              'function': {'name': 'ui_render', 'arguments': '{}'},
            },
          ],
        },
        {
          'id': 3,
          'role': 'tool',
          'tool_call_id': 'call_1',
          'tool_name': 'ui_render',
          'content': 'Surface homelab shown.',
          'display_kind': 'ui_surface',
          'display_metadata': {
            'surface_id': a2uiSurfaceId,
            'name': 'homelab',
            'renderer': 'a2ui',
            'revision': 3,
            'title': 'Homelab',
            'status': 'ready',
            'fallback_text': 'CPU 23%, memory 41 GB.',
          },
        },
        {'id': 4, 'role': 'assistant', 'content': 'All healthy.'},
      ],
    }),
    200,
    headers: {'content-type': 'application/json'},
  );
});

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
      await tester.tap(find.byIcon(HermesIcons.chatBubble).last);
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

  // UI surfaces, drawn by the real renderer on a 412dp phone: every
  // component of the Hermes catalog, a form held back by a check and an
  // answered (read-only) form. Tap targets of 48dp, labelled targets and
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
    'answered form': () => a2uiEnvelope(
      a2uiForm(name: 'Nightly'),
      title: 'Nightly vault backup',
      actions: const ['not_now', 'submit_backup'],
      status: SurfaceStatus.answered,
    ),
    'chart': lineChartSurface,
    'bar chart': barChartSurface,
    'scatter chart': scatterChartSurface,
    'pie chart': pieChartSurface,
    'sparkline': sparklineSurface,
    'bar list': barListSurface,
    'diagram': diagramSurface,
    'diagram too large to show inline': largeDiagramSurface,
    'diagram with walkthrough frames': framesDiagramSurface,
    'sequence': handshakeSequenceSurface,
    'sequence wider than a phone': wideSequenceSurface,
    'option comparison': optionCompareSurface,
    'decision card': decisionCardSurface,
    'data': tableSurface,
    'content and toggle': contentSurface,
    'inputs': inputsSurface,
    'tabs': tabsSurface,
    'modal': _modalSurface,
  };
  for (final MapEntry(key: name, value: theme) in _schemes.entries) {
    for (final MapEntry(key: surfaceName, value: build) in surfaces.entries) {
      testWidgets('surface: $surfaceName meets Android guidelines ($name)', (
        tester,
      ) async {
        _phone(tester);
        final handle = tester.ensureSemantics();
        await _pumpSurface(tester, theme, build());
        expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
        await _expectGuidelines(tester);
        handle.dispose();
      });
    }

    testWidgets('surface: a card still being drawn meets Android guidelines '
        '($name)', (tester) async {
      _phone(tester);
      final handle = tester.ensureSemantics();
      await _pumpSurface(
        tester,
        theme,
        a2uiEnvelope(
          a2uiMetricsCard(),
          title: 'Homelab',
          status: SurfaceStatus.streaming,
        ),
        // The progress line runs while it streams: the tree never settles.
        settle: false,
      );
      expect(find.byKey(const Key('surface-card-progress')), findsOneWidget);
      await _expectGuidelines(tester);
      handle.dispose();
    });

    testWidgets('surface: an expanded diagram meets Android guidelines '
        '($name)', (tester) async {
      _phone(tester);
      final handle = tester.ensureSemantics();
      await _pumpSurface(tester, theme, largeDiagramSurface());
      await tester.tap(find.byKey(const Key('surface-diagram-expand')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('surface-diagram-expanded')), findsOneWidget);
      await _expectGuidelines(tester);
      handle.dispose();
    });

    testWidgets('surface: an expanded sequence meets Android guidelines '
        '($name)', (tester) async {
      _phone(tester);
      final handle = tester.ensureSemantics();
      await _pumpSurface(tester, theme, wideSequenceSurface());
      await tester.tap(find.byKey(const Key('surface-sequence-expand')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('surface-sequence-expanded')),
        findsOneWidget,
      );
      await _expectGuidelines(tester);
      handle.dispose();
    });

    testWidgets('surface: an open modal meets Android guidelines ($name)', (
      tester,
    ) async {
      _phone(tester);
      final handle = tester.ensureSemantics();
      await _pumpSurface(tester, theme, _modalSurface());
      await tester.tap(find.text('Show details'));
      await tester.pumpAndSettle();
      expect(find.text('Runs at 02:30 and keeps 7 days.'), findsOneWidget);
      await _expectGuidelines(tester);
      handle.dispose();
    });

    testWidgets('surface: a card in the loaded chat meets Android guidelines '
        '($name)', (tester) async {
      surfacesEnabled.value = true;
      addTearDown(() => surfacesEnabled.value = false);
      final handle = tester.ensureSemantics();
      final gateway = FakeSurfacesGateway()
        ..surfaces[a2uiSurfaceId] = a2uiEnvelope(
          a2uiMetricsCard(),
          title: 'Homelab',
          revision: 3,
        );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: theme,
          home: ChatScreen(
            connection: _fixture,
            session: const Session(
              id: 'surface-chat',
              title: 'Homelab',
              model: 'gpt-oss-20b',
              source: 'api_server',
              messageCount: 4,
              isActive: true,
              preview: '',
              startedAt: 1,
            ),
            testApiClient: ApiClient(
              baseUrl: 'http://fixture.example',
              apiKey: 'fixture-key',
              httpClient: _surfaceHistory(),
            ),
            testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
            testSurfacesGateway: gateway,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('surface-card-$a2uiSurfaceId')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
      await _expectGuidelines(tester);
      handle.dispose();
    });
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

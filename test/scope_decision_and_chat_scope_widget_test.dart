import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/models/session_scope.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/projects_gateway_client.dart';
import 'package:hermes_android/core/services/session_scope_draft_store.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/widgets/chat_title_block.dart';
import 'package:hermes_android/core/widgets/project_discovery_policy_tile.dart';
import 'package:hermes_android/core/widgets/scope_decision_card.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_voice_composer_adapter.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
  });

  testWidgets(
    'ScopeDecisionCard renders parent & worker fields, limits buttons to allowedDecisions, and prevents double-tap',
    (tester) async {
      final calls = <String>[];
      const req = ScopeDecisionRequest(
        requestId: 'sd_worker_99',
        sessionId: 'rt-1',
        storedSessionId: 'stored-1',
        revision: 1,
        currentMode: 'project',
        currentProjectId: 'p_7bd933ca',
        currentProjectName: 'VoiceBar',
        destinationProjectId: 'p_other',
        destinationProjectName: 'OtherRepo',
        destinationRoot: '/projects/OtherRepo',
        actor: 'subagent',
        subagentId: 'worker-7',
        subagentGoal: 'Compare audio bridge',
        operation: 'read_file',
        accessMode: 'read',
        targetPath: '/projects/OtherRepo/lib/audio.dart',
        allowedDecisions: ['deny', 'allow_once'],
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ScopeDecisionCard(
              request: req,
              onDecide: (r, decision, {chosenProjectId}) async {
                calls.add('${r.requestId}:$decision');
              },
            ),
          ),
        ),
      );

      expect(find.text('Cross-project access request'), findsOneWidget);
      expect(find.textContaining('Current scope: VoiceBar'), findsOneWidget);
      expect(find.textContaining('Destination: OtherRepo'), findsOneWidget);
      expect(
        find.textContaining('Target: /projects/OtherRepo/lib/audio.dart'),
        findsOneWidget,
      );
      expect(find.textContaining('Worker (worker-7)'), findsOneWidget);
      expect(find.textContaining('Compare audio bridge'), findsOneWidget);
      expect(find.byKey(const Key('scope-decision-btn-deny')), findsOneWidget);
      expect(
        find.byKey(const Key('scope-decision-btn-allow_once')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('scope-decision-btn-switch')), findsNothing);
      expect(find.byKey(const Key('scope-decision-btn-bind')), findsNothing);

      await tester.tap(find.byKey(const Key('scope-decision-btn-deny')));
      await tester.pumpAndSettle();

      expect(calls, ['sd_worker_99:deny']);
      expect(
        find.descendant(
          of: find.byKey(const Key('scope-decision-receipt-sd_worker_99')),
          matching: find.text('Denied'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('scope-decision-btn-deny')), findsNothing);
    },
  );

  testWidgets(
    'ChatScreen renders ScopeDecisionCard on scope_decision.request and updates header on scope session.info',
    (tester) async {
      final events = TestDesktopAsyncEventHook();
      final submitted = <(String, String, String?)>[];

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: preferredSupportedLocales(),
          localeListResolutionCallback: resolvePreferredLocale,
          home: ChatScreen(
            connection: SavedConnection(
              id: 'conn-scope-ui',
              label: 'Fixture',
              host: 'fixture.invalid',
              port: 8642,
              apiKey: 'fixture-key',
            ),
            session: const Session(
              id: 'mobile-scope-ui',
              title: 'VoiceBar audit',
              model: 'claude-opus-4-6',
              source: 'mobile',
              messageCount: 1,
              isActive: true,
              preview: '',
              startedAt: 1,
            ),
            projectId: 'p_7bd933ca',
            projectName: 'VoiceBar',
            projectWorkingDirectory: '/projects/VoiceBar',
            testApiClient: ApiClient(
              baseUrl: 'https://fixture.invalid:8642',
              apiKey: 'fixture-key',
              httpClient: MockClient(
                (_) async => http.Response(jsonEncode({'data': []}), 200),
              ),
            ),
            testDesktopAsyncEventHook: events,
            testScopeDecisionSubmit: (req, decision, {chosenProjectId}) async {
              submitted.add((req.requestId, decision, chosenProjectId));
            },
            testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<ChatTitleBlock>(find.byType(ChatTitleBlock)).project,
        'VoiceBar',
      );

      // Push a blocking scope_decision request.
      events.sessionHandler?.call(
        'mobile-scope-ui',
        StreamEvent(
          type: 'scope_decision.request',
          data: const {
            'request_id': 'sd_switch_1',
            'session_id': 'rt-1',
            'stored_session_id': 'stored-1',
            'revision': 1,
            'current_scope': {
              'mode': 'project',
              'project_id': 'p_7bd933ca',
              'project_name': 'VoiceBar',
            },
            'destination': {
              'project_id': 'p_other',
              'project_name': 'OtherRepo',
              'root': '/projects/OtherRepo',
            },
            'actor': 'parent',
            'operation': 'read_file',
            'access_mode': 'read',
            'target_path': '/projects/OtherRepo/README.md',
            'allowed_decisions': ['deny', 'allow_once', 'switch'],
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('scope-decision-card-sd_switch_1')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('scope-decision-btn-switch')));
      await tester.pumpAndSettle();
      expect(submitted, [('sd_switch_1', 'switch', 'p_other')]);

      // Server confirms switch via session.info carrying the new scope.
      events.sessionHandler?.call(
        'mobile-scope-ui',
        StreamEvent(
          type: 'session.info',
          data: const {
            'session_id': 'rt-1',
            'cwd': '/projects/OtherRepo',
            'scope': {
              'session_id': 'stored-1',
              'mode': 'project',
              'project_id': 'p_other',
              'project_name': 'OtherRepo',
              'allowed_roots': ['/projects/OtherRepo'],
              'revision': 2,
            },
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<ChatTitleBlock>(find.byType(ChatTitleBlock)).project,
        'OtherRepo',
      );
    },
  );

  testWidgets(
    'ChatScreen restores persisted VoiceBar draft intent after force-close and reopen',
    (tester) async {
      final store = SessionScopeDraftStore();
      await store.save(
        endpointDigest: 'conn-reopen',
        profile: '',
        mobileSessionId: 'mobile-reopen-1',
        intent: const SessionScopeDraftIntent(
          mode: 'project',
          projectId: 'p_7bd933ca',
          projectName: 'VoiceBar',
          workingDirectory: '/projects/VoiceBar',
          idempotencyKey: 'draft:reopen:1',
          enforceScopeContract: true,
          boundStoredSessionId: 'stored-voicebar-1',
          acknowledgedRevision: 1,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: preferredSupportedLocales(),
          localeListResolutionCallback: resolvePreferredLocale,
          home: ChatScreen(
            connection: SavedConnection(
              id: 'conn-reopen',
              label: 'Fixture',
              host: 'fixture.invalid',
              port: 8642,
              apiKey: 'fixture-key',
            ),
            session: const Session(
              id: 'mobile-reopen-1',
              title: 'VoiceBar chat',
              model: 'claude-opus-4-6',
              source: 'mobile',
              messageCount: 1,
              isActive: true,
              preview: '',
              startedAt: 1,
            ),
            testApiClient: ApiClient(
              baseUrl: 'https://fixture.invalid:8642',
              apiKey: 'fixture-key',
              httpClient: MockClient(
                (_) async => http.Response(jsonEncode({'data': []}), 200),
              ),
            ),
            testScopeDraftStore: store,
            testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<ChatTitleBlock>(find.byType(ChatTitleBlock)).project,
        'VoiceBar',
      );
    },
  );

  testWidgets(
    'ProjectDiscoveryPolicyTile loads empty default and saves ~/Code via discovery policy RPC',
    (tester) async {
      final calls = <(String, Map<String, dynamic>)>[];
      final projectsClient = ProjectsGatewayClient((method, params) async {
        calls.add((method, Map<String, dynamic>.from(params)));
        if (method == 'projects.discovery_policy.get') {
          return {
            'result': {
              'enabled': false,
              'roots': <String>[],
              'exclude_paths': <String>[],
            },
          };
        }
        return {
          'result': {
            'enabled': params['enabled'] == true,
            'roots': params['roots'] ?? <String>[],
            'exclude_paths': <String>[],
          },
        };
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProjectDiscoveryPolicyTile(
              connection: SavedConnection(
                id: 'conn-settings',
                label: 'Fixture',
                host: 'fixture.invalid',
                port: 8642,
                apiKey: 'fixture-key',
              ),
              testProjectsClient: projectsClient,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Project folders'), findsOneWidget);
      expect(find.textContaining('grants no chat access'), findsOneWidget);

      await tester.tap(find.byKey(const Key('project-discovery-policy-tile')));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(SwitchListTile));
      await tester.enterText(
        find.byKey(const Key('project-discovery-roots-field')),
        '~/Code',
      );
      await tester.tap(find.byKey(const Key('project-discovery-save-button')));
      await tester.pumpAndSettle();

      expect(calls.map((c) => c.$1).toList(), [
        'projects.discovery_policy.get',
        'projects.discovery_policy.set',
      ]);
      expect(calls.last.$2['enabled'], isTrue);
      expect(calls.last.$2['roots'], ['~/Code']);
      expect(find.textContaining('Scanning: ~/Code'), findsOneWidget);
    },
  );
}

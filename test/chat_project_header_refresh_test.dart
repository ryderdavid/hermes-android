// hmy-s90m: an open chat follows its Project when the assignment changes
// outside the app (the `desktop_project` tool, a Desktop sidebar move or
// unassign), without leaving the screen, sending, or refreshing by hand.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/projects_tree_overview.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/widgets/chat_title_block.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_voice_composer_adapter.dart';

const _session = Session(
  id: 'mobile-1',
  title: 'Loose chat',
  model: 'test-model',
  source: 'api_server',
  messageCount: 2,
  isActive: false,
  preview: '',
  startedAt: 10,
);

class _Harness {
  final events = TestDesktopAsyncEventHook();
  final connection = TestDesktopConnectionHook();

  /// The server's current filing of the stored chat: a Project id and
  /// label, or null for Unassigned.
  (String, String)? filing;
  int treeReads = 0;

  Future<ProjectsTreeOverview> tree() async {
    treeReads += 1;
    final current = filing;
    return ProjectsTreeOverview.fromJson({
      'projects': [
        if (current != null)
          {
            'id': current.$1,
            'label': current.$2,
            'sessionIds': ['stored-1'],
          },
        {
          'id': ProjectsTreeOverview.noProjectId,
          'label': 'Home',
          'isNoProject': true,
          'sessionIds': [if (current == null) 'stored-1'],
        },
      ],
    });
  }

  void sessionInfo(
    String mobileSessionId, {
    required String cwd,
    Map<String, dynamic>? project,
  }) => events.sessionHandler?.call(
    mobileSessionId,
    StreamEvent(
      type: 'session.info',
      data: {'session_id': 'runtime-1', 'cwd': cwd, 'project': project},
    ),
  );
}

Future<_Harness> _mount(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'verbose_mode': false});
  final h = _Harness();
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChatScreen(
        connection: SavedConnection(
          id: 'project-refresh',
          label: 'Test',
          host: 'fixture',
          port: 8642,
          apiKey: 'test-key',
        ),
        session: _session,
        testApiClient: ApiClient(
          baseUrl: 'https://fixture:8642',
          apiKey: 'test-key',
          httpClient: MockClient(
            (_) async => http.Response(jsonEncode({'data': []}), 200),
          ),
        ),
        testStoredSessionKey: (_) => 'stored-1',
        testProjectOverviewLoader: h.tree,
        testDesktopAsyncEventHook: h.events,
        testDesktopConnectionHook: h.connection,
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return h;
}

String? _project(WidgetTester tester) =>
    tester.widget<ChatTitleBlock>(find.byType(ChatTitleBlock)).project;

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('assign, move and unassign update the open chat header', (
    tester,
  ) async {
    final h = await _mount(tester);
    expect(_project(tester), isNull);
    expect(find.text('Unassigned'), findsOneWidget);

    // desktop_project switch: the server files the chat, then tells it.
    h.filing = ('p-android', 'Hermes Android');
    h.sessionInfo(
      'mobile-1',
      cwd: '/work/hermes-android',
      project: {'id': 'p-android', 'name': 'Hermes Android'},
    );
    await _settle(tester);
    expect(_project(tester), 'Hermes Android');

    // A sidebar move into another Project.
    h.filing = ('p-desktop', 'Hermes Desktop');
    h.sessionInfo(
      'mobile-1',
      cwd: '/work/hermes-desktop',
      project: {'id': 'p-desktop', 'name': 'Hermes Desktop'},
    );
    await _settle(tester);
    expect(_project(tester), 'Hermes Desktop');

    // Unassigned: the frame names no Project.
    h.filing = null;
    h.sessionInfo('mobile-1', cwd: '/work/loose');
    await _settle(tester);
    expect(_project(tester), isNull);
    expect(find.text('Unassigned'), findsOneWidget);
  });

  testWidgets('another chat\'s session.info neither reads nor relabels', (
    tester,
  ) async {
    final h = await _mount(tester);
    final readsAfterOpen = h.treeReads;

    h.filing = ('p-android', 'Hermes Android');
    h.sessionInfo(
      'mobile-2',
      cwd: '/work/hermes-android',
      project: {'id': 'p-android', 'name': 'Hermes Android'},
    );
    await _settle(tester);

    expect(h.treeReads, readsAfterOpen);
    expect(_project(tester), isNull);
  });

  testWidgets('an unchanged workspace at turn end does not re-read', (
    tester,
  ) async {
    final h = await _mount(tester);
    h.filing = ('p-android', 'Hermes Android');
    h.sessionInfo(
      'mobile-1',
      cwd: '/work/hermes-android',
      project: {'id': 'p-android', 'name': 'Hermes Android'},
    );
    await _settle(tester);
    final reads = h.treeReads;

    for (var i = 0; i < 3; i++) {
      h.sessionInfo(
        'mobile-1',
        cwd: '/work/hermes-android',
        project: {'id': 'p-android', 'name': 'Hermes Android'},
      );
    }
    await _settle(tester);

    expect(h.treeReads, reads);
    expect(_project(tester), 'Hermes Android');
  });

  testWidgets('a session.info without the project key changes nothing', (
    tester,
  ) async {
    final h = await _mount(tester);
    final reads = h.treeReads;
    h.filing = ('p-android', 'Hermes Android');

    h.events.sessionHandler?.call(
      'mobile-1',
      StreamEvent(
        type: 'session.info',
        data: const {'session_id': 'runtime-1', 'capabilities': <String>[]},
      ),
    );
    await _settle(tester);

    expect(h.treeReads, reads);
    expect(_project(tester), isNull);
  });

  testWidgets('projects.changed re-reads the filing', (tester) async {
    final h = await _mount(tester);

    // A folder added to a Project from another window now owns this chat.
    h.filing = ('p-android', 'Hermes Android');
    h.events.sessionHandler?.call(
      'mobile-1',
      StreamEvent(type: 'projects.changed', data: const {}),
    );
    await _settle(tester);

    expect(_project(tester), 'Hermes Android');
  });

  testWidgets('a reconnect after a missed event reads the stored filing', (
    tester,
  ) async {
    final h = await _mount(tester);
    h.connection.handler?.call(DesktopConnectionState.connected);
    await tester.pumpAndSettle();
    h.connection.handler?.call(DesktopConnectionState.reconnecting);
    await tester.pumpAndSettle();

    // Filed while the socket was down; no frame ever arrives for it.
    h.filing = ('p-android', 'Hermes Android');
    h.connection.handler?.call(DesktopConnectionState.connected);
    await tester.pumpAndSettle();

    expect(_project(tester), 'Hermes Android');
  });
}

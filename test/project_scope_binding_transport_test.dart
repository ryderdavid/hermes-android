import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/connection.dart';
import 'package:hermes_android/core/models/session_scope.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/session_scope_draft_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StoredSessionRecord {
  final String runtimeSessionId;
  final String storedSessionId;
  String cwd;
  Map<String, dynamic>? project;
  Map<String, dynamic> scope;
  String? model;
  String reasoning = 'medium';

  _StoredSessionRecord({
    required this.runtimeSessionId,
    required this.storedSessionId,
    required this.cwd,
    required this.project,
    required this.scope,
  });
}

class _RecordedRpc {
  final String method;
  final Map<String, dynamic> params;

  _RecordedRpc(this.method, this.params);

  @override
  String toString() => '$method(${jsonEncode(params)})';
}

class _LoopbackScopeGateway {
  static const defaultCwd = '/home/fixture/.hermes';
  static const voiceBarCwd = '/projects/VoiceBar';
  static const voiceBarProject = <String, dynamic>{
    'id': 'p_7bd933ca',
    'name': 'VoiceBar',
    'root': voiceBarCwd,
  };
  static const foreignCwd = '/projects/OtherRepo';
  static const foreignProject = <String, dynamic>{
    'id': 'p_foreign99',
    'name': 'OtherRepo',
    'root': foreignCwd,
  };

  final bool advertiseSessionScope;
  final bool forceWrongProjectOnCreate;
  late final HttpServer server;
  final rpcs = <_RecordedRpc>[];
  final serverRequestResponses = <String, Map<String, dynamic>>{};
  final sessionsByRuntime = <String, _StoredSessionRecord>{};
  final sessionsByStored = <String, _StoredSessionRecord>{};
  final sessionsByIdempotency = <String, _StoredSessionRecord>{};
  final List<WebSocket> sockets = [];
  bool discoveryEnabled = false;
  List<String> discoveryRoots = [];
  List<String> discoveryExcludes = [];
  int _seq = 0;

  _LoopbackScopeGateway({
    this.advertiseSessionScope = true,
    this.forceWrongProjectOnCreate = false,
  });

  Map<String, dynamic>? _resolveProject(String? cwd, String? projectId) {
    if (forceWrongProjectOnCreate) {
      return Map<String, dynamic>.from(foreignProject);
    }
    if (projectId == voiceBarProject['id'] || cwd == voiceBarCwd) {
      return Map<String, dynamic>.from(voiceBarProject);
    }
    if (projectId == foreignProject['id'] || cwd == foreignCwd) {
      return Map<String, dynamic>.from(foreignProject);
    }
    return null;
  }

  Map<String, dynamic> _buildScope({
    required String storedId,
    required String mode,
    Map<String, dynamic>? project,
    String? scratchDir,
    int revision = 1,
  }) {
    return {
      'session_id': storedId,
      'mode': mode,
      'project_id': project?['id'],
      'project_name': project?['name'],
      'allowed_roots': project != null ? [project['root']] : <String>[],
      'scratch_dir': scratchDir,
      'revision': revision,
      'creation_mode': mode == 'quick_chat' ? 'quick_chat' : 'standard',
      'legacy_ambiguous': false,
      'protocol_version': 1,
    };
  }

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      if (request.uri.path == '/api/auth/ws-ticket') {
        request.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'ticket': 'FIXTURE-TICKET'}));
        await request.response.close();
        return;
      }
      if (!WebSocketTransformer.isUpgradeRequest(request)) {
        request.response.statusCode = 404;
        await request.response.close();
        return;
      }
      final socket = await WebSocketTransformer.upgrade(request);
      sockets.add(socket);
      final readyPayload = <String, dynamic>{
        'protocol': {'name': 'hermes', 'major': 2},
        'capabilities': <String, dynamic>{
          if (advertiseSessionScope)
            'session_scope': {
              'version': 1,
              'decisions': ['deny', 'allow_once', 'bind', 'switch'],
            },
        },
        if (advertiseSessionScope)
          'session_scope': {
            'version': 1,
            'decisions': ['deny', 'allow_once', 'bind', 'switch'],
          },
      };
      socket.add(
        jsonEncode({
          'jsonrpc': '2.0',
          'method': 'event',
          'params': {'type': 'gateway.ready', 'payload': readyPayload},
        }),
      );
      socket.listen((raw) {
        final frame = jsonDecode(raw as String) as Map<String, dynamic>;
        final method = frame['method']?.toString();
        final id = frame['id'];
        // Capture client responses to server→client requests (string id, no method).
        if (method == null && id is String) {
          final res = frame['result'];
          serverRequestResponses[id] = res is Map
              ? Map<String, dynamic>.from(res)
              : const <String, dynamic>{};
          return;
        }
        final rpcMethod = method ?? '';
        final params = (frame['params'] as Map?)?.cast<String, dynamic>() ?? {};
        if (rpcMethod != 'client.capabilities') {
          rpcs.add(_RecordedRpc(rpcMethod, Map<String, dynamic>.from(params)));
        }

        if (rpcMethod == 'client.capabilities') {
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': id,
              'result': {'ok': true},
            }),
          );
          return;
        }

        if (rpcMethod == 'projects.discovery_policy.get') {
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': id,
              'result': {
                'enabled': discoveryEnabled,
                'roots': discoveryRoots,
                'exclude_paths': discoveryExcludes,
              },
            }),
          );
          return;
        }

        if (rpcMethod == 'projects.discovery_policy.set') {
          if (params.containsKey('enabled')) {
            discoveryEnabled = params['enabled'] == true;
          }
          if (params['roots'] is List) {
            discoveryRoots = (params['roots'] as List)
                .map((e) => e.toString())
                .toList();
          }
          if (params['exclude_paths'] is List) {
            discoveryExcludes = (params['exclude_paths'] as List)
                .map((e) => e.toString())
                .toList();
          }
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': id,
              'result': {
                'enabled': discoveryEnabled,
                'roots': discoveryRoots,
                'exclude_paths': discoveryExcludes,
              },
            }),
          );
          return;
        }

        if (rpcMethod == 'session.resume') {
          final requested = params['session_id']?.toString() ?? '';
          final existing = sessionsByStored[requested];
          if (existing == null) {
            socket.add(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': id,
                'error': {'code': 4007, 'message': 'Session not found'},
              }),
            );
            return;
          }
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': id,
              'result': {
                'session_id': existing.runtimeSessionId,
                'stored_session_id': existing.storedSessionId,
                'running': false,
                if (advertiseSessionScope) 'scope': existing.scope,
                'info': {
                  'session_id': existing.runtimeSessionId,
                  'cwd': existing.cwd,
                  'project': existing.project,
                  if (advertiseSessionScope) 'scope': existing.scope,
                  if (advertiseSessionScope)
                    'capabilities': ['session_scope.v1'],
                },
              },
            }),
          );
          return;
        }

        if (rpcMethod == 'session.create') {
          final idem = params['idempotency_key']?.toString().trim() ?? '';
          if (idem.isNotEmpty && sessionsByIdempotency.containsKey(idem)) {
            final existing = sessionsByIdempotency[idem]!;
            socket.add(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': id,
                'result': {
                  'session_id': existing.runtimeSessionId,
                  'stored_session_id': existing.storedSessionId,
                  if (advertiseSessionScope) 'scope': existing.scope,
                  'info': {
                    'session_id': existing.runtimeSessionId,
                    'cwd': existing.cwd,
                    'project': existing.project,
                    if (advertiseSessionScope) 'scope': existing.scope,
                    if (advertiseSessionScope)
                      'capabilities': ['session_scope.v1'],
                  },
                },
              }),
            );
            return;
          }
          _seq += 1;
          final runtimeId = 'rt-$_seq';
          final storedId = 'stored-$_seq';
          final scopeMode = params['scope_mode']?.toString().trim();
          final requestedProjectId = params['project_id']?.toString().trim();
          final requestedCwd = params['cwd']?.toString().trim();
          final project = scopeMode == 'quick_chat'
              ? null
              : _resolveProject(requestedCwd, requestedProjectId);
          final cwd = project != null
              ? project['root'].toString()
              : (requestedCwd?.isNotEmpty == true ? requestedCwd! : defaultCwd);
          final mode = scopeMode == 'quick_chat'
              ? 'quick_chat'
              : (project != null ? 'project' : 'unscoped');
          final scope = _buildScope(
            storedId: storedId,
            mode: mode,
            project: project,
          );
          final record = _StoredSessionRecord(
            runtimeSessionId: runtimeId,
            storedSessionId: storedId,
            cwd: cwd,
            project: project,
            scope: scope,
          );
          sessionsByRuntime[runtimeId] = record;
          sessionsByStored[storedId] = record;
          if (idem.isNotEmpty) sessionsByIdempotency[idem] = record;
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': id,
              'result': {
                'session_id': runtimeId,
                'stored_session_id': storedId,
                if (advertiseSessionScope) 'scope': scope,
                'info': {
                  'session_id': runtimeId,
                  'cwd': cwd,
                  'project': project,
                  if (advertiseSessionScope) 'scope': scope,
                  if (advertiseSessionScope)
                    'capabilities': ['session_scope.v1'],
                },
              },
            }),
          );
          return;
        }

        if (rpcMethod == 'config.get') {
          final runtimeId = params['session_id']?.toString() ?? '';
          final rec = sessionsByRuntime[runtimeId];
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': id,
              'result': {
                'key': params['key'],
                'value': rec?.reasoning ?? 'medium',
              },
            }),
          );
          return;
        }

        if (rpcMethod == 'config.set') {
          final runtimeId = params['session_id']?.toString() ?? '';
          final rec = sessionsByRuntime[runtimeId];
          if (rec != null && params['key'] == 'model') {
            rec.model = params['value']?.toString();
          } else if (rec != null && params['key'] == 'reasoning') {
            rec.reasoning = params['value']?.toString() ?? 'medium';
          }
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': id,
              'result': {'ok': true},
            }),
          );
          return;
        }

        if (rpcMethod == 'file.attach') {
          final runtimeId = params['session_id']?.toString() ?? '';
          final rec = sessionsByRuntime[runtimeId];
          if (rec != null && rec.scope['mode'] == 'quick_chat') {
            rec.scope['scratch_dir'] =
                '/home/fixture/.hermes/scratch/${rec.storedSessionId}';
          }
          final attachPath = rec?.scope['mode'] == 'quick_chat'
              ? '${rec!.scope['scratch_dir']}/${params['name']}'
              : '${rec?.cwd ?? defaultCwd}/${params['name']}';
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': id,
              'result': {
                'attached': true,
                'uploaded': true,
                'name': params['name'],
                'path': attachPath,
                'ref_text': '@file:$attachPath',
              },
            }),
          );
          return;
        }

        if (rpcMethod == 'prompt.submit') {
          final runtimeId = params['session_id']?.toString() ?? '';
          final rec = sessionsByRuntime[runtimeId];
          final expRev = params['expected_scope_revision'];
          final expPid = params['expected_project_id'];
          if (rec != null &&
              ((expRev != null && expRev != rec.scope['revision']) ||
                  (expPid != null && expPid != rec.scope['project_id']))) {
            socket.add(
              jsonEncode({
                'jsonrpc': '2.0',
                'id': id,
                'error': {
                  'code': 4094,
                  'message': 'Session scope mismatch',
                  'data': {'reason': 'scope_mismatch', 'scope': rec.scope},
                },
              }),
            );
            return;
          }
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': id,
              'result': {'accepted': true, 'session_id': runtimeId},
            }),
          );
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'method': 'event',
              'params': {
                'type': 'message.start',
                'session_id': runtimeId,
                'payload': {'session_id': runtimeId},
              },
            }),
          );
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'method': 'event',
              'params': {
                'type': 'message.complete',
                'session_id': runtimeId,
                'payload': {'session_id': runtimeId, 'content': 'ok'},
              },
            }),
          );
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'method': 'event',
              'params': {
                'type': 'turn.end',
                'session_id': runtimeId,
                'payload': {'session_id': runtimeId},
              },
            }),
          );
          return;
        }

        socket.add(
          jsonEncode({
            'jsonrpc': '2.0',
            'id': id,
            'result': {'ok': true},
          }),
        );
      });
    });
  }

  void pushScopeDecision({
    required String serverRequestId,
    required String requestId,
    required String runtimeSessionId,
    required String storedSessionId,
    required String actor,
    String? subagentId,
    String? subagentGoal,
  }) {
    sockets.last.add(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': serverRequestId,
        'method': 'scope_decision',
        'params': {
          'request_id': requestId,
          'session_id': runtimeSessionId,
          'stored_session_id': storedSessionId,
          'revision': 1,
          'current_scope': {
            'mode': 'project',
            'project_id': 'p_7bd933ca',
            'project_name': 'VoiceBar',
          },
          'destination': {
            'project_id': 'p_foreign99',
            'project_name': 'OtherRepo',
            'root': foreignCwd,
          },
          'actor': actor,
          'subagent_id': ?subagentId,
          'subagent_goal': ?subagentGoal,
          'operation': 'read_file',
          'access_mode': 'read',
          'target_path': '$foreignCwd/README.md',
          'allowed_decisions': ['deny', 'allow_once', 'switch'],
        },
      }),
    );
  }

  DesktopGatewayClient newClient() => DesktopGatewayClient.fromConnection(
    SavedConnection(
      id: 'scope-repro',
      label: 'Scope repro',
      host: '127.0.0.1',
      port: 8642,
      apiKey: 'fixture-key',
      dashboardPortOverride: server.port,
      dashboardProxied: true,
      desktopGatewayUrl: 'http://127.0.0.1:${server.port}',
    ),
  );

  Future<void> close() => server.close(force: true);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'direct send control binds VoiceBar cwd and stored project on first create',
    () async {
      final gw = _LoopbackScopeGateway();
      await gw.start();
      final client = gw.newClient();
      try {
        await client.ensureSession(
          'draft-direct',
          workingDirectory: _LoopbackScopeGateway.voiceBarCwd,
        );
        await client.submitPrompt(
          sessionId: 'draft-direct',
          text: 'audit the app',
          onEvent: (_) {},
          onSent: () {},
        );

        final storedId = client.storedSessionKeyFor('draft-direct');
        expect(storedId, isNotNull);
        final record = gw.sessionsByStored[storedId]!;
        expect(gw.rpcs.map((r) => r.method).toList(), [
          'session.resume',
          'session.create',
          'prompt.submit',
        ]);
        final createRpc = gw.rpcs.firstWhere(
          (r) => r.method == 'session.create',
        );
        expect(createRpc.params['cwd'], _LoopbackScopeGateway.voiceBarCwd);
        expect(createRpc.params['cwd_explicit'], isTrue);
        expect(record.cwd, _LoopbackScopeGateway.voiceBarCwd);
        expect(record.project?['id'], 'p_7bd933ca');
      } finally {
        client.close();
        await gw.close();
      }
    },
  );

  test(
    'opening model picker before first send preserves VoiceBar binding (hmy-v0fk regression)',
    () async {
      final gw = _LoopbackScopeGateway();
      await gw.start();
      final client = gw.newClient();
      try {
        // Picker opens before first send and queries reasoning effort — must not create a session.
        final effort = await client.getSessionReasoning('draft-picker');
        expect(effort, 'medium');
        expect(gw.rpcs.where((r) => r.method == 'session.create'), isEmpty);

        // First send then ensures the VoiceBar project and submits.
        await client.ensureSession(
          'draft-picker',
          workingDirectory: _LoopbackScopeGateway.voiceBarCwd,
        );
        await client.submitPrompt(
          sessionId: 'draft-picker',
          text: 'audit the app',
          onEvent: (_) {},
          onSent: () {},
        );

        final storedId = client.storedSessionKeyFor('draft-picker');
        final record = storedId == null ? null : gw.sessionsByStored[storedId];
        expect(storedId, isNotNull);
        expect(record, isNotNull);
        expect(record!.cwd, _LoopbackScopeGateway.voiceBarCwd);
        expect(record.project?['id'], 'p_7bd933ca');
        expect(
          gw.rpcs.where((r) => r.method == 'session.create'),
          hasLength(1),
        );
      } finally {
        client.close();
        await gw.close();
      }
    },
  );

  test(
    'Fold8 flow: picker -> select Opus -> send -> force-close -> reopen retains same stored session and VoiceBar scope',
    () async {
      final gw = _LoopbackScopeGateway();
      await gw.start();
      final store = SessionScopeDraftStore();
      final client1 = gw.newClient();
      const mobileId = 'mobile-fold8-1';
      final initialIntent = SessionScopeDraftIntent(
        mode: 'project',
        projectId: 'p_7bd933ca',
        projectName: 'VoiceBar',
        workingDirectory: _LoopbackScopeGateway.voiceBarCwd,
        idempotencyKey: 'draft:fold8:$mobileId',
        enforceScopeContract: true,
      );
      try {
        // 1. Register VoiceBar intent before opening model picker.
        client1.registerDraftIntent(mobileId, initialIntent);
        await store.save(
          endpointDigest: 'ep-fold8',
          profile: 'default',
          mobileSessionId: mobileId,
          intent: initialIntent,
        );

        // 2. Open model picker (reads reasoning without creating unbound session).
        expect(await client1.getSessionReasoning(mobileId), 'medium');
        expect(gw.rpcs.where((r) => r.method == 'session.create'), isEmpty);

        // 3. Select Opus before first send -> creates VoiceBar-bound session!
        await client1.setSessionModel(
          sessionId: mobileId,
          provider: 'anthropic',
          model: 'claude-opus-4-6',
        );
        await client1.setSessionReasoning(sessionId: mobileId, effort: 'high');

        // 4. Send "audit the app" -> reuses exact same VoiceBar-bound session with checked revision.
        await client1.submitPrompt(
          sessionId: mobileId,
          text: 'audit the app',
          onEvent: (_) {},
          onSent: () {},
        );

        final storedId = client1.storedSessionKeyFor(mobileId)!;
        final scope1 = client1.scopeFor(mobileId)!;
        expect(scope1.isProject, isTrue);
        expect(scope1.projectId, 'p_7bd933ca');
        expect(scope1.revision, 1);

        // Persist acknowledged receipt (what ChatScreen does on bind/scope ack).
        await store.save(
          endpointDigest: 'ep-fold8',
          profile: 'default',
          mobileSessionId: mobileId,
          intent: initialIntent.copyWith(
            boundStoredSessionId: storedId,
            acknowledgedRevision: scope1.revision,
          ),
        );

        final submitRpc = gw.rpcs.firstWhere(
          (r) => r.method == 'prompt.submit',
        );
        expect(submitRpc.params['expected_scope_revision'], 1);
        expect(submitRpc.params['expected_project_id'], 'p_7bd933ca');
        expect(submitRpc.params['expected_scope_mode'], 'project');
        expect(
          gw.sessionsByStored[storedId]!.model,
          contains('claude-opus-4-6'),
        );
        expect(
          gw.rpcs.where((r) => r.method == 'session.create'),
          hasLength(1),
        );

        // 5. Simulate force-close (drop client1 completely) and reopen (client2).
        client1.close();
        final client2 = gw.newClient();
        try {
          final restored = await store.load(
            endpointDigest: 'ep-fold8',
            profile: 'default',
            mobileSessionId: mobileId,
          );
          expect(restored, isNotNull);
          expect(restored!.boundStoredSessionId, storedId);
          expect(restored.projectId, 'p_7bd933ca');
          expect(restored.projectName, 'VoiceBar');

          client2.registerDraftIntent(mobileId, restored);
          await client2.ensureSession(mobileId);

          expect(client2.storedSessionKeyFor(mobileId), storedId);
          expect(client2.scopeFor(mobileId)?.projectId, 'p_7bd933ca');
          expect(client2.scopeFor(mobileId)?.projectName, 'VoiceBar');
          // Still only 1 session.create across the whole force-close/reopen!
          expect(
            gw.rpcs.where((r) => r.method == 'session.create'),
            hasLength(1),
          );
        } finally {
          client2.close();
        }
      } finally {
        client1.close();
        await gw.close();
      }
    },
  );

  test(
    'attach-before-send binds VoiceBar and forwards expected scope fields',
    () async {
      final gw = _LoopbackScopeGateway();
      await gw.start();
      final client = gw.newClient();
      try {
        client.registerDraftIntent(
          'draft-attach',
          const SessionScopeDraftIntent(
            mode: 'project',
            projectId: 'p_7bd933ca',
            projectName: 'VoiceBar',
            workingDirectory: _LoopbackScopeGateway.voiceBarCwd,
            idempotencyKey: 'draft:attach',
            enforceScopeContract: true,
          ),
        );
        final attached = await client.attachFile(
          sessionId: 'draft-attach',
          name: 'notes.txt',
          dataUrl: 'data:text/plain;base64,aGk=',
        );
        expect(attached.path, startsWith(_LoopbackScopeGateway.voiceBarCwd));
        final attachRpc = gw.rpcs.firstWhere((r) => r.method == 'file.attach');
        expect(attachRpc.params['expected_scope_revision'], 1);
        expect(attachRpc.params['expected_project_id'], 'p_7bd933ca');
        expect(attachRpc.params['expected_scope_mode'], 'project');
      } finally {
        client.close();
        await gw.close();
      }
    },
  );

  test(
    'mismatched gateway binding fails closed before submitting prompt',
    () async {
      final gw = _LoopbackScopeGateway(forceWrongProjectOnCreate: true);
      await gw.start();
      final client = gw.newClient();
      try {
        client.registerDraftIntent(
          'draft-mismatch',
          const SessionScopeDraftIntent(
            mode: 'project',
            projectId: 'p_7bd933ca',
            projectName: 'VoiceBar',
            workingDirectory: _LoopbackScopeGateway.voiceBarCwd,
            idempotencyKey: 'draft:mismatch',
            enforceScopeContract: true,
          ),
        );
        await expectLater(
          client.submitPrompt(
            sessionId: 'draft-mismatch',
            text: 'audit the app',
            onEvent: (_) {},
            onSent: () {},
          ),
          throwsA(isA<SessionScopeMismatchException>()),
        );
        expect(gw.rpcs.where((r) => r.method == 'prompt.submit'), isEmpty);
      } finally {
        client.close();
        await gw.close();
      }
    },
  );

  test(
    'older gateway lacking session_scope fails closed for enforced project chats',
    () async {
      final gw = _LoopbackScopeGateway(advertiseSessionScope: false);
      await gw.start();
      final client = gw.newClient();
      try {
        client.registerDraftIntent(
          'draft-old-gw',
          const SessionScopeDraftIntent(
            mode: 'project',
            projectId: 'p_7bd933ca',
            projectName: 'VoiceBar',
            workingDirectory: _LoopbackScopeGateway.voiceBarCwd,
            idempotencyKey: 'draft:old-gw',
            enforceScopeContract: true,
          ),
        );
        await expectLater(
          client.submitPrompt(
            sessionId: 'draft-old-gw',
            text: 'audit the app',
            onEvent: (_) {},
            onSent: () {},
          ),
          throwsA(isA<SessionScopeUnsupportedException>()),
        );
        expect(gw.rpcs.where((r) => r.method == 'session.create'), isEmpty);
        expect(gw.rpcs.where((r) => r.method == 'prompt.submit'), isEmpty);
      } finally {
        client.close();
        await gw.close();
      }
    },
  );

  test(
    'Quick Chat stays projectless and attaches files into private scratch',
    () async {
      final gw = _LoopbackScopeGateway();
      await gw.start();
      final client = gw.newClient();
      try {
        client.registerDraftIntent(
          'draft-quick',
          const SessionScopeDraftIntent(
            mode: 'quick_chat',
            idempotencyKey: 'draft:quick',
          ),
        );
        final attached = await client.attachFile(
          sessionId: 'draft-quick',
          name: 'clip.txt',
          dataUrl: 'data:text/plain;base64,aGk=',
        );
        final scope = client.scopeFor('draft-quick')!;
        expect(scope.isQuickChat, isTrue);
        expect(scope.projectId, isNull);
        expect(attached.path, contains('/.hermes/scratch/'));
      } finally {
        client.close();
        await gw.close();
      }
    },
  );

  test(
    'scope_decision server request delivers parent & worker prompts and sends owner response',
    () async {
      final gw = _LoopbackScopeGateway();
      await gw.start();
      final client = gw.newClient();
      final received = <ScopeDecisionRequest>[];
      final eventCompleter = Completer<void>();
      try {
        client.setAsyncEventListener((mobileId, event) {
          if (event.type == 'scope_decision.request') {
            received.add(ScopeDecisionRequest.fromEventData(event.data));
            if (received.length == 2 && !eventCompleter.isCompleted) {
              eventCompleter.complete();
            }
          }
        });
        await client.ensureSession(
          'chat-consent',
          workingDirectory: _LoopbackScopeGateway.voiceBarCwd,
        );
        final storedId = client.storedSessionKeyFor('chat-consent')!;
        final runtimeId = gw.sessionsByStored[storedId]!.runtimeSessionId;

        gw.pushScopeDecision(
          serverRequestId: 'srq-scope-parent',
          requestId: 'sd_parent_1',
          runtimeSessionId: runtimeId,
          storedSessionId: storedId,
          actor: 'parent',
        );
        gw.pushScopeDecision(
          serverRequestId: 'srq-scope-worker',
          requestId: 'sd_worker_1',
          runtimeSessionId: runtimeId,
          storedSessionId: storedId,
          actor: 'subagent',
          subagentId: 'worker-42',
          subagentGoal: 'Inspect sibling repo',
        );
        await eventCompleter.future.timeout(const Duration(seconds: 5));

        expect(received, hasLength(2));
        expect(received[0].actor, 'parent');
        expect(received[1].isSubagent, isTrue);
        expect(received[1].subagentId, 'worker-42');

        await client.respondToScopeDecision(
          requestId: received[0].requestId,
          serverRequestId: received[0].serverRequestId,
          decision: 'deny',
          sessionId: 'chat-consent',
          revision: 1,
        );
        await client.respondToScopeDecision(
          requestId: received[1].requestId,
          serverRequestId: received[1].serverRequestId,
          decision: 'allow_once',
          sessionId: 'chat-consent',
          revision: 1,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(
          gw.serverRequestResponses['srq-scope-parent']?['decision'],
          'deny',
        );
        expect(
          gw.serverRequestResponses['srq-scope-worker']?['decision'],
          'allow_once',
        );
      } finally {
        client.close();
        await gw.close();
      }
    },
  );

  test(
    'a scope card restored under its consent id answers by RPC, not a response frame',
    () async {
      final gw = _LoopbackScopeGateway();
      await gw.start();
      final client = gw.newClient();
      final received = <ScopeDecisionRequest>[];
      final eventCompleter = Completer<void>();
      try {
        client.setAsyncEventListener((mobileId, event) {
          if (event.type == 'scope_decision.request' &&
              !eventCompleter.isCompleted) {
            received.add(ScopeDecisionRequest.fromEventData(event.data));
            eventCompleter.complete();
          }
        });
        await client.ensureSession(
          'chat-consent',
          workingDirectory: _LoopbackScopeGateway.voiceBarCwd,
        );
        final storedId = client.storedSessionKeyFor('chat-consent')!;
        final runtimeId = gw.sessionsByStored[storedId]!.runtimeSessionId;

        // The gateway's consent snapshot: its JSON-RPC id is the consent id.
        gw.pushScopeDecision(
          serverRequestId: 'scr_restored_1',
          requestId: 'scr_restored_1',
          runtimeSessionId: runtimeId,
          storedSessionId: storedId,
          actor: 'parent',
        );
        await eventCompleter.future.timeout(const Duration(seconds: 5));

        await client.respondToScopeDecision(
          requestId: received.single.requestId,
          serverRequestId: received.single.serverRequestId,
          decision: 'switch',
          sessionId: 'chat-consent',
          revision: 1,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(gw.serverRequestResponses, isEmpty);
        final rpc = gw.rpcs.lastWhere(
          (rpc) => rpc.method == 'scope.decision.respond',
        );
        expect(rpc.params['request_id'], 'scr_restored_1');
        expect(rpc.params['decision'], 'switch');
      } finally {
        client.close();
        await gw.close();
      }
    },
  );

  test(
    'projects.discovery_policy.get and .set manage repo scan roots',
    () async {
      final gw = _LoopbackScopeGateway();
      await gw.start();
      final client = gw.newClient();
      try {
        final initial = await client.projects.getDiscoveryPolicy();
        expect(initial.enabled, isFalse);
        expect(initial.roots, isEmpty);

        final updated = await client.projects.setDiscoveryPolicy(
          enabled: true,
          roots: const ['~/Code'],
        );
        expect(updated.enabled, isTrue);
        expect(updated.roots, ['~/Code']);
      } finally {
        client.close();
        await gw.close();
      }
    },
  );
}

// The contextual-visual-reply journey against a REAL Hermes gateway (gen60).
//
// Start the disposable gateway first (isolated HERMES_HOME, real Open Design
// MCP into a hermes-gen60-* TEST project, real design_artifact_export, real
// canvas tools; the model is a DETERMINISTIC DRIVER, see the script header):
//
//   HERMES_AGENT_SOURCE=~/Code/hermes-gen60-gateway \
//     ~/Code/hermes-gen60-testenv/bin/python scripts/visual_journey_gateway.py \
//       --port 18791 --project hermes-gen60-journey-<stamp>
//   HERMES_VISUAL_HARNESS_URL=http://127.0.0.1:18791 \
//     ~/development/flutter/bin/flutter test test/visual_journey_live_gateway_test.dart
//
// Without HERMES_VISUAL_HARNESS_URL every test here is skipped. Set
// HERMES_VISUAL_HARNESS_EXPECT=text-only when the harness gateway offers the
// model no document route (an older gateway without the export helper, or
// gen60 with the shipped tool_search default, see the script's
// --tool-search): the briefing must then degrade to a text reply with no
// artifact card. The full journey needs `--tool-search off`.
//
// Only real client classes are used: DesktopGatewayClient (socket, capability
// negotiation, prompt.submit, canvas RPCs), RemoteFilesClient (the same
// /api/fs/download the media card fetches) and DashboardClient (the stored
// history the chat reloads). Nothing here is a fixture.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/design_artifact.dart';
import 'package:hermes_android/core/models/connection.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/utils/media_tags.dart';

final _harness = Platform.environment['HERMES_VISUAL_HARNESS_URL'];
final _textOnly =
    Platform.environment['HERMES_VISUAL_HARNESS_EXPECT'] == 'text-only';

SavedConnection _connection(String id) {
  final uri = Uri.parse(_harness!);
  return SavedConnection(
    id: id,
    label: 'Visual journey harness',
    host: uri.host,
    port: 8642,
    apiKey: '',
    dashboardPortOverride: uri.port,
    // Gated like a phone's gateway: password login -> cookie -> ws ticket.
    // The login is the harness's throwaway per-run one.
    dashboardProxied: false,
    dashboardUsername: _login['username'] as String,
    dashboardPassword: _login['password'] as String,
    desktopGatewayUrl: _harness,
  );
}

late Map<String, dynamic> _login;

Future<Map<String, dynamic>> _harnessCall(
  String method,
  String path, [
  Map<String, String>? query,
]) async {
  final http = HttpClient();
  try {
    final uri = Uri.parse('$_harness$path').replace(queryParameters: query);
    final request = method == 'POST'
        ? await http.postUrl(uri)
        : await http.getUrl(uri);
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    expect(response.statusCode, 200, reason: body);
    return jsonDecode(body) as Map<String, dynamic>;
  } finally {
    http.close(force: true);
  }
}

/// One turn over the real socket; returns the final assistant text.
Future<String> _turn(
  DesktopGatewayClient client,
  String mobile,
  String text, {
  Map<String, dynamic>? surfaceContext,
}) async {
  final buffer = StringBuffer();
  String? completed;
  await client.submitPrompt(
    sessionId: mobile,
    text: text,
    onSent: () {},
    surfaceContext: surfaceContext,
    onEvent: (StreamEvent event) {
      if (event.type == 'message.delta') {
        buffer.write(event.data['text'] ?? '');
      } else if (event.type == 'message.complete') {
        final full = event.data['text'];
        if (full is String && full.isNotEmpty) completed = full;
      }
    },
  );
  return completed ?? buffer.toString();
}

DesignArtifactRef? _artifactIn(String reply) {
  for (final segment in splitMediaTags(reply)) {
    final media = segment.media;
    if (media == null) continue;
    final ref = DesignArtifactRef.fromPath(media.path);
    if (ref != null) return ref;
  }
  return null;
}

String _sha(List<int> bytes) => sha256.convert(bytes).toString();

/// Downloads [ref] through the real files route and checks the harness served
/// exactly these bytes for this request.
Future<Uint8List> _download(
  SavedConnection connection,
  String mobile,
  DesignArtifactRef ref,
) async {
  final files = RemoteFilesClient.fromConnection(connection);
  addTearDown(files.close);
  final before =
      ((await _harnessCall('GET', '/harness/state'))['downloads'] as List)
          .length;
  final download = await files.download(ref.path);
  final served =
      ((await _harnessCall('GET', '/harness/state'))['downloads'] as List)
          .cast<Map<String, dynamic>>();
  expect(served.length, before + 1, reason: 'one fs/download per fetch');
  expect(served.last['status'], 200);
  expect(served.last['sha256'], _sha(download.bytes));
  expect(download.filename, endsWith('.r${ref.n}.html'));
  return download.bytes;
}

String _headline(Uint8List bytes) => RegExp(
  r'<h1 id="headline">([^<]*)</h1>',
).firstMatch(utf8.decode(bytes))!.group(1)!;

void main() {
  final skip = _harness == null
      ? 'set HERMES_VISUAL_HARNESS_URL to a running '
            'scripts/visual_journey_gateway.py'
      : null;

  setUpAll(() async {
    surfacesEnabled.value = true;
    if (_harness == null) return;
    _login =
        (await _harnessCall('GET', '/harness/state'))['login']
            as Map<String, dynamic>;
  });

  test(
    'briefing journey: create -> question -> headline edit -> older reopen, '
    'real export bytes, stable after a fresh socket',
    () async {
      final connection = _connection('journey-briefing');
      final client = DesktopGatewayClient.fromConnection(connection);
      addTearDown(client.close);
      const mobile = 'mobile-journey-briefing';
      await client.ensureSession(mobile);
      final state0 = await _harnessCall('GET', '/harness/state');
      expect(state0['driver'], 'deterministic');

      // 1. Create.
      final created = await _turn(
        client,
        mobile,
        'Make a one-page briefing about the Atlas slip',
      );
      final r1 = _artifactIn(created);
      if (_textOnly) {
        expect(r1, isNull, reason: 'no helper: text only, no card');
        expect(created, contains('7 Apr'));
        return;
      }
      expect(r1, isNotNull, reason: created);
      expect(r1!.n, 1);
      final r1Bytes = await _download(connection, mobile, r1);
      final meta1 = parseDesignArtifactMeta(r1Bytes);
      expect(meta1, isA<DesignArtifactMetaFound>());
      expect((meta1 as DesignArtifactMetaFound).meta.agreesWith(r1), isTrue);
      expect(_headline(r1Bytes), 'Atlas launch slips two weeks: act now');
      // Offline-complete: nothing the document loads leaves the file.
      final r1Html = utf8.decode(r1Bytes);
      expect(
        RegExp(
          r'''(src|href)\s*=\s*["']https?:|url\(\s*["']?https?:|@import''',
        ).hasMatch(r1Html),
        isFalse,
      );

      // 2. A question while r1 is on screen: answered in text, no revision.
      final question = attachReferentContext(
        'When does beta move to?',
        ArtifactReferent(r1, isHead: true),
      );
      final answer = await _turn(client, mobile, question);
      expect(answer, contains('7 Apr'));
      expect(_artifactIn(answer), isNull);

      // 3. Headline edit from r1 (head): r2, only the headline differs.
      final edit = attachReferentContext(
        'soften the headline',
        ArtifactReferent(r1, isHead: true),
      );
      final r2 = _artifactIn(await _turn(client, mobile, edit));
      expect(r2, isNotNull);
      expect(r2!.n, 2);
      expect(r2.artifactKey, r1.artifactKey);
      final r2Bytes = await _download(connection, mobile, r2);
      expect(_headline(r2Bytes), 'Atlas launch moves two weeks later');
      final changed = _changedLines(r1Html, utf8.decode(r2Bytes));
      expect(
        changed.where((l) => !l.contains('hermes-artifact')),
        hasLength(2),
        reason: 'only the <h1> line differs (plus the meta): $changed',
      );

      // 4. Older reopen: r1 bytes are unchanged and r1 is not the head.
      final history = DesignArtifactHistory([r1, r2]);
      expect(history.isHead(r1), isFalse);
      final r1Again = await _download(connection, mobile, r1);
      expect(_sha(r1Again), _sha(r1Bytes), reason: 'revisions are write-once');
      final olderAsk = attachReferentContext(
        'soften the headline',
        ArtifactReferent(r1, isHead: false),
      );
      final asked = await _turn(client, mobile, olderAsk);
      expect(_artifactIn(asked), isNull, reason: 'non-head: ask, create none');
      expect(asked, contains('r1'));
      final fromOlder = attachReferentContext(
        'soften the headline, start from r1',
        ArtifactReferent(r1, isHead: false),
      );
      final r3 = _artifactIn(await _turn(client, mobile, fromOlder));
      expect(r3, isNotNull);
      expect(r3!.n, 3);
      final r3Meta = parseDesignArtifactMeta(
        await _download(connection, mobile, r3),
      );
      expect((r3Meta as DesignArtifactMetaFound).meta.parentN, 1);
      expect(_sha(await _download(connection, mobile, r2)), _sha(r2Bytes));

      // 5. The wire: each user row on the gateway carries exactly one
      //    referent block, and the stored transcript reloads every card.
      final key = client.storedSessionKeyFor(mobile)!;
      final reopened = DesktopGatewayClient.fromConnection(
        _connection('journey-briefing-reopen'),
      );
      addTearDown(reopened.close);
      final stored = await reopened.dashboard.apiGet(
        'sessions/${Uri.encodeComponent(key)}/messages',
      );
      final rows = (stored['data'] ?? stored['messages']) as List;
      final users = rows
          .cast<Map<String, dynamic>>()
          .where((m) => m['role'] == 'user')
          .map((m) => '${m['content']}')
          .toList();
      expect(users, hasLength(5));
      for (final row in users.skip(1)) {
        expect(kViewingArtifactHeader.allMatches(row), hasLength(1));
        expect(stripReferentContext(row), isNot(contains('[viewing')));
      }
      final reloaded = DesignArtifactHistory([
        for (final m in rows.cast<Map<String, dynamic>>())
          if (m['role'] == 'assistant' &&
              _artifactIn('${m['content']}') != null)
            _artifactIn('${m['content']}')!,
      ]);
      expect(reloaded.revisionsOf(r1).map((r) => r.n), [1, 2, 3]);
      expect(reloaded.isHead(r3), isTrue);

      // 6. Files unreachable: the fetch fails as an error, never as other
      //    bytes, and comes back once the route does.
      await _harnessCall('POST', '/harness/offline', {'on': '1'});
      try {
        await expectLater(
          RemoteFilesClient.fromConnection(connection).download(r1.path),
          throwsA(anything),
        );
      } finally {
        await _harnessCall('POST', '/harness/offline', {'on': '0'});
      }
      expect(_sha(await _download(connection, mobile, r1)), _sha(r1Bytes));
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 6)),
  );

  test(
    'fresh chat: Canvas Ask sends the selection and the agent reads the '
    'selected node from the canvas',
    () async {
      final connection = _connection('journey-canvas');
      final client = DesktopGatewayClient.fromConnection(connection);
      addTearDown(client.close);
      // A brand-new chat: no message has been sent in it yet.
      final mobile =
          'mobile-journey-canvas-${DateTime.now().millisecondsSinceEpoch}';
      await client.ensureSession(mobile);
      if (!client.capabilities.uiCanvasSelection) {
        // An older gateway: the app attaches no selection (canAttachSelection
        // is false), so there is nothing to send. Recorded, not failed.
        markTestSkipped('gateway does not advertise ui.canvas.selection');
        return;
      }

      final canvas = await client.createCanvas(
        sessionId: mobile,
        title: 'Launch plan',
        requestId: 'journey-canvas-create',
      );
      final revision = await client.applyCanvasOps(
        sessionId: mobile,
        surfaceId: canvas.surfaceId,
        baseRevision: canvas.revision,
        requestId: 'journey-canvas-nodes',
        ops: [
          {
            'op': 'create',
            'element': {
              'id': 'payments',
              'kind': 'node',
              'label': 'Payments API',
              'tone': 'warn',
              'x': 0,
              'y': 0,
              'w': 160,
              'h': 60,
            },
          },
          {
            'op': 'create',
            'element': {
              'id': 'ledger',
              'kind': 'node',
              'label': 'Ledger',
              'x': 240,
              'y': 0,
              'w': 160,
              'h': 60,
            },
          },
        ],
      );
      final context = CanvasSelectionWire.context(
        surfaceId: canvas.surfaceId,
        revision: revision,
        elementIds: const ['payments'],
        labels: const ['Payments API'],
      );
      expect(context, isNotNull);

      final reply = await _turn(
        client,
        mobile,
        'What is this one?',
        surfaceContext: context,
      );
      expect(reply, contains('payments is "Payments API"'), reason: reply);
      expect(reply, isNot(contains('ledger')));

      // The model request: the block was in front of the user's words, and
      // the answer came from a canvas_edit read of this chat's canvas.
      final requests =
          ((await _harnessCall('GET', '/harness/requests'))['main'] as List)
              .cast<Map<String, dynamic>>();
      final mine = requests.where(
        (r) => jsonEncode(r).contains('What is this one?'),
      );
      expect(mine, isNotEmpty);
      final last = mine.last['messages'] as List;
      final userRow = last.lastWhere((m) => m['role'] == 'user');
      expect('${userRow['content']}', contains('[canvas selection]'));
      expect('${userRow['content']}', contains('payments "Payments API"'));
      final read = last.where(
        (m) => m['role'] == 'tool' && '${m['content']}'.contains('Ledger'),
      );
      expect(read, isNotEmpty, reason: 'canvas_edit read returned the canvas');
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}

List<String> _changedLines(String a, String b) {
  final left = a.split('\n');
  final right = b.split('\n');
  return [
    ...left.where((l) => !right.contains(l)).map((l) => '-$l'),
    ...right.where((l) => !left.contains(l)).map((l) => '+$l'),
  ];
}

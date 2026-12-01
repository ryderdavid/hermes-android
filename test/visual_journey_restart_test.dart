// After a gateway restart on the same home (test-only; branch test/gen60-journey-odfix).
//
// Run against scripts/visual_journey_gateway.py restarted with the SAME --home as a finished
// visual_journey_live_gateway_test.dart run (optionally --cold-start --od-start-delay N, so Open Design
// is still starting when the resumed session's turn begins):
//
//   HERMES_VISUAL_HARNESS_URL=http://127.0.0.1:<port> \
//   HERMES_VISUAL_EXPECTED_SHAS=1=<sha>,2=<sha>,3=<sha> \
//     flutter test test/visual_journey_restart_test.dart
//
// Real client classes only (DesktopGatewayClient, RemoteFilesClient, DashboardClient). Checks: the stored
// transcript reloads r1..r3 with r3 as head; every revision re-downloads with the hash recorded before the
// restart; and the resumed session can still make a revision through Open Design (r4 from head r3), with
// r1..r3 unchanged.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/design_artifact.dart';
import 'package:hermes_android/core/models/connection.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/remote_files_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/utils/media_tags.dart';

final _harness = Platform.environment['HERMES_VISUAL_HARNESS_URL'];
final _expected = {
  for (final pair
      in (Platform.environment['HERMES_VISUAL_EXPECTED_SHAS'] ?? '').split(','))
    if (pair.contains('='))
      int.parse(pair.split('=')[0]): pair.split('=')[1],
};
late Map<String, dynamic> _login;

SavedConnection _connection(String id) {
  final uri = Uri.parse(_harness!);
  return SavedConnection(
    id: id,
    label: 'Visual journey harness (restart)',
    host: uri.host,
    port: 8642,
    apiKey: '',
    dashboardPortOverride: uri.port,
    dashboardProxied: false,
    dashboardUsername: _login['username'] as String,
    dashboardPassword: _login['password'] as String,
    desktopGatewayUrl: _harness,
  );
}

Future<Map<String, dynamic>> _state() async {
  final http = HttpClient();
  try {
    final request = await http.getUrl(Uri.parse('$_harness/harness/state'));
    final response = await request.close();
    return jsonDecode(await response.transform(utf8.decoder).join())
        as Map<String, dynamic>;
  } finally {
    http.close(force: true);
  }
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

void main() {
  setUpAll(() async {
    surfacesEnabled.value = true;
    if (_harness == null) return;
    _login = (await _state())['login'] as Map<String, dynamic>;
  });

  test(
    'restart: transcript reloads, hashes are identical, the resumed session revises via Open Design',
    () async {
      expect(_expected.keys.toSet(), {1, 2, 3});
      final connection = _connection('journey-restart');
      final client = DesktopGatewayClient.fromConnection(connection);
      addTearDown(client.close);
      final listing = await client.dashboard.apiGet('sessions');
      final sessions = ((listing['sessions'] ?? listing['data']) as List)
          .cast<Map<String, dynamic>>();
      String? key;
      List<Map<String, dynamic>> rows = const [];
      for (final s in sessions) {
        final id = '${s['id'] ?? s['session_id']}';
        final stored = await client.dashboard.apiGet(
          'sessions/${Uri.encodeComponent(id)}/messages',
        );
        final r = ((stored['data'] ?? stored['messages']) as List)
            .cast<Map<String, dynamic>>();
        if (r.any((m) => m['role'] == 'assistant' &&
            _artifactIn('${m['content']}') != null)) {
          key = id;
          rows = r;
          break;
        }
      }
      expect(key, isNotNull, reason: 'the briefing session is in the store');
      final refs = [
        for (final m in rows)
          if (m['role'] == 'assistant' && _artifactIn('${m['content']}') != null)
            _artifactIn('${m['content']}')!,
      ];
      final history = DesignArtifactHistory(refs);
      expect(history.revisionsOf(refs.first).map((r) => r.n), [1, 2, 3]);
      final r3 = refs.firstWhere((r) => r.n == 3);
      expect(history.isHead(r3), isTrue);

      final files = RemoteFilesClient.fromConnection(connection);
      addTearDown(files.close);
      for (final ref in refs) {
        final download = await files.download(ref.path);
        expect(_sha(download.bytes), _expected[ref.n],
            reason: 'r${ref.n} re-downloads byte-identical after the restart');
      }

      // The resumed session (stored key) asks for a change to the head: r4.
      await client.ensureSession(key!);
      final buffer = StringBuffer();
      String? completed;
      await client.submitPrompt(
        sessionId: key,
        text: attachReferentContext(
          'soften the headline',
          ArtifactReferent(r3, isHead: true),
        ),
        onSent: () {},
        onEvent: (StreamEvent event) {
          if (event.type == 'message.delta') {
            buffer.write(event.data['text'] ?? '');
          } else if (event.type == 'message.complete') {
            final full = event.data['text'];
            if (full is String && full.isNotEmpty) completed = full;
          }
        },
      );
      final reply = completed ?? buffer.toString();
      final r4 = _artifactIn(reply);
      expect(r4, isNotNull, reason: reply);
      expect(r4!.n, 4);
      expect(r4.artifactKey, r3.artifactKey);
      final r4Meta = parseDesignArtifactMeta((await files.download(r4.path)).bytes);
      expect((r4Meta as DesignArtifactMetaFound).meta.parentN, isNull);
      for (final ref in refs) {
        expect(_sha((await files.download(ref.path)).bytes), _expected[ref.n],
            reason: 'r${ref.n} is write-once');
      }
    },
    skip: _harness == null ? 'set HERMES_VISUAL_HARNESS_URL' : null,
    timeout: const Timeout(Duration(minutes: 4)),
  );
}

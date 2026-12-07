// The chat the Step 0 workspace measurement opens (openspec
// surface-guardrails-and-baseline, GB-D7, task 0.3): the real ChatScreen on
// a fake gateway and a stored history that drew one canvas. Only the canvas
// page is real on a device, so what is timed is the app's own path from the
// transcript card to the bundled page.
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../test/support/canvas_chat_drawer_fixture.dart'
    show canvasChatRowsBefore;
import '../../test/support/fake_canvas.dart';
import '../../test/support/fake_voice_composer_adapter.dart';

/// `web/canvas/fixtures/sample-document.json`, embedded: the device has no
/// copy of the repository. A unit test keeps the two equal.
const s0bSampleDocumentJson = r'''
{
  "schema": 1,
  "elements": [
    {"id": "g_plan", "kind": "group", "label": "Release plan", "x": 0, "y": 0, "w": 560, "h": 300},
    {"id": "n_start", "kind": "node", "label": "Start", "x": 32, "y": 64, "w": 140, "h": 56, "shape": "pill", "tone": "info", "parent": "g_plan"},
    {"id": "n_check", "kind": "node", "label": "Tests pass?", "x": 220, "y": 44, "w": 150, "h": 96, "shape": "diamond", "tone": "warn", "parent": "g_plan"},
    {"id": "n_ship", "kind": "node", "label": "Ship", "x": 400, "y": 64, "w": 130, "h": 56, "tone": "ok", "parent": "g_plan", "data": {"owner": "ryder", "weight": 3}},
    {"id": "n_fix", "kind": "node", "label": "Fix the build", "x": 220, "y": 200, "w": 150, "h": 56, "shape": "box", "tone": "bad", "parent": "g_plan", "x_reviewed_by": "someone"},
    {"id": "t_reminder", "kind": "note", "label": "Remember the changelog", "x": 600, "y": 20, "w": 180, "h": 100, "tone": "neutral"},
    {"id": "i_shot", "kind": "image", "label": "Screenshot", "x": 600, "y": 160, "w": 240, "h": 180, "image_id": "img_shot_1", "alt": "The settings screen"},
    {"id": "t_pin", "kind": "note", "label": "This button is misaligned", "x": 760, "y": 180, "w": 160, "h": 70, "tone": "warn", "parent": "i_shot"},
    {"id": "c_thread", "kind": "card", "label": "Model picker", "x": 0, "y": 340, "w": 260, "h": 176, "ref": {"kind": "thread", "id": "thr_8f2a"}},
    {"id": "c_bead", "kind": "card", "label": "Canvas page", "x": 290, "y": 340, "w": 260, "h": 176, "ref": {"kind": "bead", "id": "herm-42"}},
    {"id": "c_lost", "kind": "card", "label": "Old session", "x": 580, "y": 380, "w": 260, "h": 176, "ref": {"kind": "session", "id": "sess_gone"}},
    {"id": "s_scribble", "kind": "stroke", "label": "Hand-drawn arrow", "x": 880, "y": 20, "w": 140, "h": 90, "points": [[0, 0], [40, 30], [120, 80]], "pressure": 0.5},
    {"id": "e_start_check", "kind": "edge", "label": "", "source": "n_start", "target": "n_check"},
    {"id": "e_check_ship", "kind": "edge", "label": "yes", "source": "n_check", "target": "n_ship"},
    {"id": "e_check_fix", "kind": "edge", "label": "no", "source": "n_check", "target": "n_fix", "directed": true, "x_style": "dashed"},
    {"id": "e_note_ship", "kind": "edge", "label": "", "source": "t_reminder", "target": "n_ship", "directed": false}
  ],
  "engine_data": {"engine": "some_other_engine", "version": "9.9", "data": {"camera": {"x": 12, "y": 34, "z": 0.75}, "page": "p1"}}
}
''';

/// `web/canvas/fixtures/sample-facts.json`, embedded.
const s0bSampleFactsJson = r'''
{
  "c_thread": {"title": "Fix the model picker", "status": "running", "detail": "Running the test suite", "progress": 0.6, "read_at": "2026-11-28T09:14:03Z", "stale": false},
  "c_lost": {"title": "Old session", "status": "done", "read_at": "2026-11-27T18:02:00Z", "stale": true}
}
''';

/// The real ChatScreen on fakes, with the canvas history of the drawer
/// tests. [pageBackend] stands in for the WebView in widget tests; on a
/// device it is `null`, so the canvas opens in the real trusted host view.
Widget s0bChatScreen({TrustedHostBackend Function()? pageBackend}) {
  final gateway = FakeCanvasGateway(
    document: jsonDecode(s0bSampleDocumentJson) as Map<String, dynamic>,
    facts: jsonDecode(s0bSampleFactsJson) as Map<String, dynamic>,
    actions: const ['ask_about', 'start_thread'],
  );
  final rows = canvasChatRowsBefore;
  return ChatScreen(
    connection: SavedConnection(
      id: 's0b-fixture',
      label: 'S0b fixture',
      host: 's0b-fixture.invalid',
      port: 8642,
      apiKey: 'fixture',
    ),
    session: Session(
      id: 's0b-session',
      title: 'Canvas chat',
      model: 'fixture-model',
      source: 'api_server',
      messageCount: rows.length,
      isActive: true,
      preview: '',
      startedAt: 1,
    ),
    testApiClient: ApiClient(
      baseUrl: 'https://s0b-fixture.invalid',
      apiKey: 'fixture',
      httpClient: MockClient(
        (request) async => http.Response(
          jsonEncode(
            request.url.path.endsWith('/messages')
                ? {'data': rows}
                : <String, dynamic>{},
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    ),
    testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
    testSurfacesGateway: gateway,
    testDesktopAsyncEventHook: TestDesktopAsyncEventHook(),
    testCanvasPageBackend: pageBackend,
  );
}

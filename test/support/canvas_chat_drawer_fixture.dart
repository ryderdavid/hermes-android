// The Canvas chat drawer fixture shared by the ChatScreen drawer tests and
// the drawer goldens (openspec android-canvas-chat-drawer): a chat that drew
// a canvas, the Ask follow-up turn, and the Fold cover and unfolded sizes.
import 'dart:convert';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_canvas.dart';
import 'fake_voice_composer_adapter.dart';

const canvasAskHidden =
    '[surface action]\nsurface: release_plan ($fakeCanvasId, revision 4)\n'
    'action: ask_about\ncontext: {"element_id":"n_fix"}';
const canvasAskReplyText =
    'Fix the build is blocked on the flaky integration test.';

final canvasChatRowsBefore = <Map<String, dynamic>>[
  {'id': 1, 'role': 'user', 'content': 'Draw the release plan'},
  {
    'id': 2,
    'role': 'assistant',
    'content': 'Here it is.',
    'tool_calls': [
      {
        'id': 'call_1',
        'type': 'function',
        'function': {'name': 'ui_canvas', 'arguments': '{}'},
      },
    ],
  },
  {
    'id': 3,
    'role': 'tool',
    'tool_call_id': 'call_1',
    'tool_name': 'ui_canvas',
    'content': 'Canvas release_plan shown.',
    'display_kind': 'ui_surface',
    'display_metadata': {
      'surface_id': fakeCanvasId,
      'name': 'release_plan',
      'renderer': 'canvas',
      'revision': 4,
      'title': 'Release plan',
      'status': 'ready',
      'fallback_text': 'Release plan.',
    },
  },
  {'id': 4, 'role': 'assistant', 'content': 'Tap a step to ask about it.'},
];

final canvasChatRowsAfter = canvasChatRowsAfterAsk(canvasChatRowsBefore);

/// [before], then the hidden Ask turn and its reply.
List<Map<String, dynamic>> canvasChatRowsAfterAsk(
  List<Map<String, dynamic>> before,
) => [
  ...before,
  {
    'id': before.length + 1,
    'role': 'user',
    'content': canvasAskHidden,
    'display_kind': 'hidden',
  },
  {'id': before.length + 2, 'role': 'assistant', 'content': canvasAskReplyText},
];

/// A chat whose gateway, event stream and canvas pages are fakes.
class CanvasDrawerChat {
  CanvasDrawerChat({
    FakeCanvasPage Function()? newPage,
    List<Map<String, dynamic>>? history,
  }) : _newPage = newPage ?? FakeCanvasPage.new,
       before = history ?? canvasChatRowsBefore,
       rows = history ?? canvasChatRowsBefore;

  final FakeCanvasGateway gateway = FakeCanvasGateway(
    document: pageSampleDocument(),
    facts: pageSampleFacts(),
    actions: const ['ask_about', 'start_thread'],
  );
  final TestDesktopAsyncEventHook hook = TestDesktopAsyncEventHook();
  final FakeCanvasPage Function() _newPage;
  final List<FakeCanvasPage> pages = [];

  /// The stored history before Ask, and what the server returns now.
  final List<Map<String, dynamic>> before;
  List<Map<String, dynamic>> rows;

  /// The stored history once the Ask turn is answered.
  List<Map<String, dynamic>> get after => canvasChatRowsAfterAsk(before);

  FakeCanvasPage get page => pages.last;

  void send(String type, [Map<String, dynamic> data = const {}]) =>
      hook.handler!(StreamEvent(type: type, data: {...data}));

  /// The real ChatScreen on this chat's fakes.
  Widget screen() => ChatScreen(
    connection: SavedConnection(
      id: 'drawer-fixture',
      label: 'Drawer fixture',
      host: 'drawer-fixture.invalid',
      port: 8642,
      apiKey: 'fixture',
    ),
    session: Session(
      id: 'drawer-session',
      title: 'Canvas chat',
      model: 'fixture-model',
      source: 'api_server',
      messageCount: before.length,
      isActive: true,
      preview: '',
      startedAt: 1,
    ),
    testApiClient: ApiClient(
      baseUrl: 'https://drawer-fixture.invalid',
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
    testDesktopAsyncEventHook: hook,
    testCanvasPageBackend: () {
      final page = _newPage();
      pages.add(page);
      return page;
    },
  );
}

const canvasDrawerCover = Size(412, 892);
const canvasDrawerUnfolded = Size(884, 1000);

final canvasDrawerHalfOpenHinge = DisplayFeature(
  bounds: const Rect.fromLTWH(440, 0, 4, 1000),
  type: DisplayFeatureType.hinge,
  state: DisplayFeatureState.postureHalfOpened,
);

/// Answers the image picker with nothing, for the length of the test.
void mockCanvasImagePicker() {
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(picker, (_) async => null);
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, null),
  );
}

/// Opens the canvas from its transcript card and lets the page load.
Future<void> openCanvasFromCard(
  WidgetTester tester,
  CanvasDrawerChat chat,
) async {
  final expand = find.byKey(const Key('surface-card-expand'));
  await tester.ensureVisible(expand);
  await tester.pumpAndSettle();
  await tester.tap(expand);
  await tester.pumpAndSettle();
  chat.page.ready();
  await tester.pumpAndSettle();
}

/// The follow-up turn that answers Ask, as the gateway sends it.
Future<void> deliverCanvasAskReply(
  WidgetTester tester,
  CanvasDrawerChat chat,
) async {
  chat
    ..send('message.start', {})
    ..send('message.delta', {'text': 'Fix the build is blocked '});
  await tester.pump();
  chat.send('message.delta', {'text': 'on the flaky integration test.'});
  await tester.pump();
  chat.rows = chat.after;
  final user = chat.before.length + 1;
  chat.send('message.complete', {
    'persisted_turn': {
      'complete': true,
      'final_assistant_row_id': user + 1,
      'row_ids': [user, user + 1],
      'user_row_id': user,
    },
    'status': 'complete',
    'text': canvasAskReplyText,
    'usage': <String, dynamic>{},
  });
  await tester.pump();
  await tester.pumpAndSettle();
}

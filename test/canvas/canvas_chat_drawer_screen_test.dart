// The Canvas chat drawer in the real ChatScreen (openspec
// android-canvas-chat-drawer): the chat's own transcript and composer over
// a canvas that never moves; Ask opens a peek, a reply never opens the
// drawer, and an unread reply is counted until it is on screen.
import 'dart:convert';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/surfaces/workspace/workspace_chat_drawer.dart';
import 'package:hermes_android/core/widgets/reply_footer.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/animation_settle.dart';
import '../support/fake_canvas.dart';
import '../support/fake_voice_composer_adapter.dart';

const _hidden =
    '[surface action]\nsurface: release_plan ($fakeCanvasId, revision 4)\n'
    'action: ask_about\ncontext: {"element_id":"n_fix"}';
const _replyText = 'Fix the build is blocked on the flaky integration test.';

final _before = <Map<String, dynamic>>[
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

final _after = <Map<String, dynamic>>[
  ..._before,
  {'id': 5, 'role': 'user', 'content': _hidden, 'display_kind': 'hidden'},
  {'id': 6, 'role': 'assistant', 'content': _replyText},
];

class _Chat {
  _Chat(this.gateway, this.hook);
  final FakeCanvasGateway gateway;
  final TestDesktopAsyncEventHook hook;
  final List<FakeCanvasPage> pages = [];
  List<Map<String, dynamic>> rows = _before;

  FakeCanvasPage get page => pages.last;

  void send(String type, [Map<String, dynamic> data = const {}]) =>
      hook.handler!(StreamEvent(type: type, data: {...data}));
}

const _cover = Size(412, 892);
const _unfolded = Size(884, 1000);

final _halfOpenHinge = DisplayFeature(
  bounds: const Rect.fromLTWH(440, 0, 4, 1000),
  type: DisplayFeatureType.hinge,
  state: DisplayFeatureState.postureHalfOpened,
);

Future<_Chat> _pumpChat(
  WidgetTester tester, {
  Size size = _cover,
  List<DisplayFeature> features = const [],
  bool reduceMotion = false,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  tester.view.displayFeatures = features;
  addTearDown(tester.view.reset);
  if (reduceMotion) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(picker, (_) async => null);
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, null),
  );
  final chat = _Chat(
    FakeCanvasGateway(
      document: pageSampleDocument(),
      facts: pageSampleFacts(),
      actions: const ['ask_about', 'start_thread'],
    ),
    TestDesktopAsyncEventHook(),
  );
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: preferredSupportedLocales(),
      localeListResolutionCallback: resolvePreferredLocale,
      home: ChatScreen(
        connection: SavedConnection(
          id: 'drawer-fixture',
          label: 'Drawer fixture',
          host: 'drawer-fixture.invalid',
          port: 8642,
          apiKey: 'fixture',
        ),
        session: const Session(
          id: 'drawer-session',
          title: 'Canvas chat',
          model: 'fixture-model',
          source: 'api_server',
          messageCount: 4,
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
                    ? {'data': chat.rows}
                    : <String, dynamic>{},
              ),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        ),
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
        testSurfacesGateway: chat.gateway,
        testDesktopAsyncEventHook: chat.hook,
        testCanvasPageBackend: () {
          final page = FakeCanvasPage();
          chat.pages.add(page);
          return page;
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return chat;
}

/// Opens the canvas from its transcript card and lets the page load.
Future<void> _openCanvas(WidgetTester tester, _Chat chat) async {
  final expand = find.byKey(const Key('surface-card-expand'));
  await tester.ensureVisible(expand);
  await tester.pumpAndSettle();
  await tester.tap(expand);
  await tester.pumpAndSettle();
  chat.page.ready();
  await tester.pumpAndSettle();
}

final _canvas = find.byKey(const Key('fake-canvas-page'));
final _transcript = find.byKey(const Key('canvas-chat-transcript-tap'));
final _handle = find.byKey(const Key('canvas-chat-handle'));
final _count = find.byKey(const Key('canvas-chat-count'));

double _transcriptHeight(WidgetTester tester) =>
    tester.getSize(_transcript).height;

String _handleLabel(WidgetTester tester) => tester.getSemantics(_handle).label;

/// The follow-up turn that answers Ask, as the gateway sends it.
Future<void> _deliverReply(WidgetTester tester, _Chat chat) async {
  chat
    ..send('message.start', {})
    ..send('message.delta', {'text': 'Fix the build is blocked '});
  await tester.pump();
  chat.send('message.delta', {'text': 'on the flaky integration test.'});
  await tester.pump();
  chat.rows = _after;
  chat.send('message.complete', {
    'persisted_turn': {
      'complete': true,
      'final_assistant_row_id': 6,
      'row_ids': [5, 6],
      'user_row_id': 5,
    },
    'status': 'complete',
    'text': _replyText,
    'usage': <String, dynamic>{},
  });
  await tester.pump();
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  for (final (name, size, features, reduce) in [
    ('cover', _cover, const <DisplayFeature>[], false),
    ('unfolded half-open hinge', _unfolded, [_halfOpenHinge], false),
    ('cover, reduced motion', _cover, const <DisplayFeature>[], true),
  ]) {
    testWidgets('$name: Ask opens a peek; a reply after collapsing never '
        'opens the drawer and stays unread until reopened; the canvas never '
        'moves', (tester) async {
      final semantics = tester.ensureSemantics();
      final announcements = <String>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (
            message,
          ) async {
            final data = (message as Map)['data'];
            if (message['type'] == 'announce' && data is Map) {
              announcements.add('${data['message']}');
            }
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility,
              null,
            ),
      );
      final chat = await _pumpChat(
        tester,
        size: size,
        features: features,
        reduceMotion: reduce,
      );
      await _openCanvas(tester, chat);
      final trailing = size.width >= 600;

      // The chat is a drawer over the canvas, with its composer.
      expect(find.byKey(const Key('canvas-chat-drawer')), findsOneWidget);
      expect(find.byKey(const Key('canvas-chat-composer')), findsOneWidget);
      final canvasElement = tester.element(_canvas);
      final canvasSize = tester.getSize(_canvas);
      if (trailing) {
        // The trailing drawer fills the region after the separating hinge.
        expect(tester.getTopLeft(_handle).dx, greaterThanOrEqualTo(444));
        expect(_transcriptHeight(tester), greaterThan(200));
      } else {
        expect(_transcriptHeight(tester), 0, reason: 'starts collapsed');
      }

      // Select a node and Ask about it.
      chat.page
        ..say('selection', {
          'ids': ['n_fix'],
          'labels': ['Fix the build'],
        })
        ..say('viewport', {'x': 120, 'y': -40, 'zoom': 1.25});
      await tester.pumpAndSettle();
      chat.page.say('action', {'name': 'ask_about', 'element_id': 'n_fix'});
      // The waiting mark morphs until the reply: fixed frames, not settle.
      await settle(tester);
      expect(
        chat.gateway.paramsOf('ui.surface.action').single['action'],
        CanvasAction.askAbout,
      );
      expect(_transcriptHeight(tester), greaterThan(100), reason: 'peek');
      expect(find.text('Waiting for Hermes…'), findsOneWidget);
      // The drawer says it: no "sent" note over the canvas, one
      // announcement.
      expect(find.byKey(const Key('canvas-note')), findsNothing);
      expect(announcements, [
        'Asked Hermes about Fix the build. Waiting for a reply.',
      ]);
      expect(_handleLabel(tester), contains('Waiting for Hermes'));

      // The owner tucks the chat away while Hermes replies.
      await tester.tap(_handle);
      await settle(tester);
      expect(_transcriptHeight(tester), 0);

      await _deliverReply(tester, chat);
      // Never opened by the reply.
      expect(_transcriptHeight(tester), 0);
      expect(find.text('1 new reply'), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.descendant(of: _count, matching: find.byType(Text)),
            )
            .data,
        '1',
      );
      expect(_handleLabel(tester), contains('1 unread reply'));
      // Announced once, politely, with the unread count.
      expect(announcements.where((a) => a.startsWith('Hermes replied')), [
        'Hermes replied. 1 unread reply',
      ]);
      expect(find.byKey(const Key('canvas-chat-unread-dot')), findsOneWidget);
      expect(
        find.byKey(const Key('canvas-chat-arrival-pulse')),
        findsNothing,
        reason: 'one cue, then still: pumpAndSettle completed',
      );

      // The stored history is read: the same reply, still one unread.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('1 new reply'), findsOneWidget);
      expect(_transcriptHeight(tester), 0);

      // The canvas never moved, was never reloaded, kept camera and
      // selection.
      expect(tester.element(_canvas), same(canvasElement));
      expect(tester.getSize(_canvas), canvasSize);
      expect(chat.pages, hasLength(1));
      expect(chat.page.disposed, isFalse);
      expect(chat.page.of('init'), hasLength(1));
      expect(chat.page.of('hint'), isEmpty);

      // Reopen: the reply is shown, and then it is read.
      await tester.tap(_handle);
      await tester.pumpAndSettle();
      expect(_transcriptHeight(tester), greaterThan(100));
      expect(
        find.descendant(
          of: _transcript,
          matching: find.textContaining(_replyText),
        ),
        findsOneWidget,
      );
      // Marked as new above the reply, until the drawer is collapsed.
      expect(find.byKey(const Key('canvas-chat-new-divider')), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('canvas-chat-new-divider'))).dy,
        lessThan(
          tester
              .getTopLeft(
                find.descendant(
                  of: _transcript,
                  matching: find.textContaining(_replyText),
                ),
              )
              .dy,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(_count, findsNothing);
      expect(find.text('1 new reply'), findsNothing);
      expect(_handleLabel(tester), contains('No unread replies'));
      // The "New" line stays while the drawer is open, through a stored
      // history read and expanding, and goes once it is collapsed.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      if (!trailing) {
        // (On the trailing drawer the chevron hides it.)
        await tester.tap(find.byKey(const Key('canvas-chat-expand')));
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const Key('canvas-chat-new-divider')), findsOneWidget);
      if (!trailing) {
        await tester.tap(_handle);
        await tester.pumpAndSettle();
        await tester.tap(_handle);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('canvas-chat-new-divider')), findsNothing);
      }
      expect(tester.getSize(_canvas), canvasSize);
      expect(tester.element(_canvas), same(canvasElement));
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }

  testWidgets('reopening right after the reply, before the stored history is '
      'read, shows the New line above it and reads it', (tester) async {
    final chat = await _pumpChat(tester);
    await _openCanvas(tester, chat);
    chat.page.say('selection', {
      'ids': ['n_fix'],
      'labels': ['Fix the build'],
    });
    await tester.pumpAndSettle();
    chat.page.say('action', {'name': 'ask_about', 'element_id': 'n_fix'});
    await settle(tester);
    await tester.tap(_handle);
    await settle(tester);
    await _deliverReply(tester, chat);
    expect(find.text('1 new reply'), findsOneWidget);
    await tester.tap(_handle);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('canvas-chat-new-divider')), findsOneWidget);
    expect(find.text('1 new reply'), findsNothing);
    // The stored history replaces the live row: still one line, one reply.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('canvas-chat-new-divider')), findsOneWidget);
    expect(
      find.descendant(
        of: _transcript,
        matching: find.textContaining(_replyText),
      ),
      findsOneWidget,
    );
    expect(_count, findsNothing);
  });

  testWidgets('the drawer holds the chat\'s own transcript and draft; Back '
      'collapses, then closes; the transcript returns with its scroll', (
    tester,
  ) async {
    final chat = await _pumpChat(tester);
    // Where the reply actions sit under the last reply, in the chat.
    List<double> footerOffsets() {
      final copy = tester.getTopLeft(find.byKey(ReplyFooter.copyKey).last);
      final branch = tester.getTopLeft(find.byKey(ReplyFooter.branchKey).last);
      final reply = tester.getTopLeft(find.byKey(ReplyFooter.replyKey).last);
      return [branch.dx - copy.dx, reply.dx - copy.dx, branch.dy - copy.dy];
    }

    final inChat = footerOffsets();
    final scrollable = find
        .descendant(
          of: find.byKey(const ValueKey<String>('chat-transcript')),
          matching: find.byType(Scrollable),
        )
        .first;
    final stateBefore = tester.state<ScrollableState>(scrollable);
    await tester.enterText(find.byType(TextField).last, 'half a thought');
    await tester.pump();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    await _openCanvas(tester, chat);
    // One transcript: inside the drawer, the same scroll position object.
    expect(find.byKey(const Key('chat-load-older')), findsNothing);
    final inDrawer = find.descendant(
      of: _transcript,
      matching: find.descendant(
        of: find.byKey(const ValueKey<String>('chat-transcript')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(inDrawer, findsWidgets);
    expect(tester.state<ScrollableState>(inDrawer.first), same(stateBefore));
    // The draft is the chat's own.
    expect(find.text('half a thought'), findsWidgets);

    // Open, then Back collapses the drawer before closing the workspace.
    await tester.tap(_handle);
    await tester.pumpAndSettle();
    expect(_transcriptHeight(tester), greaterThan(100));
    // The reply footer's actions are in the drawer, in the same order and
    // positions as in the chat.
    expect(
      find.descendant(
        of: _transcript,
        matching: find.byKey(ReplyFooter.copyKey),
      ),
      findsWidgets,
    );
    expect(footerOffsets(), inChat);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_transcriptHeight(tester), 0);
    expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
    expect(chat.page.disposed, isTrue);
    // The transcript is back in the chat with the same position.
    expect(tester.state<ScrollableState>(scrollable), same(stateBefore));
    expect(find.text('half a thought'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Back hides the keyboard first, keeping the draft and the '
      'drawer; reopening keeps the scroll position', (tester) async {
    final chat = await _pumpChat(tester);
    await _openCanvas(tester, chat);
    await tester.tap(_handle);
    await tester.pumpAndSettle();
    final scrollable = find
        .descendant(
          of: _transcript,
          matching: find.descendant(
            of: find.byKey(const ValueKey<String>('chat-transcript')),
            matching: find.byType(Scrollable),
          ),
        )
        .first;
    // Scroll up away from the end.
    final position = tester.state<ScrollableState>(scrollable).position;
    position.jumpTo(position.maxScrollExtent / 2);
    await tester.pumpAndSettle();
    final scrolled = position.pixels;
    final field = find.descendant(
      of: find.byKey(const Key('canvas-chat-composer')),
      matching: find.byType(TextField),
    );
    await tester.showKeyboard(field);
    await tester.enterText(field, 'about 04A');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    // The keyboard went; the drawer is still open and the draft is kept.
    final focused = FocusManager.instance.primaryFocus?.context;
    expect(focused?.findAncestorWidgetOfExactType<EditableText>(), isNull);
    expect(_transcriptHeight(tester), greaterThan(100));
    expect(find.text('about 04A'), findsWidgets);
    // Collapse and reopen: the same place in the transcript.
    await tester.tap(_handle);
    await tester.pumpAndSettle();
    await tester.tap(_handle);
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      closeTo(scrolled, 1),
    );
    expect(find.text('about 04A'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  for (final (name, size, features) in [
    ('cover', _cover, const <DisplayFeature>[]),
    ('unfolded', _unfolded, [_halfOpenHinge]),
  ]) {
    testWidgets('$name: an approval request is reachable with the draft kept', (
      tester,
    ) async {
      final chat = await _pumpChat(tester, size: size, features: features);
      await _openCanvas(tester, chat);
      final field = find.descendant(
        of: find.byKey(const Key('canvas-chat-composer')),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'next idea');
      await tester.pump();
      if (size.width >= 600) {
        // The owner had hidden the trailing drawer.
        await tester.tap(_handle);
        await tester.pumpAndSettle();
        expect(_transcriptHeight(tester), 0);
      }
      chat.send('approval.request', {
        'request_id': 'g-1',
        'command': 'pandoc plan.html -o plan.pdf',
        'description': 'Converts the plan to PDF.',
        'choices': ['once', 'deny'],
      });
      await settle(tester);
      expect(find.text('Converts the plan to PDF.'), findsOneWidget);
      if (size.width >= 600) {
        // Beside the canvas: the trailing drawer shows the card.
        expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
        expect(_transcriptHeight(tester), greaterThan(100));
      } else {
        // Covering: the chat returns, as for any covering workspace.
        expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
      }
      expect(find.text('next idea'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Back closes an open canvas dialog before the drawer', (
    tester,
  ) async {
    final chat = await _pumpChat(tester);
    await _openCanvas(tester, chat);
    await tester.tap(_handle);
    await tester.pumpAndSettle();
    chat.page.say('ui_state', {'dialog': true});
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(chat.page.of('back'), hasLength(1));
    expect(_transcriptHeight(tester), greaterThan(100), reason: 'still open');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_transcriptHeight(tester), 0);
    expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
  });

  testWidgets('the keyboard moves the drawer, never the canvas', (
    tester,
  ) async {
    final chat = await _pumpChat(tester);
    await _openCanvas(tester, chat);
    final canvasSize = tester.getSize(_canvas);
    // The page is told what the title bar and the drawer cover, and again
    // when the drawer opens.
    final collapsed = chat.page.of('insets').last;
    expect(collapsed['top'] as num, greaterThan(40));
    expect(collapsed['bottom'] as num, greaterThan(60));
    await tester.tap(_handle);
    await tester.pumpAndSettle();
    expect(
      chat.page.of('insets').last['bottom'] as num,
      greaterThan((collapsed['bottom'] as num) + 100),
    );
    await tester.tap(_handle);
    await tester.pumpAndSettle();
    expect(chat.page.of('insets').last['bottom'], collapsed['bottom']);
    expect(tester.getSize(_canvas), canvasSize);
    final composer = find.byKey(const Key('canvas-chat-composer'));
    final composerBottom = tester.getBottomLeft(composer).dy;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(tester.getSize(_canvas), canvasSize);
    expect(tester.getBottomLeft(composer).dy, lessThan(composerBottom - 250));
    // The page is told what the drawer covers, so its toolbar moves too.
    final insets = chat.page.of('insets');
    expect(insets, isNotEmpty);
    expect(insets.last['bottom'] as num, greaterThan(300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a large-text cover screen skips peek', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final chat = await _pumpChat(tester, size: const Size(360, 640));
    await _openCanvas(tester, chat);
    await tester.tap(_handle);
    await tester.pumpAndSettle();
    // Straight to expanded: the chevron now offers less, not more.
    expect(_transcriptHeight(tester), greaterThan(0));
    expect(find.byTooltip('Show less of the chat'), findsOneWidget);
    await tester.tap(find.byKey(const Key('canvas-chat-expand')));
    await tester.pumpAndSettle();
    expect(_transcriptHeight(tester), 0, reason: 'no peek to step down to');
    expect(tester.takeException(), isNull);
  });

  test('controller: posture changes carry the open state over', () {
    final controller = WorkspaceChatDrawerController()
      ..syncPosture(trailing: false, peekAvailable: true);
    expect(controller.isOpen, isFalse);
    controller.syncPosture(trailing: true, peekAvailable: true);
    expect(controller.isOpen, isFalse, reason: 'collapsed stays hidden');
    controller.open();
    controller.syncPosture(trailing: false, peekAvailable: true);
    expect(controller.bottom, ChatDrawerState.peek);
  });
}

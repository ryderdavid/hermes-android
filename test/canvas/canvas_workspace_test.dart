// The canvas renderer as the chat uses it: ChatSurfacesBinding, its store,
// the workspace host and the real CanvasSurfaceRenderer, over an in-memory
// gateway and a stand-in for the page.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show MethodCall, StandardMethodCodec;
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_binding.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_chrome.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_preview.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_wire.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/surfaces/workspace/surface_workspace.dart';
import 'package:hermes_android/core/surfaces/workspace/workspace_chat_drawer.dart';
import 'package:hermes_android/core/trusted_host/t1_host_pool.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';
import 'package:hermes_android/core/trusted_host/webview_reclaim.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/widgets/trusted_host_view.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_canvas.dart';
import '../support/fake_platform_views.dart';

class _Harness {
  _Harness(this.gateway);

  final FakeCanvasGateway gateway;
  late final ChatSurfacesBinding binding;
  final SurfaceWorkspaceController workspace = SurfaceWorkspaceController();
  final List<FakeCanvasPage> pages = [];
  final List<Uint8List> shared = [];
  final List<String> opened = [];
  int _requests = 0;

  FakeCanvasPage get page => pages.last;
  ChatCanvasBinding get canvas => binding.canvas;
  CanvasSession get session => canvas.session(gateway.surfaceId)!;

  List<String> get appliedIds => [
    for (final p in gateway.paramsOf(CanvasRpc.apply))
      p['request_id'] as String,
  ];
}

Future<_Harness> _pump(
  WidgetTester tester, {
  FakeCanvasGateway? gateway,
  Size size = const Size(412, 892),
  ThemeData? theme,
  WorkspaceChatDrawerController? chatDrawer,
  bool parked = false,
}) async {
  final harness = _Harness(
    gateway ??
        FakeCanvasGateway(
          document: pageSampleDocument(),
          facts: pageSampleFacts(),
        ),
  );
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final binding = ChatSurfacesBinding(
    gateway: harness.gateway,
    localState: SurfaceLocalStateStore(
      scope: 'canvas-test',
      preferences: SharedPreferences.getInstance(),
      debounce: const Duration(milliseconds: 10),
    ),
  )..workspace = harness.workspace;
  harness.binding = binding;
  binding.canvas
    ..gateway = harness.gateway
    ..newRequestId = (() => 'req-${++harness._requests}')
    ..newController = () {
      final page = FakeCanvasPage();
      harness.pages.add(page);
      return TrustedHostController(backend: page);
    }
    ..displayCopy = ((bytes) async =>
        'data:image/png;base64,${base64Encode(bytes)}')
    ..retryDelay = const Duration(seconds: 3)
    ..shareImage = ((png, title) async => harness.shared.add(png))
    ..openers = CanvasRefOpeners(
      openThread: (context, id) async {
        harness.opened.add('thread:$id');
        return id == 'thr_8f2a';
      },
      openSession: (context, id) async {
        harness.opened.add('session:$id');
        return false;
      },
    );
  harness.gateway.onEvent = binding.applyEvent;
  addTearDown(() {
    binding.dispose();
    harness.workspace.dispose();
  });
  binding.applyEvent(SurfaceEventType.snapshot, {
    'surface': harness.gateway.envelopeJson(),
  });
  await tester.pumpWidget(
    ValueListenableBuilder<ThemeData?>(
      valueListenable: _theme,
      builder: (context, override, _) => MaterialApp(
        theme: override ?? theme ?? ThemeData.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: SurfaceWorkspaceHost(
          controller: harness.workspace,
          // As the chat screen does: a closed canvas's page waits here.
          parkedBuilder: parked ? binding.t1Hosts.buildParked : null,
          chatDrawerBuilder: chatDrawer == null
              ? null
              : (context, canvas) => WorkspaceChatDrawer(
                  controller: chatDrawer,
                  canvas: canvas,
                  preview: 'Last reply',
                  transcript: const SizedBox.shrink(),
                  composer: const SizedBox(height: 72),
                ),
          child: Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: ListenableBuilder(
                    listenable: binding,
                    builder: (context, _) => ListView(
                      children: [
                        ?binding.buildItem(
                          context,
                          ChatSurfaceItem(surfaceId: harness.gateway.surfaceId),
                        ),
                      ],
                    ),
                  ),
                ),
                CanvasSelectionChip(binding: binding.canvas),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

final ValueNotifier<ThemeData?> _theme = ValueNotifier(null);

/// Expands the card and lets the page say `ready`.
Future<void> _open(WidgetTester tester, _Harness harness) async {
  await tester.tap(find.byKey(const Key('surface-card-expand')));
  await tester.pumpAndSettle();
  harness.page.ready();
  await tester.pumpAndSettle();
}

Map<String, dynamic> _move(String id, num x) => {
  'op': 'update',
  'id': id,
  'patch': {'x': x},
};

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    surfacesEnabled.value = true;
    _theme.value = null;
    WebViewReclaim.instance = WebViewReclaim();
  });
  tearDown(() {
    surfacesEnabled.value = false;
    WebViewReclaim.instance.dispose();
  });

  group('preview', () {
    testWidgets('a canvas is a native drawing with counts, time and Expand', (
      tester,
    ) async {
      final harness = await _pump(tester);
      expect(find.byType(CanvasPreview), findsOneWidget);
      expect(find.byKey(const Key('canvas-preview-drawing')), findsOneWidget);
      // No page, and no call, until the owner opens it.
      expect(harness.pages, isEmpty);
      expect(harness.gateway.canvasCalls, isEmpty);
      final caption = tester.widget<Text>(
        find.byKey(const Key('canvas-preview-caption')),
      );
      expect(caption.data, contains('Elements: 12'));
      expect(caption.data, contains('Links: 4'));
      expect(caption.data, contains('Edited'));
      expect(find.byKey(const Key('surface-card-expand')), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp(r'Canvas preview\. Canvas "Release plan"'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('live cards: fresh in its tone, stale with its time', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.textContaining('Fix the model picker · Running'), findsOne);
      // Stale with a last good reading, and a card with no fact at all.
      expect(
        find.textContaining(RegExp(r'Old session · Stale · last read \d')),
        findsOne,
      );
      expect(find.textContaining('Canvas page · Stale · never read'), findsOne);
    });

    testWidgets('an empty canvas says so', (tester) async {
      await _pump(
        tester,
        gateway: FakeCanvasGateway(
          document: {'schema': 1, 'elements': <dynamic>[]},
          revision: 1,
        ),
      );
      expect(find.byKey(const Key('canvas-preview-empty')), findsOneWidget);
      expect(find.textContaining('This canvas is empty'), findsOneWidget);
    });

    testWidgets('a payload that is not a document shows the fallback text', (
      tester,
    ) async {
      final harness = await _pump(tester);
      final broken = harness.gateway.envelopeJson()
        ..['revision'] = 9
        ..['payload'] = {'document': 'nope'};
      harness.binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': broken,
      });
      await tester.pumpAndSettle();
      expect(find.byType(CanvasPreview), findsNothing);
      expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);
    });
  });

  group('workspace', () {
    testWidgets('Expand opens the page and sends init, then images', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
      expect(find.byKey(const Key('fake-canvas-page')), findsOneWidget);
      final init = harness.page.of('init').single;
      expect(init['revision'], 4);
      expect(init['mode'], 'edit');
      expect(
        jsonEncode(init['document']),
        jsonEncode(harness.gateway.document.json),
      );
      expect((init['facts'] as Map).keys, containsAll(['c_thread', 'c_lost']));
      final theme = init['theme'] as Map;
      expect(theme['dark'], isFalse);
      expect(theme['text_scale'], 1.0);
      expect(
        (theme['colors'] as Map).keys,
        containsAll([
          'surface',
          'surface_container',
          'on_surface',
          'on_surface_variant',
          'outline',
          'primary',
          'on_primary',
          'ok',
          'warn',
          'bad',
          'info',
        ]),
      );
      for (final colour in (theme['colors'] as Map).values) {
        expect(colour, matches(RegExp(r'^#[0-9a-f]{6}$')));
      }
      // Never inside init: one message per image.
      expect(init['images'], isEmpty);
      final image = harness.page.of('image').single;
      expect(image['image_id'], 'img_shot_1');
      expect(image['data_url'], startsWith('data:image/png;base64,'));
      expect(harness.gateway.canvasCalls, [
        CanvasRpc.watch,
        CanvasRpc.imageGet,
      ]);
      expect(find.text('Editing'), findsOneWidget);
    });

    testWidgets('an edit becomes ui.canvas.apply and is acknowledged', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.page.say('ops', {
        'ops': [_move('n_start', 48)],
        'local_seq': 1,
        'base_revision': 4,
      });
      await tester.pumpAndSettle();
      final call = harness.gateway.paramsOf(CanvasRpc.apply).single;
      expect(call['base_revision'], 4);
      expect(call['request_id'], 'req-1');
      expect(call['ops'], [_move('n_start', 48)]);
      expect(harness.page.of('ack').single, containsPair('revision', 5));
      expect(harness.page.of('ack').single, containsPair('local_seq', 1));
      // The gateway's own patch for that revision is not played back.
      expect(harness.page.of('apply'), isEmpty);
      expect(harness.page.of('init'), hasLength(1));
      // The store, and so the preview, follow.
      expect(harness.binding.store.envelope(fakeCanvasId)!.revision, 5);
    });

    testWidgets('an edit by the agent reaches the page as apply', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.gateway.remoteEdit([
        {
          'op': 'create',
          'element': {
            'id': 'n_new',
            'kind': 'node',
            'label': 'Agent',
            'x': 0,
            'y': 600,
            'w': 100,
            'h': 50,
          },
        },
      ]);
      harness.gateway.remoteEdit([_move('n_new', 10)]);
      await tester.pumpAndSettle();
      final applies = harness.page.of('apply');
      expect(applies.map((m) => m['revision']), [5, 6]);
      expect((applies.first['ops'] as List).single['op'], 'create');
      expect(harness.page.of('init'), hasLength(1));
      // The next edit of the page's is based on what it was told.
      harness.page.say('ops', {
        'ops': [_move('n_new', 20)],
        'local_seq': 1,
        'base_revision': 6,
      });
      await tester.pumpAndSettle();
      expect(harness.page.of('ack').single['revision'], 7);
    });

    testWidgets('a gap is repaired with a read and a fresh init', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.gateway.remoteEdit([_move('n_start', 1)], announce: false);
      harness.gateway.remoteEdit([_move('n_start', 2)]);
      await tester.pumpAndSettle();
      expect(harness.gateway.calls, contains(SurfaceRpc.get));
      expect(harness.page.of('apply'), isEmpty);
      final init = harness.page.of('init').last;
      expect(harness.page.of('init'), hasLength(2));
      expect(init['revision'], 6);
    });

    testWidgets('a stale edit is rejected with the gateway\'s document', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      // The agent's edit lands first; its event has not arrived yet.
      harness.gateway.remoteEdit([_move('n_ship', 500)], announce: false);
      harness.page.say('ops', {
        'ops': [_move('n_start', 48)],
        'local_seq': 3,
        'base_revision': 4,
      });
      await tester.pumpAndSettle();
      final reject = harness.page.of('reject').single;
      expect(reject['local_seq'], 3);
      expect(reject['reason'], 'stale_revision');
      expect(reject['revision'], 5);
      expect(
        jsonEncode(reject['document']),
        jsonEncode(harness.gateway.document.json),
      );
      expect(harness.page.of('ack'), isEmpty);
      expect(find.byKey(const Key('canvas-note')), findsOneWidget);
      expect(
        find.textContaining('Some edits could not be saved'),
        findsOneWidget,
      );
      // Nothing was overwritten.
      expect(harness.gateway.document.element('n_start')!.x, 32);
    });

    testWidgets('a refusal for a limit names the limit', (tester) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.page.say('ops', {
        'ops': [for (var i = 0; i < 201; i++) _move('n_start', i)],
        'local_seq': 1,
        'base_revision': 4,
      });
      await tester.pumpAndSettle();
      expect(harness.page.of('reject').single['reason'], 'limit_exceeded');
      expect(find.textContaining('operations per batch'), findsOneWidget);
    });
  });

  group('offline', () {
    testWidgets('edits wait in order and are saved on reconnect', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.canvas.setConnected(false);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Offline. Your edits will be saved'),
        findsOne,
      );
      harness.page.say('ops', {
        'ops': [_move('n_start', 48)],
        'local_seq': 1,
        'base_revision': 4,
      });
      await tester.pumpAndSettle();
      expect(harness.gateway.paramsOf(CanvasRpc.apply), isEmpty);
      expect(harness.session.queuedBatches, 1);
      expect(harness.session.mode, CanvasMode.edit);

      harness.binding.onSessionBound();
      await tester.pumpAndSettle();
      expect(harness.page.of('ack').single['revision'], 5);
      expect(harness.session.queuedBatches, 0);
      expect(harness.gateway.document.element('n_start')!.x, 48);
      // The page was not started over.
      expect(harness.page.of('init'), hasLength(1));
      expect(harness.page.of('reject'), isEmpty);
    });

    testWidgets('an unanswered edit is sent again with the same request id', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.gateway.offline = true;
      harness.page.say('ops', {
        'ops': [_move('n_start', 48)],
        'local_seq': 1,
        'base_revision': 4,
      });
      await tester.pump();
      await tester.pump();
      expect(harness.appliedIds, ['req-1']);
      expect(harness.page.of('ack'), isEmpty);
      harness.gateway.offline = false;
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(harness.appliedIds, ['req-1', 'req-1']);
      expect(harness.page.of('ack').single['revision'], 5);
    });

    testWidgets('a conflict on reconnect replaces the edits and says so', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.canvas.setConnected(false);
      harness.page.say('ops', {
        'ops': [_move('n_start', 48)],
        'local_seq': 1,
        'base_revision': 4,
      });
      await tester.pumpAndSettle();
      // The agent edits while the app is away.
      harness.gateway.remoteEdit([
        {'op': 'delete', 'id': 'n_fix'},
      ], announce: false);
      harness.binding.onSessionBound();
      await tester.pumpAndSettle();
      final reject = harness.page.of('reject').single;
      expect(reject['reason'], 'stale_revision');
      expect(reject['revision'], 5);
      expect(
        (reject['document'] as Map)['elements'],
        isNot(contains(containsPair('id', 'n_fix'))),
      );
      expect(harness.page.of('ack'), isEmpty);
      expect(
        find.textContaining('Some edits could not be saved'),
        findsOneWidget,
      );
      expect(harness.gateway.document.element('n_start')!.x, 32);
    });

    testWidgets('with the queue full and no connection it turns read-only', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.canvas.setConnected(false);
      for (var i = 1; i <= ChatCanvasBinding.maxQueuedBatches; i++) {
        harness.page.say('ops', {
          'ops': [_move('n_start', i)],
          'local_seq': i,
          'base_revision': 4,
        });
      }
      await tester.pumpAndSettle();
      expect(
        harness.session.readOnlyReason,
        CanvasReadOnlyReason.offlineQueueFull,
      );
      expect(harness.page.of('set_mode').last['mode'], 'read');
      expect(find.text('Read only'), findsOneWidget);
      // One more is refused, not queued.
      harness.page.say('ops', {
        'ops': [_move('n_start', 99)],
        'local_seq': 21,
        'base_revision': 4,
      });
      await tester.pumpAndSettle();
      expect(harness.page.of('reject').single['reason'], 'read_only');
      expect(harness.session.queuedBatches, ChatCanvasBinding.maxQueuedBatches);
    });
  });

  group('read-only', () {
    testWidgets('a gateway without ui.canvas opens the canvas read-only', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        gateway: FakeCanvasGateway(
          document: pageSampleDocument(),
          canvasSupported: false,
        ),
      );
      await _open(tester, harness);
      expect(harness.page.of('init').single['mode'], 'read');
      expect(find.text('Read only'), findsOneWidget);
      expect(find.textContaining("can't save canvas edits"), findsOneWidget);
      harness.page.say('ops', {
        'ops': [_move('n_start', 48)],
        'local_seq': 1,
        'base_revision': 4,
      });
      await tester.pumpAndSettle();
      expect(harness.gateway.paramsOf(CanvasRpc.apply), isEmpty);
      expect(harness.page.of('reject').single['reason'], 'read_only');
    });

    testWidgets('a removed canvas turns read-only while open', (tester) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.binding.applyEvent(SurfaceEventType.removed, {
        'surface_id': fakeCanvasId,
        'revision': 5,
      });
      await tester.pumpAndSettle();
      expect(harness.page.of('set_mode').single['mode'], 'read');
      expect(find.textContaining('This canvas is closed'), findsOneWidget);
    });
  });

  group('live cards', () {
    testWidgets('facts reach the page and the preview without an edit', (
      tester,
    ) async {
      final harness = await _pump(tester, size: const Size(1200, 900));
      await _open(tester, harness);
      // The facts read by the watch were part of init.
      expect(harness.page.of('facts'), isEmpty);
      harness.gateway.pushFacts({
        'c_thread': {
          'title': 'Fix the model picker',
          'status': 'done',
          'detail': 'All green',
          'read_at': '2026-11-28T09:20:41Z',
          'stale': false,
        },
      });
      await tester.pumpAndSettle();
      final facts = harness.page.of('facts').last['facts'] as Map;
      expect(facts.keys, ['c_thread']);
      expect((facts['c_thread'] as Map)['status'], 'done');
      // The revision did not change, and the preview shows the new state.
      expect(harness.binding.store.envelope(fakeCanvasId)!.revision, 4);
      expect(find.textContaining('Fix the model picker · Done'), findsOne);
      expect(harness.gateway.paramsOf(CanvasRpc.apply), isEmpty);
    });

    // Review finding L6: the id on a card is not followed on its word.
    testWidgets('open_ref says what will be opened and waits for a yes', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.page.say('action', {
        'name': 'open_ref',
        'element_id': 'c_thread',
      });
      await tester.pumpAndSettle();
      // Nothing is opened yet. The dialog names the kind and the title the
      // gateway read, not the label on the card.
      expect(harness.opened, isEmpty);
      final dialog = find.byKey(const Key('canvas-open-ref-dialog'));
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.text('Thread')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: find.text('Fix the model picker'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialog, matching: find.text('thr_8f2a')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('canvas-open-ref-cancel')));
      await tester.pumpAndSettle();
      expect(harness.opened, isEmpty);
      expect(find.byKey(const Key('canvas-note')), findsNothing);

      harness.page.say('action', {
        'name': 'open_ref',
        'element_id': 'c_thread',
      });
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('canvas-open-ref-open')));
      await tester.pumpAndSettle();
      expect(harness.opened, ['thread:thr_8f2a']);
      expect(find.byKey(const Key('canvas-note')), findsNothing);

      // Opening never edits or calls anything else.
      expect(harness.gateway.paramsOf(CanvasRpc.apply), isEmpty);
      expect(harness.gateway.calls, isNot(contains(SurfaceRpc.action)));
    });

    testWidgets('a ref the gateway could not read opens nothing', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      // `c_lost` has a stale fact; `c_bead` has none at all.
      for (final id in ['c_lost', 'c_bead']) {
        harness.page.say('action', {'name': 'open_ref', 'element_id': id});
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('canvas-open-ref-dialog')), findsNothing);
        expect(find.byKey(const Key('canvas-facts-sheet')), findsNothing);
        expect(harness.opened, isEmpty, reason: id);
        expect(
          find.textContaining("couldn't read what this card points to"),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('canvas-note-dismiss')));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('a session the app cannot find says so after the yes', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.binding.applyEvent(CanvasEventType.facts, {
        'surface_id': fakeCanvasId,
        'facts': {
          'c_lost': {
            'title': 'Old session',
            'status': 'closed',
            'read_at': '2026-11-28T09:14:03Z',
            'stale': false,
          },
        },
      });
      harness.page.say('action', {'name': 'open_ref', 'element_id': 'c_lost'});
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('canvas-open-ref-open')));
      await tester.pumpAndSettle();
      expect(harness.opened, ['session:sess_gone']);
      expect(find.textContaining("Couldn't open that"), findsOneWidget);
    });

    testWidgets('a bead the gateway read shows its facts in a sheet', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.binding.applyEvent(CanvasEventType.facts, {
        'surface_id': fakeCanvasId,
        'facts': {
          'c_bead': {
            'title': 'Canvas page',
            'status': 'open',
            'read_at': '2026-11-28T09:14:03Z',
            'stale': false,
          },
        },
      });
      harness.page.say('action', {'name': 'open_ref', 'element_id': 'c_bead'});
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('canvas-facts-sheet')), findsOneWidget);
      expect(find.textContaining('herm-42'), findsOneWidget);
      expect(harness.opened, isEmpty);
    });

    testWidgets('open_ref on something that is not a card never crashes', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.page.say('action', {'name': 'open_ref', 'element_id': 'n_start'});
      harness.page.say('action', {'name': 'open_ref', 'element_id': 'missing'});
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining("Couldn't open that"), findsOneWidget);
    });
  });

  group('geometry is not work', () {
    testWidgets('deleting a card element produces only ui.canvas.apply', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      final before = harness.gateway.calls.length;
      harness.page.say('ops', {
        'ops': [
          {'op': 'delete', 'id': 'c_thread'},
        ],
        'local_seq': 1,
        'base_revision': 4,
      });
      await tester.pumpAndSettle();
      expect(harness.gateway.calls.sublist(before), [CanvasRpc.apply]);
      expect(harness.opened, isEmpty);
      expect(harness.gateway.document.element('c_thread'), isNull);
    });

    testWidgets('moving, hints, selection and viewport call nothing else', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      final before = harness.gateway.calls.length;
      harness.page
        ..say('selection', {
          'ids': ['c_thread'],
          'labels': ['Model picker'],
        })
        ..say('viewport', {'x': 10, 'y': 20, 'zoom': 1.5})
        ..say('ops', {
          'ops': [_move('c_thread', 30)],
          'local_seq': 1,
          'base_revision': 4,
        });
      harness.binding.applyEvent(CanvasEventType.hint, {
        'surface_id': fakeCanvasId,
        'select': ['c_bead'],
      });
      await tester.pumpAndSettle();
      expect(harness.gateway.calls.sublist(before), [CanvasRpc.apply]);
      expect(harness.opened, isEmpty);
    });
  });

  group('actions for the agent', () {
    testWidgets('a canvas with no surface actions sends none, and says so', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.page.say('action', {'name': 'ask_about', 'element_id': 'n_fix'});
      harness.page.say('action', {
        'name': 'start_thread',
        'element_id': 'n_fix',
      });
      await tester.pumpAndSettle();
      expect(harness.gateway.calls, isNot(contains(SurfaceRpc.action)));
      expect(
        find.textContaining("can't take that from a canvas yet"),
        findsOneWidget,
      );
    });

    for (final action in ['ask_about', 'start_thread']) {
      testWidgets('$action on an element is a ui.surface.action whose reply '
          'comes like a card action\'s', (tester) async {
        final harness = await _pump(
          tester,
          gateway: FakeCanvasGateway(
            document: pageSampleDocument(),
            actions: const ['ask_about', 'start_thread'],
          ),
        );
        await _open(tester, harness);
        harness.page.say('action', {'name': action, 'element_id': 'n_fix'});
        await tester.pumpAndSettle();
        final call = harness.gateway.paramsOf(SurfaceRpc.action).single;
        expect(call['action'], action);
        expect(call['revision'], 4);
        // Exactly the two keys the gateway accepts (contract C9a).
        expect(call['context'], {
          'element_id': 'n_fix',
          'label': 'Fix the build',
        });
        expect(harness.gateway.paramsOf(CanvasRpc.apply), isEmpty);
        // The same follow-up path as a card action.
        expect(harness.binding.followUpExpected, isTrue);
        expect(
          harness.binding.actionState(fakeCanvasId)!.awaitingReply,
          isTrue,
        );
        // The chat is behind the workspace: the canvas says where to look.
        expect(
          find.text('Sent to Hermes. The reply is in the chat.'),
          findsOneWidget,
        );
        final messages = <Map<String, dynamic>>[];
        for (final (type, data) in [
          ('message.start', <String, dynamic>{}),
          ('message.delta', {'text': 'It builds now.'}),
        ]) {
          harness.binding.applyFollowUpEvent(
            type,
            data,
            messages,
            ownTurn: false,
          );
        }
        expect(messages.last['content'], 'It builds now.');
      });
    }

    testWidgets('an element that is gone is refused, and the canvas is read '
        'again', (tester) async {
      final harness = await _pump(
        tester,
        gateway: FakeCanvasGateway(
          document: pageSampleDocument(),
          actions: const ['ask_about', 'start_thread'],
        ),
      );
      await _open(tester, harness);
      harness.gateway.refuseActionWith = 'unknown_element';
      final reads = harness.gateway.calls
          .where((call) => call == SurfaceRpc.get)
          .length;
      harness.page.say('action', {'name': 'ask_about', 'element_id': 'n_fix'});
      await tester.pumpAndSettle();
      expect(find.text("That didn't go through. Try again."), findsOneWidget);
      expect(harness.binding.followUpExpected, isFalse);
      expect(
        harness.gateway.calls.where((call) => call == SurfaceRpc.get).length,
        reads + 1,
      );
    });
  });

  group('the live card picker', () {
    testWidgets('the page asks and gets what the app offers, bounded and '
        'filtered', (tester) async {
      final harness = await _pump(tester, size: const Size(1200, 900));
      harness.canvas.refOptions = () => [
        const CanvasRefOption(
          kind: 'thread',
          id: 'thr_8f2a',
          title: 'Fix the model picker',
        ),
        const CanvasRefOption(kind: 'session', id: 's1', title: 'This chat'),
        // Not a kind a card can show, and an empty id: neither is sent.
        const CanvasRefOption(kind: 'url', id: 'x', title: 'No'),
        const CanvasRefOption(kind: 'thread', id: '', title: 'No'),
        CanvasRefOption(kind: 'bead', id: 'b1', title: 'x' * 900),
      ];
      await _open(tester, harness);
      harness.page.say('ref_options_request', {'id': 'r1'});
      await tester.pumpAndSettle();
      final answer = harness.page.of('ref_options').single;
      expect(answer['id'], 'r1');
      final options = (answer['options'] as List).cast<Map<String, dynamic>>();
      expect(options.take(2), [
        {'kind': 'thread', 'id': 'thr_8f2a', 'title': 'Fix the model picker'},
        {'kind': 'session', 'id': 's1', 'title': 'This chat'},
      ]);
      expect(options, hasLength(3));
      expect((options[2]['title'] as String).length, 500);
    });

    testWidgets('with nothing to offer the answer is an empty list', (
      tester,
    ) async {
      final harness = await _pump(tester, size: const Size(1200, 900));
      await _open(tester, harness);
      harness.page.say('ref_options_request', {'id': 'r7'});
      await tester.pumpAndSettle();
      expect(harness.page.of('ref_options').single, {
        'v': 1,
        'channel': harness.page.channelId,
        'type': 'ref_options',
        'id': 'r7',
        'options': <Object>[],
      });
      // A request without an id is dropped by the validator.
      harness.page.say('ref_options_request', {'id': ''});
      await tester.pumpAndSettle();
      expect(harness.page.of('ref_options'), hasLength(1));
    });
  });

  group('selection as context', () {
    testWidgets('the chip follows a rename and a delete made on the canvas', (
      tester,
    ) async {
      final harness = await _pump(tester, size: const Size(1200, 900));
      await _open(tester, harness);
      harness.page.say('selection', {
        'ids': ['n_fix', 'n_ship'],
        'labels': ['Fix the build', 'Ship'],
      });
      await tester.pumpAndSettle();
      expect(find.text('About: Fix the build, +1'), findsOneWidget);

      // The owner renames the selected element in the page.
      harness.page.say('ops', {
        'ops': [
          {
            'op': 'update',
            'id': 'n_fix',
            'patch': {'label': 'Fix the tests'},
          },
        ],
        'local_seq': 1,
        'base_revision': 4,
      });
      await tester.pumpAndSettle();
      expect(find.text('About: Fix the tests, +1'), findsOneWidget);
      expect(find.text('About: Fix the build, +1'), findsNothing);
      expect(harness.canvas.selection.value!.labels, ['Fix the tests', 'Ship']);

      // Deleting it leaves the other one on the chip.
      harness.page.say('ops', {
        'ops': [
          {'op': 'delete', 'id': 'n_fix'},
        ],
        'local_seq': 2,
        'base_revision': 5,
      });
      await tester.pumpAndSettle();
      expect(find.text('About: Ship'), findsOneWidget);
    });

    testWidgets('the chip names the selection and stays after the workspace '
        'closes, until it is dismissed', (tester) async {
      final harness = await _pump(tester, size: const Size(1200, 900));
      await _open(tester, harness);
      expect(find.byKey(const Key('workspace-split')), findsOneWidget);
      expect(find.byKey(const Key('canvas-selection-chip')), findsNothing);
      harness.page.say('selection', {
        'ids': ['n_fix', 'n_ship', 'n_start'],
        'labels': ['Fix the build', 'Ship', 'Start'],
      });
      await tester.pumpAndSettle();
      expect(find.text('About: Fix the build, +2'), findsOneWidget);
      final selection = harness.canvas.selection.value!;
      expect(selection.ids, ['n_fix', 'n_ship', 'n_start']);
      expect(selection.labels, ['Fix the build', 'Ship', 'Start']);
      // This gateway does not take a selection: nothing is attached, and
      // the chip says so when tapped.
      expect(harness.canvas.canAttachSelection, isFalse);
      expect(harness.canvas.selectionContext(), isNull);
      await tester.tap(find.byKey(const Key('canvas-selection-chip')));
      await tester.pump();
      expect(find.byKey(const Key('canvas-selection-note')), findsOneWidget);

      // Closing the workspace keeps it: the owner closed it to write.
      harness.workspace.close();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('canvas-selection-chip')), findsOneWidget);
      expect(harness.canvas.selection.value, isNotNull);

      // Dismissing the chip clears it.
      await tester.tap(find.byTooltip('Clear canvas selection'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('canvas-selection-chip')), findsNothing);
      expect(harness.canvas.selection.value, isNull);
    });

    testWidgets('a gateway that takes a selection gets it as surface_context '
        'with the next message, once', (tester) async {
      final harness = await _pump(
        tester,
        gateway: FakeCanvasGateway(document: pageSampleDocument())
          ..takesSelection = true,
      );
      await _open(tester, harness);
      expect(harness.canvas.selectionContext(), isNull);
      harness.page.say('selection', {
        'ids': ['n_fix', 'n_ship'],
        'labels': ['Fix the build', 'Ship'],
      });
      await tester.pumpAndSettle();
      expect(harness.canvas.canAttachSelection, isTrue);
      expect(harness.canvas.selectionContext(), {
        'surface_id': fakeCanvasId,
        'revision': 4,
        'element_ids': ['n_fix', 'n_ship'],
        'labels': ['Fix the build', 'Ship'],
      });
      // On a transport without the param nothing is attached.
      harness.canvas.selectionTransport = () => false;
      expect(harness.canvas.selectionContext(), isNull);
      harness.canvas.selectionTransport = null;

      // The message was sent: the selection went with it and with no other.
      harness.canvas.clearSelectionContext();
      expect(harness.canvas.selectionContext(), isNull);
      // Deselecting on the canvas also clears it.
      harness.page.say('selection', {
        'ids': ['n_fix'],
        'labels': ['Fix the build'],
      });
      await tester.pumpAndSettle();
      expect(harness.canvas.selection.value, isNotNull);
      harness.page.say('selection', {'ids': <String>[], 'labels': <String>[]});
      await tester.pumpAndSettle();
      expect(harness.canvas.selection.value, isNull);
    });

    testWidgets('full screen: "Ask about selection" in the workspace bar '
        'returns to the composer with the selection kept', (tester) async {
      final harness = await _pump(tester);
      var returned = 0;
      harness.canvas.returnToComposer = () {
        returned++;
        harness.workspace.close();
      };
      await _open(tester, harness);
      expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
      // Nothing selected: no entry point.
      expect(find.byKey(const Key('canvas-ask-selection')), findsNothing);
      harness.page.say('selection', {
        'ids': ['n_fix'],
        'labels': ['Fix the build'],
      });
      await tester.pumpAndSettle();
      // The owner had dismissed the chip; asking puts the selection back.
      harness.canvas.clearSelectionContext();
      await tester.pumpAndSettle();
      final ask = find.byKey(const Key('canvas-ask-selection'));
      expect(ask, findsOneWidget);
      expect(tester.widget<IconButton>(ask).tooltip, 'Ask about selection');
      await tester.tap(ask);
      await tester.pumpAndSettle();
      expect(returned, 1);
      expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
      expect(find.text('About: Fix the build'), findsOneWidget);
      expect(harness.canvas.selection.value!.ids, ['n_fix']);
    });

    test('a surface_context is well-formed or not sent at all', () {
      Map<String, dynamic>? context(
        List<String> ids, [
        List<String>? labels,
        String surfaceId = fakeCanvasId,
      ]) => CanvasSelectionWire.context(
        surfaceId: surfaceId,
        revision: 6,
        elementIds: ids,
        labels: labels ?? [for (final id in ids) 'L $id'],
      );
      expect(context([]), isNull);
      expect(context(['a'], null, 'not-a-surface'), isNull);
      // An id that is not an element id is left out with its label.
      expect(context(['ok_id', 'Bad Id', 'b2'], ['One', 'Two', 'Three']), {
        'surface_id': fakeCanvasId,
        'revision': 6,
        'element_ids': ['ok_id', 'b2'],
        'labels': ['One', 'Three'],
      });
      final many = context([for (var i = 0; i < 30; i++) 'n$i'])!;
      expect(many['element_ids'], hasLength(20));
      expect(many['labels'], hasLength(20));
      final long = context(['a'], ['x' * 500])!;
      expect((long['labels'] as List).single, hasLength(200));
    });
  });

  group('created from the app', () {
    testWidgets('New canvas is offered only when the gateway serves it, and '
        'the new canvas is in the transcript and open', (tester) async {
      final harness = await _pump(tester);
      expect(harness.binding.canCreateCanvas, isFalse);
      expect(await harness.binding.createCanvas('Trip plan'), isFalse);
      expect(harness.gateway.calls, isNot(contains(CanvasRpc.create)));

      harness.gateway.canCreateCanvas = true;
      expect(harness.binding.canCreateCanvas, isTrue);
      surfacesEnabled.value = false;
      expect(harness.binding.canCreateCanvas, isFalse);
      surfacesEnabled.value = true;

      expect(
        await harness.binding.createCanvas('  Trip plan ', anchor: () => 3),
        isTrue,
      );
      await tester.pumpAndSettle();
      final call = harness.gateway.paramsOf(CanvasRpc.create).single;
      expect(call['title'], 'Trip plan');
      expect(call['request_id'], isNotEmpty);
      final created = harness.gateway.created.values.single;
      final entry = harness.binding.store.entry(created.surfaceId)!;
      expect(entry.title, 'Trip plan');
      expect(entry.hasPayload, isTrue);
      // In the transcript, where it was made…
      final live = harness.binding.liveSurfaces.singleWhere(
        (surface) => surface.surfaceId == created.surfaceId,
      );
      expect(live.anchorMessageIndex, 3);
      // …and open in the workspace.
      expect(harness.workspace.current?.id, created.surfaceId);
      expect(harness.workspace.current?.title, 'Trip plan');
      // The gateway's own snapshot of it is a duplicate, not a second one.
      harness.binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': {
          'schema': 1,
          'surface_id': created.surfaceId,
          'name': created.name,
          'renderer': 'canvas',
          'renderer_version': '1',
          'revision': 1,
          'title': 'Trip plan',
          'fallback_text': 'Empty canvas.',
          'status': 'ready',
          'actions': ['ask_about', 'start_thread'],
          'payload': created.payload,
        },
      });
      expect(
        harness.binding.liveSurfaces.where(
          (surface) => surface.surfaceId == created.surfaceId,
        ),
        hasLength(1),
      );
      // A blank or oversize title creates nothing.
      expect(await harness.binding.createCanvas('   '), isFalse);
      expect(await harness.binding.createCanvas('x' * 201), isFalse);
      expect(harness.gateway.paramsOf(CanvasRpc.create), hasLength(1));
    });
  });

  group('what a patch says about the envelope', () {
    testWidgets('updated_at, title and fallback_text are taken as sent', (
      tester,
    ) async {
      final harness = await _pump(tester);
      final store = harness.binding.store;
      harness.binding.applyEvent(SurfaceEventType.patch, {
        'surface_id': fakeCanvasId,
        'base_revision': 4,
        'revision': 5,
        'ops': [_move('n_fix', 12)],
        'updated_at': '2026-11-28T11:22:33Z',
        'title': 'Release plan v2',
        'fallback_text': 'The gateway wrote this summary.',
      });
      var envelope = store.envelope(fakeCanvasId)!;
      expect(envelope.revision, 5);
      expect(envelope.updatedAt, '2026-11-28T11:22:33Z');
      expect(envelope.title, 'Release plan v2');
      expect(envelope.fallbackText, 'The gateway wrote this summary.');
      expect(store.entry(fakeCanvasId)!.title, 'Release plan v2');

      // Absent means "as before".
      harness.binding.applyEvent(SurfaceEventType.patch, {
        'surface_id': fakeCanvasId,
        'base_revision': 5,
        'revision': 6,
        'ops': [_move('n_fix', 20)],
        'updated_at': '2026-11-28T11:23:00Z',
      });
      envelope = store.envelope(fakeCanvasId)!;
      expect(envelope.updatedAt, '2026-11-28T11:23:00Z');
      expect(envelope.title, 'Release plan v2');
      expect(envelope.fallbackText, 'The gateway wrote this summary.');

      // The gateway's patch for an edit the app already applied still
      // brings its time and summary.
      harness.binding.applyEvent(SurfaceEventType.patch, {
        'surface_id': fakeCanvasId,
        'base_revision': 6,
        'revision': 7,
        'ops': [_move('n_fix', 30)],
      });
      harness.binding.applyEvent(SurfaceEventType.patch, {
        'surface_id': fakeCanvasId,
        'base_revision': 6,
        'revision': 7,
        'ops': [_move('n_fix', 30)],
        'updated_at': '2026-11-28T11:24:00Z',
        'fallback_text': 'Saved.',
      });
      envelope = store.envelope(fakeCanvasId)!;
      expect(envelope.revision, 7);
      expect(envelope.updatedAt, '2026-11-28T11:24:00Z');
      expect(envelope.fallbackText, 'Saved.');
    });
  });

  group('view state and lifetime', () {
    testWidgets('fold and unfold keep the page, selection and viewport', (
      tester,
    ) async {
      final harness = await _pump(tester, size: const Size(1200, 900));
      await _open(tester, harness);
      harness.page
        ..say('selection', {
          'ids': ['n_fix'],
          'labels': ['Fix the build'],
        })
        ..say('viewport', {'x': 120, 'y': -40, 'zoom': 1.25});
      await tester.pumpAndSettle();

      tester.view.physicalSize = const Size(412, 892);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
      tester.view.physicalSize = const Size(1200, 900);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workspace-split')), findsOneWidget);

      // The same page throughout: not reloaded, not initialised again.
      expect(harness.pages, hasLength(1));
      expect(harness.page.disposed, isFalse);
      expect(harness.page.of('init'), hasLength(1));
      expect(harness.session.selectionIds, ['n_fix']);
      expect(
        harness.session.viewport,
        const CanvasViewport(x: 120, y: -40, zoom: 1.25),
      );
    });

    // Task 8.1 (W3/P7): the real platform view, not a stand-in, keeps its
    // native view across the 840dp switch both ways.
    for (final drawer in [false, true]) {
      testWidgets('the workspace platform view survives 600dp to 884dp and '
          'back${drawer ? ' (chat drawer)' : ''}', (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final views = FakeAndroidPlatformViews(
          tester,
          viewType: PlatformTrustedHostBackend.viewType,
        );
        final chatDrawer = drawer ? WorkspaceChatDrawerController() : null;
        if (chatDrawer != null) addTearDown(chatDrawer.dispose);
        final harness = await _pump(
          tester,
          size: const Size(600, 892),
          chatDrawer: chatDrawer,
        );
        harness.canvas.newController = TrustedHostController.new;
        await tester.tap(find.byKey(const Key('surface-card-expand')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
        expect(views.created, hasLength(1));
        final id = views.created.single;
        final element = tester.element(find.byType(AndroidView));
        final state = tester.state(find.byType(AndroidView));

        Future<void> resize(double width) async {
          tester.view.physicalSize = Size(width, 892);
          await tester.pumpAndSettle();
          expect(find.byType(AndroidView), findsOneWidget);
          expect(
            identical(tester.element(find.byType(AndroidView)), element),
            isTrue,
          );
          expect(
            identical(tester.state(find.byType(AndroidView)), state),
            isTrue,
          );
          expect(views.created, [id]);
          expect(views.disposed, isEmpty);
        }

        await resize(884);
        if (!drawer) {
          expect(find.byKey(const Key('workspace-split')), findsOneWidget);
        }
        await resize(600);
        await resize(884);
        // Loaded once: the page was never reloaded.
        expect(
          views.viewCalls[id]!.where((call) => call.method == 'load'),
          hasLength(1),
        );

        harness.workspace.close();
        await tester.pumpAndSettle();
        expect(views.disposed, [id]);
        debugDefaultTargetPlatformOverride = null;
      });
    }

    // Task 8.2 (W5/P7): the page goes on background and memory pressure
    // and comes back from the gateway and the session.
    testWidgets('background destroys the page at once; return reloads the '
        'document from the gateway with the same selection and viewport', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      final first = harness.page;
      first
        ..say('selection', {
          'ids': ['n_fix'],
          'labels': ['Fix the build'],
        })
        ..say('viewport', {'x': 120, 'y': -40, 'zoom': 1.25});
      await tester.pumpAndSettle();
      int reads() =>
          harness.gateway.calls.where((m) => m == SurfaceRpc.get).length;
      final readsBefore = reads();

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      // No frame is drawn in the background: disposed without one.
      expect(first.disposed, isTrue);
      expect(harness.gateway.canvasCalls.last, CanvasRpc.unwatch);
      expect(harness.pages, hasLength(1));
      // An edit by the agent meanwhile lands in the app's copy.
      harness.binding.applyEvent(SurfaceEventType.patch, {
        'surface_id': fakeCanvasId,
        'base_revision': 4,
        'revision': 5,
        'ops': [_move('n_fix', 99)],
      });

      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(harness.pages, hasLength(2));
      expect(reads(), readsBefore + 1);
      expect(find.byKey(const Key('fake-canvas-page')), findsOneWidget);
      final second = harness.page..ready();
      await tester.pumpAndSettle();
      final init = second.of('init').single;
      expect(init['revision'], 5);
      final hint = second.of('hint').single;
      expect(hint['select'], ['n_fix']);
      expect(hint['viewport'], {'x': 120, 'y': -40, 'zoom': 1.25});
      expect(harness.session.pageReady, isTrue);
      expect(harness.gateway.watching, contains(fakeCanvasId));
    });

    testWidgets('memory pressure below the level keeps the page; at the level '
        'it is destroyed and can be loaded again', (tester) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      Future<void> trim(int level) async {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          WebViewReclaim.defaultChannel.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('trimMemory', level),
          ),
          (_) {},
        );
      }

      await trim(15); // TRIM_MEMORY_RUNNING_CRITICAL
      expect(harness.page.disposed, isFalse);
      await trim(WebViewReclaim.defaultTrimLevel); // TRIM_MEMORY_UI_HIDDEN
      expect(harness.page.disposed, isTrue);
      await tester.pumpAndSettle();
      // Still on screen: the app's copy and a way back.
      expect(find.byKey(const Key('fake-canvas-page')), findsNothing);
      expect(find.byType(CanvasPreview), findsWidgets);
      await tester.tap(find.byKey(const Key('canvas-reload')));
      await tester.pumpAndSettle();
      expect(harness.pages, hasLength(2));
      harness.page.ready();
      await tester.pumpAndSettle();
      expect(harness.page.of('init'), hasLength(1));
    });

    testWidgets('a closed workspace ignores background and return', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.workspace.close();
      await tester.pumpAndSettle();
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(harness.pages, hasLength(1));
    });

    testWidgets('a recreated page is given the selection and viewport again', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.page
        ..say('selection', {
          'ids': ['n_fix', 'gone'],
          'labels': ['Fix the build', 'x'],
        })
        ..say('viewport', {'x': 120, 'y': -40, 'zoom': 1.25});
      await tester.pumpAndSettle();
      harness.workspace.close();
      await tester.pumpAndSettle();
      expect(harness.pages.single.disposed, isTrue);
      expect(harness.gateway.canvasCalls.last, CanvasRpc.unwatch);

      await _open(tester, harness);
      expect(harness.pages, hasLength(2));
      final hint = harness.page.of('hint').single;
      expect(hint['select'], ['n_fix']);
      expect(hint['viewport'], {'x': 120, 'y': -40, 'zoom': 1.25});
      expect(
        harness.page.sent.indexOf(hint),
        greaterThan(harness.page.sent.indexOf(harness.page.of('init').single)),
      );
    });

    testWidgets('the canvas is watched while open and again after reconnect', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      int watches() =>
          harness.gateway.calls.where((m) => m == CanvasRpc.watch).length;
      expect(watches(), 1);
      harness.canvas.setConnected(false);
      harness.binding.onSessionBound();
      await tester.pumpAndSettle();
      expect(watches(), 2);
      harness.binding.onSessionBound();
      await tester.pumpAndSettle();
      expect(watches(), 3);
      harness.workspace.close();
      await tester.pumpAndSettle();
      expect(harness.gateway.watching, isEmpty);
      // Closed: a reconnect watches nothing.
      harness.binding.onSessionBound();
      await tester.pumpAndSettle();
      expect(watches(), 3);
    });

    testWidgets('leaving the chat releases the page', (tester) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(harness.page.disposed, isTrue);
      expect(harness.gateway.watching, isEmpty);
    });

    // Task 8.4 (W3/P9): one T1 page, kept for 60 s after its workspace
    // closes, then destroyed; destroyed at once on background or trim.
    group('the T1 page kept for the grace', () {
      testWidgets('reopening within 60 s shows the same native page with no '
          'load, given the document again', (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final views = FakeAndroidPlatformViews(
          tester,
          viewType: PlatformTrustedHostBackend.viewType,
        );
        final harness = await _pump(tester, parked: true);
        harness.canvas.newController = TrustedHostController.new;
        await tester.tap(find.byKey(const Key('surface-card-expand')));
        await tester.pumpAndSettle();
        final id = views.created.single;
        final state = tester.state(find.byType(AndroidView));
        final channel = tester
            .widget<TrustedHostView>(find.byType(TrustedHostView))
            .controller
            .channelId;

        harness.workspace.close();
        await tester.pumpAndSettle();
        expect(find.byType(CanvasWorkspaceView), findsNothing);
        expect(views.disposed, isEmpty, reason: 'kept for the grace');
        expect(harness.binding.t1Hosts.keeping, isTrue);
        // Kept offstage: not drawn and not reachable.
        expect(find.byType(AndroidView), findsNothing);
        expect(find.byType(AndroidView, skipOffstage: false), findsOneWidget);

        await tester.pump(const Duration(seconds: 59));
        await tester.tap(find.byKey(const Key('surface-card-expand')));
        await tester.pumpAndSettle();
        expect(views.created, [id], reason: 'no new native view');
        expect(views.disposed, isEmpty);
        expect(
          identical(tester.state(find.byType(AndroidView)), state),
          isTrue,
        );
        expect(
          views.viewCalls[id]!.where((call) => call.method == 'load'),
          hasLength(1),
          reason: 'no page load',
        );
        final controller = tester
            .widget<TrustedHostView>(find.byType(TrustedHostView))
            .controller;
        expect(controller.channelId, channel);

        harness.workspace.close();
        await tester.pumpAndSettle();
        await tester.pump(T1HostPool.defaultGrace);
        await tester.pumpAndSettle();
        expect(views.disposed, [id]);
        expect(find.byType(TrustedHostView, skipOffstage: false), findsNothing);
        debugDefaultTargetPlatformOverride = null;
      });

      testWidgets('a kept page that said ready gets init at once on reopen', (
        tester,
      ) async {
        final harness = await _pump(tester, parked: true);
        await _open(tester, harness);
        final page = harness.page;
        expect(page.of('init'), hasLength(1));
        harness.workspace.close();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 30));

        await tester.tap(find.byKey(const Key('surface-card-expand')));
        await tester.pumpAndSettle();
        expect(harness.pages, [page]);
        expect(page.disposed, isFalse);
        expect(page.of('init'), hasLength(2));
        expect(harness.session.pageReady, isTrue);
        // Edits flow as before.
        page.say('ops', {
          'local_seq': 1,
          'base_revision': 4,
          'ops': [_move('n_fix', 300)],
        });
        await tester.pumpAndSettle();
        expect(harness.gateway.paramsOf(CanvasRpc.apply), hasLength(1));
      });

      testWidgets('after 60 s the page is destroyed, no WebView is alive, and '
          'reopening loads a fresh one', (tester) async {
        final harness = await _pump(tester, parked: true);
        await _open(tester, harness);
        final first = harness.page;
        harness.workspace.close();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 60));
        await tester.pump();
        expect(first.disposed, isTrue);
        expect(harness.binding.t1Hosts.hasLivePage, isFalse);
        expect(find.byType(TrustedHostView, skipOffstage: false), findsNothing);

        await _open(tester, harness);
        expect(harness.pages, hasLength(2));
        expect(harness.page.of('init'), hasLength(1));
      });

      testWidgets('background during the grace destroys the page at once', (
        tester,
      ) async {
        final harness = await _pump(tester, parked: true);
        await _open(tester, harness);
        harness.workspace.close();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 5));
        expect(harness.page.disposed, isFalse);
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        // No frame in the background: destroyed without one.
        expect(harness.page.disposed, isTrue);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(find.byType(TrustedHostView, skipOffstage: false), findsNothing);
        await _open(tester, harness);
        expect(harness.pages, hasLength(2));
      });

      testWidgets('trim memory at the level during the grace destroys it', (
        tester,
      ) async {
        final harness = await _pump(tester, parked: true);
        await _open(tester, harness);
        harness.workspace.close();
        await tester.pumpAndSettle();
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          WebViewReclaim.defaultChannel.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('trimMemory', WebViewReclaim.defaultTrimLevel),
          ),
          (_) {},
        );
        expect(harness.page.disposed, isTrue);
        await tester.pumpAndSettle();
        expect(harness.binding.t1Hosts.hasLivePage, isFalse);
      });

      testWidgets('another kind of workspace never takes the kept page: it '
          'is destroyed and the other gets its own view', (tester) async {
        final harness = await _pump(tester, parked: true);
        await _open(tester, harness);
        final canvasPage = harness.page;
        harness.workspace.close();
        await tester.pumpAndSettle();
        // Stands in for an HTML artifact's T2 view.
        harness.workspace.open(
          SurfaceWorkspace(
            id: 'html',
            title: 'Report',
            builder: (_) => const SizedBox(key: Key('t2-view')),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('t2-view')), findsOneWidget);
        expect(find.byType(TrustedHostView, skipOffstage: false), findsNothing);
        expect(canvasPage.disposed, isTrue);
        expect(harness.binding.t1Hosts.hasLivePage, isFalse);
        expect(harness.pages, [canvasPage]);
      });

      testWidgets('leaving the chat during the grace destroys the page', (
        tester,
      ) async {
        final harness = await _pump(tester, parked: true);
        await _open(tester, harness);
        harness.workspace.close();
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        expect(harness.page.disposed, isTrue);
      });
    });

    testWidgets('a hint from the agent is forwarded and kept', (tester) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.binding.applyEvent(CanvasEventType.hint, {
        'surface_id': fakeCanvasId,
        'select': ['n_ship'],
        'viewport': {'x': 380, 'y': -60, 'zoom': 1.25},
      });
      await tester.pumpAndSettle();
      final hint = harness.page.of('hint').single;
      expect(hint['select'], ['n_ship']);
      expect(hint['viewport'], {'x': 380, 'y': -60, 'zoom': 1.25});
      expect(harness.session.selectionLabels, ['Ship']);
      expect(
        harness.session.viewport,
        const CanvasViewport(x: 380, y: -60, zoom: 1.25),
      );
    });

    testWidgets('a theme change is sent to the page', (tester) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      expect(harness.page.of('theme'), isEmpty);
      _theme.value = ThemeData.dark();
      await tester.pumpAndSettle();
      final theme = harness.page.of('theme').last['theme'] as Map;
      expect(theme['dark'], isTrue);
    });
  });

  group('export and errors', () {
    testWidgets('Share asks the page for a PNG and shares it', (tester) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      await tester.tap(find.byKey(const Key('canvas-share')));
      await tester.pump();
      final request = harness.page.of('export_request').single;
      harness.page.say('export_result', {
        'id': request['id'],
        'png_data_url': 'data:image/png;base64,${base64Encode(fakePng)}',
      });
      await tester.pumpAndSettle();
      expect(harness.shared.single, fakePng);
    });

    testWidgets('a page error is logged by size, never by content', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.page.say('error', {'message': 'secret label text'});
      await tester.pumpAndSettle();
      final line = harness.binding.store.diagnostics.last;
      expect(line.event, 'canvas_page_error');
      expect(line.toString(), isNot(contains('secret')));
    });

    testWidgets('a page that cannot load shows the preview instead', (
      tester,
    ) async {
      final harness = await _pump(tester);
      harness.canvas.newController = () {
        final page = FakeCanvasPage()..loadResult = false;
        harness.pages.add(page);
        return TrustedHostController(backend: page);
      };
      await tester.tap(find.byKey(const Key('surface-card-expand')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('canvas-unavailable')), findsOneWidget);
      expect(find.textContaining("can't be shown on this device"), findsOne);
    });
  });

  // Review finding L9.
  group('the page\'s process ends', () {
    testWidgets('the session forgets the page, and Reload brings the canvas '
        'back from the app\'s copy', (tester) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      final first = harness.page;
      harness.page
        ..say('selection', {
          'ids': ['n_fix'],
          'labels': ['Fix the build'],
        })
        ..say('viewport', {'x': 40, 'y': 10, 'zoom': 2});
      await tester.pumpAndSettle();
      expect(harness.session.pageReady, isTrue);

      first.crash();
      await tester.pumpAndSettle();
      expect(harness.session.pageReady, isFalse);
      expect(harness.session.pageStopped, isTrue);
      expect(find.byKey(const Key('fake-canvas-page')), findsNothing);
      expect(find.textContaining('The canvas stopped'), findsOneWidget);
      // The app's copy of the document is still drawn.
      expect(find.byType(CanvasPreview), findsWidgets);
      // Nothing is sent to a page that is gone.
      final sentBefore = first.sent.length;
      harness.binding.applyEvent(CanvasEventType.facts, {
        'surface_id': fakeCanvasId,
        'facts': {
          'c_thread': {'title': 'T', 'status': 'done', 'stale': false},
        },
      });
      // And an edit by the agent meanwhile is kept in the app's copy.
      harness.binding.applyEvent(SurfaceEventType.patch, {
        'surface_id': fakeCanvasId,
        'base_revision': 4,
        'revision': 5,
        'ops': [_move('n_fix', 99)],
      });
      await tester.pumpAndSettle();
      expect(first.sent.length, sentBefore);
      // Share is not offered to a dead page.
      expect(
        tester
            .widget<IconButton>(find.byKey(const Key('canvas-share')))
            .onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('canvas-reload')));
      await tester.pumpAndSettle();
      expect(first.disposed, isTrue);
      expect(harness.pages, hasLength(2));
      final second = harness.page;
      expect(identical(first, second), isFalse);
      expect(find.byKey(const Key('fake-canvas-page')), findsOneWidget);
      second.ready();
      await tester.pumpAndSettle();
      expect(harness.session.pageReady, isTrue);
      expect(harness.session.pageStopped, isFalse);
      final init = second.of('init').single;
      // The document as the app holds it now, at its revision.
      expect(init['revision'], 5);
      final moved = (init['document']['elements'] as List).firstWhere(
        (element) => element['id'] == 'n_fix',
      );
      expect(moved['x'], 99);
      // The selection and the viewport come back.
      final hint = second.of('hint').single;
      expect(hint['select'], ['n_fix']);
      expect(hint['viewport'], {'x': 40, 'y': 10, 'zoom': 2});
      expect(find.textContaining('The canvas stopped'), findsNothing);
    });

    testWidgets('a page that never loaded offers no reload', (tester) async {
      final harness = await _pump(tester);
      harness.canvas.newController = () {
        final page = FakeCanvasPage()..loadResult = false;
        harness.pages.add(page);
        return TrustedHostController(backend: page);
      };
      await tester.tap(find.byKey(const Key('surface-card-expand')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('canvas-unavailable')), findsOneWidget);
      expect(find.byKey(const Key('canvas-reload')), findsNothing);
      expect(harness.session.pageStopped, isFalse);
    });
  });

  test('the renderer is registered and advertised', () {
    final renderers =
        SurfaceClientCapabilities.advertisement()['renderers'] as Map;
    expect(renderers['canvas'], {
      'versions': ['1'],
    });
    final renderer = CanvasSurfaceRenderer();
    expect(renderer.id, 'canvas');
    expect(renderer.supportsVersion('1'), isTrue);
    expect(renderer.supportsVersion('2'), isFalse);
  });
}

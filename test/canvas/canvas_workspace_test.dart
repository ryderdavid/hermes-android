// The canvas renderer as the chat uses it: ChatSurfacesBinding, its store,
// the workspace host and the real CanvasSurfaceRenderer, over an in-memory
// gateway and a stand-in for the page.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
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
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_canvas.dart';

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
  });
  tearDown(() => surfacesEnabled.value = false);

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
      expect(init.containsKey('images'), isFalse);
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

    testWidgets('open_ref navigates natively, or says it could not', (
      tester,
    ) async {
      final harness = await _pump(tester);
      await _open(tester, harness);
      harness.page.say('action', {
        'name': 'open_ref',
        'element_id': 'c_thread',
      });
      await tester.pumpAndSettle();
      expect(harness.opened, ['thread:thr_8f2a']);
      expect(find.byKey(const Key('canvas-note')), findsNothing);

      // A session the app cannot find.
      harness.page.say('action', {'name': 'open_ref', 'element_id': 'c_lost'});
      await tester.pumpAndSettle();
      expect(harness.opened.last, 'session:sess_gone');
      expect(find.textContaining("Couldn't open that"), findsOneWidget);

      // A bead: the app has no Beads screen, so a sheet shows its facts.
      harness.page.say('action', {'name': 'open_ref', 'element_id': 'c_bead'});
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('canvas-facts-sheet')), findsOneWidget);
      expect(find.textContaining('herm-42'), findsOneWidget);

      // Opening never edits or calls anything else.
      expect(harness.gateway.paramsOf(CanvasRpc.apply), isEmpty);
      expect(harness.gateway.calls, isNot(contains(SurfaceRpc.action)));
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

    testWidgets('a gateway that lists them gets ui.surface.action', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        gateway: FakeCanvasGateway(
          document: pageSampleDocument(),
          actions: const ['ask_about', 'start_thread'],
        ),
      );
      await _open(tester, harness);
      harness.page.say('action', {
        'name': 'start_thread',
        'element_id': 'n_fix',
      });
      await tester.pumpAndSettle();
      final call = harness.gateway.paramsOf(SurfaceRpc.action).single;
      expect(call['action'], 'start_thread');
      expect(call['revision'], 4);
      expect(call['context'], {
        'element_id': 'n_fix',
        'label': 'Fix the build',
      });
      expect(harness.gateway.paramsOf(CanvasRpc.apply), isEmpty);
    });
  });

  group('selection as context', () {
    testWidgets('the chip names the selection while the workspace is open', (
      tester,
    ) async {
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
      // The gateway defines no way to receive it: nothing is attached.
      expect(harness.canvas.canAttachSelection, isFalse);
      await tester.tap(find.byKey(const Key('canvas-selection-chip')));
      await tester.pump();
      expect(find.byKey(const Key('canvas-selection-note')), findsOneWidget);

      harness.workspace.close();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('canvas-selection-chip')), findsNothing);
      expect(harness.canvas.selection.value, isNull);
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

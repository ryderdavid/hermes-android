// The surface card as the chat draws it: ChatSurfacesBinding, its store and
// the real A2UI renderer over a scripted gateway.
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/chat_visual_scope.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_payloads.dart';
import 'support/fake_surfaces.dart';
import 'support/l10n_test_utils.dart';

List<Map<String, dynamic>> _pickCard({String label = 'Pick B'}) => a2uiMessages(
  [
    a2uiCard('root', 'col'),
    a2uiColumn('col', ['field', 'pick']),
    {
      'id': 'field',
      'component': 'TextField',
      'label': 'Note',
      'value': a2uiPath('/note'),
    },
    a2uiButton('pick', 'label', {
      'event': {
        'name': 'pick_option',
        'context': {'option': 'B', 'note': a2uiPath('/note')},
      },
    }),
    a2uiText('label', label),
  ],
  data: {'note': ''},
);

SurfaceEnvelope _surface({int revision = 1, String label = 'Pick B'}) =>
    a2uiEnvelope(
      _pickCard(label: label),
      revision: revision,
      actions: ['pick_option'],
    );

Future<ChatSurfacesBinding> _pump(
  WidgetTester tester,
  FakeSurfacesGateway gateway, {
  ChatSurfaceItem item = const ChatSurfaceItem(surfaceId: a2uiSurfaceId),
  String scope = 'binding-test',
  VisibleSubjectRegistry? subjects,
}) async {
  final binding = ChatSurfacesBinding(
    gateway: gateway,
    localState: SurfaceLocalStateStore(
      scope: scope,
      preferences: SharedPreferences.getInstance(),
      debounce: const Duration(milliseconds: 10),
    ),
    newRequestId: () => 'req-${gateway.actions.length + 1}',
  )..subjectRegistry = subjects;
  addTearDown(binding.dispose);
  await tester.pumpWidget(
    testAppWithL10n(
      Scaffold(
        body: ListenableBuilder(
          listenable: binding,
          builder: (context, _) =>
              ListView(children: [?binding.buildItem(context, item)]),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return binding;
}

String? _notice(WidgetTester tester) {
  final finder = find.descendant(
    of: find.byKey(const Key('surface-card-notice')),
    matching: find.byType(Text),
  );
  return finder.evaluate().isEmpty ? null : tester.widget<Text>(finder).data;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets('a button sends its action and says so', (tester) async {
    final gateway = FakeSurfacesGateway();
    final binding = await _pump(tester, gateway);
    binding.applyEvent(SurfaceEventType.snapshot, {
      'surface': _wire(_surface()),
    });
    await tester.pumpAndSettle();
    expect(find.byType(A2uiSurface), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'cheapest');
    await tester.pump();
    await tester.tap(find.text('Pick B'));
    await tester.pumpAndSettle();

    expect(gateway.actions.single, {
      'session_id': 'live',
      'surface_id': a2uiSurfaceId,
      'revision': 1,
      'action': 'pick_option',
      'request_id': 'req-1',
      'context': {'option': 'B', 'note': 'cheapest'},
    });
    expect(_notice(tester), 'You chose: Pick B');
    // What the owner typed is still there after the send.
    expect(find.text('cheapest'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 20));
  });

  // Task 8.3: local edits from before the app was recreated come back only
  // at the revision they were made on.
  group('after the app is recreated', () {
    Future<void> typeAndDie(WidgetTester tester) async {
      final first = await _pump(tester, FakeSurfacesGateway());
      first.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_surface()),
      });
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'cheapest');
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(first.localState.flush);
      await tester.pumpWidget(const SizedBox.shrink());
    }

    Future<ChatSurfacesBinding> reopen(
      WidgetTester tester,
      int revision,
    ) async {
      final binding = await _pump(tester, FakeSurfacesGateway());
      await tester.runAsync(() async {
        while (!binding.localStateReady) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
      });
      binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_surface(revision: revision)),
      });
      await tester.pumpAndSettle();
      return binding;
    }

    testWidgets('the same revision gets the edit back, with no note', (
      tester,
    ) async {
      await typeAndDie(tester);
      await reopen(tester, 1);
      expect(find.text('cheapest'), findsOneWidget);
      expect(_notice(tester), isNull);
      await tester.pump(const Duration(milliseconds: 20));
    });

    testWidgets('a newer revision drops the edit and says so in one line', (
      tester,
    ) async {
      await typeAndDie(tester);
      final binding = await reopen(tester, 2);
      expect(find.text('cheapest'), findsNothing);
      expect(
        _notice(tester),
        "Your earlier change wasn't kept. The card has changed since.",
      );
      // Dropped from storage too.
      await tester.runAsync(binding.localState.flush);
      final again = await tester.runAsync(() async {
        final store = SurfaceLocalStateStore(
          scope: 'binding-test',
          preferences: SharedPreferences.getInstance(),
        );
        await store.load();
        return store;
      });
      expect(again!.read(a2uiSurfaceId, 1), isNull);
      expect(again.localChangeNotKept(a2uiSurfaceId, 2), isFalse);

      await tester.pump(const Duration(milliseconds: 20));
    });

    testWidgets('an edit overtaken while the app ran says nothing', (
      tester,
    ) async {
      final binding = await _pump(tester, FakeSurfacesGateway());
      binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_surface()),
      });
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'cheapest');
      await tester.pump();
      binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_surface(revision: 2)),
      });
      await tester.pumpAndSettle();
      expect(_notice(tester), isNull);
      await tester.pump(const Duration(milliseconds: 20));
    });
  });

  testWidgets('a stale revision refreshes the card and says it changed', (
    tester,
  ) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = _surface(revision: 2, label: 'Pick B now')
      ..onAction = (_) => throw surfaceRefusalError(
        SurfaceRpc.action,
        'stale_revision',
        {'revision': 2},
      );
    final binding = await _pump(tester, gateway);
    binding.applyEvent(SurfaceEventType.snapshot, {
      'surface': _wire(_surface()),
    });
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pick B'));
    await tester.pumpAndSettle();

    expect(gateway.reads, [a2uiSurfaceId]);
    expect(find.text('Pick B now'), findsOneWidget);
    expect(_notice(tester), 'This card changed. Showing the latest version.');
    expect(gateway.actions, hasLength(1));
  });

  testWidgets('a refusal leaves a brief inline error', (tester) async {
    final gateway = FakeSurfacesGateway()
      ..onAction = (_) => throw surfaceRefusalError(SurfaceRpc.action, 'busy');
    final binding = await _pump(tester, gateway);
    binding.applyEvent(SurfaceEventType.snapshot, {
      'surface': _wire(_surface()),
    });
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pick B'));
    await tester.pumpAndSettle();
    expect(_notice(tester), 'Hermes is busy. Try again in a moment.');
    // The card is still drawn and can be tried again.
    expect(find.byType(A2uiSurface), findsOneWidget);

    gateway.onAction = (_) =>
        throw surfaceRefusalError(SurfaceRpc.action, 'unknown_action');
    await tester.tap(find.text('Pick B'));
    await tester.pumpAndSettle();
    expect(_notice(tester), "That didn't go through. Try again.");
    expect(tester.takeException(), isNull);
  });

  testWidgets('a history row is drawn once its payload has been read', (
    tester,
  ) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = _surface(revision: 3);
    await _pump(
      tester,
      gateway,
      item: const ChatSurfaceItem(
        surfaceId: a2uiSurfaceId,
        row: SurfaceRowAnnotation(
          surfaceId: a2uiSurfaceId,
          name: 'test_surface',
          renderer: 'a2ui',
          revision: 3,
          title: 'Option comparison',
          status: SurfaceStatus.ready,
          fallbackText: 'Three options; B is cheapest.',
        ),
      ),
    );

    expect(gateway.reads, [a2uiSurfaceId]);
    expect(find.text('Option comparison'), findsOneWidget);
    expect(find.byType(A2uiSurface), findsOneWidget);
    expect(find.text('Pick B'), findsOneWidget);
  });

  testWidgets('after the app is recreated the card has what was typed', (
    tester,
  ) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = _surface(revision: 3);
    const item = ChatSurfaceItem(
      surfaceId: a2uiSurfaceId,
      row: SurfaceRowAnnotation(
        surfaceId: a2uiSurfaceId,
        name: 'test_surface',
        renderer: 'a2ui',
        revision: 3,
        title: 'Option comparison',
        status: SurfaceStatus.ready,
        fallbackText: 'Three options; B is cheapest.',
      ),
    );
    final first = await _pump(tester, gateway, item: item);
    await tester.enterText(find.byType(EditableText), 'keep this');
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(first.localState.flush);

    // A new chat screen in a new process: new binding, new store, the
    // payload read again from the gateway.
    await _pump(tester, gateway, item: item);

    expect(find.text('keep this'), findsOneWidget);
    expect(gateway.reads, hasLength(2));
  });

  testWidgets('after the app is recreated the card still says what was '
      'chosen, and what was typed', (tester) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = _surface(revision: 3);
    const item = ChatSurfaceItem(
      surfaceId: a2uiSurfaceId,
      row: SurfaceRowAnnotation(
        surfaceId: a2uiSurfaceId,
        name: 'test_surface',
        renderer: 'a2ui',
        revision: 3,
        title: 'Option comparison',
        status: SurfaceStatus.ready,
        fallbackText: 'Three options; B is cheapest.',
      ),
    );
    final first = await _pump(tester, gateway, item: item);
    await tester.enterText(find.byType(EditableText), 'cheapest');
    await tester.pump();
    await tester.tap(find.text('Pick B'));
    await tester.pumpAndSettle();
    expect(_notice(tester), 'You chose: Pick B');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(first.flushLocalState);

    // A new process: a new binding and store over the same preferences.
    final second = await _pump(tester, gateway, item: item);
    expect(_notice(tester), 'You chose: Pick B');
    expect(find.text('cheapest'), findsOneWidget);

    // A new revision is a new card: the old choice is not shown on it.
    second.applyEvent(SurfaceEventType.snapshot, {
      'surface': _wire(_surface(revision: 4)),
    });
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(second.flushLocalState);
    gateway.surfaces[a2uiSurfaceId] = _surface(revision: 4);
    await _pump(tester, gateway, item: item);
    expect(_notice(tester), isNull);
  });

  test('the ui_render tool result ties a surface to its call', () {
    final binding = ChatSurfacesBinding(
      gateway: FakeSurfacesGateway(),
      localState: SurfaceLocalStateStore(
        scope: 'tool-events',
        preferences: SharedPreferences.getInstance(),
      ),
    );
    addTearDown(binding.dispose);
    Map<String, dynamic> complete(String toolId, Object? result) => {
      'tool_id': toolId,
      'name': 'ui_render',
      'args': const {'name': 'option_compare'},
      'result': result,
    };

    // The result object of contract section 7.
    binding.noteToolEvent(
      'tool.complete',
      complete('call_b', {
        'surface_id': a2uiSurfaceId,
        'name': 'option_compare',
        'revision': 1,
        'viewer_can_draw': true,
        'actions': <String>[],
        'message': 'Surface option_compare created.',
      }),
      anchor: () => 4,
    );
    expect(binding.surfaceToolCalls, {'call_b': a2uiSurfaceId});
    expect(binding.liveSurfaces.single.surfaceId, a2uiSurfaceId);
    expect(binding.liveSurfaces.single.anchorMessageIndex, 4);

    // An update of the same surface keeps the first call's place.
    binding.noteToolEvent(
      'tool.complete',
      complete('call_c', {'surface_id': a2uiSurfaceId, 'revision': 2}),
      anchor: () => 9,
    );
    expect(binding.surfaceToolCalls, {'call_b': a2uiSurfaceId});
    expect(binding.liveSurfaces.single.anchorMessageIndex, 4);

    // A refused call, another tool, or a start names no surface.
    binding
      ..noteToolEvent(
        'tool.complete',
        complete('call_d', {'error': 'bad', 'reason': 'unknown_component'}),
      )
      ..noteToolEvent('tool.complete', complete('call_e', 'plain text'))
      ..noteToolEvent('tool.start', complete('call_f', {'surface_id': 's_x'}))
      ..noteToolEvent('tool.complete', {
        'tool_id': 'call_g',
        'name': 'terminal',
        'result': {'surface_id': 's_y'},
      });
    expect(binding.surfaceToolCalls, {'call_b': a2uiSurfaceId});

    // With the setting off nothing is recorded.
    surfacesEnabled.value = false;
    binding.noteToolEvent(
      'tool.complete',
      complete('call_h', {'surface_id': 's_z'}),
    );
    expect(binding.surfaceToolCalls.containsKey('call_h'), isFalse);
  });

  // hmy-b9hc.4.7: a mock is drawn at the mock_render call that made it, not
  // where its snapshot arrived; a later mock_edit keeps that place.
  test('the mock_render tool result ties a mock to its call', () {
    final binding = ChatSurfacesBinding(
      gateway: FakeSurfacesGateway(),
      localState: SurfaceLocalStateStore(
        scope: 'mock-tool-events',
        preferences: SharedPreferences.getInstance(),
      ),
    );
    addTearDown(binding.dispose);
    const mockId = 's_m0c4d1e5f6a7';
    Map<String, dynamic> complete(String tool, String toolId, int revision) => {
      'tool_id': toolId,
      'name': tool,
      'args': const {'name': 'threads-screen'},
      'result': {
        'surface_id': mockId,
        'name': 'threads-screen',
        'revision': revision,
        'message': 'Mock threads-screen created.',
      },
    };

    // The snapshot is sent while the call runs: it arrives first.
    binding.applyEvent(SurfaceEventType.snapshot, {
      'surface': {
        'schema': 1,
        'surface_id': mockId,
        'name': 'threads-screen',
        'renderer': 'mock',
        'renderer_version': '1',
        'revision': 1,
        'title': 'Threads',
        'fallback_text': 'The threads screen.',
        'status': 'ready',
        'actions': const <String>[],
        'payload': const <String, dynamic>{},
      },
    }, anchor: () => 3);
    binding.noteToolEvent(
      'tool.complete',
      complete('mock_render', 'call_m1', 1),
      anchor: () => 5,
    );
    expect(binding.surfaceToolCalls, {'call_m1': mockId});
    // The arrival place is kept for a chat that never sees the call row.
    expect(binding.liveSurfaces.single.anchorMessageIndex, 3);

    final items = buildChatDisplayItems(
      messages: [
        {'id': 1, 'role': 'user', 'content': 'Mock the threads screen'},
        {'id': 2, 'role': 'assistant', 'content': ''},
      ],
      toolActivities: [
        GatewayToolActivity(
          name: 'mock_render',
          toolId: 'call_m1',
          phase: GatewayToolActivityPhase.completed,
        ),
      ],
      surfaces: true,
      liveSurfaces: binding.liveSurfaces,
      surfaceToolCalls: binding.surfaceToolCalls,
    );
    expect(items.whereType<ChatSurfaceItem>().map((i) => i.surfaceId), [
      mockId,
    ]);
    // The call's row is the card: no tool step is left for it.
    expect(items.whereType<ChatActivityStep>(), isEmpty);

    // An edit of the same mock keeps the first call's place.
    binding.noteToolEvent(
      'tool.complete',
      complete('mock_edit', 'call_m2', 2),
      anchor: () => 9,
    );
    expect(binding.surfaceToolCalls, {'call_m1': mockId});
  });

  // hmy-b9hc.2.9: the draft context names the bare surface id, not the
  // list key, and the revision on screen.
  testWidgets('the draft context names the surface id and its revision', (
    tester,
  ) async {
    final subjects = VisibleSubjectRegistry();
    final binding = await _pump(
      tester,
      FakeSurfacesGateway(),
      subjects: subjects,
    );
    binding.applyEvent(SurfaceEventType.snapshot, {
      'surface': _wire(_surface(revision: 2)),
    });
    await tester.pumpAndSettle();

    final referent = subjects.mostVisible(const Rect.fromLTWH(0, 0, 800, 600));
    expect(
      referent?.contextBlock,
      '[viewing surface]\nsurface: $a2uiSurfaceId\nrevision: 2',
    );
  });

  testWidgets('an unknown item kind is not the binding\'s to draw', (
    tester,
  ) async {
    final binding = await _pump(tester, FakeSurfacesGateway());
    final context = tester.element(find.byType(ListView));
    expect(binding.buildItem(context, 'something else'), isNull);
    expect(binding.buildItem(context, const {'role': 'user'}), isNull);
    expect(binding.buildItem(context, null), isNull);
  });
}

Map<String, dynamic> _wire(SurfaceEnvelope surface) => {
  'schema': 1,
  'surface_id': surface.surfaceId,
  'name': surface.name,
  'renderer': surface.renderer,
  'renderer_version': surface.rendererVersion,
  'catalog_id': surface.catalogId,
  'revision': surface.revision,
  'title': surface.title,
  'fallback_text': surface.fallbackText,
  'status': surface.status.wire,
  'actions': surface.actions,
  'payload': surface.payload,
};

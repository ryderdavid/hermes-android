// surface-streaming 3.2 and 3.3: a card the model is still writing, drawn by
// the chat binding from its streamed parts. It draws into the room its
// size_hint reserves, once per frame, without moving the line being read;
// its controls are inert until the committed snapshot; a screen reader hears
// once that it is arriving and once that it is ready; a withdrawn card fades
// out (at once under reduced motion).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_payloads.dart';
import 'support/fake_surfaces.dart';
import 'support/l10n_test_utils.dart';

const _id = a2uiSurfaceId;
const _title = 'Gateway hosting options';

Map<String, dynamic> _hint(int rows) => {
  'v': 1,
  'blocks': [
    {'kind': 'text', 'lines': 1},
    {'kind': 'rows', 'count': rows},
    {'kind': 'control', 'count': 1},
  ],
};

Map<String, dynamic> _statusRow(String id, String label) => {
  'id': id,
  'component': 'StatusRow',
  'label': label,
  'status': 'ok',
};

Map<String, dynamic> _components(List<Map<String, dynamic>> components) => {
  'version': '1.0',
  'updateComponents': {'surfaceId': _id, 'components': components},
};

/// A header, [rows] status rows and a button, as the SDK emits them: the
/// surface, the root and column with the header, one row per part, then
/// the button with its label.
List<List<Map<String, dynamic>>> _parts(int rows) {
  final ids = [for (var i = 0; i < rows; i++) 'r$i'];
  final shell = a2uiMessages([
    a2uiCard('root', 'col'),
    a2uiColumn('col', ['head', ...ids, 'use']),
    a2uiText('head', 'Where the gateway can run'),
  ]);
  return [
    [shell[0], shell[1]],
    for (var i = 0; i < rows; i++)
      [
        _components([_statusRow('r$i', 'Option $i')]),
      ],
    [
      _components([
        a2uiButton('use', 'use_label', {
          'event': {
            'name': 'use',
            'context': {'option': 'mac'},
          },
        }),
        a2uiText('use_label', 'Use Mac Studio'),
      ]),
    ],
  ];
}

Map<String, dynamic> _part(
  int seq,
  List<Map<String, dynamic>> messages, {
  int revision = 1,
  Map<String, dynamic>? sizeHint,
}) => {
  'surface_id': _id,
  'revision': revision,
  'seq': seq,
  'messages': messages,
  'size_hint': ?sizeHint,
};

Map<String, dynamic> _snapshot(int rows, {int revision = 1}) => {
  'surface': {
    'schema': 1,
    'surface_id': _id,
    'name': 'hosting',
    'renderer': 'a2ui',
    'renderer_version': '1.0',
    'catalog_id': hermesCatalogV1Id,
    'revision': revision,
    'title': _title,
    'fallback_text': 'Mac Studio, cloud VM or laptop.',
    'status': 'ready',
    'actions': ['use'],
    // The compiled payload: the surface, then every component at once.
    'payload': {
      'messages': [
        _parts(rows).first.first,
        _components([
          for (final part in _parts(rows))
            for (final message in part)
              ...?((message['updateComponents'] as Map?)?['components']
                  as List<Map<String, dynamic>>?),
        ]),
      ],
    },
    'size_hint': _hint(rows),
  },
};

Future<ChatSurfacesBinding> _pump(
  WidgetTester tester, {
  FakeSurfacesGateway? gateway,
  bool reducedMotion = false,
  int fillerBelow = 0,
  int fillerAbove = 0,
}) async {
  final binding = ChatSurfacesBinding(
    gateway: gateway ?? FakeSurfacesGateway(),
    localState: SurfaceLocalStateStore(
      scope: 'stream-test',
      preferences: SharedPreferences.getInstance(),
      debounce: const Duration(milliseconds: 10),
    ),
    newRequestId: () => 'req-1',
  );
  addTearDown(binding.dispose);
  Widget filler(String key, int i) => SizedBox(
    key: ValueKey<String>('$key$i'),
    height: 120,
    child: Text('$key line $i'),
  );
  await tester.pumpWidget(
    testAppWithL10n(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reducedMotion),
        child: Scaffold(
          body: ListenableBuilder(
            listenable: binding,
            builder: (context, _) => ListView(
              children: [
                for (var i = 0; i < fillerAbove; i++) filler('above', i),
                // Placed as the chat places a live surface.
                for (final live in binding.liveSurfaces)
                  ?binding.buildItem(
                    context,
                    ChatSurfaceItem(surfaceId: live.surfaceId),
                  ),
                for (var i = 0; i < fillerBelow; i++) filler('below', i),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return binding;
}

/// Lets springs and timers run out. The progress line of a card still
/// streaming never settles, so a fixed time is drawn instead.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Sends [data] as the gateway would and draws the next frame.
Future<void> _send(
  WidgetTester tester,
  ChatSurfacesBinding binding,
  String type,
  Map<String, dynamic> data,
) async {
  binding.applyEvent(type, data, anchor: () => 0);
  await tester.pump();
}

double _frameHeight(WidgetTester tester) =>
    tester.getSize(find.byKey(const Key('surface-card-frame'))).height;

List<String> _recordAnnouncements(WidgetTester tester) {
  final announced = <String>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
    SystemChannels.accessibility,
    (message) async {
      if (message is Map && message['type'] == 'announce') {
        announced.add((message['data'] as Map)['message'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockDecodedMessageHandler<dynamic>(
          SystemChannels.accessibility,
          null,
        ),
  );
  return announced;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  group('drawing (3.2)', () {
    testWidgets('parts draw into the reserved room and the card does not '
        'grow as they fill it', (tester) async {
      final binding = await _pump(tester);
      final parts = _parts(4);
      final heights = <double>[];
      for (final (seq, messages) in parts.indexed) {
        await _send(
          tester,
          binding,
          SurfaceEventType.stream,
          _part(seq, messages, sizeHint: seq == 0 ? _hint(4) : null),
        );
        heights.add(_frameHeight(tester));
      }
      expect(
        binding.store.diagnostics.map((d) => d.event),
        isNot(contains('render_failed')),
      );
      expect(find.text('Option 3'), findsOneWidget);
      // Board 4: once a control is drawn the footer says when it works.
      expect(
        find.text('Drawing… buttons work when the card is finished'),
        findsOneWidget,
      );
      expect(heights.toSet(), hasLength(1), reason: '$heights');

      // The commit replaces the provisional view; the footer goes.
      await _send(tester, binding, SurfaceEventType.snapshot, _snapshot(4));
      await tester.pump();
      expect(find.byKey(const Key('surface-card-drawing')), findsNothing);
      expect(find.text('Option 3'), findsOneWidget);
      expect(binding.store.entry(_id)!.envelope!.revision, 1);
      await _settle(tester);
    });

    testWidgets('ten parts in one frame are laid out once', (tester) async {
      final binding = await _pump(tester);
      var notified = 0;
      binding.store.addListener(() => notified++);
      final parts = _parts(8);
      expect(parts, hasLength(10));
      for (final (seq, messages) in parts.indexed) {
        binding.applyEvent(
          SurfaceEventType.stream,
          _part(seq, messages, sizeHint: seq == 0 ? _hint(8) : null),
          anchor: () => 0,
        );
      }
      expect(notified, 0);
      await tester.pump();
      expect(notified, 1);
      expect(find.text('Option 7'), findsOneWidget);
    });

    testWidgets('rows streaming into a card above the reader do not move the '
        'line being read', (tester) async {
      final binding = await _pump(tester, fillerBelow: 12);
      await _send(
        tester,
        binding,
        SurfaceEventType.stream,
        _part(0, _parts(4)[0], sizeHint: _hint(4)),
      );
      // Scroll so the card is above, and a line below it is being read.
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await _settle(tester);
      final reading = find.text('below line 3');
      final top = tester.getTopLeft(reading).dy;

      final parts = _parts(4);
      for (var seq = 1; seq <= 4; seq++) {
        await _send(
          tester,
          binding,
          SurfaceEventType.stream,
          _part(seq, parts[seq]),
        );
        expect(tester.getTopLeft(reading).dy, top);
      }
    });

    testWidgets('a withdrawn card fades out on a spring, then leaves a note '
        'after a failure', (tester) async {
      final binding = await _pump(tester);
      for (final (seq, messages) in _parts(2).take(2).indexed) {
        await _send(
          tester,
          binding,
          SurfaceEventType.stream,
          _part(seq, messages),
        );
      }
      await _send(tester, binding, SurfaceEventType.streamAbort, {
        'surface_id': _id,
        'revision': 1,
        'reason': 'invalid',
      });
      double opacity() => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.byKey(const Key('surface-card-frame')),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      await tester.pump(const Duration(milliseconds: 30));
      final midway = opacity();
      expect(midway, greaterThan(0));
      expect(midway, lessThan(1));
      await _settle(tester);
      expect(find.byKey(const Key('surface-card-frame')), findsNothing);
      expect(find.text("The card couldn't be finished."), findsOneWidget);
      expect(binding.liveSurfaces.map((s) => s.surfaceId), [_id]);
    });

    testWidgets('a stopped card is removed; under reduced motion at once', (
      tester,
    ) async {
      final binding = await _pump(tester, reducedMotion: true);
      await _send(
        tester,
        binding,
        SurfaceEventType.stream,
        _part(0, _parts(2)[0]),
      );
      await _send(
        tester,
        binding,
        SurfaceEventType.stream,
        _part(1, _parts(2)[1]),
      );
      expect(find.byKey(const Key('surface-card-frame')), findsOneWidget);
      await _send(tester, binding, SurfaceEventType.streamAbort, {
        'surface_id': _id,
        'revision': 1,
        'reason': 'stopped',
      });
      // One frame, no fade.
      await tester.pump();
      expect(find.byKey(const Key('surface-card-frame')), findsNothing);
      expect(binding.liveSurfaces, isEmpty);
      expect(binding.store.entry(_id), isNull);
      expect(find.text("The card couldn't be finished."), findsNothing);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('a reconnect mid-stream drops a card that never committed', (
      tester,
    ) async {
      final binding = await _pump(tester);
      await _send(
        tester,
        binding,
        SurfaceEventType.stream,
        _part(0, _parts(2)[0]),
      );
      await _send(
        tester,
        binding,
        SurfaceEventType.stream,
        _part(1, _parts(2)[1]),
      );
      expect(binding.liveSurfaces, hasLength(1));
      binding.onSessionBound();
      await _settle(tester);
      expect(binding.liveSurfaces, isEmpty);
      expect(find.byKey(const Key('surface-card-frame')), findsNothing);
    });
  });

  group('inert controls and one announcement (3.3)', () {
    testWidgets('a tap during streaming sends nothing; after the commit the '
        'same button sends', (tester) async {
      final semantics = tester.ensureSemantics();
      final gateway = FakeSurfacesGateway();
      final binding = await _pump(tester, gateway: gateway);
      for (final (seq, messages) in _parts(2).indexed) {
        await _send(
          tester,
          binding,
          SurfaceEventType.stream,
          _part(seq, messages),
        );
      }
      final button = find.text('Use Mac Studio');
      expect(button, findsOneWidget);
      final pressable = find.ancestor(
        of: button,
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(tester.widget<ButtonStyleButton>(pressable).onPressed, isNull);
      expect(
        tester.getSemantics(pressable),
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
      );
      await tester.tap(button, warnIfMissed: false);
      await _settle(tester);
      expect(gateway.actions, isEmpty);

      await _send(tester, binding, SurfaceEventType.snapshot, _snapshot(2));
      await _settle(tester);
      expect(
        tester
            .widget<ButtonStyleButton>(
              find.ancestor(
                of: find.text('Use Mac Studio'),
                matching: find.bySubtype<ButtonStyleButton>(),
              ),
            )
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.text('Use Mac Studio'));
      await _settle(tester);
      expect(gateway.actions.single['action'], 'use');
      await tester.pump(const Duration(milliseconds: 20));
      semantics.dispose();
    });

    testWidgets('a text field streaming in is disabled and takes no input', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final binding = await _pump(tester);
      final shell = a2uiMessages(
        [
          a2uiCard('root', 'col'),
          a2uiColumn('col', ['note']),
          {
            'id': 'note',
            'component': 'TextField',
            'label': 'Note',
            'value': a2uiPath('/note'),
          },
        ],
        data: {'note': ''},
      );
      await _send(tester, binding, SurfaceEventType.stream, _part(0, shell));
      final field = find.byType(TextField);
      expect(field, findsOneWidget);
      expect(
        tester.getSemantics(field),
        isSemantics(hasEnabledState: true, isEnabled: false),
      );
      await tester.tap(field, warnIfMissed: false);
      await tester.pump();
      expect(tester.testTextInput.isVisible, isFalse);
      semantics.dispose();
    });

    testWidgets('TalkBack hears "arriving" once and "ready" once, nothing '
        'between', (tester) async {
      final announced = _recordAnnouncements(tester);
      final binding = await _pump(tester);
      final parts = _parts(8);
      for (final (seq, messages) in parts.indexed) {
        await _send(
          tester,
          binding,
          SurfaceEventType.stream,
          _part(seq, messages, sizeHint: seq == 0 ? _hint(8) : null),
        );
        await tester.pump();
      }
      expect(announced, ['Card arriving']);
      // No streamed part is a live region: nothing else is spoken.
      final semantics = tester.ensureSemantics();
      expect(
        find.descendant(
          of: find.byKey(const Key('surface-card-frame')),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && (widget.properties.liveRegion ?? false),
          ),
        ),
        findsNothing,
      );
      semantics.dispose();

      await _send(tester, binding, SurfaceEventType.snapshot, _snapshot(8));
      await tester.pump();
      await tester.pump();
      expect(announced, ['Card arriving', '$_title, card ready']);
      await _settle(tester);
      expect(announced, hasLength(2));
    });

    testWidgets('a card that arrives whole is not announced', (tester) async {
      final announced = _recordAnnouncements(tester);
      final binding = await _pump(tester);
      await _send(tester, binding, SurfaceEventType.snapshot, _snapshot(2));
      await _settle(tester);
      expect(find.text('Use Mac Studio'), findsOneWidget);
      expect(announced, isEmpty);
    });
  });
}

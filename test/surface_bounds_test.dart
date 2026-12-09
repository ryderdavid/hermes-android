// Review findings M4 (client-side size and shape bounds), L8 (a read never
// overwrites a newer revision) and the streaming re-validation note.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_image.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_payload_guard.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_document.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';

String _id(int n) => 's_${n.toRadixString(16).padLeft(12, '0')}';

Map<String, dynamic> _wire(
  String surfaceId, {
  int revision = 1,
  String status = 'ready',
  Map<String, dynamic>? payload,
  String renderer = 'a2ui',
}) => {
  'schema': 1,
  'surface_id': surfaceId,
  'name': 'n',
  'renderer': renderer,
  'renderer_version': renderer == 'a2ui' ? '1.0' : '1',
  if (renderer == 'a2ui') 'catalog_id': hermesCatalogId,
  'revision': revision,
  'title': 'T',
  'fallback_text': 'Fallback.',
  'status': status,
  'actions': <String>[],
  'payload':
      payload ??
      {
        'messages': a2uiMessages([
          a2uiText('root', 'hi'),
        ], surfaceId: surfaceId),
      },
};

class _Reads {
  final Map<String, Map<String, dynamic>> answers = {};
  final List<String> calls = [];
  int running = 0;
  int mostAtOnce = 0;
  Completer<void>? gate;

  Future<SurfaceEnvelope> call(String surfaceId) async {
    calls.add(surfaceId);
    running++;
    if (running > mostAtOnce) mostAtOnce = running;
    try {
      await (gate?.future ?? Future<void>.delayed(Duration.zero));
      return SurfaceEnvelope.parse(answers[surfaceId] ?? _wire(surfaceId))!;
    } finally {
      running--;
    }
  }
}

Future<void> _settle() async {
  for (var i = 0; i < 40; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void _snapshot(SurfaceStore store, Map<String, dynamic> surface) =>
    store.applyEvent(SurfaceEventType.snapshot, {'surface': surface});

void main() {
  group('payload size', () {
    test('a snapshot over the advertised limit is not held', () {
      final store = SurfaceStore(maxPayloadBytes: 2000);
      addTearDown(store.dispose);
      _snapshot(
        store,
        _wire(_id(1), payload: {'messages': <Object>[], 'pad': 'x' * 3000}),
      );
      final entry = store.entry(_id(1))!;
      expect(entry.hasPayload, isFalse);
      expect(entry.failure, SurfaceLoadFailure.tooLarge);
      // What describes it is still known.
      expect(entry.title, 'T');
      expect(entry.fallbackText, 'Fallback.');
      expect(
        store.diagnostics.map((line) => line.event),
        contains('too_large'),
      );
    });

    test(
      'a read over the limit is not held either, and is not retried',
      () async {
        final reads = _Reads()
          ..answers[_id(1)] = _wire(_id(1), payload: {'pad': 'x' * 3000});
        final store = SurfaceStore(fetch: reads.call, maxPayloadBytes: 2000);
        addTearDown(store.dispose);
        await store.repair(_id(1));
        expect(store.entry(_id(1))!.failure, SurfaceLoadFailure.tooLarge);
        store.seedFromRow(
          SurfaceRowAnnotation(
            surfaceId: _id(1),
            name: 'n',
            renderer: 'a2ui',
            revision: 1,
            title: 'T',
            status: SurfaceStatus.ready,
            fallbackText: 'Fallback.',
          ),
        );
        await _settle();
        expect(reads.calls, hasLength(1));
      },
    );

    testWidgets('its card shows the fallback text', (tester) async {
      await pumpA2ui(
        tester,
        a2uiEnvelope(a2uiMessages([a2uiText('root', 'x' * 5000)])),
        maxPayloadBytes: 1000,
      );
      expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);
      expect(find.byType(A2uiSurface), findsNothing);
    });

    test('patches count toward the limit; past it the surface is read again '
        'whole', () async {
      final reads = _Reads();
      final store = SurfaceStore(fetch: reads.call, maxPayloadBytes: 4000);
      addTearDown(store.dispose);
      final id = _id(1);
      reads.answers[id] = _wire(id, revision: 5);
      _snapshot(store, _wire(id));
      var revision = 1;
      void patch(int bytes) {
        store.applyEvent(SurfaceEventType.patch, {
          'surface_id': id,
          'base_revision': revision,
          'revision': revision + 1,
          'messages': [
            {
              'version': '1.0',
              'updateDataModel': {
                'surfaceId': id,
                'path': '/p$revision',
                'value': 'x' * bytes,
              },
            },
          ],
        });
        revision++;
      }

      patch(1000);
      patch(1000);
      expect(store.envelope(id)!.revision, 3);
      expect(store.envelope(id)!.a2uiMessages, hasLength(4));
      expect(reads.calls, isEmpty);
      // Each patch is small; together they pass the limit.
      patch(1000);
      patch(1000);
      expect(reads.calls, [id]);
      // What had accumulated is not kept while the read runs.
      expect(store.envelope(id)!.hasPayload, isFalse);
      await _settle();
      expect(store.envelope(id)!.hasPayload, isTrue);
    });

    test('a surface cannot grow past a count of patch messages', () async {
      final reads = _Reads();
      final store = SurfaceStore(fetch: reads.call, maxPatchMessages: 6);
      addTearDown(store.dispose);
      final id = _id(1);
      reads.answers[id] = _wire(id, revision: 20);
      _snapshot(store, _wire(id));
      for (var revision = 1; revision < 8 && reads.calls.isEmpty; revision++) {
        store.applyEvent(SurfaceEventType.patch, {
          'surface_id': id,
          'base_revision': revision,
          'revision': revision + 1,
          'messages': [
            {
              'version': '1.0',
              'updateDataModel': {'surfaceId': id, 'path': '/a', 'value': 1},
            },
          ],
        });
      }
      expect(reads.calls, [id]);
      await _settle();
    });

    test('a payload nested too deep is refused, not walked', () {
      Object deep = 'x';
      for (var i = 0; i < 20000; i++) {
        deep = [deep];
      }
      expect(SurfaceStore.payloadTooDeep({'deep': deep}), isTrue);
      expect(
        SurfaceStore.payloadTooDeep({
          'a': [
            {'b': 1},
          ],
        }),
        isFalse,
      );
      final store = SurfaceStore();
      addTearDown(store.dispose);
      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_id(1), payload: {'deep': deep}),
      });
      expect(store.entry(_id(1))!.failure, SurfaceLoadFailure.tooLarge);
      expect(store.entry(_id(1))!.hasPayload, isFalse);
    });

    test(
      'an older read does not leave a surface without its payload',
      () async {
        final reads = _Reads();
        final store = SurfaceStore(fetch: reads.call, maxPayloadBytes: 3000);
        addTearDown(store.dispose);
        final id = _id(1);
        _snapshot(store, _wire(id));
        // The gateway's answer is behind once, then current.
        var asked = 0;
        final behind = SurfaceStore(
          fetch: (surfaceId) async {
            asked++;
            return SurfaceEnvelope.parse(
              _wire(surfaceId, revision: asked == 1 ? 1 : 3),
            )!;
          },
          maxPayloadBytes: 3000,
        );
        addTearDown(behind.dispose);
        _snapshot(behind, _wire(id));
        for (var revision = 1; revision < 3; revision++) {
          behind.applyEvent(SurfaceEventType.patch, {
            'surface_id': id,
            'base_revision': revision,
            'revision': revision + 1,
            'messages': [
              {
                'version': '1.0',
                'updateDataModel': {
                  'surfaceId': id,
                  'path': '/p',
                  'value': 'x' * 1600,
                },
              },
            ],
          });
        }
        await _settle();
        expect(asked, 2);
        expect(behind.envelope(id)!.revision, 3);
        expect(behind.envelope(id)!.hasPayload, isTrue);
      },
    );
  });

  group('surfaces held', () {
    test('payloads of surfaces not on screen are let go, least recent first; '
        'one that is shown again is read', () async {
      final reads = _Reads();
      final store = SurfaceStore(fetch: reads.call, maxHeldPayloads: 5);
      addTearDown(store.dispose);
      store.retain(_id(0));
      for (var n = 0; n < 20; n++) {
        _snapshot(store, _wire(_id(n)));
      }
      final held = [
        for (var n = 0; n < 20; n++)
          if (store.entry(_id(n))!.hasPayload) n,
      ];
      // The one on screen, and the five newest of the rest.
      expect(held, [0, 15, 16, 17, 18, 19]);
      // Nothing describing a surface is lost with its payload.
      expect(store.entry(_id(3))!.title, 'T');
      expect(reads.calls, isEmpty);

      store.retain(_id(3));
      await _settle();
      expect(reads.calls, [_id(3)]);
      expect(store.entry(_id(3))!.hasPayload, isTrue);

      store.release(_id(0));
      expect(store.entry(_id(0))!.hasPayload, isFalse);
    });

    test('a waiting form keeps its payload', () {
      final store = SurfaceStore(maxHeldPayloads: 2);
      addTearDown(store.dispose);
      _snapshot(store, _wire(_id(0), status: 'waiting'));
      for (var n = 1; n < 10; n++) {
        _snapshot(store, _wire(_id(n)));
      }
      expect(store.entry(_id(0))!.hasPayload, isTrue);
    });

    test('entries are capped', () {
      final store = SurfaceStore(maxEntries: 10, maxHeldPayloads: 3);
      addTearDown(store.dispose);
      for (var n = 0; n < 40; n++) {
        _snapshot(store, _wire(_id(n)));
      }
      expect(store.surfaceIds.length, lessThanOrEqualTo(10));
      expect(store.entry(_id(39)), isNotNull);
      expect(store.entry(_id(0)), isNull);
    });

    test('a reseed reads a few at a time, the ones on screen and the most '
        'recent; the rest when they are shown', () async {
      final reads = _Reads();
      final store = SurfaceStore(fetch: reads.call, maxHeldPayloads: 100);
      addTearDown(store.dispose);
      for (var n = 0; n < 60; n++) {
        _snapshot(store, _wire(_id(n)));
      }
      store
        ..retain(_id(2))
        ..retain(_id(4));
      reads.gate = Completer<void>();
      store.reseed();
      await Future<void>.delayed(Duration.zero);
      expect(reads.running, SurfaceStore.reseedBatch);
      reads.gate!.complete();
      reads.gate = null;
      await _settle();
      await _settle();
      expect(reads.mostAtOnce, SurfaceStore.reseedBatch);
      expect(reads.calls.toSet(), hasLength(2 + SurfaceStore.reseedEager));
      expect(reads.calls, containsAll([_id(2), _id(4), _id(59)]));
      expect(reads.calls, isNot(contains(_id(10))));
      // An older one is read when its card comes on screen.
      reads.calls.clear();
      store.retain(_id(10));
      await _settle();
      expect(reads.calls, [_id(10)]);
    });
  });

  group('a read never replaces a newer revision (L8)', () {
    test('an older read is dropped', () async {
      final reads = _Reads()..gate = Completer<void>();
      final store = SurfaceStore(fetch: reads.call);
      addTearDown(store.dispose);
      final id = _id(1);
      _snapshot(store, _wire(id, revision: 4));
      reads.answers[id] = _wire(id, revision: 4);
      final repair = store.repair(id);
      // While the read is in flight an event brings revision 5 and 6.
      _snapshot(store, _wire(id, revision: 5));
      store.applyEvent(SurfaceEventType.status, {
        'surface_id': id,
        'revision': 6,
        'status': 'answered',
      });
      reads.gate!.complete();
      await repair;
      expect(store.envelope(id)!.revision, 6);
      expect(store.envelope(id)!.status, SurfaceStatus.answered);
      expect(
        store.diagnostics.map((line) => line.event),
        contains('stale_read'),
      );
      expect(store.entry(id)!.failure, isNull);
      expect(store.entry(id)!.loading, isFalse);
    });

    test('a read at the same or a higher revision is taken', () async {
      final reads = _Reads();
      final store = SurfaceStore(fetch: reads.call);
      addTearDown(store.dispose);
      final id = _id(1);
      _snapshot(store, _wire(id, revision: 4));
      reads.answers[id] = _wire(id, revision: 4, status: 'error');
      await store.repair(id);
      expect(store.envelope(id)!.status, SurfaceStatus.error);
      reads.answers[id] = _wire(id, revision: 9);
      await store.repair(id);
      expect(store.envelope(id)!.revision, 9);
    });
  });

  group('the shape of an A2UI payload', () {
    Future<List<String>> failures(
      WidgetTester tester,
      List<Map<String, dynamic>> components,
    ) async {
      final probe = await pumpA2ui(
        tester,
        a2uiEnvelope(a2uiMessages(components)),
      );
      expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);
      expect(find.byType(A2uiSurface), findsNothing);
      expect(tester.takeException(), isNull);
      return probe.failures;
    }

    testWidgets('too many components', (tester) async {
      expect(
        await failures(tester, [
          a2uiColumn('root', [for (var i = 0; i < 400; i++) 't$i']),
          for (var i = 0; i < HermesPayloadBounds.components + 1; i++)
            a2uiText('t$i', 'x'),
        ]),
        ['too_many_components'],
      );
    });

    testWidgets('too many children of one component', (tester) async {
      expect(
        await failures(tester, [
          a2uiColumn('root', [
            for (var i = 0; i < HermesPayloadBounds.children + 1; i++) 't$i',
          ]),
          a2uiText('t0', 'x'),
        ]),
        ['too_many_children'],
      );
    });

    testWidgets('a child that is its own ancestor', (tester) async {
      expect(
        await failures(tester, [
          a2uiCard('root', 'a'),
          a2uiColumn('a', ['b']),
          a2uiColumn('b', ['c', 'text']),
          a2uiCard('c', 'a'),
          a2uiText('text', 'x'),
        ]),
        ['cyclic_children'],
      );
    });

    testWidgets('a component that is its own child', (tester) async {
      expect(await failures(tester, [a2uiCard('root', 'root')]), [
        'cyclic_children',
      ]);
    });

    testWidgets('values nested too deep', (tester) async {
      Object deep = 'x';
      for (var i = 0; i < 40; i++) {
        deep = {'v': deep};
      }
      expect(
        await failures(tester, [
          a2uiCard('root', 'text'),
          {'id': 'text', 'component': 'Text', 'text': 'x', 'extra': deep},
        ]),
        ['too_deep'],
      );
    });

    testWidgets('a list that is too long', (tester) async {
      expect(
        await failures(tester, [
          a2uiCard('root', 'text'),
          {
            'id': 'text',
            'component': 'Text',
            'text': 'x',
            'extra': List<int>.filled(HermesPayloadBounds.listLength + 1, 0),
          },
        ]),
        ['list_too_long'],
      );
    });

    test('an ordinary payload, a shared child and a template pass', () {
      expect(
        hermesStructureProblem(
          a2uiMessages([
            a2uiCard('root', 'col'),
            a2uiColumn('col', ['a', 'b', 'list']),
            a2uiCard('a', 'shared'),
            a2uiCard('b', 'shared'),
            a2uiText('shared', 'x'),
            {
              'id': 'list',
              'component': 'List',
              'children': {'path': '/rows', 'componentId': 'row'},
            },
            a2uiText('row', a2uiPath('label')),
          ]),
        ),
        isNull,
      );
      // Ten thousand levels do not overflow the check itself.
      Object deep = 'x';
      for (var i = 0; i < 10000; i++) {
        deep = [deep];
      }
      expect(
        hermesStructureProblem([
          {'version': '1.0', 'updateDataModel': deep},
        ]),
        'too_deep',
      );
    });
  });

  group('a surface that stops streaming is checked strictly', () {
    List<Map<String, dynamic>> partial() => a2uiMessages([
      a2uiCard('root', 'col'),
      // `late` has not arrived.
      a2uiColumn('col', ['here', 'late']),
      a2uiText('here', 'Arrived'),
    ]);

    testWidgets('with no new message, the incomplete surface becomes the '
        'fallback', (tester) async {
      final messages = partial();
      final probe = await pumpA2ui(
        tester,
        a2uiEnvelope(messages, status: SurfaceStatus.streaming),
      );
      expect(probe.failures, isEmpty);
      expect(find.text('Arrived'), findsOneWidget);

      // The same messages, in the same list: only the status changed.
      await pumpA2ui(tester, a2uiEnvelope(messages, revision: 2), probe: probe);
      expect(probe.failures, hasLength(1));
      expect(probe.failures.single, startsWith('invalid_payload:'));
      expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);
    });

    testWidgets('a surface that is whole stays drawn', (tester) async {
      final messages = a2uiMessages([
        a2uiCard('root', 'here'),
        a2uiText('here', 'Arrived'),
      ]);
      final probe = await pumpA2ui(
        tester,
        a2uiEnvelope(messages, status: SurfaceStatus.streaming),
      );
      await pumpA2ui(tester, a2uiEnvelope(messages, revision: 2), probe: probe);
      expect(probe.failures, isEmpty);
      expect(find.text('Arrived'), findsOneWidget);
      expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
    });
  });

  group('inline images', () {
    Uint8List png(int width, int height) {
      final bytes = Uint8List(33);
      bytes.setAll(0, [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
      bytes.setAll(8, [0, 0, 0, 13, 0x49, 0x48, 0x44, 0x52]);
      ByteData.sublistView(bytes)
        ..setUint32(16, width)
        ..setUint32(20, height);
      return bytes;
    }

    test('the declared pixel size is read from the header', () {
      expect(hermesImagePixelSize(png(640, 480)), (width: 640, height: 480));
      // GIF 1x1.
      expect(
        hermesImagePixelSize(
          base64Decode(
            'R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7',
          ),
        ),
        (width: 1, height: 1),
      );
      // JPEG: SOI, APP0, then SOF0 with 16x8.
      expect(
        hermesImagePixelSize(
          Uint8List.fromList([
            0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x04, 0x00, 0x00, //
            0xFF, 0xC0, 0x00, 0x11, 0x08, 0x00, 0x08, 0x00, 0x10, 0x03, 0x01,
            0x11, 0x00,
          ]),
        ),
        (width: 16, height: 8),
      );
      // WebP VP8X 100x50.
      final webp = Uint8List(30)
        ..setAll(0, 'RIFF'.codeUnits)
        ..setAll(8, 'WEBPVP8X'.codeUnits)
        ..[24] = 99
        ..[27] = 49;
      expect(hermesImagePixelSize(webp), (width: 100, height: 50));
      expect(hermesImagePixelSize(Uint8List.fromList([1, 2, 3])), isNull);
      expect(hermesImagePixelSize(Uint8List(0)), isNull);
    });

    test('absurd sizes are refused', () {
      expect(hermesImageSizeAllowed((width: 640, height: 480)), isTrue);
      expect(hermesImageSizeAllowed((width: 8192, height: 2000)), isTrue);
      expect(hermesImageSizeAllowed((width: 8193, height: 1)), isFalse);
      expect(hermesImageSizeAllowed((width: 8000, height: 8000)), isFalse);
      expect(hermesImageSizeAllowed((width: 0, height: 10)), isFalse);
      expect(hermesImageSizeAllowed(null), isFalse);
    });

    List<Map<String, dynamic>> card(String url) => a2uiMessages([
      a2uiCard('root', 'image'),
      {'id': 'image', 'component': 'Image', 'url': url, 'description': 'Pic'},
    ]);

    testWidgets('a small file that declares a huge picture is a placeholder, '
        'never decoded', (tester) async {
      final url = 'data:image/png;base64,${base64Encode(png(60000, 60000))}';
      final probe = await pumpA2ui(tester, a2uiEnvelope(card(url)));
      expect(probe.failures, isEmpty);
      expect(find.byType(Image), findsNothing);
      expect(find.byKey(const Key('surface-image-placeholder')), findsOne);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the bytes are decoded once, not on every build', (
      tester,
    ) async {
      const pixel =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';
      final envelope = a2uiEnvelope(card(pixel));
      final probe = await pumpA2ui(tester, envelope);
      final first = tester.widget<Image>(find.byType(Image)).image;
      expect(first, isA<MemoryImage>());
      // The card is rebuilt (a parent rebuilt, the theme changed, …).
      await pumpA2ui(tester, envelope, probe: probe);
      await tester.pump(const Duration(milliseconds: 100));
      final second = tester.widget<Image>(find.byType(Image)).image;
      expect(identical(first, second), isTrue);
      expect(
        identical((first as MemoryImage).bytes, (second as MemoryImage).bytes),
        isTrue,
      );
    });
  });

  group('a canvas document', () {
    Map<String, dynamic> doc(List<Map<String, dynamic>> elements) => {
      'schema': 1,
      'elements': elements,
    };
    Map<String, dynamic> node(String id, [Map<String, dynamic>? more]) => {
      'id': id,
      'kind': 'node',
      'label': id,
      'x': 0,
      'y': 0,
      'w': 10,
      'h': 10,
      ...?more,
    };

    test('is refused past the bounds every party applies', () {
      expect(canvasDocumentProblem(doc([node('a')])), isNull);
      expect(
        canvasDocumentProblem(doc([for (var i = 0; i < 501; i++) node('n$i')])),
        'too_many_elements',
      );
      expect(
        canvasDocumentProblem(
          doc([
            node('a', {'label': 'x' * 501}),
          ]),
        ),
        'label_too_long',
      );
      expect(
        canvasDocumentProblem(
          doc([
            node('a', {
              'data': {'k': 'x' * 3000},
            }),
          ]),
        ),
        'data_too_large',
      );
      for (final key in ['__proto__', 'constructor', 'prototype']) {
        expect(
          canvasDocumentProblem(
            doc([
              node('a', {
                'data': {
                  'nested': {key: 1},
                },
              }),
            ]),
          ),
          'unsafe_key',
          reason: key,
        );
        expect(canvasDocumentProblem({...doc([]), key: 1}), 'unsafe_key');
      }
      Object deep = 1;
      for (var i = 0; i < 20; i++) {
        deep = {'v': deep};
      }
      expect(
        canvasDocumentProblem(
          doc([
            node('a', {'extra': deep}),
          ]),
        ),
        'too_deep',
      );
      expect(
        canvasDocumentProblem({
          ...doc([node('a')]),
          'engine_data': {'engine': 'e', 'data': deep},
        }),
        'too_deep',
      );
      expect(canvasDocumentProblem('nope'), 'not_a_document');
    });

    test('set_engine_data replaces the block whole, and null removes it', () {
      final start = CanvasDocument.parse({
        ...doc([node('a')]),
        'engine_data': {
          'engine': 'other',
          'version': '1',
          'data': {'k': 1},
        },
      })!;
      final replaced = start.apply([
        {
          'op': 'set_engine_data',
          'engine_data': {
            'engine': 'rf',
            'version': '2',
            'data': <String, dynamic>{},
          },
        },
      ]);
      expect(replaced.document.json['engine_data'], {
        'engine': 'rf',
        'version': '2',
        'data': <String, dynamic>{},
      });
      expect(replaced.ops.single['op'], 'set_engine_data');
      expect(replaced.document.elements.single.id, 'a');
      final removed = replaced.document.apply([
        {'op': 'set_engine_data', 'engine_data': null},
      ]);
      expect(removed.document.json.containsKey('engine_data'), isFalse);
      for (final bad in <Object?>[
        {'op': 'set_engine_data'},
        {'op': 'set_engine_data', 'engine_data': 'text'},
        {
          'op': 'set_engine_data',
          'engine_data': [1],
        },
      ]) {
        expect(
          () => start.apply([bad]),
          throwsA(isA<CanvasOpRefused>()),
          reason: '$bad',
        );
      }
    });
  });
}

// The surface store on canvas events: patches of operations in revision
// order, with the same repair rule as other surfaces, and facts.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_document.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

const _root = 'test/fixtures/ui_surfaces/gateway/canvas';
const _id = 's_c4a11e5d7b20';

Map<String, dynamic> _read(String name) =>
    jsonDecode(File('$_root/$name').readAsStringSync()) as Map<String, dynamic>;

Map<String, dynamic> _envelope(Object? document, int revision) => {
  'schema': 1,
  'surface_id': _id,
  'name': 'release_plan',
  'renderer': 'canvas',
  'renderer_version': '1',
  'revision': revision,
  'title': 'Release plan',
  'fallback_text': 'A canvas.',
  'status': 'ready',
  'actions': <String>[],
  'payload': {'document': document, 'facts': <String, dynamic>{}},
  'updated_at': '2026-11-28T08:00:00Z',
};

String _document(SurfaceStore store) =>
    jsonEncode(store.envelope(_id)!.payload!['document']);

void main() {
  final sequence = _read('ops_sequence.json');
  final events = [
    for (final event in (sequence['events'] as List).cast<Map>())
      (
        (event['params'] as Map)['type'] as String,
        Map<String, dynamic>.from((event['params'] as Map)['payload'] as Map),
      ),
  ];
  final patches = events.where((e) => e.$1 == SurfaceEventType.patch).toList();
  final start = sequence['start'] as Map;
  final end = sequence['end'] as Map;

  SurfaceStore seeded({List<String>? reads, Map<String, dynamic>? fetched}) {
    final store = SurfaceStore(
      fetch: (id) async {
        reads?.add(id);
        return SurfaceEnvelope.parse(
          fetched ?? _envelope(end['document'], end['revision'] as int),
        )!;
      },
    );
    addTearDown(store.dispose);
    store.applyEvent(SurfaceEventType.snapshot, {
      'surface': _envelope(start['document'], start['revision'] as int),
    });
    return store;
  }

  test('patches applied in order give the gateway\'s document', () {
    final reads = <String>[];
    final store = seeded(reads: reads);
    var notified = 0;
    store.addListener(() => notified++);
    for (final (type, payload) in patches) {
      expect(store.applyEvent(type, payload), isTrue);
    }
    expect(store.envelope(_id)!.revision, end['revision']);
    expect(_document(store), jsonEncode(end['document']));
    expect(notified, patches.length);
    expect(reads, isEmpty);
    // A patch carries no fallback text: the app writes the gateway's.
    final steps = (sequence['steps'] as List).cast<Map>();
    expect(
      store.envelope(_id)!.fallbackText,
      steps.last['fallback_text_after'] ??
          canvasSummary('Release plan', CanvasDocument.parse(end['document'])!),
    );
    expect(store.envelope(_id)!.updatedAt, isNot('2026-11-28T08:00:00Z'));
  });

  test('a duplicate changes nothing; a gap is repaired with a read', () async {
    final reads = <String>[];
    final store = seeded(reads: reads);
    store.applyEvent(patches[0].$1, patches[0].$2);
    final after = _document(store);
    store.applyEvent(patches[0].$1, patches[0].$2);
    expect(_document(store), after);
    expect(reads, isEmpty);
    expect(store.diagnostics.last.event, 'duplicate');

    // The second patch is lost; the third arrives.
    store.applyEvent(patches[2].$1, patches[2].$2);
    expect(reads, [_id]);
    await pumpEventQueue();
    expect(store.envelope(_id)!.revision, end['revision']);
    expect(_document(store), jsonEncode(end['document']));
  });

  test('a patch that cannot be applied to the copy held is repaired', () async {
    final reads = <String>[];
    final store = seeded(reads: reads);
    store.applyEvent(SurfaceEventType.patch, {
      'surface_id': _id,
      'base_revision': start['revision'],
      'revision': (start['revision'] as int) + 1,
      'ops': [
        {'op': 'delete', 'id': 'not_here'},
      ],
    });
    expect(reads, [_id]);
    await pumpEventQueue();
  });

  test('facts replace whole entries and leave the revision alone', () {
    final store = seeded();
    final fixture = _read('facts.json');
    final all = Map<String, dynamic>.from(
      ((fixture['watch'] as Map)['response'] as Map)['result']['facts'] as Map,
    );
    store.applyCanvasFacts(_id, all, replaceAll: true);
    final event =
        ((fixture['events'] as List).first as Map)['params']['payload'] as Map;
    store.applyCanvasFacts(
      _id,
      Map<String, dynamic>.from(event['facts'] as Map),
    );
    final facts = canvasFactsOfPayload(store.envelope(_id)!.payload);
    expect(facts, (fixture['expect'] as Map)['facts']);
    expect(store.envelope(_id)!.revision, start['revision']);
    // A replaced entry is not merged field by field.
    store.applyCanvasFacts(_id, {
      'thread_a': {'stale': true, 'status': 'unknown'},
    });
    expect(canvasFactsOfPayload(store.envelope(_id)!.payload)['thread_a'], {
      'stale': true,
      'status': 'unknown',
    });
    // Facts for a surface that is not a canvas, or not held, are ignored.
    store.applyCanvasFacts('s_other', {'a': <String, dynamic>{}});
  });

  test('an A2UI patch is still read as before', () {
    final event = SurfaceEvent.parse(SurfaceEventType.patch, {
      'surface_id': _id,
      'base_revision': 1,
      'revision': 2,
      'messages': <Object>[],
    });
    expect((event! as SurfacePatchEvent).ops, isNull);
    expect(
      SurfaceEvent.parse(SurfaceEventType.patch, {
        'surface_id': _id,
        'base_revision': 1,
        'revision': 2,
      }),
      isA<SurfaceUnknownEvent>(),
    );
  });
}

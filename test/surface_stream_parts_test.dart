// surface-streaming 3.1: the streamed parts of a card the model is still
// writing are read from the wire and kept beside the committed revision:
// in order, duplicates dropped, a gap or a reconnect never drawn from, the
// snapshot at the pending revision committing them, an abort withdrawing
// them.
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/a2ui_payloads.dart';

const _id = a2uiSurfaceId;

Map<String, dynamic> _wire(SurfaceEnvelope envelope) => {
  'schema': 1,
  'surface_id': envelope.surfaceId,
  'name': envelope.name,
  'renderer': envelope.renderer,
  'renderer_version': envelope.rendererVersion,
  'catalog_id': envelope.catalogId,
  'revision': envelope.revision,
  'title': envelope.title,
  'fallback_text': envelope.fallbackText,
  'status': envelope.status.wire,
  'actions': envelope.actions,
  'payload': envelope.payload,
};

/// The messages of a three-row card, split into the parts the SDK emits:
/// the surface, then the root and its column, then one row per part.
List<List<Map<String, dynamic>>> _parts({String surfaceId = _id}) {
  final all = a2uiMessages([
    a2uiCard('root', 'col'),
    a2uiColumn('col', ['r1', 'r2', 'r3']),
  ], surfaceId: surfaceId);
  Map<String, dynamic> row(String id, String text) => {
    'version': '1.0',
    'updateComponents': {
      'surfaceId': surfaceId,
      'components': [a2uiText(id, text)],
    },
  };
  return [
    [all[0]],
    [all[1]],
    [row('r1', 'Mac Studio')],
    [row('r2', 'Cloud VM')],
    [row('r3', 'Laptop')],
  ];
}

Map<String, dynamic> _part(
  int seq,
  List<Map<String, dynamic>> messages, {
  int revision = 1,
  String surfaceId = _id,
  Map<String, dynamic>? sizeHint,
}) => {
  'surface_id': surfaceId,
  'revision': revision,
  'seq': seq,
  'messages': messages,
  'size_hint': ?sizeHint,
};

SurfaceEnvelope _committed({int revision = 1}) => a2uiEnvelope(
  [for (final part in _parts()) ...part],
  revision: revision,
  title: 'Gateway hosting options',
);

void main() {
  group('wire', () {
    test('a part and an abort are read; the app advertises them', () {
      final part = SurfaceEvent.parse(
        SurfaceEventType.stream,
        _part(
          2,
          _parts()[2],
          sizeHint: {
            'v': 1,
            'blocks': [
              {'kind': 'rows', 'count': 3},
            ],
          },
        ),
      );
      expect(part, isA<SurfaceStreamEvent>());
      part as SurfaceStreamEvent;
      expect((part.surfaceId, part.revision, part.seq), (_id, 1, 2));
      expect(part.messages, _parts()[2]);
      expect(part.sizeHint!.blocks.single.amount, 3);

      final abort = SurfaceEvent.parse(SurfaceEventType.streamAbort, {
        'surface_id': _id,
        'revision': 1,
        'reason': 'invalid',
      });
      expect(abort, isA<SurfaceStreamAbortEvent>());
      expect((abort! as SurfaceStreamAbortEvent).reason, 'invalid');

      expect(SurfaceEventType.all, contains(SurfaceEventType.stream));
      expect(SurfaceEventType.all, contains(SurfaceEventType.streamAbort));
      expect(SurfaceClientCapabilities.advertisement()['capabilities'], [
        'ui.surface.stream',
      ]);
    });

    test('an unreadable part is dropped, never repaired with a read', () {
      var reads = 0;
      final store = SurfaceStore(
        fetch: (_) async {
          reads++;
          throw StateError('no read');
        },
      );
      addTearDown(store.dispose);
      for (final data in <Map<String, dynamic>>[
        {'surface_id': _id, 'revision': 1, 'messages': <Object>[]},
        {'surface_id': _id, 'revision': 1, 'seq': 0, 'messages': 'x'},
        {'revision': 1, 'seq': 0, 'messages': <Object>[]},
      ]) {
        expect(
          SurfaceEvent.parse(SurfaceEventType.stream, data),
          isA<SurfaceStreamIgnoredEvent>(),
        );
        store.applyEvent(SurfaceEventType.stream, data);
      }
      store.applyEvent(SurfaceEventType.streamAbort, {'surface_id': _id});
      expect(reads, 0);
      expect(store.entry(_id), isNull);
    });
  });

  group('ordering', () {
    test('parts apply in seq order beside the committed revision', () {
      final store = SurfaceStore(fetch: (_) async => fail('no read'));
      addTearDown(store.dispose);
      var notified = 0;
      store.addListener(() => notified++);
      final parts = _parts();
      for (final (seq, messages) in parts.indexed) {
        store.applyEvent(SurfaceEventType.stream, _part(seq, messages));
      }
      final entry = store.entry(_id)!;
      expect(entry.streaming, isTrue);
      expect(entry.pendingRevision, 1);
      // Nothing is committed: history and reads hold no streamed revision.
      expect(entry.envelope, isNull);
      expect(entry.hasCommitted, isFalse);
      final view = entry.provisional!;
      expect(view.status, SurfaceStatus.streaming);
      expect(view.revision, 1);
      expect(view.catalogId, hermesCatalogV1Id);
      expect(view.a2uiMessages, [for (final part in parts) ...part]);
      expect(notified, parts.length);
    });

    test('a duplicate seq and a late part are dropped', () {
      final store = SurfaceStore(fetch: (_) async => fail('no read'));
      addTearDown(store.dispose);
      final parts = _parts();
      store
        ..applyEvent(SurfaceEventType.stream, _part(0, parts[0]))
        ..applyEvent(SurfaceEventType.stream, _part(1, parts[1]))
        ..applyEvent(SurfaceEventType.stream, _part(1, parts[1]))
        ..applyEvent(SurfaceEventType.stream, _part(0, parts[0]));
      expect(store.entry(_id)!.provisional!.a2uiMessages, [
        ...parts[0],
        ...parts[1],
      ]);

      // Committed at revision 1: a part of revision 1 is late.
      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_committed()),
      });
      store.applyEvent(SurfaceEventType.stream, _part(2, parts[2]));
      final entry = store.entry(_id)!;
      expect(entry.streaming, isFalse);
      expect(entry.provisional, isNull);
      expect(entry.envelope!.revision, 1);
    });

    test('a gap stops drawing the revision until it commits', () {
      final store = SurfaceStore(fetch: (_) async => fail('no read'));
      addTearDown(store.dispose);
      final parts = _parts();
      store
        ..applyEvent(SurfaceEventType.stream, _part(0, parts[0]))
        ..applyEvent(SurfaceEventType.stream, _part(1, parts[1]))
        ..applyEvent(SurfaceEventType.stream, _part(3, parts[3]))
        // Whatever follows a gap is not drawn either.
        ..applyEvent(SurfaceEventType.stream, _part(4, parts[4]));
      var entry = store.entry(_id)!;
      expect(entry.streaming, isTrue);
      expect(entry.provisional, isNull);

      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_committed()),
      });
      entry = store.entry(_id)!;
      expect(entry.streaming, isFalse);
      expect(entry.envelope!.status, SurfaceStatus.ready);
    });

    test('a newer pending revision starts again from seq 0', () {
      final store = SurfaceStore(fetch: (_) async => fail('no read'));
      addTearDown(store.dispose);
      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_committed()),
      });
      final parts = _parts();
      store
        ..applyEvent(SurfaceEventType.stream, _part(0, parts[0], revision: 2))
        ..applyEvent(SurfaceEventType.stream, _part(1, parts[1], revision: 2))
        ..applyEvent(SurfaceEventType.stream, _part(0, parts[0], revision: 3));
      final entry = store.entry(_id)!;
      expect(entry.pendingRevision, 3);
      expect(entry.provisional!.a2uiMessages, parts[0]);
      // The committed copy is untouched, with its title.
      expect(entry.envelope!.revision, 1);
      expect(entry.provisional!.title, 'Gateway hosting options');
    });
  });

  group('commit and withdraw', () {
    test('the snapshot at the pending revision replaces the provisional '
        'view', () {
      final store = SurfaceStore(fetch: (_) async => fail('no read'));
      addTearDown(store.dispose);
      for (final (seq, messages) in _parts().indexed) {
        store.applyEvent(SurfaceEventType.stream, _part(seq, messages));
      }
      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_committed()),
      });
      final entry = store.entry(_id)!;
      expect(entry.streaming, isFalse);
      expect(entry.provisional, isNull);
      expect(entry.envelope!.status, SurfaceStatus.ready);
      expect(entry.title, 'Gateway hosting options');
    });

    test('a failed new card leaves a note once its view has faded', () {
      final store = SurfaceStore(fetch: (_) async => fail('no read'));
      addTearDown(store.dispose);
      final dropped = <String>[];
      store.onStreamDropped = dropped.add;
      store
        ..applyEvent(SurfaceEventType.stream, _part(0, _parts()[0]))
        ..applyEvent(SurfaceEventType.stream, _part(1, _parts()[1]));
      // An abort for another revision is not this one.
      store.applyEvent(SurfaceEventType.streamAbort, {
        'surface_id': _id,
        'revision': 2,
        'reason': 'invalid',
      });
      expect(store.entry(_id)!.streaming, isTrue);

      store.applyEvent(SurfaceEventType.streamAbort, {
        'surface_id': _id,
        'revision': 1,
        'reason': 'invalid',
      });
      var entry = store.entry(_id)!;
      expect(entry.streaming, isFalse);
      expect(entry.withdrawing, isNotNull);
      expect(entry.streamFailed, isFalse);

      store.finishWithdraw(_id);
      entry = store.entry(_id)!;
      expect(entry.withdrawing, isNull);
      expect(entry.streamFailed, isTrue);
      expect(dropped, isEmpty);
    });

    test('a stopped new card is dropped with nothing left', () {
      final store = SurfaceStore(fetch: (_) async => fail('no read'));
      addTearDown(store.dispose);
      final dropped = <String>[];
      store.onStreamDropped = dropped.add;
      store
        ..applyEvent(SurfaceEventType.stream, _part(0, _parts()[0]))
        ..applyEvent(SurfaceEventType.streamAbort, {
          'surface_id': _id,
          'revision': 1,
          'reason': 'stopped',
        })
        ..finishWithdraw(_id);
      expect(store.entry(_id), isNull);
      expect(dropped, [_id]);
    });

    test('a withdrawn update shows its committed revision again', () {
      final store = SurfaceStore(fetch: (_) async => fail('no read'));
      addTearDown(store.dispose);
      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_committed()),
      });
      store
        ..applyEvent(
          SurfaceEventType.stream,
          _part(0, _parts()[0], revision: 2),
        )
        ..applyEvent(SurfaceEventType.streamAbort, {
          'surface_id': _id,
          'revision': 2,
          'reason': 'error',
        })
        ..finishWithdraw(_id);
      final entry = store.entry(_id)!;
      expect(entry.streamFailed, isFalse);
      expect(entry.envelope!.revision, 1);
      expect(entry.envelope!.status, SurfaceStatus.ready);
    });
  });

  group('reconnect', () {
    test('a reconnect mid-stream discards the parts and reads only what was '
        'committed', () async {
      final reads = <String>[];
      final store = SurfaceStore(
        fetch: (surfaceId) async {
          reads.add(surfaceId);
          return _committed().copyWith(payload: _committed().payload);
        },
      );
      addTearDown(store.dispose);
      final dropped = <String>[];
      store.onStreamDropped = dropped.add;
      // A committed card with an update streaming, and a new card streaming.
      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(_committed()),
      });
      store
        ..applyEvent(
          SurfaceEventType.stream,
          _part(0, _parts()[0], revision: 2),
        )
        ..applyEvent(
          SurfaceEventType.stream,
          _part(0, _parts(surfaceId: 's_new')[0], surfaceId: 's_new'),
        );

      store.reseed();
      await Future<void>.delayed(Duration.zero);

      expect(store.entry(_id)!.streaming, isFalse);
      expect(store.entry(_id)!.provisional, isNull);
      expect(store.entry('s_new'), isNull);
      expect(dropped, ['s_new']);
      expect(reads, [_id]);

      // Parts of the revision that kept streaming after the reconnect join
      // mid-way: never drawn from.
      store.applyEvent(
        SurfaceEventType.stream,
        _part(3, _parts()[3], revision: 2),
      );
      expect(store.entry(_id)!.streaming, isTrue);
      expect(store.entry(_id)!.provisional, isNull);
    });
  });
}

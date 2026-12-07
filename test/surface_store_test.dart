import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/surface_fixtures.dart';

const _surfaceId = 's_9f2c41a07b3e';

/// A [SurfaceFetcher] that answers from a map and counts its reads.
class _Reads {
  _Reads([Map<String, dynamic> answers = const {}])
    : answers = Map<String, dynamic>.from(answers);

  final Map<String, dynamic> answers;
  final List<String> calls = [];
  Object? error;
  Completer<void>? gate;

  Future<SurfaceEnvelope> call(String surfaceId) async {
    calls.add(surfaceId);
    await gate?.future;
    if (error != null) throw error!;
    final surface = SurfaceEnvelope.parse(answers[surfaceId]);
    if (surface == null) {
      throw JsonRpcError(
        SurfaceRpc.get,
        'unknown surface',
        code: 4030,
        reason: 'unknown_surface',
        data: const {'reason': 'unknown_surface'},
      );
    }
    return surface;
  }
}

Map<String, dynamic> _valid({int revision = 3, String status = 'ready'}) => {
  ...surfaceFixtureMap('envelope_valid.json'),
  'revision': revision,
  'status': status,
};

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('fixtures', () {
    test('every fixture matches the manifest hash', () {
      final manifest = surfaceFixtureMap('manifest.json');
      final files = Map<String, dynamic>.from(manifest['files'] as Map);
      final onDisk = Directory('test/fixtures/ui_surfaces')
          .listSync()
          .whereType<File>()
          .map((file) => file.uri.pathSegments.last)
          .where((name) => name != 'manifest.json')
          .toSet();
      expect(files.keys.toSet(), onDisk);
      for (final entry in files.entries) {
        final bytes = File(
          'test/fixtures/ui_surfaces/${entry.key}',
        ).readAsBytesSync();
        expect(
          sha256.convert(bytes).toString(),
          entry.value,
          reason: '${entry.key} changed without its manifest entry',
        );
      }
    });

    test('the valid envelope reads field for field', () {
      final surface = SurfaceEnvelope.parse(
        surfaceFixture('envelope_valid.json'),
      )!;
      expect(surface.surfaceId, _surfaceId);
      expect(surface.revision, 3);
      expect(surface.catalogId, hermesCatalogV1Id);
      expect(surface.status, SurfaceStatus.ready);
      expect(surface.a2uiMessages, hasLength(3));
      expect(surface.messageId, '412');
    });

    test('every invalid envelope is refused', () {
      final cases =
          surfaceFixtureMap('envelopes_invalid.json')['cases'] as List;
      expect(cases, isNotEmpty);
      for (final item in cases) {
        final entry = item as Map;
        expect(
          SurfaceEnvelope.parse(entry['envelope']),
          isNull,
          reason: entry['reason'] as String,
        );
      }
    });

    test('the stale refusal reads its current revision', () {
      final error = Map<String, dynamic>.from(
        surfaceFixtureMap('action_refusal_stale.json')['error'] as Map,
      );
      final rpcError = JsonRpcError.fromGateway(
        SurfaceRpc.action,
        error,
        fallbackMessage: 'refused',
      );
      final refusal = SurfaceRefusal.fromErrorData(rpcError.data);
      expect(refusal.reason, SurfaceRefusalReason.staleRevision);
      expect(refusal.currentRevision, 5);
    });
  });

  group('update sequences', () {
    for (final name in [
      'sequence_in_order.json',
      'sequence_duplicate.json',
      'sequence_gap.json',
      'sequence_out_of_order.json',
      'sequence_unknown_type.json',
      'sequence_removed.json',
    ]) {
      test(name, () async {
        final fixture = surfaceFixtureMap(name);
        final reads = _Reads(Map<String, dynamic>.from(fixture['get'] as Map));
        final store = SurfaceStore(fetch: reads.call);
        addTearDown(store.dispose);

        for (final event in fixture['events'] as List) {
          final map = event as Map;
          expect(
            store.applyEvent(
              map['type'] as String,
              Map<String, dynamic>.from(map['payload'] as Map),
            ),
            isTrue,
          );
        }
        await _settle();

        final expected = Map<String, dynamic>.from(fixture['expect'] as Map);
        final entry = store.entry(_surfaceId)!;
        expect(entry.revision, expected['revision'], reason: 'revision');
        expect(entry.status.wire, expected['status'], reason: 'status');
        expect(reads.calls, hasLength(expected['reads'] as int));
        expect(
          entry.envelope!.a2uiMessages,
          hasLength(expected['message_count'] as int),
        );
        // The title and fallback text survive every sequence.
        expect(entry.title, 'Option comparison');
        expect(entry.fallbackText, isNotEmpty);
        expect(entry.loading, isFalse);
      });
    }
  });

  group('SurfaceStore', () {
    test('ignores events that are not surface events', () {
      final store = SurfaceStore();
      addTearDown(store.dispose);
      expect(store.applyEvent('message.delta', const {'text': 'x'}), isFalse);
      expect(store.surfaceIds, isEmpty);
    });

    test('a duplicate revision changes nothing and notifies no one', () {
      final store = SurfaceStore(fetch: _Reads().call);
      addTearDown(store.dispose);
      store.applyEvent(SurfaceEventType.snapshot, {'surface': _valid()});
      final before = store.envelope(_surfaceId);
      var notified = 0;
      store.addListener(() => notified++);

      store.applyEvent(SurfaceEventType.snapshot, {'surface': _valid()});
      store.applyEvent(SurfaceEventType.status, {
        'surface_id': _surfaceId,
        'revision': 3,
        'status': 'error',
      });

      expect(store.envelope(_surfaceId), same(before));
      expect(notified, 0);
    });

    test('a patch appends its messages, status and actions', () {
      final store = SurfaceStore(fetch: _Reads().call);
      addTearDown(store.dispose);
      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _valid(revision: 1, status: 'streaming'),
      });
      final first = store.envelope(_surfaceId)!.a2uiMessages!;

      store.applyEvent(SurfaceEventType.patch, {
        'surface_id': _surfaceId,
        'base_revision': 1,
        'revision': 2,
        'messages': [
          {
            'version': '1.0',
            'updateDataModel': {
              'surfaceId': _surfaceId,
              'path': '/total',
              'value': 4,
            },
          },
        ],
        'status': 'ready',
        'actions': ['pick_option'],
      });

      final surface = store.envelope(_surfaceId)!;
      expect(surface.revision, 2);
      expect(surface.status, SurfaceStatus.ready);
      expect(surface.actions, ['pick_option']);
      final messages = surface.a2uiMessages!;
      expect(messages, hasLength(first.length + 1));
      // Earlier messages are the same objects, so a renderer can tell an
      // append from a replacement.
      for (var i = 0; i < first.length; i++) {
        expect(messages[i], same(first[i]));
      }
    });

    test('a patch with an incomplete message list is not applied', () async {
      final reads = _Reads({_surfaceId: _valid(revision: 2)});
      final store = SurfaceStore(fetch: reads.call);
      addTearDown(store.dispose);
      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _valid(revision: 1),
      });

      store.applyEvent(SurfaceEventType.patch, {
        'surface_id': _surfaceId,
        'base_revision': 1,
        'revision': 2,
        'messages': [
          {'version': '1.0'},
          'truncated',
        ],
      });
      // The last complete state stays until the read answers.
      expect(store.envelope(_surfaceId)!.revision, 1);
      await _settle();
      expect(store.envelope(_surfaceId)!.revision, 2);
      expect(reads.calls, [_surfaceId]);
    });

    test('an event for a surface not held is repaired by a read', () async {
      final reads = _Reads({_surfaceId: _valid(revision: 7)});
      final store = SurfaceStore(fetch: reads.call);
      addTearDown(store.dispose);

      store.applyEvent(SurfaceEventType.status, {
        'surface_id': _surfaceId,
        'revision': 7,
        'status': 'ready',
      });
      expect(store.entry(_surfaceId)!.loading, isTrue);
      await _settle();

      expect(store.envelope(_surfaceId)!.revision, 7);
      expect(reads.calls, [_surfaceId]);
    });

    test('a removal across a gap is repaired, not applied', () async {
      final reads = _Reads({
        _surfaceId: _valid(revision: 6, status: 'removed'),
      });
      final store = SurfaceStore(fetch: reads.call);
      addTearDown(store.dispose);
      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _valid(revision: 3),
      });

      store.applyEvent(SurfaceEventType.removed, {
        'surface_id': _surfaceId,
        'revision': 6,
      });
      expect(store.envelope(_surfaceId)!.status, SurfaceStatus.ready);
      await _settle();

      expect(reads.calls, [_surfaceId]);
      expect(store.envelope(_surfaceId)!.status, SurfaceStatus.removed);
      expect(store.entry(_surfaceId)!.fallbackText, isNotEmpty);
    });

    test('reads for one surface never overlap', () async {
      final reads = _Reads({_surfaceId: _valid(revision: 9)})
        ..gate = Completer<void>();
      final store = SurfaceStore(fetch: reads.call);
      addTearDown(store.dispose);
      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _valid(revision: 1),
      });

      // Three gaps in a row while the first read is in flight.
      for (final revision in [5, 7, 9]) {
        store.applyEvent(SurfaceEventType.status, {
          'surface_id': _surfaceId,
          'revision': revision,
          'status': 'ready',
        });
      }
      await _settle();
      expect(reads.calls, hasLength(1));

      reads.gate!.complete();
      await _settle();
      await _settle();
      // One read in flight, then one more for what arrived meanwhile.
      expect(reads.calls, hasLength(2));
      expect(store.envelope(_surfaceId)!.revision, 9);
      expect(store.entry(_surfaceId)!.loading, isFalse);
    });

    test('a history row shows at once and reads its payload', () async {
      final fixture = surfaceFixtureMap('persisted_snapshot.json');
      final reads = _Reads({
        _surfaceId: (fixture['get_result'] as Map)['surface'],
      });
      final store = SurfaceStore(fetch: reads.call);
      addTearDown(store.dispose);
      final row = SurfaceRowAnnotation.ofRow(
        Map<String, dynamic>.from(fixture['history_row'] as Map),
      )!;

      store.seedFromRow(row);
      final entry = store.entry(_surfaceId)!;
      expect(entry.title, 'Option comparison');
      expect(entry.fallbackText, startsWith('Three options'));
      expect(entry.status, SurfaceStatus.ready);
      expect(entry.hasPayload, isFalse);
      expect(entry.loading, isTrue);

      await _settle();
      expect(entry.hasPayload, isTrue);
      expect(entry.revision, 3);

      // Seeing the same row again on a rebuild reads nothing more.
      store.seedFromRow(row);
      await _settle();
      expect(reads.calls, [_surfaceId]);
    });

    test(
      'a row naming a newer revision than the one held reads again',
      () async {
        final reads = _Reads({_surfaceId: _valid(revision: 5)});
        final store = SurfaceStore(fetch: reads.call);
        addTearDown(store.dispose);
        store.applyEvent(SurfaceEventType.snapshot, {
          'surface': _valid(revision: 3),
        });

        store.seedFromRow(
          const SurfaceRowAnnotation(
            surfaceId: _surfaceId,
            name: 'option_compare',
            renderer: 'a2ui',
            revision: 5,
            title: 'Option comparison',
            status: SurfaceStatus.ready,
            fallbackText: 'Three options.',
          ),
        );
        await _settle();

        expect(reads.calls, [_surfaceId]);
        expect(store.envelope(_surfaceId)!.revision, 5);
      },
    );

    test(
      'an unknown surface keeps the row and is not read in a loop',
      () async {
        final reads = _Reads();
        final store = SurfaceStore(fetch: reads.call);
        addTearDown(store.dispose);
        const row = SurfaceRowAnnotation(
          surfaceId: 's_gone',
          name: 'gone',
          renderer: 'a2ui',
          revision: 2,
          title: 'Gone',
          status: SurfaceStatus.ready,
          fallbackText: 'It said this.',
        );

        store.seedFromRow(row);
        await _settle();
        store.seedFromRow(row);
        await _settle();

        final entry = store.entry('s_gone')!;
        expect(entry.failure, SurfaceLoadFailure.unknownSurface);
        expect(entry.fallbackText, 'It said this.');
        expect(reads.calls, ['s_gone']);
      },
    );

    test('a failed read is retried by the reconnect reseed', () async {
      final reads = _Reads({_surfaceId: _valid(revision: 4)})
        ..error = JsonRpcError(SurfaceRpc.get, 'Timeout');
      final store = SurfaceStore(fetch: reads.call);
      addTearDown(store.dispose);
      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _valid(revision: 3),
      });
      store.applyEvent(SurfaceEventType.status, {
        'surface_id': _surfaceId,
        'revision': 9,
        'status': 'ready',
      });
      await _settle();
      expect(store.entry(_surfaceId)!.failure, SurfaceLoadFailure.unavailable);
      // The last good copy is still held.
      expect(store.envelope(_surfaceId)!.revision, 3);

      reads.error = null;
      store.reseed();
      await _settle();
      expect(store.entry(_surfaceId)!.failure, isNull);
      expect(store.envelope(_surfaceId)!.revision, 4);
    });

    test('a reconnect reads every known surface', () async {
      final reads = _Reads({
        _surfaceId: _valid(revision: 6),
        's_bbbbbbbbbbbb': {
          ..._valid(revision: 2),
          'surface_id': 's_bbbbbbbbbbbb',
        },
      });
      final store = SurfaceStore(fetch: reads.call);
      addTearDown(store.dispose);
      store
        ..applyEvent(SurfaceEventType.snapshot, {
          'surface': _valid(revision: 3),
        })
        ..applyEvent(SurfaceEventType.snapshot, {
          'surface': {..._valid(revision: 1), 'surface_id': 's_bbbbbbbbbbbb'},
        });

      store.reseed();
      await _settle();

      expect(reads.calls.toSet(), {_surfaceId, 's_bbbbbbbbbbbb'});
      expect(store.envelope(_surfaceId)!.revision, 6);
      expect(store.envelope('s_bbbbbbbbbbbb')!.revision, 2);
    });

    test('a new replay epoch reseeds; the first and a repeat do not', () async {
      final reads = _Reads({_surfaceId: _valid(revision: 6)});
      final store = SurfaceStore(fetch: reads.call);
      addTearDown(store.dispose);
      store.applyEvent(SurfaceEventType.snapshot, {
        'surface': _valid(revision: 3),
      });

      store
        ..noteReplayEpoch('epoch-a')
        ..noteReplayEpoch('epoch-a');
      await _settle();
      expect(reads.calls, isEmpty);

      store.noteReplayEpoch('epoch-b');
      await _settle();
      expect(reads.calls, [_surfaceId]);
      expect(store.envelope(_surfaceId)!.revision, 6);
    });

    test('the log names ids and reasons, never content', () async {
      final reads = _Reads({_surfaceId: _valid(revision: 5)});
      final store = SurfaceStore(fetch: reads.call);
      addTearDown(store.dispose);
      store
        ..applyEvent(SurfaceEventType.snapshot, {
          'surface': _valid(revision: 3),
        })
        ..applyEvent(SurfaceEventType.snapshot, {
          'surface': _valid(revision: 3),
        })
        ..applyEvent(SurfaceEventType.status, {
          'surface_id': _surfaceId,
          'revision': 5,
          'status': 'ready',
        });
      await _settle();

      final lines = store.diagnostics.map((line) => line.toString()).toList();
      expect(lines, [
        'duplicate $_surfaceId (snapshot)',
        'gap $_surfaceId (status)',
        'repaired $_surfaceId',
      ]);
      final all = jsonEncode(lines);
      expect(all.contains('Three options'), isFalse);
      expect(all.contains('Option comparison'), isFalse);
    });
  });
}

// The pure Dart canvas model against the gateway's fixtures and the page's.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_document.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_wire.dart';

const _gateway = 'test/fixtures/ui_surfaces/gateway/canvas';
const _page = 'web/canvas/fixtures';

Map<String, dynamic> _read(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  group('document_all_kinds.json', () {
    final fixture = _read('$_gateway/document_all_kinds.json');
    final payload =
        (fixture['envelope'] as Map)['payload'] as Map<String, dynamic>;
    final expect_ = fixture['expect'] as Map<String, dynamic>;
    final document = CanvasDocument.ofPayload(payload)!;

    test('keeps every element, unknown kinds and foreign engine_data', () {
      expect(document.elements.map((e) => e.id), expect_['element_ids']);
      expect(
        document.elements.where((e) => !e.isKnownKind).map((e) => e.kind),
        expect_['unknown_kinds'],
      );
      // Byte for byte: what was read is what would be sent.
      expect(jsonEncode(document.json), jsonEncode(payload['document']));
      expect(document.byteLength, expect_['document_bytes']);
      document.check();
    });

    test('reads card refs and the summary the gateway writes', () {
      final cards = {
        for (final card in document.cards)
          card.id: {'kind': card.ref!.kind, 'id': card.ref!.id},
      };
      expect(cards, expect_['cards']);
      expect(canvasSummary('Release plan', document), expect_['summary']);
    });

    test('an untouched element survives an edit of another, byte for byte', () {
      final before = {
        for (final e in document.elements) e.id: jsonEncode(e.json),
      };
      final after = document.apply([
        {
          'op': 'update',
          'id': 'api',
          'patch': {'x': 41.5},
        },
      ]).document;
      for (final element in after.elements) {
        if (element.id == 'api') continue;
        expect(jsonEncode(element.json), before[element.id]);
      }
      expect(
        jsonEncode(after.json['engine_data']),
        jsonEncode((payload['document'] as Map)['engine_data']),
      );
      // The input is untouched.
      expect(document.element('api')!.x, 40);
    });

    test('facts: fresh, stale with a time, and never read', () {
      final facts = canvasFactsOfPayload(payload);
      final thread = CanvasFact.parse(facts['thread_a']);
      expect(thread.status, 'running');
      expect(thread.stale, isFalse);
      final file = CanvasFact.parse(facts['file_a']);
      expect(file.stale, isTrue);
      expect(file.readAt, DateTime.utc(2026, 11, 28, 9, 2, 11));
      final gone = CanvasFact.parse(facts['gone_a']);
      expect(gone.stale, isTrue);
      expect(gone.readAt, isNull);
      expect(CanvasFact.parse(null).stale, isTrue);
    });

    test('a fact written with Markdown emphasis is read as plain text', () {
      final fact = CanvasFact.parse({
        'title': '**Ship** the `release`',
        'detail':
            '## Goal\n**Check** the *build* and __tag__ it; keep '
            'snake_case_names and 2 * 3 * 4',
        'status': 'running',
      });
      expect(fact.title, 'Ship the release');
      expect(
        fact.detail,
        'Goal\nCheck the build and tag it; keep snake_case_names and 2 * 3 * 4',
      );
      expect(canvasPlainText('an unclosed **marker'), 'an unclosed marker');
    });
  });

  group('ops_sequence.json', () {
    final fixture = _read('$_gateway/ops_sequence.json');

    test('every step gives the gateway\'s document and applied ops', () {
      var document = CanvasDocument.parse(
        (fixture['start'] as Map)['document'],
      )!;
      // The gateway renames the canvas in one step; a patch then carries the
      // new title, and the summary sentence uses it.
      var title = 'Release plan';
      for (final step in (fixture['steps'] as List).cast<Map>()) {
        final applied = document.apply(step['ops'] as List);
        document = applied.document;
        expect(
          jsonEncode(document.json),
          jsonEncode(step['document_after']),
          reason: '${step['_comment']}',
        );
        final patches = (step['events'] as List)
            .cast<Map>()
            .map((e) => e['params'] as Map)
            .where((p) => p['type'] == 'ui.surface.patch');
        if (patches.isNotEmpty) {
          expect(
            jsonEncode(applied.ops),
            jsonEncode((patches.first['payload'] as Map)['ops']),
          );
          if ((patches.first['payload'] as Map)['title'] case final String t) {
            title = t;
          }
        } else {
          expect(applied.ops, isEmpty);
        }
        final hints = (step['events'] as List)
            .cast<Map>()
            .map((e) => e['params'] as Map)
            .where((p) => p['type'] == 'ui.canvas.hint');
        expect(applied.hints.isEmpty, hints.isEmpty);
        if (step['fallback_text_after'] case final String text) {
          expect(canvasSummary(title, document), text);
        }
      }
      expect(
        jsonEncode(document.json),
        jsonEncode((fixture['end'] as Map)['document']),
      );
    });
  });

  group('refusals.json', () {
    final fixture = _read('$_gateway/refusals.json');
    final document = CanvasDocument.parse(fixture['document'])!;

    test('each document refusal is reached locally with the same reason', () {
      for (final c in (fixture['cases'] as List).cast<Map>()) {
        final reason = c['reason'] as String;
        final params = (c['request'] as Map)['params'] as Map;
        final data = (((c['response'] as Map)['error'] as Map)['data'] as Map)
            .cast<String, dynamic>();
        final refusal = CanvasRefusal.fromErrorData(data);
        expect(refusal.reason.wire, reason);
        // Stale revisions, unknown surfaces and stored-image checks are the
        // gateway's alone.
        if (reason == 'stale_revision' || reason == 'unknown_surface') continue;
        if ('${data['message']}'.contains('stored')) continue;
        try {
          document.apply(params['ops'] as List);
          fail('$reason was not refused');
        } on CanvasOpRefused catch (refused) {
          expect(refused.reason.wire, reason, reason: '${c['_comment']}');
          if (data['index'] != null) expect(refused.index, data['index']);
          if (data['id'] != null) expect(refused.elementId, data['id']);
        }
      }
    });
  });

  test('conflict.json: the stale refusal names the revision and ids', () {
    final fixture = _read('$_gateway/conflict.json');
    final data = (((fixture['response'] as Map)['error'] as Map)['data'] as Map)
        .cast<String, dynamic>();
    final refusal = CanvasRefusal.fromErrorData(data);
    expect(refusal.reason, CanvasRefusalReason.staleRevision);
    expect(refusal.currentRevision, 2);
    expect(refusal.changed, ['plan', 'test', 'build', 'e1']);
    final owner = ((fixture['owner_edit'] as Map)['request'] as Map)['params'];
    final after = CanvasDocument.parse(
      (fixture['base'] as Map)['document'],
    )!.apply((owner as Map)['ops'] as List).document;
    expect(
      jsonEncode(after.json),
      jsonEncode((fixture['current'] as Map)['document']),
    );
  });

  test('limits.json matches the constants', () {
    final limits = _read('$_gateway/limits.json')['limits'] as Map;
    expect(limits['elements'], CanvasLimits.maxElements);
    expect(limits['document bytes'], CanvasLimits.maxDocumentBytes);
    expect(limits['operations per batch'], CanvasLimits.maxOpsPerBatch);
    expect(limits['images per canvas'], CanvasLimits.maxImages);
    expect(limits['image bytes'], CanvasLimits.maxImageBytes);
    expect(limits['image types'], CanvasLimits.imageTypes);
  });

  test('limits are enforced locally', () {
    final empty = CanvasDocument.empty();
    Map<String, dynamic> node(int i) => {
      'op': 'create',
      'element': {
        'id': 'n$i',
        'kind': 'node',
        'label': '',
        'x': 0,
        'y': 0,
        'w': 1,
        'h': 1,
      },
    };
    expect(
      () => empty.apply([for (var i = 0; i < 201; i++) node(i)]),
      throwsA(
        isA<CanvasOpRefused>().having(
          (r) => r.limit,
          'limit',
          CanvasLimits.opsPerBatch,
        ),
      ),
    );
    var document = empty;
    for (var batch = 0; batch < 3; batch++) {
      final ops = [
        for (var i = batch * 200; i < batch * 200 + 200 && i < 500; i++)
          node(i),
      ];
      document = document.apply(ops).document;
    }
    expect(document.elements.length, 500);
    expect(
      () => document.apply([node(500)]),
      throwsA(
        isA<CanvasOpRefused>().having(
          (r) => r.limit,
          'limit',
          CanvasLimits.elements,
        ),
      ),
    );
    expect(
      () => empty.apply([
        {
          'op': 'create',
          'element': {
            'id': 'big',
            'kind': 'stroke',
            'label': '',
            'points': 'x' * CanvasLimits.maxDocumentBytes,
          },
        },
      ]),
      throwsA(
        isA<CanvasOpRefused>().having(
          (r) => r.limit,
          'limit',
          CanvasLimits.documentBytes,
        ),
      ),
    );
  });

  group('the page\'s fixtures', () {
    final sample = _read('$_page/sample-document.json');
    final sequence = _read('$_page/ops-sequence.json');

    test('sample-document.json round-trips and passes the checks', () {
      final document = CanvasDocument.parse(sample)!;
      expect(jsonEncode(document.json), jsonEncode(sample));
      document.check();
      expect(document.imageIds, ['img_shot_1']);
      expect(document.element('s_scribble')!.isKnownKind, isFalse);
    });

    test('ops-sequence.json batches', () {
      var document = CanvasDocument.parse(sample)!;
      for (final batch in (sequence['batches'] as List).cast<Map>()) {
        document = document.apply(batch['ops'] as List).document;
        final want = batch['expect'] as Map;
        expect(document.elements.length, want['element_count']);
        for (final id in (want['has'] as List? ?? const [])) {
          expect(document.element(id as String), isNotNull);
        }
        for (final id in (want['gone'] as List? ?? const [])) {
          expect(document.element(id as String), isNull);
        }
        for (final id in (want['parent_cleared'] as List? ?? const [])) {
          expect(document.element(id as String)!.parent, isNull);
        }
        if (want['n_ship'] case final Map ship) {
          final element = document.element('n_ship')!;
          expect(element.label, ship['label']);
          expect(element.x, ship['x']);
          expect(element.json.containsKey('tone'), ship['has_tone']);
          expect(element.json['data'], ship['data']);
        }
      }
    });

    test('ops-sequence.json refusals are atomic', () {
      final document = CanvasDocument.parse(sample)!;
      final before = jsonEncode(document.json);
      for (final refused in (sequence['refused'] as List).cast<Map>()) {
        expect(
          () => document.apply(refused['ops'] as List),
          throwsA(
            isA<CanvasOpRefused>().having(
              (r) => r.reason.wire,
              'reason',
              refused['reason'],
            ),
          ),
        );
        expect(jsonEncode(document.json), before);
      }
      final hints = document.apply(sequence['hints'] as List);
      expect(hints.ops, isEmpty);
      expect(hints.hints.select, ['n_start', 'n_ship']);
      expect(hints.hints.viewport, const CanvasViewport(x: 0, y: 0, zoom: 1));
      expect(jsonEncode(hints.document.json), before);
    });

    test('facts fixtures', () {
      final facts = _read('$_page/sample-facts.json');
      expect(CanvasFact.parse(facts['c_thread']).progress, 0.6);
      expect(CanvasFact.parse(facts['c_lost']).stale, isTrue);
      expect(CanvasFact.parse(facts['c_bead']).stale, isTrue);
    });
  });

  test('the wire events of facts.json and images.json parse', () {
    final facts = _read('$_gateway/facts.json');
    final watch = CanvasWatchResult.parse(
      ((facts['watch'] as Map)['response'] as Map)['result']
          as Map<String, dynamic>,
    );
    expect(watch.revision, 6);
    expect(watch.facts.keys, contains('thread_a'));
    final event = CanvasFactsEvent.parse(
      (((facts['events'] as List).first as Map)['params'] as Map)['payload']
          as Map<String, dynamic>,
    )!;
    expect(CanvasFact.parse(event.facts['thread_a']).status, 'done');
    final images = _read('$_gateway/images.json');
    final got = CanvasImageResult.parse(
      ((images['get'] as Map)['response'] as Map)['result']
          as Map<String, dynamic>,
    )!;
    expect(got.contentType, 'image/png');
    expect(base64Decode(got.dataBase64!).length, got.bytes);
  });
}

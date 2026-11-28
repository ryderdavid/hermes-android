// The ui.canvas.* RPC wrappers, the capability key and the async events
// against a fake gateway over a real loopback socket, with the gateway's own
// fixtures as the frames. No widget binding: real WS traffic cannot share a
// suite with it.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_gateway.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_wire.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';

import '../support/fake_thread_gateway.dart';

const _mobileId = 'mobile-1';
const _surfaceId = 's_c4a11e5d7b20';
const _root = 'test/fixtures/ui_surfaces/gateway/canvas';

Map<String, dynamic> _read(String name) =>
    jsonDecode(File('$_root/$name').readAsStringSync()) as Map<String, dynamic>;

FakeRpcReply _reply(Object? response) {
  final map = Map<String, dynamic>.from(response! as Map);
  return {
    if (map.containsKey('result')) 'result': map['result'],
    if (map.containsKey('error')) 'error': map['error'],
  };
}

Future<(FakeThreadGateway, DesktopGatewayClient)> _connect({
  Map<String, dynamic>? sessionInfo,
}) async {
  final gateway = await FakeThreadGateway.start();
  addTearDown(gateway.stop);
  gateway.sessionInfo = sessionInfo;
  final client = DesktopGatewayClient.fromConnection(gateway.connection());
  addTearDown(client.close);
  await client.ensureSession(_mobileId);
  return (gateway, client);
}

void main() {
  setUp(() => surfacesEnabled.value = true);
  tearDown(() => surfacesEnabled.value = false);

  test('renderers.canvas is advertised, and ui.canvas is read', () async {
    final (gateway, client) = await _connect(
      sessionInfo: {
        'capabilities': [
          SurfaceCapabilityKey.surfaces,
          CanvasCapabilityKey.canvas,
        ],
      },
    );
    await waitFor(() => client.capabilities.uiSurfaces);
    expect(client.capabilities.uiCanvas, isTrue);
    expect(
      DesktopCanvasGateway(client, sessionId: _mobileId).canvasSupported,
      isTrue,
    );
    await waitFor(() => gateway.requestsFor('client.capabilities').length == 2);
    final frame = gateway.requestsFor('client.capabilities').last['params'];
    expect(((frame as Map)['surfaces'] as Map)['renderers']['canvas'], {
      'versions': ['1'],
    });
  });

  test('a gateway without ui.canvas is told apart', () async {
    final (_, client) = await _connect(
      sessionInfo: {
        'capabilities': [SurfaceCapabilityKey.surfaces],
      },
    );
    await waitFor(() => client.capabilities.uiSurfaces);
    expect(client.capabilities.uiCanvas, isFalse);
  });

  test(
    'ui.canvas.apply sends the contract\'s params and reads the revision',
    () async {
      final (gateway, client) = await _connect();
      final step = (_read('ops_sequence.json')['steps'] as List).first as Map;
      final want = Map<String, dynamic>.from(
        (step['request'] as Map)['params'] as Map,
      );
      gateway.handlers[CanvasRpc.apply] = (_) => _reply(step['response']);
      final revision = await client.applyCanvasOps(
        sessionId: _mobileId,
        surfaceId: _surfaceId,
        baseRevision: want['base_revision'] as int,
        requestId: want['request_id'] as String,
        ops: (want['ops'] as List).cast<Map<String, dynamic>>(),
      );
      expect(revision, step['revision_after']);
      final sent = gateway.requestsFor(CanvasRpc.apply).single['params'] as Map;
      expect(sent, {...want, 'session_id': gateway.lastRuntimeSessionId});
    },
  );

  test('every refusal of refusals.json is read by its reason', () async {
    final (gateway, client) = await _connect();
    for (final c in (_read('refusals.json')['cases'] as List).cast<Map>()) {
      gateway.handlers[CanvasRpc.apply] = (_) => _reply(c['response']);
      try {
        await client.applyCanvasOps(
          sessionId: _mobileId,
          surfaceId: _surfaceId,
          baseRevision: 1,
          requestId: 'req',
          ops: const [],
        );
        fail('not refused');
      } on JsonRpcError catch (error) {
        expect(error.code, isNotNull);
        final refusal = CanvasRefusal.fromErrorData(error.data);
        expect(refusal.reason.wire, c['reason']);
        if (refusal.reason == CanvasRefusalReason.staleRevision) {
          expect(refusal.currentRevision, isNotNull);
        }
        if (refusal.reason == CanvasRefusalReason.limitExceeded) {
          expect(refusal.limit, isNotEmpty);
        }
      }
    }
  });

  test('watch, unwatch and the image calls', () async {
    final (gateway, client) = await _connect();
    final facts = _read('facts.json');
    final images = _read('images.json');
    gateway.handlers[CanvasRpc.watch] = (_) =>
        _reply((facts['watch'] as Map)['response']);
    gateway.handlers[CanvasRpc.unwatch] = (_) =>
        rpcResult({'surface_id': _surfaceId, 'watching': false});
    gateway.handlers[CanvasRpc.imagePut] = (_) =>
        _reply((images['put'] as Map)['response']);
    gateway.handlers[CanvasRpc.imageGet] = (_) =>
        _reply((images['get'] as Map)['response']);
    final canvas = DesktopCanvasGateway(client, sessionId: _mobileId);

    final watch = await canvas.watch(_surfaceId);
    expect(watch.revision, 6);
    expect(watch.facts.keys, contains('gone_a'));
    expect(watch.refreshSeconds, 15.0);
    await canvas.unwatch(_surfaceId);
    for (final method in [CanvasRpc.watch, CanvasRpc.unwatch]) {
      expect(gateway.requestsFor(method).single['params'], {
        'session_id': gateway.lastRuntimeSessionId,
        'surface_id': _surfaceId,
      });
    }

    final bytes = base64Decode(
      ((images['put'] as Map)['request'] as Map)['params']['data_base64']
          as String,
    );
    final put = await canvas.putImage(_surfaceId, bytes);
    expect(put.imageId, 'img_497790947d466676');
    expect(
      gateway.requestsFor(CanvasRpc.imagePut).single['params'],
      ((images['put'] as Map)['request'] as Map)['params']
        ..['session_id'] = gateway.lastRuntimeSessionId,
    );
    final got = await canvas.getImage(_surfaceId, put.imageId);
    expect(base64Decode(got.dataBase64!), bytes);
    expect(
      (gateway.requestsFor(CanvasRpc.imageGet).single['params']
          as Map)['image_id'],
      put.imageId,
    );
  });

  test(
    'facts, hints and canvas patches reach the chat as async events',
    () async {
      final (gateway, client) = await _connect();
      final seen = <StreamEvent>[];
      client.setAsyncEventListener((_, event) => seen.add(event));
      final sequence = _read('ops_sequence.json');
      final events = [
        ...(sequence['events'] as List).cast<Map>(),
        ...(_read('facts.json')['events'] as List).cast<Map>(),
      ];
      for (final event in events) {
        final params = event['params'] as Map;
        gateway.sendEvent(
          params['type'] as String,
          Map<String, dynamic>.from(params['payload'] as Map),
        );
      }
      await waitFor(() => seen.length == events.length);
      expect(seen.map((e) => e.type).toSet(), {
        SurfaceEventType.patch,
        CanvasEventType.hint,
        CanvasEventType.facts,
      });
      final patch = SurfaceEvent.parse(seen.first.type, seen.first.data);
      expect(patch, isA<SurfacePatchEvent>());
      expect((patch! as SurfacePatchEvent).ops, hasLength(3));
      final hint = CanvasHintEvent.parse(
        seen.firstWhere((e) => e.type == CanvasEventType.hint).data,
      )!;
      expect(hint.select, ['ship', 'build']);
      expect(hint.viewport, const CanvasViewport(x: 380, y: -60, zoom: 1.25));
      final facts = CanvasFactsEvent.parse(seen.last.data)!;
      expect(facts.facts.keys, ['thread_a']);
    },
  );

  // The shapes below are the gateway's own (its fixtures canvas/create.json,
  // canvas/selection.json and canvas/actions.json, as of 2026-11-28).
  group('what the gateway added for canvases', () {
    const all = [
      SurfaceCapabilityKey.surfaces,
      CanvasCapabilityKey.canvas,
      CanvasCapabilityKey.create,
      CanvasCapabilityKey.actions,
      CanvasCapabilityKey.selection,
      CanvasCapabilityKey.patchMeta,
    ];

    test('the capability keys are read; an older gateway has none', () async {
      var (_, client) = await _connect(sessionInfo: {'capabilities': all});
      await waitFor(() => client.capabilities.uiCanvas);
      expect(client.capabilities.uiCanvasCreate, isTrue);
      expect(client.capabilities.uiCanvasSelection, isTrue);
      final gateway = DesktopCanvasGateway(client, sessionId: _mobileId);
      expect(gateway.canCreateCanvas, isTrue);
      expect(gateway.takesSelection, isTrue);

      (_, client) = await _connect(
        sessionInfo: {
          'capabilities': [
            SurfaceCapabilityKey.surfaces,
            CanvasCapabilityKey.canvas,
          ],
        },
      );
      await waitFor(() => client.capabilities.uiCanvas);
      expect(client.capabilities.uiCanvasCreate, isFalse);
      expect(client.capabilities.uiCanvasSelection, isFalse);
    });

    test('ui.canvas.create sends title and request_id and reads the '
        'envelope', () async {
      final (gateway, client) = await _connect(
        sessionInfo: {'capabilities': all},
      );
      gateway.handlers[CanvasRpc.create] = (_) => rpcResult({
        'surface': {
          'schema': 1,
          'surface_id': 's_e7a90b3c11d4',
          'name': 'canvas_1',
          'renderer': 'canvas',
          'renderer_version': '1',
          'revision': 1,
          'title': 'Trip plan',
          'fallback_text': 'Empty canvas.',
          'status': 'ready',
          'actions': ['ask_about', 'start_thread'],
          'payload': {
            'document': {'schema': 1, 'elements': <Object>[]},
            'facts': <String, dynamic>{},
          },
          'message_id': '1912',
          'created_at': '2026-11-28T09:14:03Z',
          'updated_at': '2026-11-28T09:14:03Z',
        },
      });
      final surface = await client.createCanvas(
        sessionId: _mobileId,
        title: 'Trip plan',
        requestId: '9e2b4a10-0000-4000-8000-0000000000c1',
      );
      expect(surface.surfaceId, 's_e7a90b3c11d4');
      expect(surface.name, 'canvas_1');
      expect(surface.revision, 1);
      expect(surface.actions, ['ask_about', 'start_thread']);
      expect(surface.messageId, '1912');
      expect(surface.hasPayload, isTrue);
      // Exactly the documented params: an unknown key would be refused.
      expect(gateway.requestsFor(CanvasRpc.create).single['params'], {
        'session_id': gateway.lastRuntimeSessionId,
        'title': 'Trip plan',
        'request_id': '9e2b4a10-0000-4000-8000-0000000000c1',
      });
    });

    test('a refused create is an error with the gateway\'s reason', () async {
      final (gateway, client) = await _connect(
        sessionInfo: {'capabilities': all},
      );
      gateway.handlers[CanvasRpc.create] = (_) => {
        'error': {
          'code': 4013,
          'message': 'limit exceeded: surfaces per conversation (at most 200)',
          'data': {
            'reason': 'limit_exceeded',
            'limit': 'surfaces per conversation',
            'max': 200,
          },
        },
      };
      await expectLater(
        client.createCanvas(
          sessionId: _mobileId,
          title: 'Trip plan',
          requestId: 'r-1',
        ),
        throwsA(
          isA<JsonRpcError>().having(
            (error) => CanvasRefusal.fromErrorData(error.data).reason,
            'reason',
            CanvasRefusalReason.limitExceeded,
          ),
        ),
      );
    });

    const selection = {
      'surface_id': 's_c4a11e5d7b20',
      'revision': 6,
      'element_ids': ['api', 'db'],
      'labels': ['API', 'Database'],
    };

    test('surface_context goes with prompt.submit when the gateway takes '
        'one', () async {
      final (gateway, client) = await _connect(
        sessionInfo: {'capabilities': all},
      );
      await waitFor(() => client.capabilities.uiCanvasSelection);
      await client.submitPrompt(
        sessionId: _mobileId,
        text: 'What connects these two?',
        onEvent: (_) {},
        onSent: () {},
        surfaceContext: selection,
      );
      expect(gateway.requestsFor('prompt.submit').single['params'], {
        'session_id': gateway.lastRuntimeSessionId,
        'text': 'What connects these two?',
        'surface_context': selection,
      });
      // A message without a selection is exactly what it was.
      await client.submitPrompt(
        sessionId: _mobileId,
        text: 'And now?',
        onEvent: (_) {},
        onSent: () {},
      );
      expect(gateway.requestsFor('prompt.submit').last['params'], {
        'session_id': gateway.lastRuntimeSessionId,
        'text': 'And now?',
      });
    });

    test('a gateway that did not advertise it is never sent the param: it '
        'would refuse the message', () async {
      final (gateway, client) = await _connect(
        sessionInfo: {
          'capabilities': [
            SurfaceCapabilityKey.surfaces,
            CanvasCapabilityKey.canvas,
          ],
        },
      );
      await waitFor(() => client.capabilities.uiCanvas);
      await client.submitPrompt(
        sessionId: _mobileId,
        text: 'What connects these two?',
        onEvent: (_) {},
        onSent: () {},
        surfaceContext: selection,
      );
      expect(gateway.requestsFor('prompt.submit').single['params'], {
        'session_id': gateway.lastRuntimeSessionId,
        'text': 'What connects these two?',
      });
    });

    test(
      'the follow_up result names the turn, and unknown_element is read',
      () {
        final result = SurfaceActionResult.parse({
          'kind': 'follow_up',
          'revision': 6,
          'turn_id': '5d3c1f0a9b8e4c7d8a6f2e1b0c9d8e7f',
          'queued': false,
        });
        expect(result.isFollowUp, isTrue);
        expect(result.turnId, '5d3c1f0a9b8e4c7d8a6f2e1b0c9d8e7f');
        expect(result.queued, isFalse);
        expect(result.marksTurns, isTrue);
        // Another process runs the turn.
        final forwarded = SurfaceActionResult.parse({
          'kind': 'follow_up',
          'revision': 6,
          'turn_id': null,
          'queued': false,
        });
        expect(forwarded.turnId, isNull);
        expect(forwarded.marksTurns, isTrue);
        // A gateway from before either field.
        final old = SurfaceActionResult.parse({
          'kind': 'follow_up',
          'revision': 6,
        });
        expect(old.turnId, isNull);
        expect(old.marksTurns, isFalse);
        expect(
          SurfaceRefusal.fromErrorData({
            'reason': 'unknown_element',
            'id': 'nope',
          }).reason,
          SurfaceRefusalReason.unknownElement,
        );
      },
    );

    test('a canvas patch carries updated_at, title and fallback_text', () {
      final patch =
          SurfaceEvent.parse(SurfaceEventType.patch, {
                'surface_id': _surfaceId,
                'base_revision': 6,
                'revision': 7,
                'ops': [
                  {'op': 'delete', 'id': 'api'},
                ],
                'updated_at': '2026-11-28T09:20:00Z',
                'title': 'Renamed',
                'fallback_text': 'Canvas "Renamed": 1 node.',
              })
              as SurfacePatchEvent;
      expect(patch.updatedAt, '2026-11-28T09:20:00Z');
      expect(patch.title, 'Renamed');
      expect(patch.fallbackText, 'Canvas "Renamed": 1 node.');
      final bare =
          SurfaceEvent.parse(SurfaceEventType.patch, {
                'surface_id': _surfaceId,
                'base_revision': 6,
                'revision': 7,
                'ops': <Object>[],
              })
              as SurfacePatchEvent;
      expect(bare.updatedAt, isNull);
      expect(bare.title, isNull);
      expect(bare.fallbackText, isNull);
    });
  });
}

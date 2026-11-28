// The ui.surface.* RPC wrappers and async events against a fake gateway over
// a real loopback socket. No widget binding: real WS traffic cannot share a
// suite with it.
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_turn_contract.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/fake_thread_gateway.dart';

const _mobileId = 'mobile-1';
const _surfaceId = 's_9f2c41a07b3e';

Map<String, dynamic> _envelope({int revision = 3, bool payload = true}) => {
  'schema': 1,
  'surface_id': _surfaceId,
  'name': 'option_compare',
  'renderer': 'a2ui',
  'renderer_version': '1.0',
  'catalog_id': hermesCatalogId,
  'revision': revision,
  'title': 'Option comparison',
  'fallback_text': 'Three options; B is cheapest. (as of 14:02)',
  'status': 'ready',
  'actions': ['pick_option', 'start_thread'],
  if (payload)
    'payload': {
      'messages': [
        {
          'version': '1.0',
          'createSurface': {
            'surfaceId': _surfaceId,
            'catalogId': hermesCatalogId,
          },
        },
      ],
    },
  'message_id': '42',
  'created_at': '2026-11-28T08:00:00Z',
  'updated_at': '2026-11-28T08:00:04Z',
};

FakeRpcReply _refusal(String reason, [Map<String, dynamic> extra = const {}]) =>
    {
      'error': {
        'code': 4030,
        'message': 'refused: $reason',
        'data': {'reason': reason, ...extra},
      },
    };

Future<(FakeThreadGateway, DesktopGatewayClient)> _connect() async {
  final gateway = await FakeThreadGateway.start();
  addTearDown(gateway.stop);
  final client = DesktopGatewayClient.fromConnection(gateway.connection());
  addTearDown(client.close);
  await client.ensureSession(_mobileId);
  return (gateway, client);
}

Future<SurfaceRefusal> _refusedAction(
  DesktopGatewayClient client, {
  String action = 'pick_option',
}) async {
  try {
    await client.sendSurfaceAction(
      sessionId: _mobileId,
      surfaceId: _surfaceId,
      revision: 3,
      action: action,
      requestId: 'req-1',
      context: const {'option': 'B'},
    );
  } on JsonRpcError catch (error) {
    expect(error.method, SurfaceRpc.action);
    return SurfaceRefusal.fromErrorData(error.data);
  }
  fail('the action was not refused');
}

void main() {
  test(
    'ui.surface.get sends the live session id and reads the envelope',
    () async {
      final (gateway, client) = await _connect();
      gateway.handlers[SurfaceRpc.get] = (_) =>
          rpcResult({'surface': _envelope()});

      final surface = await client.getSurface(
        sessionId: _mobileId,
        surfaceId: _surfaceId,
      );

      expect(gateway.requestsFor(SurfaceRpc.get).single['params'], {
        'session_id': gateway.lastRuntimeSessionId,
        'surface_id': _surfaceId,
      });
      expect(surface.surfaceId, _surfaceId);
      expect(surface.name, 'option_compare');
      expect(surface.renderer, 'a2ui');
      expect(surface.rendererVersion, '1.0');
      expect(surface.catalogId, hermesCatalogId);
      expect(surface.revision, 3);
      expect(surface.title, 'Option comparison');
      expect(surface.fallbackText, startsWith('Three options'));
      expect(surface.status, SurfaceStatus.ready);
      expect(surface.actions, ['pick_option', 'start_thread']);
      expect(surface.messageId, '42');
      expect(surface.a2uiMessages, hasLength(1));
    },
  );

  test('ui.surface.get without a readable surface is an error', () async {
    final (gateway, client) = await _connect();
    gateway.handlers[SurfaceRpc.get] = (_) => rpcResult({
      'surface': {..._envelope(), 'fallback_text': ''},
    });

    await expectLater(
      client.getSurface(sessionId: _mobileId, surfaceId: _surfaceId),
      throwsA(isA<JsonRpcError>()),
    );
  });

  test('ui.surface.get for an unknown surface carries the reason', () async {
    final (gateway, client) = await _connect();
    gateway.handlers[SurfaceRpc.get] = (_) => _refusal('unknown_surface');

    try {
      await client.getSurface(sessionId: _mobileId, surfaceId: 's_other');
      fail('expected a refusal');
    } on JsonRpcError catch (error) {
      expect(
        SurfaceRefusal.fromErrorData(error.data).reason,
        SurfaceRefusalReason.unknownSurface,
      );
    }
  });

  test(
    'ui.surface.list reads envelopes without payload and open asks',
    () async {
      final (gateway, client) = await _connect();
      gateway.handlers[SurfaceRpc.list] = (_) => rpcResult({
        'surfaces': [
          _envelope(payload: false),
          // An entry this build cannot read is left out, not fatal.
          {'schema': 2, 'surface_id': 's_future'},
        ],
        'open_asks': <String>[],
      });

      final result = await client.listSurfaces(_mobileId);

      expect(gateway.requestsFor(SurfaceRpc.list).single['params'], {
        'session_id': gateway.lastRuntimeSessionId,
      });
      expect(result.surfaces.single.surfaceId, _surfaceId);
      expect(result.surfaces.single.hasPayload, isFalse);
      expect(result.openAsks, isEmpty);
    },
  );

  test(
    'ui.surface.action sends the contract params and reads the result',
    () async {
      final (gateway, client) = await _connect();
      gateway.handlers[SurfaceRpc.action] = (_) =>
          rpcResult({'kind': 'follow_up', 'revision': 3});

      final result = await client.sendSurfaceAction(
        sessionId: _mobileId,
        surfaceId: _surfaceId,
        revision: 3,
        action: 'pick_option',
        requestId: 'req-1',
        context: const {'option': 'B'},
      );

      expect(gateway.requestsFor(SurfaceRpc.action).single['params'], {
        'session_id': gateway.lastRuntimeSessionId,
        'surface_id': _surfaceId,
        'revision': 3,
        'action': 'pick_option',
        'request_id': 'req-1',
        'context': {'option': 'B'},
      });
      expect(result.isFollowUp, isTrue);
      expect(result.revision, 3);
    },
  );

  group('ui.surface.action refusals', () {
    test('unknown_surface', () async {
      final (gateway, client) = await _connect();
      gateway.handlers[SurfaceRpc.action] = (_) => _refusal('unknown_surface');
      final refusal = await _refusedAction(client);
      expect(refusal.reason, SurfaceRefusalReason.unknownSurface);
    });

    test('stale_revision carries the current revision', () async {
      final (gateway, client) = await _connect();
      gateway.handlers[SurfaceRpc.action] = (_) =>
          _refusal('stale_revision', {'revision': 5});
      final refusal = await _refusedAction(client);
      expect(refusal.reason, SurfaceRefusalReason.staleRevision);
      expect(refusal.currentRevision, 5);
    });

    test('unknown_action', () async {
      final (gateway, client) = await _connect();
      gateway.handlers[SurfaceRpc.action] = (_) => _refusal('unknown_action');
      final refusal = await _refusedAction(client, action: 'nope');
      expect(refusal.reason, SurfaceRefusalReason.unknownAction);
    });

    test('too_large carries the limit', () async {
      final (gateway, client) = await _connect();
      gateway.handlers[SurfaceRpc.action] = (_) =>
          _refusal('too_large', {'limit': 16384});
      final refusal = await _refusedAction(client);
      expect(refusal.reason, SurfaceRefusalReason.tooLarge);
      expect(refusal.limit, 16384);
    });

    test('not_actionable carries the status', () async {
      final (gateway, client) = await _connect();
      gateway.handlers[SurfaceRpc.action] = (_) =>
          _refusal('not_actionable', {'status': 'removed'});
      final refusal = await _refusedAction(client);
      expect(refusal.reason, SurfaceRefusalReason.notActionable);
      expect(refusal.status, SurfaceStatus.removed);
    });

    test('busy', () async {
      final (gateway, client) = await _connect();
      gateway.handlers[SurfaceRpc.action] = (_) => _refusal('busy');
      final refusal = await _refusedAction(client);
      expect(refusal.reason, SurfaceRefusalReason.busy);
    });

    test('an error without a known reason is "other"', () async {
      final (gateway, client) = await _connect();
      gateway.handlers[SurfaceRpc.action] = (_) => rpcError(4000, 'bad params');
      final refusal = await _refusedAction(client);
      expect(refusal.reason, SurfaceRefusalReason.other);
    });

    test('a stock gateway answers unknown method', () async {
      final (_, client) = await _connect();
      try {
        await client.listSurfaces(_mobileId);
        fail('expected an error');
      } on JsonRpcError catch (error) {
        expect(error.code, -32601);
      }
    });
  });

  group('ui.surface.* events', () {
    test('each known type reaches the chat as an async event', () async {
      final (gateway, client) = await _connect();
      final seen = <(String, StreamEvent)>[];
      client.setAsyncEventListener((mobileId, event) {
        seen.add((mobileId, event));
      });

      gateway
        ..sendEvent(SurfaceEventType.snapshot, {'surface': _envelope()})
        ..sendEvent(SurfaceEventType.patch, {
          'surface_id': _surfaceId,
          'base_revision': 3,
          'revision': 4,
          'messages': <Object>[],
        })
        ..sendEvent(SurfaceEventType.status, {
          'surface_id': _surfaceId,
          'revision': 5,
          'status': 'error',
          'reason': 'timeout',
        })
        ..sendEvent(SurfaceEventType.removed, {
          'surface_id': _surfaceId,
          'revision': 6,
        });
      await waitFor(() => seen.length == 4);

      expect(seen.map((entry) => entry.$1).toSet(), {_mobileId});
      final events = [
        for (final (_, event) in seen)
          SurfaceEvent.parse(event.type, event.data),
      ];
      expect(events[0], isA<SurfaceSnapshotEvent>());
      expect((events[0]! as SurfaceSnapshotEvent).surface.revision, 3);
      final patch = events[1]! as SurfacePatchEvent;
      expect((patch.baseRevision, patch.revision), (3, 4));
      final status = events[2]! as SurfaceStatusEvent;
      expect(
        (status.revision, status.status, status.reason),
        (5, SurfaceStatus.error, 'timeout'),
      );
      expect((events[3]! as SurfaceRemovedEvent).revision, 6);
    });

    test('an unknown ui.surface.* type still reaches the chat', () async {
      final (gateway, client) = await _connect();
      final seen = <StreamEvent>[];
      client.setAsyncEventListener((_, event) => seen.add(event));

      gateway.sendEvent('ui.surface.morph', {'surface_id': _surfaceId});
      await waitFor(() => seen.isNotEmpty);

      final event = SurfaceEvent.parse(seen.single.type, seen.single.data);
      expect(event, isA<SurfaceUnknownEvent>());
      expect(event!.surfaceId, _surfaceId);
    });

    test('an event for another session is not delivered', () async {
      final (gateway, client) = await _connect();
      final seen = <StreamEvent>[];
      client.setAsyncEventListener((_, event) => seen.add(event));

      gateway
        ..sendEvent(SurfaceEventType.snapshot, {
          'surface': _envelope(),
        }, sessionId: 'runtime-of-someone-else')
        ..sendEvent(SurfaceEventType.removed, {
          'surface_id': _surfaceId,
          'revision': 4,
        });
      await waitFor(() => seen.isNotEmpty);

      expect(seen.single.type, SurfaceEventType.removed);
    });

    test('other unknown event types are still dropped', () async {
      final (gateway, client) = await _connect();
      final seen = <StreamEvent>[];
      client.setAsyncEventListener((_, event) => seen.add(event));

      gateway
        ..sendEvent('ui.canvas.op', {'surface_id': _surfaceId})
        ..sendEvent('something.new', const {})
        ..sendEvent(SurfaceEventType.removed, {
          'surface_id': _surfaceId,
          'revision': 4,
        });
      await waitFor(() => seen.isNotEmpty);

      expect(seen.single.type, SurfaceEventType.removed);
    });
  });

  group('turn recovery is unaffected', () {
    test('surface types are not turn events', () {
      expect(GatewayTurnEvent.allowedTypes, {
        'message.start',
        'message.delta',
        'message.complete',
        'turn.status',
      });
      for (final type in SurfaceEventType.all) {
        expect(GatewayTurnEvent.allowedTypes.contains(type), isFalse);
      }
    });

    test('a surface event is never read as a turn event', () {
      Map<String, dynamic> event(int seq, String type, Map payload) => {
        'turn_id': 'turn-1',
        'seq': seq,
        'message_id': 'm-1',
        'type': type,
        'payload': payload,
      };
      // A surface event carries no turn id or seq: it can never be read as
      // a turn event, on a page or live.
      expect(
        GatewayTurnEvent.fromWire({
          'type': SurfaceEventType.snapshot,
          'session_id': 'runtime-1',
          'payload': {'surface': _envelope()},
        }),
        isNull,
      );
      // Even dressed as one, its type keeps it out.
      expect(
        GatewayTurnEvent.fromWire(
          event(1, SurfaceEventType.snapshot, {'surface': _envelope()}),
        ),
        isNull,
      );
    });
  });
}

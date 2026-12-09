import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_document.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_gateway.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_wire.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';

const fakeCanvasId = 's_c4a11e5d7b20';

/// A 1x1 PNG.
final Uint8List fakePng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

Map<String, dynamic> pageSampleDocument() =>
    jsonDecode(
          File('web/canvas/fixtures/sample-document.json').readAsStringSync(),
        )
        as Map<String, dynamic>;

Map<String, dynamic> pageSampleFacts() =>
    jsonDecode(File('web/canvas/fixtures/sample-facts.json').readAsStringSync())
        as Map<String, dynamic>;

/// An in-memory stand-in for the gateway's surface and canvas calls: one
/// canvas, held as a document and a revision, changed by the contract's
/// rules. Every call is recorded in [calls].
class FakeCanvasGateway extends ChangeNotifier
    implements SurfacesGateway, CanvasGateway, CanvasGatewayExtras {
  FakeCanvasGateway({
    required Map<String, dynamic> document,
    Map<String, dynamic>? facts,
    this.surfaceId = fakeCanvasId,
    this.revision = 4,
    this.title = 'Release plan',
    this.status = 'ready',
    this.actions = const [],
    bool canvasSupported = true,
  }) : document = CanvasDocument.parse(document)!,
       facts = facts ?? {},
       // ignore: prefer_initializing_formals
       _canvasSupported = canvasSupported;

  final String surfaceId;
  CanvasDocument document;
  Map<String, dynamic> facts;
  int revision;
  String title;
  String status;
  List<String> actions;
  bool _canvasSupported;

  /// `method` of every call, in order; and the params of each.
  final List<String> calls = [];
  final List<Map<String, dynamic>> params = [];

  /// Refuses the next surface actions with this reason.
  String? refuseActionWith;

  /// No answer comes back while true (a dropped connection).
  bool offline = false;

  /// Whether an accepted edit is announced with `ui.surface.patch`.
  bool publish = true;

  /// Receives the events this gateway publishes.
  void Function(String type, Map<String, dynamic> payload)? onEvent;

  final Map<String, int> _applied = {};
  final Map<String, Uint8List> images = {'img_shot_1': fakePng};
  final Set<String> watching = {};

  @override
  bool get supported => true;

  @override
  Listenable get supportChanges => this;

  set canvasSupported(bool value) {
    _canvasSupported = value;
    notifyListeners();
  }

  List<String> get canvasCalls =>
      calls.where((method) => method.startsWith('ui.canvas.')).toList();

  Iterable<Map<String, dynamic>> paramsOf(String method) sync* {
    for (var i = 0; i < calls.length; i++) {
      if (calls[i] == method) yield params[i];
    }
  }

  void _record(String method, Map<String, dynamic> callParams) {
    calls.add(method);
    params.add(callParams);
    if (offline) throw JsonRpcError(method, 'no answer');
  }

  Never _refuse(String method, String reason, [Map<String, dynamic>? extra]) =>
      throw JsonRpcError(
        method,
        'refused: $reason',
        code: 4000,
        reason: reason,
        data: {'reason': reason, ...?extra},
      );

  Map<String, dynamic> envelopeJson() => {
    'schema': 1,
    'surface_id': surfaceId,
    'name': 'release_plan',
    'renderer': 'canvas',
    'renderer_version': '1',
    'revision': revision,
    'title': title,
    'fallback_text': canvasSummary(title, document),
    'status': status,
    'actions': actions,
    'payload': {
      'document': document.toJson(),
      'facts': {...facts},
    },
    'created_at': '2026-11-28T08:00:00Z',
    'updated_at': '2026-11-28T09:14:03Z',
  };

  SurfaceEnvelope get envelope => SurfaceEnvelope.parse(envelopeJson())!;

  @override
  Future<SurfaceEnvelope> getSurface(String id) async {
    _record(SurfaceRpc.get, {'surface_id': id});
    if (id != surfaceId) _refuse(SurfaceRpc.get, 'unknown_surface');
    return envelope;
  }

  @override
  Future<SurfaceActionResult> sendAction({
    required String surfaceId,
    required int revision,
    required String action,
    required String requestId,
    required Map<String, dynamic> context,
  }) async {
    _record(SurfaceRpc.action, {
      'surface_id': surfaceId,
      'revision': revision,
      'action': action,
      'request_id': requestId,
      'context': context,
    });
    if (!actions.contains(action)) {
      _refuse(SurfaceRpc.action, 'unknown_action');
    }
    if (refuseActionWith case final reason?) {
      _refuse(SurfaceRpc.action, reason, {'id': context['element_id']});
    }
    return SurfaceActionResult(kind: 'follow_up', revision: this.revision);
  }

  @override
  bool get canvasSupported => _canvasSupported;

  /// Capabilities `ui.canvas.create` and `ui.canvas.selection`.
  @override
  bool canCreateCanvas = false;
  @override
  bool takesSelection = false;

  /// Canvases made with `ui.canvas.create`, by request id.
  final Map<String, SurfaceEnvelope> created = {};

  @override
  Future<SurfaceEnvelope> createCanvas({
    required String title,
    required String requestId,
  }) async {
    _record(CanvasRpc.create, {'title': title, 'request_id': requestId});
    return created.putIfAbsent(
      requestId,
      () => SurfaceEnvelope.parse({
        'schema': 1,
        'surface_id': 's_0000000000${(created.length + 10).toRadixString(16)}',
        'name': 'canvas_${created.length + 1}',
        'renderer': 'canvas',
        'renderer_version': '1',
        'revision': 1,
        'title': title,
        'fallback_text': 'Empty canvas.',
        'status': 'ready',
        'actions': ['ask_about', 'start_thread'],
        'payload': {
          'document': {'schema': 1, 'elements': <Object>[]},
          'facts': <String, dynamic>{},
        },
        'message_id': '77',
        'created_at': '2026-11-28T10:00:00Z',
        'updated_at': '2026-11-28T10:00:00Z',
      })!,
    );
  }

  @override
  Future<int> apply({
    required String surfaceId,
    required int baseRevision,
    required String requestId,
    required List<Map<String, dynamic>> ops,
  }) async {
    _record(CanvasRpc.apply, {
      'surface_id': surfaceId,
      'base_revision': baseRevision,
      'request_id': requestId,
      'ops': ops,
    });
    if (surfaceId != this.surfaceId || status == 'removed') {
      _refuse(CanvasRpc.apply, 'unknown_surface');
    }
    final repeat = _applied[requestId];
    if (repeat != null) return repeat;
    if (CanvasDocument.hasDocumentOps(ops) && baseRevision != revision) {
      _refuse(CanvasRpc.apply, 'stale_revision', {
        'revision': revision,
        'changed': document.elements.map((e) => e.id).take(50).toList(),
      });
    }
    final CanvasApplied applied;
    try {
      applied = document.apply(ops);
    } on CanvasOpRefused catch (refused) {
      _refuse(CanvasRpc.apply, refused.reason.wire, {
        'index': ?refused.index,
        'id': ?refused.elementId,
        'limit': ?refused.limit,
      });
    }
    if (applied.ops.isEmpty) return revision;
    final base = revision;
    document = applied.document;
    revision = base + 1;
    _applied[requestId] = revision;
    if (publish) {
      // After the answer, like a socket that delivers in order.
      final payload = {
        'surface_id': surfaceId,
        'base_revision': base,
        'revision': revision,
        'ops': applied.ops,
      };
      scheduleMicrotask(() => onEvent?.call(SurfaceEventType.patch, payload));
    }
    return revision;
  }

  /// An edit by someone else (the agent): applied and announced.
  void remoteEdit(List<Map<String, dynamic>> ops, {bool announce = true}) {
    final applied = document.apply(ops);
    final base = revision;
    document = applied.document;
    revision = base + 1;
    if (announce) {
      onEvent?.call(SurfaceEventType.patch, {
        'surface_id': surfaceId,
        'base_revision': base,
        'revision': revision,
        'ops': applied.ops,
      });
    }
  }

  /// New facts for some cards, pushed to watchers.
  void pushFacts(Map<String, dynamic> changed) {
    facts = {...facts, ...changed};
    if (watching.contains(surfaceId)) {
      onEvent?.call(CanvasEventType.facts, {
        'surface_id': surfaceId,
        'facts': changed,
      });
    }
  }

  @override
  Future<CanvasWatchResult> watch(String surfaceId) async {
    _record(CanvasRpc.watch, {'surface_id': surfaceId});
    watching.add(surfaceId);
    return CanvasWatchResult(revision: revision, facts: {...facts});
  }

  @override
  Future<void> unwatch(String surfaceId) async {
    _record(CanvasRpc.unwatch, {'surface_id': surfaceId});
    watching.remove(surfaceId);
  }

  @override
  Future<CanvasImageResult> getImage(String surfaceId, String imageId) async {
    _record(CanvasRpc.imageGet, {'surface_id': surfaceId, 'image_id': imageId});
    final bytes = images[imageId];
    if (bytes == null) _refuse(CanvasRpc.imageGet, 'unknown_image');
    return CanvasImageResult(
      imageId: imageId,
      contentType: 'image/png',
      bytes: bytes.length,
      dataBase64: base64Encode(bytes),
    );
  }

  @override
  Future<CanvasImageResult> putImage(String surfaceId, Uint8List bytes) async {
    _record(CanvasRpc.imagePut, {
      'surface_id': surfaceId,
      'bytes': bytes.length,
    });
    final id = 'img_put_${images.length}';
    images[id] = bytes;
    return CanvasImageResult(
      imageId: id,
      contentType: 'image/png',
      bytes: bytes.length,
    );
  }
}

/// Stands in for the platform view, and plays the page's side of the
/// bridge: [say] sends a message as the page would, [sent] holds what the
/// app sent.
class FakeCanvasPage implements TrustedHostBackend {
  final raw = StreamController<String>.broadcast();
  final sent = <Map<String, dynamic>>[];
  String? channelId;
  bool disposed = false;
  bool loadResult = true;

  @override
  Widget buildView(BuildContext context) =>
      const SizedBox.expand(key: Key('fake-canvas-page'));

  @override
  Future<bool> load({
    required String assetPath,
    required String channelId,
    required List<String> allowedTypes,
    required Map<String, String> query,
  }) async {
    this.channelId = channelId;
    return loadResult;
  }

  @override
  Future<bool> send(String json) async {
    sent.add(jsonDecode(json) as Map<String, dynamic>);
    return true;
  }

  /// A message from the page, on this document's channel.
  void say(String type, [Map<String, dynamic> fields = const {}]) => raw.add(
    jsonEncode({'v': 1, 'channel': channelId, 'type': type, ...fields}),
  );

  void ready() =>
      say('ready', {'engine': 'reactflow', 'engine_version': '12.12.1'});

  List<Map<String, dynamic>> of(String type) =>
      sent.where((message) => message['type'] == type).toList();

  @override
  Stream<String> get rawMessages => raw.stream;
  @override
  Stream<void> get nativeDrops => const Stream.empty();

  final _gone = StreamController<void>.broadcast();
  @override
  Stream<void> get gone => _gone.stream;

  /// The page's renderer process ends.
  void crash() => _gone.add(null);

  @override
  Future<void> dispose() async => disposed = true;
}

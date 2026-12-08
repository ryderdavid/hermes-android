import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../services/desktop_gateway_client.dart';
import '../../trusted_host/t1_host_pool.dart';
import '../../trusted_host/trusted_host_controller.dart';
import '../surface_store.dart';
import '../surface_wire.dart';
import 'mock_comments.dart';
import 'mock_device_posters.dart';
import 'mock_studio_protocol.dart';
import 'mock_wire.dart';

/// The gateway calls a mock makes for one chat (hermes-agent
/// `docs/ui-surfaces.md`, M6 to M8). [DesktopMockGateway] is the real one;
/// tests pass a fake. A refusal is a `JsonRpcError`.
abstract class MockGateway {
  /// The gateway advertised `ui.mock` on this connection.
  bool get mockSupported;

  /// Notifies when [mockSupported] may have changed.
  Listenable? get supportChanges;

  /// `ui.mock.poster.get`: the PNG bytes.
  Future<Uint8List> getPoster(String surfaceId, String posterId);

  /// `ui.mock.waive`. Returns the failures still open when the refused
  /// attempt was not stored, else an empty list.
  Future<List<MockFinding>> waive({
    required String surfaceId,
    required String rule,
    required String reason,
  });

  /// `ui.mock.waive` for a first render the lint rules refused: no mock
  /// exists yet, so the refused attempt is named by the mock's [name].
  /// Returns the failures still open, or the new mock's surface id when the
  /// attempt was stored.
  Future<({List<MockFinding> failures, String? surfaceId})> waiveFirstRender({
    required String name,
    required String rule,
    required String reason,
  });

  /// `ui.mock.unwaive`.
  Future<void> unwaive({required String surfaceId, required String rule});

  /// `ui.mock.targets`: keeps the owner's platform set on the next revision.
  Future<void> setTargets({
    required String surfaceId,
    required List<String> targets,
  });
}

/// [MockGateway] over a chat's [DesktopGatewayClient].
class DesktopMockGateway implements MockGateway {
  DesktopMockGateway(this._client, {required this.sessionId});

  final DesktopGatewayClient _client;
  final String sessionId;

  @override
  bool get mockSupported => _client.capabilities.uiMock;

  @override
  Listenable get supportChanges => _client.capabilities;

  @override
  Future<Uint8List> getPoster(String surfaceId, String posterId) async {
    final result = await _client.mockCall(sessionId, MockRpc.posterGet, {
      'surface_id': surfaceId,
      'poster_id': posterId,
    });
    final data = result['data_base64'];
    if (data is! String) throw const FormatException('no poster');
    return base64Decode(data);
  }

  @override
  Future<List<MockFinding>> waive({
    required String surfaceId,
    required String rule,
    required String reason,
  }) async {
    final result = await _client.mockCall(sessionId, MockRpc.waive, {
      'surface_id': surfaceId,
      'rule': rule,
      'reason': reason,
    });
    return result['stored'] == false
        ? MockFinding.parseList(result['failures'])
        : const [];
  }

  @override
  Future<({List<MockFinding> failures, String? surfaceId})> waiveFirstRender({
    required String name,
    required String rule,
    required String reason,
  }) async {
    final result = await _client.mockCall(sessionId, MockRpc.waive, {
      'name': name,
      'rule': rule,
      'reason': reason,
    });
    if (result['stored'] == false) {
      return (
        failures: MockFinding.parseList(result['failures']),
        surfaceId: null,
      );
    }
    final surfaceId = result['surface_id'];
    return (
      failures: const <MockFinding>[],
      surfaceId: surfaceId is String ? surfaceId : null,
    );
  }

  @override
  Future<void> unwaive({required String surfaceId, required String rule}) =>
      _client.mockCall(sessionId, MockRpc.unwaive, {
        'surface_id': surfaceId,
        'rule': rule,
      });

  @override
  Future<void> setTargets({
    required String surfaceId,
    required List<String> targets,
  }) => _client.mockCall(sessionId, MockRpc.targets, {
    'surface_id': surfaceId,
    'targets': targets,
  });
}

/// A first render the lint rules refused (design MS3b, "A refused first
/// render"): no mock and no Studio exist, so the refusal is drawn at its
/// `mock_render` call with the failing rules and the waive action.
class MockRefusedRender {
  MockRefusedRender({
    required this.toolCallId,
    required this.name,
    required this.title,
    required this.failures,
  });

  final String toolCallId;

  /// The mock's name: what the gateway keeps the refused attempt under.
  final String name;
  final String title;

  /// The rules still failing.
  List<MockFinding> failures;

  /// The rules the owner waived for this attempt so far.
  final List<MockWaiver> waived = [];

  /// The transcript key it is drawn under, in place of a surface id
  /// (`ChatSurfacesBinding.surfaceToolCalls`).
  String get key => ChatMockBinding.refusedRenderKey(toolCallId);
}

/// Sends the owner's numbered comments as one message with its C9b
/// context (`prompt.submit`). Completes with whether it was sent;
/// [onRefused] runs if the gateway refuses the message after that.
typedef MockCommentSubmit =
    Future<bool> Function(
      String text,
      Map<String, dynamic>? surfaceContext, {
      VoidCallback? onRefused,
    });

/// Everything a chat needs for mocks, kept out of `ChatSurfacesBinding` so
/// that file only gains hook points: the posters, the refused attempts the
/// findings sheet shows, the comments of each mock, and the Studio's page.
class ChatMockBinding extends ChangeNotifier {
  ChatMockBinding({
    required this.store,
    this.openWorkspace,
    MockCommentStore? comments,
    TrustedHostController Function()? newController,
  }) : commentStore = comments ?? MockCommentStore(),
       newController =
           newController ??
           (() => TrustedHostController(
             protocol: const MockStudioPageProtocol(),
           )) {
    store.addListener(_onStoreChanged);
  }

  final SurfaceStore store;
  final MockCommentStore commentStore;

  /// Opens a surface in the workspace host.
  void Function(String surfaceId)? openWorkspace;

  /// The chat's shared T1 host page (placement rule W3). Without one each
  /// Studio has its own page, destroyed when it closes.
  T1HostPool? hostPool;

  /// Makes the Studio page's controller. Tests pass a fake backend.
  TrustedHostController Function() newController;

  /// Sends a batch of comments. Set by the chat screen; `null` offers no
  /// Send.
  MockCommentSubmit? submit;

  MockDevicePosters? _devicePosters;

  /// Draws a mock's posters on the phone when the Mac's are missing
  /// (design MS8a). Set by the chat screen; `null` keeps the text fallback.
  MockDevicePosters? get devicePosters => _devicePosters;
  set devicePosters(MockDevicePosters? value) {
    if (identical(value, _devicePosters)) return;
    _devicePosters?.dispose();
    _devicePosters = value
      ?..onChanged = _notify
      ..onFailed = (surfaceId) =>
          store.log('mock_device_poster_failed', surfaceId: surfaceId);
    _notify();
  }

  MockGateway? _gateway;
  MockGateway? get gateway => _gateway;
  set gateway(MockGateway? value) {
    if (identical(value, _gateway)) return;
    _gateway?.supportChanges?.removeListener(_notify);
    _gateway = value;
    value?.supportChanges?.addListener(_notify);
    _notify();
  }

  bool _disposed = false;
  final Map<String, MockPosters> _posters = {};
  final Map<String, int> _posterRevisions = {};
  final Map<String, Future<Uint8List?>> _posterBytes = {};
  final Map<String, List<MockFinding>> _refused = {};
  final Map<String, MockComments> _comments = {};
  final Map<String, MockRefusedRender> _refusedRenders = {};

  /// Names whose first render is being waived: their snapshot is the
  /// waiver's, not a later render's.
  final Set<String> _waiving = {};

  /// A refused first render was settled: stored by a waiver ([surfaceId]
  /// set, drawn in the refusal's place) or by a later render of the same
  /// name (`null`, the refusal is no longer drawn). Set by the chat's
  /// surfaces binding.
  void Function(String key, String? surfaceId)? onRefusedRenderSettled;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Comments can be sent: the gateway advertised `ui.mock` and the chat
  /// can send a message with a surface context.
  bool get canSend => (_gateway?.mockSupported ?? false) && submit != null;

  // ── Posters ──────────────────────────────────────────────────────────

  /// The posters of [envelope]: the newest `ui.mock.posters` for its
  /// revision, else what its payload listed.
  MockPosters postersOf(SurfaceEnvelope envelope, MockPayload payload) {
    final announced = _posters[envelope.surfaceId];
    final revision = _posterRevisions[envelope.surfaceId] ?? 0;
    return announced != null && revision >= envelope.revision
        ? announced
        : payload.posters;
  }

  /// The phone's own strip of [envelope] (design MS8a) when the Mac's
  /// first-pack posters are missing at this revision, else `null`. Asking
  /// arms the triggers: a wait while the Mac's are pending, or a capture now.
  List<Uint8List>? deviceStrip(SurfaceEnvelope envelope, MockPayload payload) {
    final device = _devicePosters;
    if (device == null) return null;
    final posters = postersOf(envelope, payload);
    final pack = payload.targets.first;
    return device.stripFor(
      surfaceId: envelope.surfaceId,
      tree: payload.tree,
      rules: payload.rules,
      pack: pack,
      macStatus: posters.status,
      macStripMissing: posters.strip(pack) == null,
    );
  }

  /// The PNG of one poster, read once by reference and kept; `null` when it
  /// could not be read (the card then shows the phone's own strip, or the
  /// text fallback).
  Future<Uint8List?> posterBytes(String surfaceId, String posterId) {
    final gateway = _gateway;
    if (gateway == null) return Future.value(null);
    return _posterBytes.putIfAbsent(
      posterId,
      () => gateway
          .getPoster(surfaceId, posterId)
          .then<Uint8List?>((bytes) => bytes)
          .catchError((Object _) {
            store.log('mock_poster_unavailable', surfaceId: surfaceId);
            _devicePosters?.macPosterFailed(surfaceId);
            return null;
          }),
    );
  }

  // ── Events ───────────────────────────────────────────────────────────

  static bool handles(String type) => MockEventType.all.contains(type);

  /// Applies `ui.mock.refused` or `ui.mock.posters`.
  void applyEvent(String type, Map<String, dynamic> data) {
    switch (type) {
      case MockEventType.posters:
        final surfaceId = data['surface_id'];
        final revision = data['revision'];
        if (surfaceId is! String || revision is! int) return;
        if ((_posterRevisions[surfaceId] ?? 0) > revision) return;
        _posterRevisions[surfaceId] = revision;
        _posters[surfaceId] = MockPosters(
          MockPoster.parseList(data['posters']),
          data['poster_status'] is String
              ? data['poster_status'] as String
              : 'unavailable',
        );
        _notify();
      case MockEventType.refused:
        final key = data['surface_id'] is String
            ? data['surface_id'] as String
            : data['name'] is String
            ? 'name:${data['name']}'
            : null;
        if (key == null) return;
        _refused[key] = MockFinding.parseList(data['failures']);
        _notify();
    }
  }

  /// A `ui.surface.snapshot` of a mock: its recorded comments, and the
  /// comments it closed and parts it removed (read here, since a snapshot at
  /// the same revision does not replace the store's copy).
  void noteSnapshot(Map<String, dynamic> data) {
    final surface = data['surface'];
    if (surface is! Map || surface['renderer'] != MockRenderer.id) return;
    final surfaceId = surface['surface_id'];
    if (surfaceId is! String) return;
    final raw = surface['payload'];
    final payload = raw is Map
        ? MockPayload.parse(Map<String, dynamic>.from(raw))
        : null;
    final comments = commentsFor(surfaceId);
    if (payload != null) comments.applyPayload(payload);
    comments.applyRevision(
      resolved: [
        if (data['resolved'] is List)
          for (final r in data['resolved'] as List)
            if (r is Map && r['n'] is int && r['reply'] is String)
              (n: r['n'] as int, reply: r['reply'] as String),
      ],
      removedMids: [
        if (data['removed_mids'] is List)
          for (final m in data['removed_mids'] as List)
            if (m is String) m,
      ],
    );
    // A new revision answers the refused attempt the findings sheet showed.
    if (_refused.remove(surfaceId) != null) _notify();
    // A mock of that name was stored by a later render: the gateway no
    // longer holds the refused attempt, so there is nothing to waive.
    final name = surface['name'];
    if (name is String && !_waiving.contains(name)) {
      final settled = [
        for (final r in _refusedRenders.values)
          if (r.name == name) r,
      ];
      for (final r in settled) {
        _refusedRenders.remove(r.key);
        onRefusedRenderSettled?.call(r.key, null);
      }
      if (settled.isNotEmpty) _notify();
    }
  }

  // ── Refused first renders ────────────────────────────────────────────

  static const refusedRenderPrefix = 'mock-refused:';

  static String refusedRenderKey(String toolCallId) =>
      '$refusedRenderPrefix$toolCallId';

  /// The refused first render drawn under [key], if any.
  MockRefusedRender? refusedRender(String key) => _refusedRenders[key];

  /// A `mock_render` call the lint rules refused. Returns its key.
  String noteRefusedRender({
    required String toolCallId,
    required String name,
    required String title,
    required List<MockFinding> failures,
  }) {
    final render = MockRefusedRender(
      toolCallId: toolCallId,
      name: name,
      title: title,
      failures: failures,
    );
    _refusedRenders[render.key] = render;
    _notify();
    return render.key;
  }

  /// Waives [rule] for the refused first render with the owner's [reason].
  /// When the attempt now passes it is stored and drawn in the refusal's
  /// place. Returns whether the gateway took the waiver.
  Future<bool> waiveRefusedRender(
    MockRefusedRender render,
    String rule,
    String reason,
  ) async {
    final gateway = _gateway;
    if (gateway == null) return false;
    _waiving.add(render.name);
    try {
      final done = await gateway.waiveFirstRender(
        name: render.name,
        rule: rule,
        reason: reason,
      );
      if (done.failures.isEmpty) {
        _refusedRenders.remove(render.key);
        onRefusedRenderSettled?.call(render.key, done.surfaceId);
      } else {
        render
          ..failures = done.failures
          ..waived.add(MockWaiver(rule, reason));
      }
      _notify();
      return true;
    } catch (_) {
      store.log('mock_waive_failed');
      return false;
    } finally {
      _waiving.remove(render.name);
    }
  }

  // ── Findings and the owner's changes ─────────────────────────────────

  /// The failing rules of the latest refused attempt at [envelope].
  List<MockFinding> findingsFor(SurfaceEnvelope envelope) =>
      _refused[envelope.surfaceId] ??
      _refused['name:${envelope.name}'] ??
      const [];

  /// Waives [rule] for the mock with the owner's [reason]. Returns whether
  /// the gateway took it.
  Future<bool> waive(
    SurfaceEnvelope envelope,
    String rule,
    String reason,
  ) async {
    final gateway = _gateway;
    if (gateway == null) return false;
    try {
      final still = await gateway.waive(
        surfaceId: envelope.surfaceId,
        rule: rule,
        reason: reason,
      );
      _refused.remove('name:${envelope.name}');
      if (still.isEmpty) {
        _refused.remove(envelope.surfaceId);
      } else {
        _refused[envelope.surfaceId] = still;
      }
      _notify();
      return true;
    } catch (_) {
      store.log('mock_waive_failed', surfaceId: envelope.surfaceId);
      return false;
    }
  }

  Future<bool> unwaive(String surfaceId, String rule) async {
    try {
      await _gateway?.unwaive(surfaceId: surfaceId, rule: rule);
      return _gateway != null;
    } catch (_) {
      store.log('mock_unwaive_failed', surfaceId: surfaceId);
      return false;
    }
  }

  Future<bool> keepTargets(String surfaceId, List<String> targets) async {
    try {
      await _gateway?.setTargets(surfaceId: surfaceId, targets: targets);
      return _gateway != null;
    } catch (_) {
      store.log('mock_targets_failed', surfaceId: surfaceId);
      return false;
    }
  }

  // ── Comments ─────────────────────────────────────────────────────────

  /// The comments of [surfaceId], read from the device on first use.
  MockComments commentsFor(String surfaceId) => _comments.putIfAbsent(
    surfaceId,
    () {
      final comments = MockComments(surfaceId: surfaceId, store: commentStore);
      unawaited(comments.load());
      return comments;
    },
  );

  /// Sends [send] for [comments]; on success its comments leave the tray,
  /// and they come back to it if the gateway then refuses the message.
  Future<bool> sendComments(MockComments comments, MockSend send) async {
    final submit = this.submit;
    if (submit == null || !canSend) return false;
    final ok = await submit(
      send.text,
      send.context,
      onRefused: () => comments.unsend(send),
    );
    if (ok) comments.markSent(send);
    return ok;
  }

  void _onStoreChanged() {
    // A deleted mock's comments are dropped from the device.
    for (final surfaceId in _comments.keys.toList()) {
      if (store.entry(surfaceId)?.status == SurfaceStatus.removed) {
        _comments.remove(surfaceId)
          ?..drop()
          ..dispose();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    store.removeListener(_onStoreChanged);
    _gateway?.supportChanges?.removeListener(_notify);
    _devicePosters?.dispose();
    for (final comments in _comments.values) {
      comments.dispose();
    }
    super.dispose();
  }
}

/// Gives the mock renderer its chat's [ChatMockBinding].
class MockScope extends InheritedWidget {
  const MockScope({required this.binding, required super.child, super.key});

  final ChatMockBinding binding;

  static ChatMockBinding? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MockScope>()?.binding;

  @override
  bool updateShouldNotify(MockScope oldWidget) =>
      !identical(binding, oldWidget.binding);
}

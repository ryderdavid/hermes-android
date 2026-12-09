import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../l10n/l10n.dart';
import '../services/desktop_gateway_client.dart';
import '../services/thread_wire.dart' show ThreadEventType;
import '../services/ws_client.dart' show JsonRpcError;
import '../utils/chat_display_items.dart';
import '../widgets/surface_card.dart';
import 'a2ui/hermes_catalog.dart' show hermesLinkTarget;
import 'a2ui/hermes_image.dart' show hermesOriginOf;
import '../trusted_host/t1_host_pool.dart';
import 'canvas/canvas_binding.dart';
import 'canvas/canvas_chrome.dart';
import 'canvas/canvas_surface_renderer.dart' show CanvasTitleActions;
import 'canvas/canvas_wire.dart' show CanvasRenderer;
import 'mcp_app/mcp_app_binding.dart';
import 'mock/mock_binding.dart';
import 'mock/mock_comments.dart';
import 'mock/mock_refusal_card.dart';
import 'mock/mock_wire.dart' show MockFinding;
import 'surface_follow_up.dart';
import 'surface_layout_memory.dart';
import 'surface_local_state_store.dart';
import 'surface_renderer.dart';
import 'surface_renderers.dart';
import 'surface_store.dart';
import 'surface_wire.dart';
import 'surfaces_preference.dart';
import 'workspace/surface_workspace.dart';
import '../artifacts/chat_visual_scope.dart';
import '../artifacts/design_artifact.dart';

/// The gateway calls the surface UI makes for one chat.
///
/// [DesktopSurfacesGateway] is the real one. Tests pass a fake.
abstract class SurfacesGateway {
  /// The gateway advertised `ui.surfaces` on this connection.
  bool get supported;

  /// Notifies when [supported] may have changed.
  Listenable? get supportChanges;

  Future<SurfaceEnvelope> getSurface(String surfaceId);

  Future<SurfaceActionResult> sendAction({
    required String surfaceId,
    required int revision,
    required String action,
    required String requestId,
    required Map<String, dynamic> context,
  });
}

/// More a gateway can tell the surface UI. Optional, so a [SurfacesGateway]
/// that predates it still works: the binding asks for it with `is`.
abstract interface class SurfacesGatewayReads {
  /// The gateway's event replay epoch (`gateway.ready`), or `null` before
  /// one was seen. A new value means the gateway restarted.
  String? get replayEpoch;

  /// The chat's surfaces without payloads, and its open asks
  /// (`ui.surface.list`).
  Future<SurfaceListResult> listSurfaces();
}

/// [SurfacesGateway] over a chat's [DesktopGatewayClient].
class DesktopSurfacesGateway implements SurfacesGateway, SurfacesGatewayReads {
  DesktopSurfacesGateway(this._client, {required this.sessionId});

  final DesktopGatewayClient _client;

  /// The chat's mobile session id.
  final String sessionId;

  @override
  bool get supported => _client.capabilities.uiSurfaces;

  @override
  Listenable get supportChanges => _client.capabilities;

  @override
  String? get replayEpoch => _client.capabilities.replayEpoch;

  @override
  Future<SurfaceListResult> listSurfaces() => _client.listSurfaces(sessionId);

  @override
  Future<SurfaceEnvelope> getSurface(String surfaceId) =>
      _client.getSurface(sessionId: sessionId, surfaceId: surfaceId);

  @override
  Future<SurfaceActionResult> sendAction({
    required String surfaceId,
    required int revision,
    required String action,
    required String requestId,
    required Map<String, dynamic> context,
  }) => _client.sendSurfaceAction(
    sessionId: sessionId,
    surfaceId: surfaceId,
    revision: revision,
    action: action,
    requestId: requestId,
    context: context,
  );
}

/// Everything a chat needs for UI surfaces, kept out of `ChatScreen` so that
/// file only gains hook points.
///
/// It owns the chat's [SurfaceStore], remembers where live surfaces arrived,
/// and builds the card for a [ChatSurfaceItem]. It is idle unless [active]:
/// the owner's setting is on and the gateway advertises `ui.surfaces`.
class ChatSurfacesBinding extends ChangeNotifier {
  ChatSurfacesBinding({
    required SurfacesGateway? gateway,
    SurfaceRendererRegistry? registry,
    String connectionIdentity = '',
    this.fileRefBuilder,
    SurfaceLocalStateStore? localState,
    Future<bool> Function(Uri url)? openLink,
    String Function()? newRequestId,
  }) : _gateway = gateway,
       _connectionIdentity = connectionIdentity,
       registry = registry ?? defaultSurfaceRenderers(),
       localState =
           localState ?? SurfaceLocalStateStore(scope: connectionIdentity),
       _openLink = openLink ?? _launchExternally,
       _newRequestId = newRequestId ?? const Uuid().v4 {
    store = SurfaceStore(fetch: gateway?.getSurface)
      ..addListener(_notify)
      ..addListener(_forgetClosedState)
      // surface-streaming: a card that never committed was dropped with its
      // parts; it holds no place in the transcript any more.
      ..onStreamDropped = _forgetStreamedSurface;
    // canvas: begin
    canvas =
        ChatCanvasBinding(
            store: store,
            sendAction: sendAction,
            openWorkspace: openWorkspace,
            newRequestId: _newRequestId,
          )
          ..factsSheet = showCanvasFactsSheet
          ..confirmOpenRef = confirmCanvasOpenRef
          ..shareImage = shareCanvasPng
          ..hostPool = t1Hosts
          ..onCreated = _placeCreatedCanvas;
    // canvas: end
    // mock: begin
    mock =
        ChatMockBinding(
            store: store,
            openWorkspace: openWorkspace,
            comments: MockCommentStore(
              scope: base64Url
                  .encode(utf8.encode(connectionIdentity))
                  .replaceAll('=', ''),
            ),
          )
          ..hostPool = t1Hosts
          ..onRefusedRenderSettled = _settleRefusedRender;
    // mock: end
    gateway?.supportChanges?.addListener(_onSupportChanged);
    surfacesEnabled.addListener(_onSupportChanged);
    _onSupportChanged();
  }

  final SurfacesGateway? _gateway;
  final String _connectionIdentity;

  /// Opens a file a surface refers to (`FileRef`): its path and kind. Set by
  /// the screen that can show files; `null` means a reference only displays.
  SurfaceFileRefBuilder? fileRefBuilder;
  final SurfaceRendererRegistry registry;
  late final SurfaceStore store;

  /// canvas: the chat's canvases (documents open in the workspace, their
  /// unsaved edits, the selection). The chat screen attaches its gateway.
  late final ChatCanvasBinding canvas;

  /// mock: the chat's mocks (posters, refused attempts, comments). The chat
  /// screen attaches its gateway and how comments are sent.
  late final ChatMockBinding mock;

  /// mcp_app: the chat's MCP App views ("Open on the Mac", the views on
  /// screen). The chat screen attaches its gateway.
  final ChatMcpAppBinding mcpApps = ChatMcpAppBinding();

  /// The chat's one T1 host page, shared by its T1 workspaces and kept for
  /// a minute after one closes (placement rule W3). The workspace host
  /// builds its parked slot ([T1HostPool.buildParked]).
  late final T1HostPool t1Hosts = T1HostPool(
    create: () => canvas.newController(),
  );

  /// What the owner typed or picked on each surface.
  final SurfaceLocalStateStore localState;

  /// Where each surface's diagram nodes were placed, so a new revision
  /// keeps them (design C3-D5).
  final SurfaceLayoutMemory layouts = SurfaceLayoutMemory();

  /// Where a surface opens when the owner expands it. Set by the screen
  /// that hosts the workspace; `null` means Expand is not offered.
  SurfaceWorkspaceController? workspace;
  final Future<bool> Function(Uri url) _openLink;
  final String Function() _newRequestId;
  final Map<String, int?> _liveAnchors = {};
  final Map<String, String> _toolSurfaces = {};
  final Map<String, String> _rowSurfaces = {};

  /// The gateway advertised surfaces at some point in this chat. A dropped
  /// socket forgets the advertisement until the next `session.info`; what
  /// is already drawn must stay drawn meanwhile.
  bool _seenSupport = false;
  final Map<String, SurfaceActionState> _actions = {};
  final SurfaceFollowUpReply _followUp = SurfaceFollowUpReply();
  bool _stateLoading = false;
  bool _disposed = false;

  static Future<bool> _launchExternally(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);

  /// The saved local state has been read, so a surface drawn now gets back
  /// what the owner entered before the app was recreated.
  bool get localStateReady => localState.isLoaded;

  /// Surfaces whose local state was dropped because they closed.
  final Set<String> _stateDropped = {};

  /// A surface that was answered, closed or removed takes no more input:
  /// what was typed into it is not kept in storage any longer.
  void _forgetClosedState() {
    for (final surfaceId in store.surfaceIds) {
      final status = store.entry(surfaceId)?.status;
      final closed =
          status == SurfaceStatus.answered ||
          status == SurfaceStatus.removed ||
          status == SurfaceStatus.error;
      if (status == SurfaceStatus.removed) layouts.remove(surfaceId);
      if (closed) {
        if (_stateDropped.add(surfaceId)) {
          localState
            ..remove(surfaceId)
            ..remove(_choiceKey(surfaceId));
        }
      } else {
        _stateDropped.remove(surfaceId);
      }
    }
  }

  void _onSupportChanged() {
    // Turned off: nothing typed into a card is kept, here or in storage.
    if (!surfacesEnabled.value && (localState.isLoaded || _stateLoading)) {
      unawaited(localState.clear().then<void>((_) {}, onError: (_) {}));
    }
    if (_gateway?.supported ?? false) _seenSupport = true;
    // A new replay epoch means the gateway lost its event ring: whatever
    // was sent while the socket was down will not be replayed.
    final Object? gateway = _gateway;
    if (gateway is SurfacesGatewayReads && active) {
      store.noteReplayEpoch(gateway.replayEpoch);
    }
    // Nothing is read from storage until surfaces are in use.
    if (active && !localState.isLoaded && !_stateLoading) {
      _stateLoading = true;
      unawaited(
        localState.load().then<void>((_) => _notify(), onError: (_) {}),
      );
    }
    _notify();
  }

  /// Surfaces are drawn in this chat. While false the chat behaves exactly
  /// as it did before surfaces existed. Once the gateway has advertised
  /// surfaces it stays true through a disconnect, so a card on screen is not
  /// swapped for its tool row while the socket is down.
  bool get active =>
      surfacesEnabled.value && ((_gateway?.supported ?? false) || _seenSupport);

  /// Surfaces that arrived live, in arrival order, for
  /// `buildChatDisplayItems`.
  List<ChatLiveSurface> get liveSurfaces => [
    for (final entry in _liveAnchors.entries)
      // canvas: one the owner created has no stored row, so it is placed
      // by its time, the same after every read of the history.
      if (_canvasCreatedAt(entry.key) case final DateTime createdAt)
        ChatLiveSurface(
          surfaceId: entry.key,
          anchorMessageIndex: entry.value,
          createdAt: createdAt,
          byTime: true,
        )
      else
        ChatLiveSurface(surfaceId: entry.key, anchorMessageIndex: entry.value),
    // canvas: listed canvases this screen did not see arrive.
    for (final entry in _listedCanvases.entries)
      if (!_liveAnchors.containsKey(entry.key))
        ChatLiveSurface(
          surfaceId: entry.key,
          createdAt: entry.value,
          byTime: true,
        ),
  ];

  // canvas: begin
  /// When the canvas [surfaceId] was created, as the gateway's list or its
  /// envelope says. `null` for any other surface, and when no time is known.
  DateTime? _canvasCreatedAt(String surfaceId) {
    final listed = _listedCanvases[surfaceId];
    if (listed != null) return listed;
    final envelope = store.entry(surfaceId)?.envelope;
    if (envelope == null || envelope.renderer != CanvasRenderer.id) return null;
    return DateTime.tryParse(envelope.createdAt ?? '')?.toUtc();
  }
  // canvas: end

  /// The tool call that created each live surface: tool call id to surface
  /// id. The chat draws the surface in that call's place, as history does.
  ///
  /// It also holds the keys of stored rows that named a surface
  /// ([ChatSurfaceItem.rowKeys]), so a history page that returns such a row
  /// without its `display_metadata` still draws the surface already held.
  Map<String, String> get surfaceToolCalls =>
      Map.unmodifiable({..._rowSurfaces, ..._toolSurfaces});

  /// Remembers which stored row [surfaceId] is anchored to.
  void noteRowKeys(String surfaceId, Iterable<String> keys) {
    for (final key in keys) {
      if (key.isNotEmpty) _rowSurfaces[key] = surfaceId;
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Reads a `tool.*` event of the running turn. The `tool.complete` of a
  /// `ui_render` call (or a mock's `mock_render` or `mock_edit`) names the
  /// surface it drew in its result, which ties the surface to that call's
  /// place in the transcript. A gateway that sends no tool events still
  /// places the surface: by where the snapshot arrived.
  void noteToolEvent(
    String type,
    Map<String, dynamic> data, {
    int? Function()? anchor,
  }) {
    if (!active ||
        type != 'tool.complete' ||
        !_renderTools.contains(data['name'])) {
      return;
    }
    final result = data['result'];
    final surfaceId = result is Map ? result['surface_id'] : null;
    final toolId = data['tool_id'];
    // mock: a first render the lint rules refused has no surface yet; the
    // refusal is drawn at its call, with the waive action (design MS3b).
    if (data['name'] == 'mock_render' &&
        result is Map &&
        result['reason'] == 'lint_failed' &&
        surfaceId == null) {
      _noteRefusedRender(toolId, data['args'], result);
      return;
    }
    if (surfaceId is! String || surfaceId.isEmpty) return;
    var changed = false;
    if (toolId is String &&
        toolId.isNotEmpty &&
        // The call that created the surface holds its place; a later call
        // with the same name only updates it.
        !_toolSurfaces.containsValue(surfaceId)) {
      _toolSurfaces[toolId] = surfaceId;
      changed = true;
    }
    if (!_liveAnchors.containsKey(surfaceId)) {
      _liveAnchors[surfaceId] = anchor?.call();
      changed = true;
    }
    if (changed) _notify();
  }

  // mock: begin
  void _noteRefusedRender(Object? toolId, Object? args, Map result) {
    final name = args is Map ? args['name'] : null;
    if (toolId is! String || toolId.isEmpty) return;
    if (name is! String || name.isEmpty) return;
    final title = args is Map ? args['title'] : null;
    _toolSurfaces[toolId] = mock.noteRefusedRender(
      toolCallId: toolId,
      name: name,
      title: title is String && title.trim().isNotEmpty ? title : name,
      failures: MockFinding.parseList(result['failures']),
    );
    _notify();
  }

  /// A refused first render was stored by a waiver (drawn at the refused
  /// call from now on) or by a later render (the call is a tool row again).
  void _settleRefusedRender(String key, String? surfaceId) {
    final toolId = [
      for (final e in _toolSurfaces.entries)
        if (e.value == key) e.key,
    ].firstOrNull;
    if (toolId == null) return;
    if (surfaceId != null && !_toolSurfaces.containsValue(surfaceId)) {
      _toolSurfaces[toolId] = surfaceId;
    } else {
      _toolSurfaces.remove(toolId);
    }
    _notify();
  }
  // mock: end

  /// The tools whose result names the surface they drew. An edit is listed
  /// so that a mock first seen through an edit is placed at that call; an
  /// edit of a placed surface keeps the first call's place.
  static const _renderTools = {'ui_render', 'mock_render', 'mock_edit'};

  /// Applies one async gateway event. Returns true when it was a
  /// `ui.surface.*` event, which no other handler should see. [anchor] gives
  /// the index of the newest message, used to place a surface seen for the
  /// first time.
  bool applyEvent(
    String type,
    Map<String, dynamic> data, {
    int? Function()? anchor,
  }) {
    // canvas: begin — facts and hints are not `ui.surface.*` events.
    if (ChatCanvasBinding.handles(type)) {
      if (active) canvas.applyEvent(type, data);
      return true;
    }
    // canvas: end
    // mock: refused attempts and posters are not `ui.surface.*` events.
    if (ChatMockBinding.handles(type)) {
      if (active) mock.applyEvent(type, data);
      return true;
    }
    if (!SurfaceEventType.isSurfaceEvent(type)) return false;
    if (!active) return true;
    // mock: comments a revision closed and parts it removed ride beside the
    // envelope, and a snapshot at the same revision is not taken again.
    if (type == SurfaceEventType.snapshot) mock.noteSnapshot(data);
    final event = SurfaceEvent.parse(type, data);
    final surfaceId = event?.surfaceId;
    // Placed where it arrived, not where the next frame finds the chat. A
    // new card that streams is placed by its first part (pending revision
    // 1); its snapshot keeps that place.
    if ((event is SurfaceSnapshotEvent ||
            (event is SurfaceStreamEvent && event.revision == 1)) &&
        surfaceId != null &&
        store.entry(surfaceId) == null &&
        !_liveAnchors.containsKey(surfaceId)) {
      _liveAnchors[surfaceId] = anchor?.call();
    }
    // canvas: a canvas keeps its page and its store copy in step, op by op,
    // and is drawn in the workspace, not the transcript: applied at once.
    if (_isCanvasEvent(event)) {
      if (event is SurfacePatchEvent) canvas.notePatch(event);
      store.applyEvent(type, data);
      return true;
    }
    _pendingEvents.add((type, data));
    final frames = _frames();
    if (frames == null || !frames.framesEnabled) {
      // No frame is coming (the app is in the background, or there is no
      // Flutter binding): nothing is drawn, so nothing waits for one.
      _applyPending();
    } else if (!_flushScheduled) {
      _flushScheduled = true;
      frames.scheduleFrameCallback((_) => _applyPending());
    }
    return true;
  }

  static SchedulerBinding? _frames() {
    try {
      return SchedulerBinding.instance;
    } on FlutterError {
      return null;
    }
  }

  /// Surface events waiting for the next frame, in arrival order.
  final List<(String, Map<String, dynamic>)> _pendingEvents = [];
  bool _flushScheduled = false;
  final List<VoidCallback> _afterApplied = [];

  /// Applies the events that arrived since the last frame together, at the
  /// start of the next one, with one store notification: a burst of updates
  /// to a card lays it out once (transcript-placement-and-streaming P5).
  void _applyPending() {
    _flushScheduled = false;
    if (_disposed) return;
    final pending = List.of(_pendingEvents);
    _pendingEvents.clear();
    store.batch(() {
      for (final (type, data) in pending) {
        store.applyEvent(type, data);
      }
    });
    final callbacks = List.of(_afterApplied);
    _afterApplied.clear();
    for (final callback in callbacks) {
      callback();
    }
  }

  /// Surface events have arrived that the next frame applies.
  @visibleForTesting
  bool get hasPendingEvents => _pendingEvents.isNotEmpty;

  /// Runs [callback] once the surface events received so far have been
  /// applied: now when none are waiting.
  void whenEventsApplied(VoidCallback callback) {
    if (_pendingEvents.isEmpty) {
      callback();
    } else {
      _afterApplied.add(callback);
    }
  }

  // surface-streaming: begin
  void _forgetStreamedSurface(String surfaceId) {
    _liveAnchors.remove(surfaceId);
    _toolSurfaces.removeWhere((_, id) => id == surfaceId);
    _announced.remove(surfaceId);
  }

  /// The withdrawn provisional view of [surfaceId] has faded out.
  void finishWithdraw(String surfaceId) => store.finishWithdraw(surfaceId);

  /// What a screen reader was last told of each surface: the pending
  /// revision it heard is arriving, and whether it heard that it is ready.
  final Map<String, (int, bool)> _announced = {};

  /// The one announcement due for [entry], if any (surface-streaming SS8,
  /// board 4): "arriving" once when a pending revision starts to stream,
  /// "ready" once when that revision commits. Nothing for the parts in
  /// between, nothing for a card that never streamed, nothing on withdraw.
  @visibleForTesting
  String? takeStreamAnnouncement(SurfaceEntry entry, AppLocalizations l10n) {
    final surfaceId = entry.surfaceId;
    final pending = entry.pendingRevision;
    final heard = _announced[surfaceId];
    if (pending != null) {
      if (heard?.$1 == pending) return null;
      _announced[surfaceId] = (pending, false);
      return l10n.surface_stream_arriving;
    }
    final revision = entry.envelope?.revision;
    // A withdrawn update shows its older committed revision: not ready.
    if (heard == null || heard.$2 || revision == null) return null;
    if (revision < heard.$1 || entry.withdrawing != null) return null;
    _announced[surfaceId] = (heard.$1, true);
    final title = entry.title.trim();
    return l10n.surface_stream_ready(
      title.isEmpty ? l10n.surface_untitled : title,
    );
  }
  // surface-streaming: end

  /// canvas: whether [event] is about a canvas surface.
  bool _isCanvasEvent(SurfaceEvent? event) => switch (event) {
    SurfaceSnapshotEvent(:final surface) =>
      surface.renderer == CanvasRenderer.id,
    SurfacePatchEvent(:final ops) when ops != null => true,
    SurfaceEvent(:final surfaceId?) =>
      store.envelope(surfaceId)?.renderer == CanvasRenderer.id,
    _ => false,
  };

  /// The chat bound its gateway session: on open, and again after every
  /// reconnect (which is also when a restarted gateway's new replay epoch
  /// begins). Every known surface is read again.
  void onSessionBound() {
    if (!active) return;
    // A reply that was streaming over the old socket is read from history.
    _forgetFollowUp();
    _unaccountedSince = null;
    _replySettled();
    store.reseed();
    unawaited(_reseedOpenAsks());
    // canvas: watches are per connection, and unsaved edits are sent now.
    canvas.onSessionBound();
    // mcp_app: a reconnect may have changed which desktop hosts are attached.
    mcpApps.onSessionBound();
  }

  /// Asks the gateway which forms are still waiting for an answer and shows
  /// each again: one this chat does not hold yet is read and placed at the
  /// end of the transcript until its stored row is seen.
  Future<void> _reseedOpenAsks() async {
    final Object? gateway = _gateway;
    if (gateway is! SurfacesGatewayReads) return;
    final SurfaceListResult listed;
    try {
      listed = await gateway.listSurfaces();
    } catch (_) {
      store.log('list_failed');
      return;
    }
    if (_disposed || !active) return;
    var placed = false;
    // canvas: begin
    final canvases = <String, DateTime?>{
      for (final surface in listed.surfaces)
        if (surface.renderer == CanvasRenderer.id &&
            surface.status != SurfaceStatus.removed)
          surface.surfaceId: DateTime.tryParse(
            surface.createdAt ?? '',
          )?.toUtc(),
    };
    for (final surface in listed.surfaces) {
      if (canvases.containsKey(surface.surfaceId)) store.seedFromList(surface);
    }
    if (!mapEquals(canvases, _listedCanvases)) {
      _listedCanvases
        ..clear()
        ..addAll(canvases);
      placed = true;
    }
    // canvas: end
    for (final surfaceId in listed.openAsks) {
      if (store.entry(surfaceId) == null) {
        if (!_liveAnchors.containsKey(surfaceId)) {
          _liveAnchors[surfaceId] = null;
          placed = true;
        }
        store.log('open_ask', surfaceId: surfaceId);
        unawaited(store.repair(surfaceId));
      }
    }
    if (placed) _notify();
  }

  /// Origins an `Image` on a surface may load from without being asked:
  /// the gateway this chat is connected to.
  late final Set<String> trustedImageOrigins = originsOf(_connectionIdentity);

  /// The origins named by a connection identity. A part that is not a web
  /// or WebSocket URL names none: [Uri.origin] would throw for `ws://`.
  @visibleForTesting
  static Set<String> originsOf(String identity) => {
    for (final part in identity.split('|'))
      if (Uri.tryParse(part.trim()) case final Uri uri) ?hermesOriginOf(uri),
  };

  // canvas: begin
  /// "New canvas" is offered: surfaces are drawn in this chat and the
  /// gateway advertised `ui.canvas.create`.
  bool get canCreateCanvas => active && canvas.canCreate;

  /// Creates an empty canvas titled [title], places it in the transcript
  /// after the newest message ([anchor]) and opens it in the workspace.
  /// The gateway also announces it with a snapshot, which is then a
  /// duplicate. Returns false when nothing was created.
  Future<bool> createCanvas(String title, {int? Function()? anchor}) async {
    if (!canCreateCanvas) return false;
    final placedAt = anchor?.call();
    final surface = await canvas.create(title);
    if (surface == null || _disposed) return false;
    if (!_liveAnchors.containsKey(surface.surfaceId)) {
      // With no message yet it comes before the first one, not after
      // every later one.
      _liveAnchors[surface.surfaceId] = placedAt ?? -1;
    }
    _notify();
    openWorkspace(surface.surfaceId);
    return true;
  }

  /// A canvas the chat binding made for a diagram too large for its card
  /// (C3-D8) is placed like one the owner created: by its time.
  void _placeCreatedCanvas(String surfaceId) {
    if (_disposed || _liveAnchors.containsKey(surfaceId)) return;
    _liveAnchors[surfaceId] = -1;
    _notify();
  }

  /// Canvases the gateway lists for this chat, with when each was created.
  /// A canvas the owner created has a display-only transcript row that an
  /// ordinary history read does not return (contract C4a), so it is placed
  /// by its time instead. One that a stored row does name is drawn there.
  final Map<String, DateTime?> _listedCanvases = {};
  // canvas: end

  /// How tall each card was when it was last drawn in full. A card that is
  /// being read again (it was scrolled away and its payload let go, or the
  /// history was re-read) keeps that height meanwhile, so the transcript
  /// around it does not move.
  final Map<String, double> _cardHeights = {};

  /// The card for a [ChatSurfaceItem], or `null` for any other item.
  Widget? buildItem(BuildContext context, Object? item) {
    if (item is! ChatSurfaceItem) return null;
    // mock: a refused first render stands where a surface would.
    if (item.surfaceId.startsWith(ChatMockBinding.refusedRenderPrefix)) {
      return KeyedSubtree(
        key: ValueKey<String>(item.id),
        child: MockRefusalCard(binding: mock, refusalKey: item.surfaceId),
      );
    }
    // canvas: the scope gives the canvas renderer this chat's binding.
    final card = CanvasScope(
      binding: canvas,
      // mock: the scope gives the mock renderer this chat's binding.
      child: MockScope(
        binding: mock,
        // mcp_app: the scope gives the mcp_app renderer this chat's binding.
        child: McpAppScope(
          binding: mcpApps,
          child: SurfaceCardHost(
            key: ValueKey<String>(item.id),
            binding: this,
            item: item,
          ),
        ),
      ),
    );
    final registry = subjectRegistry;
    // Keyed by its surface id alone, never by revision: a new revision
    // updates the same element in place, and the list finds it again when
    // rows above it change ([indexOfItemKey]).
    return KeyedSubtree(
      key: ValueKey<String>(item.id),
      child: registry == null
          ? card
          // A surface on screen can be what a draft is about (contextual
          // visual replies, design D5).
          : VisibleSubjectRegistration(
              key: ValueKey<String>('subject:${item.id}'),
              registry: registry,
              // The bare surface id and the revision held, as the gateway
              // reads the block; [ChatSurfaceItem.id] is only the list key.
              referent: () {
                final entry = store.entry(item.surfaceId);
                return SurfaceReferent(
                  item.surfaceId,
                  revision: entry?.revision,
                );
              },
              child: card,
            ),
    );
  }

  /// Where the card keyed [key] by [buildItem] now is in [items], for a
  /// list's `findChildIndexCallback`: a surface keeps its element when items
  /// above it are added, removed or folded. `null` for any other key.
  static int? indexOfItemKey(Key key, List<Object?> items) {
    if (key is! ValueKey<String> || !key.value.startsWith('surface:')) {
      return null;
    }
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      if (item is ChatSurfaceItem && item.id == key.value) return i;
    }
    return null;
  }

  /// Where surfaces on screen register as possible referents of a draft.
  /// Set by the chat; `null` registers nothing.
  VisibleSubjectRegistry? subjectRegistry;

  /// Opens [surfaceId] in the workspace, when its renderer can show one.
  void openWorkspace(String surfaceId) {
    final host = workspace;
    final entry = store.entry(surfaceId);
    if (host == null || entry == null) return;
    // A canvas keeps the chat in a drawer over it, and its native actions
    // in the title bar (openspec android-canvas-chat-drawer).
    final isCanvas = entry.envelope?.renderer == CanvasRenderer.id;
    host.open(
      SurfaceWorkspace(
        id: surfaceId,
        title: entry.title,
        chatDrawer: isCanvas,
        actionsBuilder: isCanvas
            ? (context) => [
                CanvasTitleActions(binding: canvas, surfaceId: surfaceId),
              ]
            : null,
        // canvas: the scope gives the canvas renderer this chat's binding.
        builder: (context) => CanvasScope(
          binding: canvas,
          child: MockScope(
            binding: mock,
            // vega_lite: the chat's T1 page, shared with the other T1
            // workspaces (placement rule W3).
            child: T1HostPoolScope(
              pool: t1Hosts,
              child: McpAppScope(
                binding: mcpApps,
                child: _SurfaceRetainer(
                  store: store,
                  surfaceId: surfaceId,
                  child: ListenableBuilder(
                    listenable: store,
                    builder: (context, _) {
                      final current = store.entry(surfaceId);
                      final envelope = current?.envelope;
                      final renderer = envelope == null
                          ? null
                          : registry.lookup(
                              envelope.renderer,
                              envelope.rendererVersion,
                            );
                      if (envelope == null ||
                          !envelope.hasPayload ||
                          renderer is! SurfaceWorkspaceRenderer) {
                        return const SizedBox.shrink();
                      }
                      final closed = current!.status.isClosed;
                      return (renderer as SurfaceWorkspaceRenderer)
                          .buildWorkspace(
                            context,
                            SurfaceRenderRequest(
                              envelope: envelope,
                              onFailure: (reason) => store.log(
                                'render_failed',
                                surfaceId: surfaceId,
                                reason: reason,
                              ),
                              onAction: closed
                                  ? null
                                  : (name, actionContext) => unawaited(
                                      sendAction(
                                        surfaceId,
                                        name,
                                        actionContext,
                                      ),
                                    ),
                              localState: localState,
                              layouts: layouts,
                              onOpenLink: openLink,
                              fileRefBuilder: fileRefBuilder,
                              trustedImageOrigins: trustedImageOrigins,
                              actionsEnabled: !closed,
                            ),
                          );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Actions ───────────────────────────────────────────────────────────

  /// What the last action on [surfaceId] came to, for the card's inline
  /// line. `null` when there is nothing to say.
  SurfaceActionState? actionState(String surfaceId) =>
      _actions[surfaceId] ?? _restoredChoice(surfaceId);

  /// Where the last accepted choice on a surface is kept, beside its local
  /// state and with the same lifetime: the gateway does not report it for a
  /// surface that is still open.
  static String _choiceKey(String surfaceId) => '$surfaceId#choice';

  /// "You chose: …" from before the app was recreated: the choice saved for
  /// the revision the surface still has.
  SurfaceActionState? _restoredChoice(String surfaceId) {
    final revision = store.envelope(surfaceId)?.revision;
    if (revision == null || !localState.isLoaded) return null;
    final saved = localState.read(_choiceKey(surfaceId), revision);
    if (saved == null) return null;
    final chosen = saved['chosen'];
    return _actions[surfaceId] = SurfaceActionState._new()
      ..outcome = SurfaceActionOutcome.sent
      ..chosen = chosen is String && chosen.isNotEmpty ? chosen : null;
  }

  /// Writes what was typed into cards now: the app is going to the
  /// background and may not come back.
  Future<void> flushLocalState() async {
    if (!localState.isLoaded) return;
    try {
      await localState.flush();
    } catch (_) {
      // Storage is unavailable: the state stays in memory.
    }
  }

  /// Sends a follow-up action the owner took on a surface.
  ///
  /// A fresh `request_id` is made per action. When no answer came back (the
  /// connection dropped, or the call timed out), tapping the same action
  /// again reuses that id, so the gateway applies it once. A stale revision
  /// refreshes the surface; other refusals leave a brief inline message.
  ///
  /// Completes with whether the gateway accepted the action.
  Future<bool> sendAction(
    String surfaceId,
    String action,
    Map<String, dynamic> context,
  ) async {
    final gateway = _gateway;
    final surface = store.envelope(surfaceId);
    // Not gated on the gateway's advertisement: during a reconnect it is
    // unknown for a moment, and the call itself waits for the session.
    if (gateway == null || surface == null || !surfacesEnabled.value) {
      return false;
    }
    final state = _actions.putIfAbsent(surfaceId, SurfaceActionState._new);
    if (state.busy) return false;

    final String contextJson;
    try {
      contextJson = jsonEncode(context);
    } catch (_) {
      _settle(state, SurfaceActionOutcome.failed);
      return false;
    }
    if (utf8.encode(contextJson).length > SurfaceActionWire.maxContextBytes) {
      _settle(state, SurfaceActionOutcome.failed);
      return false;
    }
    final fingerprint = '${surface.revision}\u0000$action\u0000$contextJson';
    final unanswered = state._unanswered;
    final requestId = unanswered != null && unanswered.$1 == fingerprint
        ? unanswered.$2
        : _newRequestId();

    state
      ..busy = true
      ..chosen = null
      ..outcome = null;
    _notify();
    // The turn an accepted action starts can announce itself before the
    // call's result is back.
    _followUp.sending();
    try {
      final result = await gateway.sendAction(
        surfaceId: surfaceId,
        revision: surface.revision,
        action: action,
        requestId: requestId,
        context: context,
      );
      state._unanswered = null;
      store.log('action_sent', surfaceId: surfaceId, reason: action);
      state.chosen = surfaceActionLabel(surface, action, context);
      localState.write(_choiceKey(surfaceId), surface.revision, {
        'chosen': state.chosen ?? '',
      });
      if (result.isFollowUp) {
        // The reply comes in a turn this chat did not submit.
        _followUp.expect(
          turnId: result.turnId,
          marked: result.marksTurns,
          requestId: requestId,
        );
        state._awaitingSince = DateTime.now();
      } else {
        _followUp.notSent();
        // A waiting form was answered: the turn that asked goes on. After a
        // restart of the app no submit of this chat's is listening for it.
        if (result.isAnswer) attachRunningTurn();
      }
      _settle(state, SurfaceActionOutcome.sent);
      final current = result.revision;
      if (current != null && current != store.envelope(surfaceId)?.revision) {
        unawaited(store.repair(surfaceId));
      }
      return true;
    } on JsonRpcError catch (error) {
      _followUp.notSent();
      if (error.code == null) {
        // No answer from the gateway: a retry must be the same request.
        state._unanswered = (fingerprint, requestId);
        store.log('action_unanswered', surfaceId: surfaceId, reason: action);
        _settle(state, SurfaceActionOutcome.failed);
        return false;
      }
      state._unanswered = null;
      final refusal = SurfaceRefusal.fromErrorData(error.data);
      store.log(
        'action_refused',
        surfaceId: surfaceId,
        reason: refusal.reason == SurfaceRefusalReason.other
            ? 'error'
            : refusal.reason.wire,
      );
      switch (refusal.reason) {
        // An element that is gone means the canvas moved on: the same
        // outcome as a stale revision.
        case SurfaceRefusalReason.staleRevision ||
            SurfaceRefusalReason.unknownElement:
          _settle(state, SurfaceActionOutcome.stale);
          unawaited(store.repair(surfaceId));
        case SurfaceRefusalReason.unknownSurface ||
            SurfaceRefusalReason.notActionable:
          _settle(state, SurfaceActionOutcome.closed);
          unawaited(store.repair(surfaceId));
        case SurfaceRefusalReason.busy:
          _settle(state, SurfaceActionOutcome.busy);
        case SurfaceRefusalReason.unknownAction ||
            SurfaceRefusalReason.tooLarge ||
            SurfaceRefusalReason.other:
          _settle(state, SurfaceActionOutcome.failed);
      }
    } catch (_) {
      _followUp.notSent();
      state._unanswered = (fingerprint, requestId);
      _settle(state, SurfaceActionOutcome.failed);
    }
    return false;
  }

  // ── The reply to a follow-up action ───────────────────────────────────

  /// Applies one async event of a turn to [messages] when it belongs to the
  /// reply of a follow-up action: the gateway ran that turn itself, so no
  /// submit of the chat's is listening for it. [ownTurn] says a turn the
  /// chat submitted is running; its events are that turn's and are left to
  /// it. Returns what the caller has to do: rebuild on
  /// [SurfaceFollowUpChange.changed], and read the stored history once the
  /// reply has [SurfaceFollowUpChange.finished].
  SurfaceFollowUpChange applyFollowUpEvent(
    String type,
    Map<String, dynamic> data,
    List<Map<String, dynamic>> messages, {
    required bool ownTurn,
  }) {
    // A thread that completed or wrote to the chat makes the gateway start a
    // coordinator turn: that turn is not the reply.
    if (_threadReportEvents.contains(type)) {
      _followUp.noteThreadReport();
      return SurfaceFollowUpChange.none;
    }
    if (!SurfaceFollowUpReply.eventTypes.contains(type)) {
      return SurfaceFollowUpChange.none;
    }
    final terminal = type != 'message.start' && type != 'message.delta';
    if (ownTurn) {
      // The gateway said which turn answers, and it is this chat's own
      // running turn: the action was steered into it. Nothing else comes.
      if (_followUp.isTurn(data['turn_id'])) {
        _forgetFollowUp();
        _replySettled();
        return SurfaceFollowUpChange.none;
      }
      // Otherwise an action taken while the chat's own turn runs was
      // steered into it or queued behind it. A gateway that names the
      // reply's turn is still waited for after the own turn ends; for one
      // that does not, the own turn's end settles it, and a queued reply
      // that then runs is read from the stored history when it ends.
      if (terminal) {
        if (_followUp.streaming) {
          // The reply was overtaken by a turn of the chat's own.
          _followUp.finishNow(messages);
        } else {
          _forgetFollowUp(keepNamed: true);
        }
        _replySettled();
      }
      return SurfaceFollowUpChange.none;
    }
    if (!active) return SurfaceFollowUpChange.none;
    final failed = type == 'turn.error' || type == 'error';
    final before = messages.length;
    final change = _followUp.apply(type, data, messages);
    if (messages.length > before && before > 0) {
      // The reply was just put at the end of the transcript. A surface that
      // was placed "at the end" (a waiting form found on reopening) keeps
      // its place above it: it came before the reply.
      for (final surfaceId in _liveAnchors.keys.toList()) {
        _liveAnchors[surfaceId] ??= before - 1;
      }
    }
    if (change == SurfaceFollowUpChange.finished) {
      _replySettled();
      _notify();
      return change;
    }
    if (failed) {
      // A turn of the session failed while the reply was awaited: nothing
      // more is taken for it.
      final was = _followUp.expected;
      _forgetFollowUp();
      _replySettled();
      return was ? SurfaceFollowUpChange.refresh : change;
    }
    // A turn the chat did not start ended soon after an action it gave up
    // waiting for live (queued behind the chat's own turn): its reply is in
    // the stored history now.
    if (change == SurfaceFollowUpChange.none &&
        terminal &&
        _unaccountedReply()) {
      _unaccountedSince = null;
      return SurfaceFollowUpChange.refresh;
    }
    return change;
  }

  // ── A turn found running ──────────────────────────────────────────────

  /// The session has a turn in flight that this chat did not submit in this
  /// process: the gateway said so when the session was resumed, or a waiting
  /// form was just answered. Its text is shown as it streams, like the reply
  /// to a follow-up action. [partialText] is what it has written so far.
  void attachRunningTurn({String partialText = ''}) {
    if (!active || _disposed || _followUp.expected) return;
    _followUp.attach(partialText: partialText);
    _notify();
  }

  /// A turn found running is being followed: the chat offers Stop.
  bool get attachedTurnRunning => _followUp.attached;

  /// Stops following the running turn: it was stopped, or it ended.
  void detachRunningTurn(List<Map<String, dynamic>> messages) {
    if (!_followUp.attached) return;
    _followUp.finishNow(messages);
    _replySettled();
    _notify();
  }

  /// Events that announce a coordinator turn for a thread.
  static const _threadReportEvents = {
    ThreadEventType.complete,
    ThreadEventType.message,
  };

  /// When a reply stopped being awaited live without having been shown.
  DateTime? _unaccountedSince;

  bool _unaccountedReply() {
    final since = _unaccountedSince;
    return since != null &&
        DateTime.now().difference(since) <= SurfaceFollowUpReply.namedPatience;
  }

  /// Stops waiting for a reply. With [keepNamed] a reply whose turn the
  /// gateway named is still waited for: it can be matched exactly.
  void _forgetFollowUp({bool keepNamed = false}) {
    if (keepNamed && _followUp.named) return;
    if (_followUp.expected) _unaccountedSince = DateTime.now();
    _followUp.reset();
  }

  /// A reply is being awaited or shown. For tests and the inspector.
  @visibleForTesting
  bool get followUpExpected => _followUp.expected;

  /// The reply to an accepted surface action is awaited or still streaming
  /// (the canvas chat drawer's waiting state).
  bool get followUpReplyAwaited => _followUp.expected;

  /// Whether [type] is an event only [applyFollowUpEvent] reads: the chat
  /// has no other use for it outside a turn of its own.
  static bool isFollowUpOnlyEvent(String type) =>
      type == 'message.start' || type == 'message.delta';

  void _replySettled() {
    var changed = false;
    for (final state in _actions.values) {
      if (state._awaitingSince != null) {
        state._awaitingSince = null;
        changed = true;
      }
    }
    if (changed) _notify();
  }

  void _settle(SurfaceActionState state, SurfaceActionOutcome outcome) {
    state
      ..busy = false
      ..outcome = outcome;
    _notify();
  }

  // ── Links ─────────────────────────────────────────────────────────────

  /// Opens a link a surface asked for. The renderer only calls this from a
  /// tap; the scheme is checked again here, so only a web link ever leaves
  /// the app.
  void openLink(Uri url) {
    final target = hermesLinkTarget(url.toString());
    if (target == null) {
      store.log('link_refused', reason: 'scheme');
      return;
    }
    unawaited(_openLink(target).then<void>((_) {}, onError: (_) {}));
  }

  @override
  void dispose() {
    _disposed = true;
    _followUp.reset();
    canvas.dispose(); // canvas: unwatch, and release every open document.
    mock.dispose();
    mcpApps.dispose();
    t1Hosts.dispose();
    unawaited(localState.dispose());
    surfacesEnabled.removeListener(_onSupportChanged);
    _gateway?.supportChanges?.removeListener(_onSupportChanged);
    store
      ..removeListener(_notify)
      ..removeListener(_forgetClosedState)
      ..dispose();
    super.dispose();
  }
}

/// How the last action on a surface ended.
enum SurfaceActionOutcome {
  /// Accepted: the agent gets it as a follow-up turn.
  sent,

  /// The surface had changed; the latest version is being shown.
  stale,

  /// The surface no longer takes actions.
  closed,

  /// The session could not take a follow-up right now.
  busy,

  /// Refused for another reason, or no answer came back.
  failed,
}

/// The action line under one surface card.
class SurfaceActionState {
  SurfaceActionState._new();

  /// A call is in flight; the card offers no action meanwhile.
  bool busy = false;
  SurfaceActionOutcome? outcome;

  /// What the owner chose with the last accepted action: the words on the
  /// control, or the action's name. `null` when it was not a choice.
  String? chosen;

  /// The action was accepted as a follow-up and its reply has not finished.
  /// It stops counting as awaited after [SurfaceFollowUpReply.patience], so
  /// a reply that never comes does not lock the card.
  bool get awaitingReply {
    final since = _awaitingSince;
    return since != null &&
        DateTime.now().difference(since) <= SurfaceFollowUpReply.patience;
  }

  DateTime? _awaitingSince;

  /// The fingerprint and `request_id` of a call that got no answer.
  (String, String)? _unanswered;
}

/// Draws one [ChatSurfaceItem] from the binding's store, and tells the store
/// about the history row the first time it is shown.
class SurfaceCardHost extends StatefulWidget {
  const SurfaceCardHost({required this.binding, required this.item, super.key});

  final ChatSurfacesBinding binding;
  final ChatSurfaceItem item;

  @override
  State<SurfaceCardHost> createState() => _SurfaceCardHostState();
}

class _SurfaceCardHostState extends State<SurfaceCardHost> {
  @override
  void initState() {
    super.initState();
    _retain(widget.binding.store, widget.item.surfaceId);
    _seed();
  }

  /// The store keeps the payload of a surface that is on screen, and reads
  /// it again if it was let go. It notifies, so not during build.
  static void _retain(SurfaceStore store, String surfaceId) {
    scheduleMicrotask(() => store.retain(surfaceId));
  }

  static void _release(SurfaceStore store, String surfaceId) {
    scheduleMicrotask(() => store.release(surfaceId));
  }

  @override
  void dispose() {
    _release(widget.binding.store, widget.item.surfaceId);
    super.dispose();
  }

  @override
  void didUpdateWidget(SurfaceCardHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.surfaceId != widget.item.surfaceId ||
        !identical(oldWidget.binding, widget.binding)) {
      _release(oldWidget.binding.store, oldWidget.item.surfaceId);
      _retain(widget.binding.store, widget.item.surfaceId);
    }
    if (oldWidget.item.row?.revision != widget.item.row?.revision ||
        oldWidget.item.surfaceId != widget.item.surfaceId ||
        !listEquals(oldWidget.item.rowKeys, widget.item.rowKeys)) {
      _seed();
    }
  }

  void _seed() {
    final row = widget.item.row;
    widget.binding.noteRowKeys(widget.item.surfaceId, widget.item.rowKeys);
    if (row == null) return;
    final store = widget.binding.store;
    // The store notifies, and the chat rebuilds on that: not during build.
    scheduleMicrotask(() {
      if (mounted) store.seedFromRow(row);
    });
  }

  /// Tells a screen reader, once, that a card is arriving or ready
  /// (surface-streaming SS8). Sent after the frame: never during build.
  void _announce(BuildContext context, SurfaceEntry entry) {
    final message = widget.binding.takeStreamAnnouncement(entry, context.l10n);
    if (message == null) return;
    final view = View.maybeOf(context);
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
    if (view == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(SemanticsService.sendAnnouncement(view, message, direction));
    });
  }

  @override
  Widget build(BuildContext context) {
    final binding = widget.binding;
    return ListenableBuilder(
      listenable: binding.store,
      builder: (context, _) {
        final surfaceId = widget.item.surfaceId;
        final entry = binding.store.entry(surfaceId);
        if (entry != null) _announce(context, entry);
        // surface-streaming: a card that never committed and could not be
        // finished leaves one line; the model's text follows it.
        if (entry != null &&
            entry.streamFailed &&
            !entry.streaming &&
            entry.withdrawing == null) {
          return SurfaceStreamFailedNote(surfaceId: surfaceId);
        }
        // Always this shape, so the card keeps its element from streaming
        // to committed; a withdrawn view fades out in it.
        return SurfaceWithdrawFade(
          withdrawing: entry?.withdrawing != null,
          onWithdrawn: () => binding.finishWithdraw(surfaceId),
          child: _buildCard(context, entry),
        );
      },
    );
  }

  Widget _buildCard(BuildContext context, SurfaceEntry? entry) {
    final binding = widget.binding;
    final row = widget.item.row;
    final surfaceId = widget.item.surfaceId;
    // surface-streaming: the provisional view of the pending revision
    // (or the one fading out), drawn into the room its size hint reserves.
    // Its controls are inert; the committed copy is not touched.
    final provisional = entry?.withdrawing ?? entry?.provisional;
    if (entry != null && (provisional != null || entry.streaming)) {
      return ConstrainedBox(
        // An update never draws shorter than the card it replaces while it
        // streams, so nothing below it moves up and back.
        constraints: BoxConstraints(
          minHeight: entry.hasCommitted
              ? binding._cardHeights[surfaceId] ?? 0
              : 0,
        ),
        child: SurfaceCard(
          surfaceId: surfaceId,
          title: entry.title,
          fallbackText: entry.fallbackText,
          status: SurfaceStatus.streaming,
          registry: binding.registry,
          envelope: provisional,
          // A part was missed: the reserved room waits for the commit.
          loading: provisional == null,
          sizeHint: provisional?.sizeHint ?? entry.envelope?.sizeHint,
          layouts: binding.layouts,
          onOpenLink: binding.openLink,
          fileRefBuilder: binding.fileRefBuilder,
          trustedImageOrigins: binding.trustedImageOrigins,
          streamHasControls: entry.streamHasControls,
          onRenderFailure: (reason) => binding.store.log(
            'render_failed',
            surfaceId: surfaceId,
            reason: 'stream:$reason',
          ),
        ),
      );
    }
    // Until the saved local state has been read, drawing would start
    // the surface from the gateway's values and overwrite the owner's.
    if (entry == null || !binding.localStateReady) {
      return ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: binding._cardHeights[surfaceId] ?? 0,
        ),
        child: SurfaceCard(
          surfaceId: surfaceId,
          sizeHint: entry?.envelope?.sizeHint,
          title: entry?.title ?? row?.title ?? '',
          fallbackText: entry?.fallbackText ?? row?.fallbackText ?? '',
          status: entry?.status ?? row?.status ?? SurfaceStatus.unknown,
          registry: binding.registry,
          loading: true,
        ),
      );
    }
    final drawn = entry.envelope?.hasPayload ?? false;
    if (drawn && !entry.streaming && entry.withdrawing == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final height = context.size?.height;
        if (height != null && height > 0) {
          binding._cardHeights[surfaceId] = height;
        }
      });
    }
    final action = binding.actionState(entry.surfaceId);
    final outcome = action?.outcome;
    final l10n = context.l10n;
    // Asked before the card draws, so the dropped state is not applied.
    final revision = entry.envelope?.revision;
    final notKept =
        revision != null &&
        binding.localState.isLoaded &&
        binding.localState.localChangeNotKept(entry.surfaceId, revision);
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: drawn ? 0 : binding._cardHeights[surfaceId] ?? 0,
      ),
      child: SurfaceCard.entry(
        entry: entry,
        registry: binding.registry,
        localState: binding.localState,
        layouts: binding.layouts,
        onAction: (name, actionContext) =>
            unawaited(binding.sendAction(entry.surfaceId, name, actionContext)),
        onOpenLink: binding.openLink,
        fileRefBuilder: binding.fileRefBuilder,
        trustedImageOrigins: binding.trustedImageOrigins,
        busy: action?.busy ?? false,
        awaitingReply: action?.awaitingReply ?? false,
        notice: switch (outcome) {
          null => notKept ? l10n.surface_local_change_not_kept : null,
          SurfaceActionOutcome.sent => switch (action?.chosen) {
            final String chosen => l10n.surface_action_chose(chosen),
            null => l10n.surface_action_sent,
          },
          SurfaceActionOutcome.stale => l10n.surface_action_stale,
          SurfaceActionOutcome.closed => l10n.surface_action_closed,
          SurfaceActionOutcome.busy => l10n.surface_action_busy,
          SurfaceActionOutcome.failed => l10n.surface_action_failed,
        },
        noticeIsError:
            outcome == SurfaceActionOutcome.busy ||
            outcome == SurfaceActionOutcome.failed,
        onExpand: binding.workspace == null
            ? null
            : () => binding.openWorkspace(entry.surfaceId),
        onRenderFailure: (reason) => binding.store.log(
          'render_failed',
          surfaceId: entry.surfaceId,
          reason: reason,
        ),
      ),
    );
  }
}

/// Tells the store a surface is on screen for as long as [child] is.
class _SurfaceRetainer extends StatefulWidget {
  const _SurfaceRetainer({
    required this.store,
    required this.surfaceId,
    required this.child,
  });

  final SurfaceStore store;
  final String surfaceId;
  final Widget child;

  @override
  State<_SurfaceRetainer> createState() => _SurfaceRetainerState();
}

class _SurfaceRetainerState extends State<_SurfaceRetainer> {
  @override
  void initState() {
    super.initState();
    final store = widget.store;
    final surfaceId = widget.surfaceId;
    scheduleMicrotask(() => store.retain(surfaceId));
  }

  @override
  void dispose() {
    final store = widget.store;
    final surfaceId = widget.surfaceId;
    scheduleMicrotask(() => store.release(surfaceId));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../services/desktop_gateway_client.dart';
import '../utils/chat_display_items.dart';
import '../widgets/surface_card.dart';
import 'surface_renderer.dart';
import 'surface_renderers.dart';
import 'surface_store.dart';
import 'surface_wire.dart';
import 'surfaces_preference.dart';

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

/// [SurfacesGateway] over a chat's [DesktopGatewayClient].
class DesktopSurfacesGateway implements SurfacesGateway {
  DesktopSurfacesGateway(this._client, {required this.sessionId});

  final DesktopGatewayClient _client;

  /// The chat's mobile session id.
  final String sessionId;

  @override
  bool get supported => _client.capabilities.uiSurfaces;

  @override
  Listenable get supportChanges => _client.capabilities;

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
  }) : _gateway = gateway,
       registry = registry ?? defaultSurfaceRenderers() {
    store = SurfaceStore(fetch: gateway?.getSurface)..addListener(_notify);
    gateway?.supportChanges?.addListener(_notify);
    surfacesEnabled.addListener(_notify);
  }

  final SurfacesGateway? _gateway;
  final SurfaceRendererRegistry registry;
  late final SurfaceStore store;
  final Map<String, int?> _liveAnchors = {};
  bool _disposed = false;

  /// Surfaces are drawn in this chat. While false the chat behaves exactly
  /// as it did before surfaces existed.
  bool get active => surfacesEnabled.value && (_gateway?.supported ?? false);

  /// Surfaces that arrived live, in arrival order, for
  /// `buildChatDisplayItems`.
  List<ChatLiveSurface> get liveSurfaces => [
    for (final entry in _liveAnchors.entries)
      ChatLiveSurface(surfaceId: entry.key, anchorMessageIndex: entry.value),
  ];

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Applies one async gateway event. Returns true when it was a
  /// `ui.surface.*` event, which no other handler should see. [anchor] gives
  /// the index of the newest message, used to place a surface seen for the
  /// first time.
  bool applyEvent(
    String type,
    Map<String, dynamic> data, {
    int? Function()? anchor,
  }) {
    if (!SurfaceEventType.isSurfaceEvent(type)) return false;
    if (!active) return true;
    final event = SurfaceEvent.parse(type, data);
    final surfaceId = event?.surfaceId;
    if (event is SurfaceSnapshotEvent &&
        surfaceId != null &&
        store.entry(surfaceId) == null &&
        !_liveAnchors.containsKey(surfaceId)) {
      _liveAnchors[surfaceId] = anchor?.call();
    }
    store.applyEvent(type, data);
    return true;
  }

  /// The chat bound its gateway session: on open, and again after every
  /// reconnect (which is also when a restarted gateway's new replay epoch
  /// begins). Every known surface is read again.
  void onSessionBound() {
    if (!active) return;
    store.reseed();
  }

  /// The card for a [ChatSurfaceItem], or `null` for any other item.
  Widget? buildItem(BuildContext context, Object? item) {
    if (item is! ChatSurfaceItem) return null;
    return SurfaceCardHost(
      key: ValueKey<String>(item.id),
      binding: this,
      item: item,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    surfacesEnabled.removeListener(_notify);
    _gateway?.supportChanges?.removeListener(_notify);
    store
      ..removeListener(_notify)
      ..dispose();
    super.dispose();
  }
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
    _seed();
  }

  @override
  void didUpdateWidget(SurfaceCardHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.row?.revision != widget.item.row?.revision ||
        oldWidget.item.surfaceId != widget.item.surfaceId) {
      _seed();
    }
  }

  void _seed() {
    final row = widget.item.row;
    if (row == null) return;
    final store = widget.binding.store;
    // The store notifies, and the chat rebuilds on that: not during build.
    scheduleMicrotask(() {
      if (mounted) store.seedFromRow(row);
    });
  }

  @override
  Widget build(BuildContext context) {
    final binding = widget.binding;
    final row = widget.item.row;
    return ListenableBuilder(
      listenable: binding.store,
      builder: (context, _) {
        final entry = binding.store.entry(widget.item.surfaceId);
        if (entry == null) {
          return SurfaceCard(
            surfaceId: widget.item.surfaceId,
            title: row?.title ?? '',
            fallbackText: row?.fallbackText ?? '',
            status: row?.status ?? SurfaceStatus.unknown,
            registry: binding.registry,
            loading: true,
          );
        }
        return SurfaceCard.entry(entry: entry, registry: binding.registry);
      },
    );
  }
}

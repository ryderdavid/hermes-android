import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../services/desktop_gateway_client.dart';
import 'canvas_wire.dart';

/// The gateway calls a canvas makes for one chat.
///
/// [DesktopCanvasGateway] is the real one. Tests and the debug harness pass
/// a fake. A refusal is a `JsonRpcError` whose `data` carries the contract's
/// `reason`; an error without a `code` means no answer came back.
abstract class CanvasGateway {
  /// The gateway advertised `ui.canvas` on this connection.
  bool get canvasSupported;

  /// Notifies when [canvasSupported] may have changed.
  Listenable? get supportChanges;

  /// `ui.canvas.apply`. Returns the new revision.
  Future<int> apply({
    required String surfaceId,
    required int baseRevision,
    required String requestId,
    required List<Map<String, dynamic>> ops,
  });

  /// `ui.canvas.watch`. Belongs to the connection: call it again after
  /// every reconnect.
  Future<CanvasWatchResult> watch(String surfaceId);

  /// `ui.canvas.unwatch`.
  Future<void> unwatch(String surfaceId);

  /// `ui.canvas.image.get`.
  Future<CanvasImageResult> getImage(String surfaceId, String imageId);

  /// `ui.canvas.image.put`.
  Future<CanvasImageResult> putImage(String surfaceId, Uint8List bytes);
}

/// [CanvasGateway] over a chat's [DesktopGatewayClient].
class DesktopCanvasGateway implements CanvasGateway {
  DesktopCanvasGateway(this._client, {required this.sessionId});

  final DesktopGatewayClient _client;

  /// The chat's mobile session id.
  final String sessionId;

  @override
  bool get canvasSupported => _client.capabilities.uiCanvas;

  @override
  Listenable get supportChanges => _client.capabilities;

  @override
  Future<int> apply({
    required String surfaceId,
    required int baseRevision,
    required String requestId,
    required List<Map<String, dynamic>> ops,
  }) => _client.applyCanvasOps(
    sessionId: sessionId,
    surfaceId: surfaceId,
    baseRevision: baseRevision,
    requestId: requestId,
    ops: ops,
  );

  @override
  Future<CanvasWatchResult> watch(String surfaceId) =>
      _client.watchCanvas(sessionId: sessionId, surfaceId: surfaceId);

  @override
  Future<void> unwatch(String surfaceId) =>
      _client.unwatchCanvas(sessionId: sessionId, surfaceId: surfaceId);

  @override
  Future<CanvasImageResult> getImage(String surfaceId, String imageId) =>
      _client.getCanvasImage(
        sessionId: sessionId,
        surfaceId: surfaceId,
        imageId: imageId,
      );

  @override
  Future<CanvasImageResult> putImage(String surfaceId, Uint8List bytes) =>
      _client.putCanvasImage(
        sessionId: sessionId,
        surfaceId: surfaceId,
        dataBase64: base64Encode(bytes),
      );
}

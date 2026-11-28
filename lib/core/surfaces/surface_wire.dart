/// Wire shapes of the gateway's UI surface contract.
///
/// Every field name the app reads from, or sends to, the gateway for the
/// `generative-ui-and-interactive-artifacts` change lives in this file, so it
/// can be reconciled against the gateway contract (`docs/ui-surfaces.md` in
/// the hermes-agent fork) in one place. Nothing here touches Flutter or a
/// socket.
library;

/// RPC method names (contract sections 4 and 5).
abstract final class SurfaceRpc {
  static const get = 'ui.surface.get';
  static const list = 'ui.surface.list';
  static const action = 'ui.surface.action';
}

/// Capability keys advertised in `session.info.capabilities` (section 1).
abstract final class SurfaceCapabilityKey {
  /// The envelope, the reads, the action call, the events and the history
  /// row.
  static const surfaces = 'ui.surfaces';

  /// Renderer `a2ui` and the `ui_render` tool.
  static const a2ui = 'ui.a2ui';
}

/// Renderer ids used in the envelope and in `client.capabilities`.
abstract final class SurfaceRendererId {
  static const a2ui = 'a2ui';
}

/// The Hermes A2UI catalog. An identifier only: it is never fetched.
const hermesCatalogId =
    'https://github.com/ryderdavid/hermes-agent/a2ui/catalogs/hermes/v1/catalog.json';

/// What this build tells the gateway it can draw (section 1, client to
/// gateway).
abstract final class SurfaceClientCapabilities {
  /// The envelope schema this build reads.
  static const schema = 1;

  /// The largest `payload` this build accepts, in bytes.
  static const maxPayloadBytes = 262144;

  /// A2UI protocol versions the native renderer draws.
  static const a2uiVersions = ['1.0'];

  /// The `surfaces` value for `client.capabilities`.
  static Map<String, dynamic> advertisement() => {
    'schema': schema,
    'renderers': {
      SurfaceRendererId.a2ui: {
        'versions': a2uiVersions,
        'catalogs': [hermesCatalogId],
      },
    },
    'max_payload_bytes': maxPayloadBytes,
  };
}

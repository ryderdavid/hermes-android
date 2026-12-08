/// The `mcp_app` renderer's wire format (hermes-agent `docs/ui-surfaces.md`
/// §14a; openspec `mcp-apps-host`, design M4, M6, M8 and M9). An MCP App
/// view is third-party code, trust tier T3. Every policy decision is the
/// gateway mediator's: the app only forwards what a view posts and applies
/// the answer as given.
abstract final class McpAppRenderer {
  static const String id = 'mcp_app';

  /// The renderer versions this build draws.
  static const Set<String> versions = {'1'};

  /// The `renderers` entry of `client.capabilities.surfaces` for the servers
  /// the owner opted in on this phone, or `null` when there are none: the
  /// app then advertises no MCP App host at all.
  static Map<String, dynamic>? advertisement(Iterable<String> servers) {
    final list = servers.where((s) => s.isNotEmpty).toSet().toList()..sort();
    if (list.isEmpty) return null;
    return {'versions': versions.toList(), 'servers': list};
  }
}

/// The gateway's capability key for MCP App views (`session.info`).
const mcpAppsCapabilityKey = 'ui.mcp_apps';

/// The `ui.mcp.*` methods (contract §14a).
abstract final class McpAppRpc {
  static const resource = 'ui.mcp.resource';
  static const message = 'ui.mcp.message';
  static const hosts = 'ui.mcp.hosts';
  static const openOnDesktop = 'ui.mcp.open_on_desktop';

  /// An id that is not one of this session's app surfaces.
  static const unknownSurface = 4004;

  /// "Open on the Mac" with no desktop host connected.
  static const noDesktopHost = 4090;

  /// At most this many app surfaces' context goes with one message.
  static const maxContextSurfaces = 8;
}

/// The replay record an `mcp_app` surface carries as its payload (design
/// M6): never DOM state and never the document.
class McpAppRecord {
  const McpAppRecord({
    required this.server,
    required this.tool,
    required this.resourceUri,
    this.displayMode = 'inline',
  });

  /// The configured MCP server name the view belongs to.
  final String server;
  final String tool;
  final String resourceUri;

  /// `inline` or `fullscreen`.
  final String displayMode;

  /// The record in [payload], or `null` when it is not one this build reads.
  static McpAppRecord? parse(Map<String, dynamic>? payload) {
    if (payload == null) return null;
    final server = payload['server'];
    final tool = payload['tool'];
    final uri = payload['resource_uri'];
    if (server is! String || server.trim().isEmpty) return null;
    if (tool is! String || uri is! String || !uri.startsWith('ui://')) {
      return null;
    }
    final mode = payload['display_mode'];
    return McpAppRecord(
      server: server.trim(),
      tool: tool,
      resourceUri: uri,
      displayMode: mode == 'fullscreen' ? 'fullscreen' : 'inline',
    );
  }
}

/// `status` of a `ui.mcp.resource` answer.
enum McpResourceStatus {
  ok,

  /// The resource's hash changed since the surface was stored.
  updatedSince,

  /// The server is not connected.
  unavailable,

  /// Not an MCP App document, too large, or malformed.
  unsupported;

  static McpResourceStatus parse(Object? raw) => switch (raw) {
    'ok' => ok,
    'updated_since' => updatedSince,
    'unavailable' => unavailable,
    _ => unsupported,
  };
}

/// The network policy the view's server declared (`_meta.ui.csp`).
class McpAppCsp {
  const McpAppCsp({
    this.connectDomains = const [],
    this.resourceDomains = const [],
    this.frameDomains = const [],
    this.baseUriDomains = const [],
  });

  final List<String> connectDomains;
  final List<String> resourceDomains;
  final List<String> frameDomains;
  final List<String> baseUriDomains;

  static McpAppCsp parse(Object? raw) {
    if (raw is! Map) return const McpAppCsp();
    List<String> list(Object? value) => [
      if (value is List)
        for (final item in value)
          if (item is String && item.isNotEmpty) item,
    ];
    return McpAppCsp(
      connectDomains: list(raw['connectDomains']),
      resourceDomains: list(raw['resourceDomains']),
      frameDomains: list(raw['frameDomains']),
      baseUriDomains: list(raw['baseUriDomains']),
    );
  }

  Map<String, List<String>> toJson() => {
    'connectDomains': connectDomains,
    'resourceDomains': resourceDomains,
    'frameDomains': frameDomains,
    'baseUriDomains': baseUriDomains,
  };
}

/// The answer to `ui.mcp.resource`: the view document, or why the stored
/// text is shown instead.
class McpResourceResult {
  const McpResourceResult({
    required this.status,
    required this.fallbackText,
    this.note,
    this.html,
    this.csp = const McpAppCsp(),
    this.permissions = const [],
    this.prefersBorder,
    this.displayMode,
  });

  final McpResourceStatus status;
  final String fallbackText;

  /// What to show beside the text when [status] is not ok.
  final String? note;
  final String? html;
  final McpAppCsp csp;

  /// Declared device permissions. This build grants none.
  final List<String> permissions;
  final bool? prefersBorder;
  final String? displayMode;

  /// Whether a view can be started from this answer.
  bool get hostable =>
      status == McpResourceStatus.ok && (html?.isNotEmpty ?? false);

  static McpResourceResult parse(Map<String, dynamic> raw) {
    final html = raw['html'];
    final note = raw['note'];
    final fallback = raw['fallback_text'];
    final permissions = raw['permissions'];
    final border = raw['prefers_border'];
    final mode = raw['display_mode'];
    return McpResourceResult(
      status: McpResourceStatus.parse(raw['status']),
      fallbackText: fallback is String ? fallback : '',
      note: note is String && note.trim().isNotEmpty ? note : null,
      html: html is String ? html : null,
      csp: McpAppCsp.parse(raw['csp']),
      permissions: [
        if (permissions is List)
          for (final p in permissions)
            if (p is String) p,
      ],
      prefersBorder: border is bool ? border : null,
      displayMode: mode is String ? mode : null,
    );
  }
}

/// One step the host carries out after posting the reply (`apply`).
sealed class McpViewApply {
  const McpViewApply();

  static McpViewApply? parse(Object? raw) {
    if (raw is! Map) return null;
    switch (raw['kind']) {
      case 'deliver':
        final messages = raw['messages'];
        return McpViewDeliver([
          if (messages is List)
            for (final m in messages)
              if (m is Map) Map<String, dynamic>.from(m),
        ]);
      case 'open_link':
        final url = raw['url'];
        final uri = url is String ? Uri.tryParse(url) : null;
        return uri == null ? null : McpViewOpenLink(uri);
      case 'resize':
        double? size(Object? v) => v is num ? v.toDouble() : null;
        return McpViewResize(
          width: size(raw['width']),
          height: size(raw['height']),
        );
      case 'display_mode':
        final mode = raw['mode'];
        return mode is String ? McpViewDisplayMode(mode) : null;
    }
    return null;
  }
}

/// Post each message to the view, in order.
class McpViewDeliver extends McpViewApply {
  const McpViewDeliver(this.messages);
  final List<Map<String, dynamic>> messages;
}

/// Open [url] outside the app. The gateway already checked the gesture and
/// the scheme.
class McpViewOpenLink extends McpViewApply {
  const McpViewOpenLink(this.url);
  final Uri url;
}

/// The view asked for this size (clamped by the gateway).
class McpViewResize extends McpViewApply {
  const McpViewResize({this.width, this.height});
  final double? width;
  final double? height;
}

/// The view's display mode is now [mode] (`inline` or `fullscreen`).
class McpViewDisplayMode extends McpViewApply {
  const McpViewDisplayMode(this.mode);
  final String mode;
}

/// The mediator's decision for one view message (`ui.mcp.message`).
class McpViewDecision {
  const McpViewDecision({
    required this.decision,
    this.reason,
    this.reply,
    this.apply,
  });

  /// `allowed`, `approved`, `denied`, `refused` or `dropped`.
  final String decision;
  final String? reason;

  /// Posted to the view unchanged; `null` posts nothing.
  final Map<String, dynamic>? reply;
  final McpViewApply? apply;

  static McpViewDecision parse(Map<String, dynamic> raw) {
    final decision = raw['decision'];
    final reason = raw['reason'];
    final reply = raw['reply'];
    return McpViewDecision(
      decision: decision is String ? decision : 'dropped',
      reason: reason is String ? reason : null,
      reply: reply is Map ? Map<String, dynamic>.from(reply) : null,
      apply: McpViewApply.parse(raw['apply']),
    );
  }
}

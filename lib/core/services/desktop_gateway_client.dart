import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../models/context_window.dart';
import '../models/gateway_activity.dart';
import '../models/gateway_approval.dart';
import '../models/session_scope.dart';
import 'capability_registry.dart';
import 'context_window_tracker.dart';
import 'gateway_reconnect_gate.dart';
import 'connection_manager.dart';
import 'gateway_turn_coordinator.dart';
import 'gateway_turn_journal.dart';
import 'keys_client.dart';
import 'pending_approval_inbox.dart';
import 'projects_gateway_client.dart';
import 'project_board_client.dart';
import '../surfaces/canvas/canvas_wire.dart';
import '../surfaces/mcp_app/mcp_app_wire.dart';
import '../surfaces/mock/mock_wire.dart';
import '../surfaces/surface_wire.dart';
import 'thread_wire.dart';
import 'ws_client.dart';

typedef DesktopAsyncEventCallback = void Function(
  String mobileSessionId,
  StreamEvent event,
);
typedef DesktopAsyncEventSessionPredicate = bool Function(String sessionId);
typedef DesktopRunningTurnCallback = void Function(
  String mobileSessionId,
  String partialText,
);
typedef DesktopConnectionCallback = void Function(
  DesktopConnectionState connectionState,
);

enum DesktopConnectionState {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

/// Authenticated JSON-RPC transport for a Hermes Desktop remote gateway.
///
/// The mobile OpenAI-compatible endpoint remains available for legacy
/// profiles. When a connection supplies [SavedConnection.desktopGatewayUrl],
/// chat writes and interactive events use this one Desktop session transport.
class DesktopGatewayClient {
  static int _nextServerRequestNamespace = 1;

  final int _serverRequestNamespace = _nextServerRequestNamespace++;
  final String _connectionId;
  final String _baseUrl;
  final DashboardClient _dashboard;

  /// Hermes profile the gateway socket should run chats under, or null to
  /// let the server use its own. See [SavedConnection.gatewayProfile].
  final String? _gatewayProfile;
  WsClient? _ws;
  Future<WsClient>? _socketInFlight;
  Timer? _reconnectTimer;

  /// Shared with every other owner of a socket to this gateway: one
  /// backoff for all of them (hmy-7n9f).
  late final GatewayReconnectGate _gate = GatewayReconnectGate.forEndpoint(
    _baseUrl,
  );

  /// The gate round each socket was opened in, so a failure found after the
  /// open (a coordinator rejecting the gateway) is counted against it.
  final Expando<int> _socketRounds = Expando<int>();

  /// HTTP 403 on the upgrade: the gateway's per-client admission refused it.
  static bool _isRefusal(Object error) =>
      error.toString().contains('status code: 403');

  /// Ends this client's wait in the gate early; set while it waits.
  void Function()? _releaseGateWait;

  /// Sockets this client opened for itself (not the coordinator's): all but
  /// the current one are closed when a new one becomes current, and all of
  /// them on [close], so none is left live and unowned.
  final Set<WsClient> _ownedSockets = Set.identity();
  final Map<String, Future<_DesktopGatewayBinding>> _bindingInFlight = {};
  bool _closed = false;
  final Map<String, String> _gatewaySessionIds = {};
  final Map<String, String> _storedSessionIds = {};
  final Map<String, String> _workingDirectories = {};
  final Map<String, SessionScopeDraftIntent> _draftIntents = {};
  final Map<String, SessionScope> _sessionScopes = {};
  final Map<String, Map<String, dynamic>> _sessionInfos = {};
  void Function(String mobileSessionId, SessionScope scope)? _scopeListener;
  final Map<String, GatewayServerRequest> _serverRequests = {};
  final Map<String, WsClient> _serverRequestClients = {};
  final Map<String, String> _serverRequestMobileSessionIds = {};
  final Map<String, String> _serverRequestGatewaySessionIds = {};
  final Map<String, StreamEvent> _serverRequestEvents = {};

  /// Registered requests no attached chat could present yet: unmapped
  /// (watched) sessions, no listener, a listener for another session, or a
  /// second approval queued behind the active one. Delivered when a listener
  /// attaches (see [setAsyncEventListener]) or when the blocking approval
  /// settles. Registering instead of answering -32601 keeps the gateway from
  /// withdrawing the prompt and halting the turn with no final message.
  final Set<String> _undeliveredServerRequests = {};
  final Map<WsClient, int> _serverRequestClientOrdinals = Map.identity();
  int _nextServerRequestClientOrdinal = 1;
  final Map<String, Set<String>> _serverClarifyRemaining = {};
  final Map<String, String> _serverApprovalByMobileSession = {};
  DesktopAsyncEventCallback? _asyncEventListener;
  DesktopAsyncEventSessionPredicate? _asyncEventAcceptsSession;
  DesktopConnectionCallback? _connectionListener;
  GatewayTurnSessionBoundCallback? _sessionBoundListener;
  DesktopRunningTurnCallback? _runningTurnListener;
  GatewayTurnCoordinatorRegistry? _turnCoordinatorRegistry;
  ProjectsGatewayClient? _projects;
  late final CapabilityRegistry _capabilities = CapabilityRegistry(
    memoryKey: '$_baseUrl|${_gatewayProfile ?? ''}',
  );
  final ContextWindowTracker _contextWindows = ContextWindowTracker();

  static const _asyncEventTypes = {
    'background.complete',
    'review.summary',
    'notification.show',
    'notification.clear',
    'subagent.spawn_requested',
    'subagent.start',
    'subagent.thinking',
    'subagent.tool',
    'subagent.progress',
    'subagent.complete',
    // Thread messages (updates and questions) and the question lifecycle.
    ThreadEventType.message,
    ThreadEventType.question,
    // A detached legacy turn can settle after its prompt.submit listener was
    // rejected by socket close. Route its terminal frame to ChatScreen's
    // recovery controller; live turns ignore this duplicate async delivery.
    'message.complete',
    'turn.end',
    'turn.error',
    'error',
    'request.cancel',
    // UI surface updates. Async only: never part of a turn.reconcile page.
    ...SurfaceEventType.all,
    // The reply to a surface action streams in a turn this client did not
    // submit, so no prompt.submit listener sees it. ChatScreen applies these
    // only while such a reply is expected and no turn of its own is running.
    'message.start',
    'message.delta',
    // A tool call's end, for the chat to see a Kanban card its session
    // created (hmy-942), also in a turn it did not submit. ChatScreen reads
    // nothing else from this copy.
    'tool.complete',
    // A refined purpose label for a call already drawn (same tool_id). It
    // can land after the turn's message.complete closed the prompt listener.
    'tool.purpose',
    // Canvas facts and hints. Async only, like the surface updates.
    ...CanvasEventType.all,
    // MockStudio: refused attempts (the findings sheet) and posters.
    ...MockEventType.all,
    // The gateway's automatic title for a bound session (stored key in the
    // payload), and the session-less store change that follows any title
    // write, including an external rename.
    'session.title',
    'sessions.changed',
    // projects.db moved (a Project created, renamed, deleted, or a folder
    // added or removed): an open chat's Project may have changed with it.
    'projects.changed',
    // The manage_connections card (MCP / plugin installs): the request that
    // opens it and every transition. Without these the phone drops the
    // frames and the operation waits out its deadline (hmy-bvh).
    'connection.request',
    'connection.update',
  };

  /// The socket each open connection operation arrived on, by op id. The
  /// answer goes back on that socket: the gateway takes `connection.respond`
  /// only from the transport that owns the session.
  final Map<String, WsClient> _connectionOperationClients = {};

  /// The newest frame of each session's open connection operation, keyed by
  /// mobile session id, so a remounted chat can restore the card.
  final Map<String, StreamEvent> _connectionOperationEvents = {};

  DesktopGatewayClient._({
    required this._connectionId,
    required this._baseUrl,
    required this._dashboard,
    this._gatewayProfile,
  });
  // No global client registry: the keep-alive policy is driven by
  // unresolved turns (see ConnectionKeepAliveService), not by
  // merely-live sockets.

  /// The canonical gateway origin for [connection].
  ///
  /// Extracted so the recovery-journal scope can be derived without opening a
  /// transport: an omitted default port and an explicit one must resolve to
  /// the same string, or the same gateway would be recorded under two scopes.
  static String normalizedGatewayBaseUrl(SavedConnection connection) {
    final override = connection.desktopGatewayUrl?.trim() ?? '';
    final overrideUri = override.isEmpty
        ? null
        : Uri.tryParse(
            override.contains('://') ? override : 'https://$override',
          );
    final isDistinctOverride =
        overrideUri != null &&
        overrideUri.host.isNotEmpty &&
        overrideUri.host.toLowerCase() != connection.host.toLowerCase();
    final raw = isDistinctOverride
        ? override
        : SavedConnection.joinBaseUrl(
            '${connection.useHttps ? 'https' : 'http'}://'
            '${connection.host}:${connection.dashboardPort}',
            connection.dashboardPrefix ?? '',
          );
    final normalized = raw.contains('://') ? raw : 'https://$raw';
    final uri = Uri.tryParse(normalized);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw ArgumentError('Desktop Gateway URL must be an http(s) URL');
    }
    final baseUri = uri.replace(query: '', fragment: '');
    final pathPrefix = baseUri.path == '/' ? '' : baseUri.path;
    final port = baseUri.hasPort
        ? baseUri.port
        : baseUri.scheme == 'https'
        ? 443
        : 80;
    return SavedConnection.joinBaseUrl(
      '${baseUri.scheme}://${baseUri.host}:$port',
      pathPrefix,
    );
  }

  static String _endpointDigest(String baseUrl) =>
      sha256.convert(utf8.encode(baseUrl)).toString();

  /// The recovery-journal endpoint scope for [connection], or `null` when the
  /// connection names no usable Desktop Gateway.
  ///
  /// Returning `null` rather than throwing keeps callers that only want to
  /// *read* journal state — such as the Home digest — free of try/catch around
  /// a plain configuration fact.
  static String? endpointDigestFor(SavedConnection connection) {
    final hasExplicitOverride =
        connection.desktopGatewayUrl?.trim().isNotEmpty == true;
    final hasDashboardAuth =
        connection.dashboardProxied ||
        (connection.dashboardUsername?.trim().isNotEmpty == true &&
            connection.dashboardPassword?.trim().isNotEmpty == true);
    if (!hasExplicitOverride && !hasDashboardAuth) return null;
    try {
      return _endpointDigest(normalizedGatewayBaseUrl(connection));
    } on ArgumentError {
      return null;
    }
  }

  factory DesktopGatewayClient.fromConnection(SavedConnection connection) {
    final baseUrl = normalizedGatewayBaseUrl(connection);
    final baseUri = Uri.parse(baseUrl);
    final pathPrefix = baseUri.path == '/' ? '' : baseUri.path;
    return DesktopGatewayClient._(
      connectionId: connection.id,
      baseUrl: baseUrl,
      dashboard: DashboardClient(
        host: baseUri.host,
        // The normalized base URL always carries an explicit port, so this
        // never falls back to a scheme default.
        port: baseUri.port,
        useHttps: baseUri.scheme == 'https',
        pathPrefix: pathPrefix,
        proxied: connection.dashboardProxied,
        username: connection.dashboardUsername,
        password: connection.dashboardPassword,
      ),
      gatewayProfile: connection.gatewayProfile,
    );
  }

  /// Registers retained draft scope intent for [mobileSessionId] before any
  /// session-creating RPC can run (model picker, attach, send, or reopen).
  void registerDraftIntent(
    String mobileSessionId,
    SessionScopeDraftIntent intent,
  ) {
    _draftIntents[mobileSessionId] = intent;
    final wd = intent.workingDirectory?.trim();
    if (wd != null && wd.isNotEmpty) {
      _workingDirectories[mobileSessionId] = wd;
    }
    final bound = intent.boundStoredSessionId?.trim();
    if (bound != null && bound.isNotEmpty) {
      _storedSessionIds.putIfAbsent(mobileSessionId, () => bound);
    }
  }

  /// The last authoritative [SessionScope] acknowledged by the gateway.
  SessionScope? scopeFor(String mobileSessionId) =>
      _sessionScopes[mobileSessionId];

  /// The retained draft scope intent registered for [mobileSessionId], if any.
  SessionScopeDraftIntent? draftIntentFor(String mobileSessionId) =>
      _draftIntents[mobileSessionId];

  /// Observes authoritative [SessionScope] updates (create, resume, transition).
  void setScopeListener(
    void Function(String mobileSessionId, SessionScope scope)? listener,
  ) {
    _scopeListener = listener;
  }

  static String _normalizePathForCompare(String value) {
    var trimmed = value.trim();
    while (trimmed.length > 1 && trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  void _validateBindingAgainstIntent(
    String mobileSessionId, {
    required SessionScope? scope,
    required Map<String, dynamic>? info,
    String? requestedWorkingDirectory,
  }) {
    final intent = _draftIntents[mobileSessionId];
    final expectedWd =
        (requestedWorkingDirectory?.trim().isNotEmpty == true
            ? requestedWorkingDirectory!.trim()
            : intent?.workingDirectory?.trim()) ??
        '';
    final expectedProjectId = intent?.projectId?.trim() ?? '';
    final expectsProject =
        (intent?.isProject ?? false) || expectedWd.isNotEmpty;
    if (!expectsProject) return;

    final infoCwd = info?['cwd']?.toString().trim() ?? '';
    final infoProject = info?['project'];
    final infoProjectId = infoProject is Map
        ? infoProject['id']?.toString().trim() ?? ''
        : '';

    if (scope != null) {
      if (intent?.isProject == true && !scope.isProject) {
        throw SessionScopeMismatchException(
          message:
              'Gateway bound session as ${scope.mode} instead of project scope.',
          expectedProjectId: expectedProjectId.isEmpty
              ? null
              : expectedProjectId,
          expectedWorkingDirectory: expectedWd.isEmpty ? null : expectedWd,
          actualProjectId: scope.projectId,
          actualWorkingDirectory: infoCwd.isEmpty ? null : infoCwd,
          actualScope: scope,
        );
      }
      if (expectedProjectId.isNotEmpty &&
          scope.projectId != null &&
          scope.projectId != expectedProjectId) {
        throw SessionScopeMismatchException(
          message:
              'Gateway bound project ${scope.projectId} instead of $expectedProjectId.',
          expectedProjectId: expectedProjectId,
          expectedWorkingDirectory: expectedWd.isEmpty ? null : expectedWd,
          actualProjectId: scope.projectId,
          actualWorkingDirectory: infoCwd.isEmpty ? null : infoCwd,
          actualScope: scope,
        );
      }
      if (expectedWd.isNotEmpty && scope.allowedRoots.isNotEmpty) {
        final normExpected = _normalizePathForCompare(expectedWd);
        final matchesRoot = scope.allowedRoots.any(
          (root) => _normalizePathForCompare(root) == normExpected,
        );
        if (!matchesRoot) {
          throw SessionScopeMismatchException(
            message:
                'Gateway bound roots ${scope.allowedRoots} instead of $expectedWd.',
            expectedProjectId: expectedProjectId.isEmpty
                ? null
                : expectedProjectId,
            expectedWorkingDirectory: expectedWd,
            actualProjectId: scope.projectId,
            actualWorkingDirectory: infoCwd.isEmpty ? null : infoCwd,
            actualScope: scope,
          );
        }
      }
      return;
    }

    if (expectedProjectId.isNotEmpty &&
        infoProjectId.isNotEmpty &&
        infoProjectId != expectedProjectId) {
      throw SessionScopeMismatchException(
        message:
            'Gateway bound project $infoProjectId instead of $expectedProjectId.',
        expectedProjectId: expectedProjectId,
        expectedWorkingDirectory: expectedWd.isEmpty ? null : expectedWd,
        actualProjectId: infoProjectId,
        actualWorkingDirectory: infoCwd.isEmpty ? null : infoCwd,
      );
    }
    if (expectedWd.isNotEmpty &&
        infoCwd.isNotEmpty &&
        _normalizePathForCompare(infoCwd) !=
            _normalizePathForCompare(expectedWd)) {
      throw SessionScopeMismatchException(
        message: 'Gateway bound cwd $infoCwd instead of $expectedWd.',
        expectedProjectId: expectedProjectId.isEmpty ? null : expectedProjectId,
        expectedWorkingDirectory: expectedWd,
        actualProjectId: infoProjectId.isEmpty ? null : infoProjectId,
        actualWorkingDirectory: infoCwd,
      );
    }
  }

  /// Binds [mobileSessionId] on the shared socket. With [createIfMissing]
  /// false the chat must already exist on the gateway: a chat the gateway
  /// does not know throws [_NoLegacyBinding] instead of `session.create`.
  Future<_DesktopGatewaySession> _connect(
    String mobileSessionId, {
    String? workingDirectory,
    bool createIfMissing = true,
  }) async {
    final requestedWorkingDirectory = workingDirectory?.trim();
    if (requestedWorkingDirectory != null &&
        requestedWorkingDirectory.isNotEmpty) {
      _workingDirectories[mobileSessionId] = requestedWorkingDirectory;
    }
    final intent = _draftIntents[mobileSessionId];
    final effectiveWorkingDirectory =
        _workingDirectories[mobileSessionId] ??
        intent?.workingDirectory?.trim();
    final existing = _ws;
    if (existing != null && existing.isConnected) {
      final mappedSessionId = _gatewaySessionIds[mobileSessionId];
      if (mappedSessionId != null) {
        _validateBindingAgainstIntent(
          mobileSessionId,
          scope: _sessionScopes[mobileSessionId],
          info: _sessionInfos[mobileSessionId],
          requestedWorkingDirectory: requestedWorkingDirectory,
        );
        return _DesktopGatewaySession(existing, mappedSessionId);
      }
      final binding = await _resumeOrCreateSingle(
        existing,
        mobileSessionId,
        workingDirectory: effectiveWorkingDirectory,
        createIfMissing: createIfMissing,
      );
      _validateBindingAgainstIntent(
        mobileSessionId,
        scope: binding.scope ?? SessionScope.tryParse(binding.info?['scope']),
        info: binding.info,
        requestedWorkingDirectory: requestedWorkingDirectory,
      );
      _rememberBinding(mobileSessionId, binding, client: existing);
      return _DesktopGatewaySession(existing, binding.runtimeSessionId);
    }

    final client = await _ensureSocket();
    // The fresh socket's own rebind (_rebindStoredSessions) may already have
    // resumed this session while _ensureSocket waited: reuse it rather than
    // resuming a second time.
    final rebound = _gatewaySessionIds[mobileSessionId];
    if (rebound != null && identical(_ws, client) && client.isConnected) {
      _validateBindingAgainstIntent(
        mobileSessionId,
        scope: _sessionScopes[mobileSessionId],
        info: _sessionInfos[mobileSessionId],
        requestedWorkingDirectory: requestedWorkingDirectory,
      );
      return _DesktopGatewaySession(client, rebound);
    }
    final binding = await _resumeOrCreateSingle(
      client,
      mobileSessionId,
      workingDirectory: effectiveWorkingDirectory,
      createIfMissing: createIfMissing,
    );
    _validateBindingAgainstIntent(
      mobileSessionId,
      scope: binding.scope ?? SessionScope.tryParse(binding.info?['scope']),
      info: binding.info,
      requestedWorkingDirectory: requestedWorkingDirectory,
    );
    _rememberBinding(mobileSessionId, binding, client: client);
    return _DesktopGatewaySession(client, binding.runtimeSessionId);
  }

  /// Single-flight wrapper for `_resumeOrCreate`: two concurrent callers for
  /// the same mobile session must not each issue a `session.create` and leave
  /// one gateway session orphaned.
  Future<_DesktopGatewayBinding> _resumeOrCreateSingle(
    WsClient client,
    String mobileSessionId, {
    String? workingDirectory,
    bool createIfMissing = true,
  }) {
    final inFlight = _bindingInFlight[mobileSessionId];
    if (inFlight != null) return inFlight;
    if (!createIfMissing) {
      // Resume only. Not shared: a caller that may create must not inherit
      // this caller's refusal to.
      return _resumeOrCreate(
        client,
        mobileSessionId,
        workingDirectory: workingDirectory,
        createIfMissing: false,
      );
    }
    final future = _resumeOrCreate(
      client,
      mobileSessionId,
      workingDirectory: workingDirectory,
    );
    _bindingInFlight[mobileSessionId] = future;
    future.whenComplete(() {
      if (identical(_bindingInFlight[mobileSessionId], future)) {
        _bindingInFlight.remove(mobileSessionId);
      }
    }).ignore();
    return future;
  }

  /// Single-flight socket establishment shared by `_connect` and
  /// `_connectControl`. Without this, concurrent callers both pass the
  /// `isConnected` check, both mint tickets, and both build sockets: the
  /// last assignment wins and the loser's socket leaks with the async-event
  /// bridge attached.
  Future<WsClient> _ensureSocket() {
    final existing = _ws;
    if (existing != null && existing.isConnected) {
      // A socket that is open but has not yet been answered on its
      // client.capabilities must not open sessions: see _openSocket.
      return existing.waitForClientCapabilities().then((_) => existing);
    }
    final inFlight = _socketInFlight;
    if (inFlight != null) return inFlight;
    final future = _openSocket(existing);
    _socketInFlight = future;
    future.whenComplete(() {
      if (identical(_socketInFlight, future)) _socketInFlight = null;
    }).ignore();
    return future;
  }

  Future<WsClient> _openSocket(WsClient? existing) async {
    if (_closed) throw StateError('DesktopGatewayClient is closed.');
    _connectionListener?.call(
      existing == null
          ? DesktopConnectionState.connecting
          : DesktopConnectionState.reconnecting,
    );
    existing?.close();
    // The dead socket must not stay current while the new one waits in the
    // gate: _rebindStoredSessions treats any other current socket as a
    // replacement and stops.
    if (identical(_ws, existing)) _ws = null;
    _gatewaySessionIds.clear();
    _serverRequests.clear();
    _serverRequestClients.clear();
    _serverRequestMobileSessionIds.clear();
    _serverRequestEvents.clear();
    _serverClarifyRemaining.clear();
    _serverApprovalByMobileSession.clear();
    // A fresh socket means a possibly-replaced server: forget old
    // -32601 verdicts so an upgraded gateway's methods are re-discovered
    // instead of staying short-circuited until app restart. gateway.ready
    // on the new socket re-populates protocol/advertisement.
    _capabilities.reset();
    final WsClient client;
    try {
      client = await _openGatedSocket(
        configure: _installReconnectListener,
        owned: true,
      );
    } catch (_) {
      _connectionListener?.call(DesktopConnectionState.disconnected);
      rethrow;
    }
    try {
      if (_closed) {
        client.close();
        throw StateError('DesktopGatewayClient is closed.');
      }
      if (!client.isConnected) {
        // Dropped before _ws was assigned, so the drop listener could not
        // schedule this: the gate already counted the failure and spaces
        // the retry.
        _scheduleReconnect();
        throw JsonRpcError(
          'connect',
          'Connection closed before gateway.ready',
          reason: 'connection_closed',
        );
      }
      _ws = client;
      _closeSupersededSockets(client);
      // connect() returns when the socket opens; client.capabilities goes
      // out on gateway.ready. A session.resume sent before that builds an
      // agent without the surface and canvas tools for the whole session.
      await client.waitForClientCapabilities();
      if (_closed) throw StateError('DesktopGatewayClient is closed.');
      return client;
    } catch (_) {
      client.close();
      if (identical(_ws, client)) _ws = null;
      _connectionListener?.call(DesktopConnectionState.disconnected);
      rethrow;
    }
  }

  /// Mints a ticket and opens a socket through this gateway's shared
  /// [GatewayReconnectGate]: once the backoff earned by any owner's
  /// failures has passed. Returns a connected client. [configure] runs
  /// before connect, after the health watcher is installed. [owned] marks
  /// a socket for this client itself (see [_ownedSockets]); the
  /// coordinator's sockets are its own to close.
  Future<WsClient> _openGatedSocket({
    void Function(WsClient)? configure,
    bool owned = false,
  }) {
    return _gate.run(onWait: (release) => _releaseGateWait = release, (
      round,
    ) async {
      _releaseGateWait = null;
      if (_closed) throw StateError('DesktopGatewayClient is closed.');
      try {
        final ticket = await _dashboard.mintWebSocketTicket();
        if (_closed) throw StateError('DesktopGatewayClient is closed.');
        final client = WsClient(
          _baseUrl,
          ticket: ticket,
          profile: _gatewayProfile,
        );
        _socketRounds[client] = round;
        if (owned) _ownedSockets.add(client);
        _installAsyncEventBridge(client);
        _watchSocketHealth(client, round);
        configure?.call(client);
        await client.connect();
        if (_closed) {
          client.close();
          throw StateError('DesktopGatewayClient is closed.');
        }
        // Counted until it drops or closes (see _watchSocketHealth); the
        // gate closes the oldest past its live cap.
        if (client.isConnected) _gate.trackLive(client, client.close);
        return client;
      } catch (error) {
        if (!_closed) {
          if (_isRefusal(error)) {
            _gate.recordRefusal(round);
          } else {
            _gate.recordFailure(round);
          }
        }
        rethrow;
      }
    });
  }

  /// Reports [client]'s fate to the gate: a socket that stays up for
  /// `stableAfter` clears the backoff; one dropped sooner by the server or
  /// transport (not by its owner's close) is a failure, so a gateway that
  /// accepts and then drops sockets is retried ever more slowly instead of
  /// at the minimum delay after each brief open.
  void _watchSocketHealth(WsClient client, int round) {
    Timer? settling;
    final inherited = client.onConnectionChanged;
    client.onConnectionChanged = (connected) {
      if (connected) {
        settling?.cancel();
        settling = Timer(GatewayReconnectGate.stableAfter, () {
          settling = null;
          if (client.isConnected) _gate.recordSuccess();
        });
      } else {
        final young = settling != null;
        settling?.cancel();
        settling = null;
        _ownedSockets.remove(client);
        _gate.untrackLive(client);
        if (client.lastCloseCode == 1013) {
          // Accepted, then refused by the gateway's admission.
          _gate.recordRefusal(round);
        } else if (young && !client.closedByClient) {
          _gate.recordFailure(round);
        }
      }
      inherited?.call(connected);
    };
  }

  /// Closes every socket this client opened for itself except [current].
  /// A socket must never stay live once it is no longer the one in use: it
  /// would keep heartbeating, holding a gateway descriptor, with no owner.
  void _closeSupersededSockets(WsClient current) {
    for (final socket in _ownedSockets.toList(growable: false)) {
      if (identical(socket, current)) continue;
      _ownedSockets.remove(socket);
      socket.close();
    }
  }

  void _installReconnectListener(WsClient client) {
    final inheritedConnectionListener = client.onConnectionChanged;
    client.onConnectionChanged = (connected) {
      inheritedConnectionListener?.call(connected);
      if (connected) {
        // Fires inside connect() before _ws is assigned, so no identical()
        // guard is possible here. The single-flight in _ensureSocket keeps
        // loser sockets from being built concurrently. Backoff is not reset
        // here: a socket that opens and dies at once is still a failure
        // (see _watchSocketHealth).
        _reconnectTimer?.cancel();
        _reconnectTimer = null;
        // The drop cleared every runtime binding and the server forgot the
        // old socket's sessions. Re-bind each stored session on this
        // fresh socket immediately — a turn that completed detached during
        // the outage must be addressable (and its history refetchable)
        // without waiting for the next user action. Initial connects have
        // no stored ids, so this is a no-op there. Individual resume
        // failures are swallowed: a later explicit call retries the same
        // single-flight path.
        if (!_closed && _storedSessionIds.isNotEmpty) {
          unawaited(_rebindStoredSessions(client));
        }
        _connectionListener?.call(DesktopConnectionState.connected);
      } else if (identical(_ws, client)) {
        _gatewaySessionIds.clear();
        _connectionListener?.call(DesktopConnectionState.disconnected);
        // A socket that was once live and then dropped (phone sleep,
        // heartbeat timeout, gateway restart) must come back on its own:
        // the user is often not looking at the chat window when it dies,
        // and every later RPC would otherwise fail until app restart.
        // Stored session ids survive the drop, so the reopened socket
        // re-binds each session via session.resume on next use.
        _scheduleReconnect();
      }
    };
  }

  /// Reconnect loop, started when a previously-live socket drops. Runs
  /// independently of the UI: the socket is back before the user opens the
  /// chat again. Retries until success or client close; detached-turn
  /// recovery has no safe deadline after which a reply may be abandoned.
  /// The jitter spreads owners out after a restart; the capped exponential
  /// backoff comes from the shared gate that [_ensureSocket] waits on.
  void _scheduleReconnect() {
    if (_closed || _reconnectTimer != null) return;
    _reconnectTimer = Timer(GatewayReconnectGate.reconnectJitter(), () async {
      _reconnectTimer = null;
      if (_closed) return;
      _connectionListener?.call(DesktopConnectionState.reconnecting);
      try {
        await _ensureSocket();
      } catch (_) {
        if (!_closed) _scheduleReconnect();
      }
    });
  }

  /// Re-establish the runtime binding for every stored session on a fresh
  /// socket. Runs fire-and-forget from the connected callback so a reply
  /// that finished server-side during an outage is immediately addressable
  /// on the new socket; the UI's resync (ensureSession + history refetch)
  /// then single-flights with these resumes instead of racing them.
  Future<void> _rebindStoredSessions(WsClient client) async {
    // The connected callback fires inside WsClient.connect() before the
    // await returns, and before gateway.ready: wait for the socket to have
    // advertised its capabilities (which also hops off that frame), or the
    // resumed agents are built without the surface and canvas tools.
    await client.waitForClientCapabilities();
    // Snapshot: the map may mutate while resumes are in flight.
    final mobileIds = List<String>.from(_storedSessionIds.keys);
    for (final mobileId in mobileIds) {
      if (_closed || !client.isConnected) return;
      // _ws is null only while this client's own connect() is still
      // returning — that is this socket's own pending assignment, not a
      // replacement. A non-null different client means we were superseded.
      final current = _ws;
      if (current != null && !identical(current, client)) return;
      try {
        final binding = await _resumeOrCreateSingle(
          client,
          mobileId,
          workingDirectory: _workingDirectories[mobileId],
        );
        final after = _ws;
        if (_closed || (after != null && !identical(after, client))) return;
        _rememberBinding(mobileId, binding, client: client);
      } catch (_) {
        // Swallow: a later explicit action retries the same single-flight
        // resume path; a resume error must never escape the socket callback.
      }
    }
  }

  Future<_DesktopGatewayBinding> _resumeOrCreate(
    WsClient client,
    String mobileSessionId, {
    String? workingDirectory,
    bool createIfMissing = true,
  }) async {
    final intent = _draftIntents[mobileSessionId];
    final storedSessionId =
        _storedSessionIds[mobileSessionId] ??
        intent?.boundStoredSessionId ??
        mobileSessionId;
    try {
      final resumed = await client.resumeSessionDetails(storedSessionId);
      final resolvedStoredId = resumed.storedSessionId ?? storedSessionId;
      return _DesktopGatewayBinding(
        runtimeSessionId: resumed.runtimeSessionId,
        storedSessionId: resolvedStoredId,
        resumed: resumed,
        info: resumed.info,
        scope: resumed.scope,
      );
    } on JsonRpcError catch (error) {
      if (error.code != 4007 &&
          !error.message.toLowerCase().contains('session not found')) {
        rethrow;
      }
      if (!createIfMissing) throw const _NoLegacyBinding();
      final effectiveWd =
          (workingDirectory?.trim().isNotEmpty == true
              ? workingDirectory!.trim()
              : intent?.workingDirectory?.trim()) ??
          '';
      if (intent != null &&
          intent.isProject &&
          intent.enforceScopeContract &&
          _capabilities.gatewayReadySeen &&
          !_capabilities.supportsSessionScope) {
        throw const SessionScopeUnsupportedException(
          'This Hermes gateway does not support enforced project scope. '
          'Upgrade the gateway before starting a project chat.',
        );
      }
      final sendScopeFields = _capabilities.supportsSessionScope;
      // New mobile chats do not exist in Hermes yet. Stock Hermes rejects a
      // client-supplied `session_id` on session.create, so retain both gateway-
      // minted identities: runtime for this socket and stored for reconnect.
      final created = await client.createSession(
        workingDirectory: effectiveWd.isNotEmpty ? effectiveWd : null,
        projectId: sendScopeFields ? intent?.projectId : null,
        scopeMode: sendScopeFields ? intent?.mode : null,
        creationMode: sendScopeFields ? intent?.mode : null,
        cwdExplicit:
            sendScopeFields &&
                (intent?.isProject == true || effectiveWd.isNotEmpty)
            ? true
            : null,
        idempotencyKey: sendScopeFields ? intent?.idempotencyKey : null,
      );
      return _DesktopGatewayBinding(
        runtimeSessionId: created.runtimeSessionId,
        storedSessionId: created.storedSessionId,
        info: created.info,
        scope: created.scope,
      );
    }
  }

  void _rememberBinding(
    String mobileSessionId,
    _DesktopGatewayBinding binding, {
    required WsClient client,
  }) {
    final bindingChanged =
        _gatewaySessionIds[mobileSessionId] != binding.runtimeSessionId ||
        _storedSessionIds[mobileSessionId] != binding.storedSessionId;
    _gatewaySessionIds[mobileSessionId] = binding.runtimeSessionId;
    _storedSessionIds[mobileSessionId] = binding.storedSessionId;
    if (binding.info != null) {
      _sessionInfos[mobileSessionId] = Map<String, dynamic>.from(binding.info!);
    }
    final acknowledgedScope =
        binding.scope ?? SessionScope.tryParse(binding.info?['scope']);
    if (acknowledgedScope != null) {
      _sessionScopes[mobileSessionId] = acknowledgedScope;
      final existingIntent = _draftIntents[mobileSessionId];
      if (existingIntent != null) {
        _draftIntents[mobileSessionId] = existingIntent.copyWith(
          boundStoredSessionId: binding.storedSessionId,
          acknowledgedRevision: acknowledgedScope.revision,
        );
      }
      _scopeListener?.call(mobileSessionId, acknowledgedScope);
    }
    // Learn the thread capabilities before the bound listener runs: it is
    // what seeds the roster and re-applies coordinator mode.
    _capabilities.ingestSessionInfo(binding.info);
    // The bind's own snapshot replaces any earlier sample, even with none.
    _contextWindows.bind(
      mobileSessionId,
      runtimeSessionId: binding.runtimeSessionId,
      connection: client,
      info: binding.info,
    );
    if (bindingChanged) {
      _sessionBoundListener?.call(mobileSessionId, binding.storedSessionId);
    }
    final resumed = binding.resumed;
    if (resumed != null && resumed.openRequests.isNotEmpty) {
      // The resume payload carries unanswered server→client requests. Deliver
      // only after the runtime sid is mapped back to this mobile chat.
      _ws?.deliverOpenRequests(resumed.openRequests);
    }
    final pendingConnection = resumed?.pendingConnection;
    if (pendingConnection != null) {
      _deliverPendingConnection(
        mobileSessionId,
        binding.runtimeSessionId,
        pendingConnection,
      );
    }
    final inflight = resumed?.inflight;
    final error = inflight?['error']?.toString().trim() ?? '';
    final status = (inflight?['status'] ?? resumed?.status)
        ?.toString()
        .trim()
        .toLowerCase();
    const terminalFailures = {
      'error',
      'failed',
      'interrupted',
      'cancelled',
      'canceled',
    };
    if (resumed != null &&
        resumed.running == true &&
        error.isEmpty &&
        !terminalFailures.contains(status)) {
      // The session is mid-turn: a turn this process may not have started
      // (the app was restarted, or another client submitted it).
      _runningTurnListener?.call(
        mobileSessionId,
        inflight?['assistant']?.toString() ?? '',
      );
    }
    if (resumed != null &&
        (error.isNotEmpty || terminalFailures.contains(status))) {
      if (binding.resumeStateDelivered) return;
      binding.resumeStateDelivered = true;
      // Deliver after the binding maps are authoritative. The UI may already
      // have begun a history fetch from the connected callback; its recovery
      // generation makes that fetch harmless once this failure clears it.
      scheduleMicrotask(() {
        _asyncEventListener?.call(
          mobileSessionId,
          StreamEvent(
            type: 'turn.error',
            data: {
              'session_id': binding.runtimeSessionId,
              'message': error.isNotEmpty ? error : 'Detached turn $status',
              if (status != null && status.isNotEmpty) 'status': status,
            },
            isComplete: true,
            sessionId: binding.runtimeSessionId,
          ),
        );
      });
    }
  }

  /// The gateway's stored session key bound to a mobile session id, when a
  /// binding exists. Stored keys address rows in the session DB (move,
  /// resume); mobile ids do not survive into gateway-side lookups.
  String? storedSessionKeyFor(String mobileSessionId) =>
      _storedSessionIds[mobileSessionId];

  /// True when [error] says the runtime session id the gateway was handed no
  /// longer exists — the detached/orphan-reap or eviction signature. The
  /// gateway's own rejection text tells the client to resume the STORED id
  /// (`_sess_nowait`, 4001), so this is a recoverable stale-binding, not a
  /// hard failure.
  static bool _isStaleRuntimeSession(JsonRpcError error) {
    if (error.code == 4001) return true;
    final message = error.message.toLowerCase();
    return message.contains('session not found') ||
        message.contains('not in memory');
  }

  /// Runs a session-scoped gateway call with one automatic recovery from a
  /// stale runtime binding.
  ///
  /// The gateway orphan-reaps detached runtimes and LRU-evicts idle ones, so
  /// a cached runtime sid can name a session the server no longer holds even
  /// while the stored row lives on. Every session-scoped RPC then fails with
  /// 4001 "session not found" and the UI shows a dropped chat. Recovery is
  /// exactly what the gateway's rejection asks for: drop the stale runtime
  /// mapping, `session.resume` the stored key on the live socket, and retry
  /// the call once with the fresh runtime sid. A second stale failure is a
  /// real one (stored row gone too) and propagates.
  Future<T> _callSessionScoped<T>(
    String mobileSessionId,
    Future<T> Function(_DesktopGatewaySession session) call, {
    bool createIfMissing = true,
  }) async {
    final session = await _connect(
      mobileSessionId,
      createIfMissing: createIfMissing,
    );
    try {
      return await call(session);
    } on JsonRpcError catch (error) {
      if (!_isStaleRuntimeSession(error)) rethrow;
      final client = _ws;
      if (client == null ||
          !client.isConnected ||
          !_rememberedRuntimeIsStale(mobileSessionId, session.sessionId)) {
        rethrow;
      }
      _gatewaySessionIds.remove(mobileSessionId);
      final binding = await _resumeOrCreateSingle(
        client,
        mobileSessionId,
        workingDirectory: _workingDirectories[mobileSessionId],
        createIfMissing: createIfMissing,
      );
      _rememberBinding(mobileSessionId, binding, client: client);
      return call(_DesktopGatewaySession(client, binding.runtimeSessionId));
    }
  }

  /// Guard against retrying a call whose sid was not the one we cached: if
  /// some other path already re-bound the session while the call was in
  /// flight, the error came from a different generation and a blind retry
  /// could double-execute against the new binding.
  bool _rememberedRuntimeIsStale(
    String mobileSessionId,
    String usedRuntimeId,
  ) => _gatewaySessionIds[mobileSessionId] == usedRuntimeId;

  Future<void> ensureSession(
    String sessionId, {
    String? workingDirectory,
  }) async {
    await _connect(sessionId, workingDirectory: workingDirectory);
  }

  /// The dashboard client backing this gateway's auth/ticket flow.
  ///
  /// Exposed so collaborators (e.g. the Projects folder provisioner) can
  /// reuse this connection's cached auth and single-flight login instead of
  /// standing up a second unauthenticated HTTP client.
  DashboardClient get dashboard => _dashboard;

  /// Server-owned Hermes Projects for this gateway.
  ///
  /// Projects are connection-scoped, not session-scoped, so this opens the
  /// shared socket without resuming or creating any chat session. An older
  /// gateway without `projects.*` surfaces a [ProjectsUnsupportedException]
  /// instead of an error state, so callers can fall back to local grouping.
  ProjectsGatewayClient get projects {
    return _projects ??= ProjectsGatewayClient((method, params) async {
      final client = await _connectControl();
      return client.send(method, params);
    }, capabilities: _capabilities);
  }

  /// The project board's read-only reads (hmy-cc3m), on the shared socket.
  ProjectBoardClient get projectBoard {
    return _projectBoard ??= ProjectBoardClient((method, params) async {
      final client = await _connectControl();
      return client.send(method, params);
    }, capabilities: _capabilities);
  }

  ProjectBoardClient? _projectBoard;

  /// Settings › Keys (openspec keys-settings), on the shared socket.
  GatewayKeysClient get keys {
    return _keys ??= GatewayKeysClient((method, params) async {
      final client = await _connectControl();
      return client.send(method, params);
    });
  }

  GatewayKeysClient? _keys;

  /// What this gateway advertises or has been proven to support.
  ///
  /// Populated from `gateway.ready` on every connect and refined by the
  /// outcome of real calls, so a feature can degrade politely on an older
  /// gateway instead of failing.
  CapabilityRegistry get capabilities => _capabilities;

  /// Opens (or reuses) the gateway socket without binding it to a session.
  Future<WsClient> _connectControl() => _ensureSocket();

  /// Creates the source-only recovery-v2 registry without changing any legacy
  /// session, submit, interrupt, or event route in this client.
  GatewayTurnCoordinatorRegistry enableTurnRecoveryCoordinator({
    GatewayTurnJournal? journal,
  }) {
    return _turnCoordinatorRegistry ??=
        GatewayTurnCoordinatorRegistry(
            connectionId: _connectionId,
            endpointDigest: _endpointDigest(_baseUrl),
            journal: journal ?? GatewayTurnJournal(),
            // Through the shared gate like every other socket, so the
            // coordinator cannot bypass the backoff. The client comes back
            // connected; the coordinator's own connect() is then a no-op.
            freshSocketFactory: _openGatedSocket,
            onFreshSocketRejected: (client) {
              final round = _socketRounds[client];
              if (round != null) _gate.recordFailure(round);
            },
          )
          ..onRuntimeBound = (localSessionId, runtimeSessionId) {
            _gatewaySessionIds[localSessionId] = runtimeSessionId;
          };
  }

  void setConnectionListener(DesktopConnectionCallback? listener) {
    _connectionListener = listener;
  }

  /// Told each time a session is resumed while a turn is running in it, with
  /// the text that turn has written so far.
  void setRunningTurnListener(DesktopRunningTurnCallback? listener) {
    _runningTurnListener = listener;
  }

  /// Observes each authoritative legacy session binding.
  ///
  /// A stock gateway can create the durable session lazily during the first
  /// attachment or prompt call, so consumers must not rely on an eager
  /// [ensureSession] having already exposed the stored identity.
  void setSessionBoundListener(GatewayTurnSessionBoundCallback? listener) {
    _sessionBoundListener = listener;
  }

  Future<RemoteFileAttachment> attachFile({
    required String sessionId,
    required String name,
    required String dataUrl,
  }) async {
    return _callSessionScoped(sessionId, (gateway) {
      final scope = _capabilities.supportsSessionScope
          ? _sessionScopes[sessionId]
          : null;
      return gateway.client.attachFile(
        sessionId: gateway.sessionId,
        name: name,
        dataUrl: dataUrl,
        expectedScopeRevision: scope?.revision,
        expectedProjectId: scope?.isProject == true ? scope?.projectId : null,
        expectedScopeMode: scope?.mode,
      );
    });
  }

  Future<void> submitPrompt({
    required String sessionId,
    required String text,
    required StreamCallback onEvent,
    required void Function() onSent,
    Map<String, dynamic>? surfaceContext,
    List<String> mcpAppSurfaceIds = const [],
    String? clientSendId,
  }) async {
    await _callSessionScoped(sessionId, (gateway) {
      final scope = _capabilities.supportsSessionScope
          ? _sessionScopes[sessionId]
          : null;
      return gateway.client.submitPrompt(
        text,
        sessionId: gateway.sessionId,
        onEvent: onEvent,
        onSent: onSent,
        // Only to a gateway that said it takes one: any other refuses the
        // unknown param, and the message with it.
        // A mock's comments ride the same param on a gateway with
        // `ui.mock` (hermes-agent docs/ui-surfaces.md M9), with the frame
        // each was made on only where the gateway takes it (design MS8b).
        surfaceContext:
            _capabilities.uiCanvasSelection ||
                (_capabilities.uiMock && surfaceContext?['comments'] != null)
            ? (_capabilities.uiMockCommentFrame
                  ? surfaceContext
                  : mockContextWithoutFrames(surfaceContext))
            : null,
        // The MCP App views on screen (contract §14a): only to a gateway
        // that hosts them, which takes the param.
        mcpAppContext: _capabilities.uiMcpApps && mcpAppSurfaceIds.isNotEmpty
            ? {
                'surface_ids': mcpAppSurfaceIds
                    .take(McpAppRpc.maxContextSurfaces)
                    .toList(),
              }
            : null,
        clientSendId: _capabilities.promptClientSendId ? clientSendId : null,
        expectedScopeRevision: scope?.revision,
        expectedProjectId: scope?.isProject == true ? scope?.projectId : null,
        expectedScopeMode: scope?.mode,
      );
    });
  }

  /// Receives durable session-scoped events plus terminal turn frames.
  ///
  /// Terminal frames are also delivered through [submitPrompt] while its
  /// listener is attached. The async path is required after socket close,
  /// when a detached turn can settle on the resumed session; ChatScreen
  /// ignores the duplicate unless legacy reattach recovery is pending.
  void setAsyncEventListener(
    DesktopAsyncEventCallback? listener, {
    DesktopAsyncEventSessionPredicate? acceptsSession,
  }) {
    _asyncEventListener = listener;
    _asyncEventAcceptsSession = listener == null ? null : acceptsSession;
    // A chat just attached: present any server requests that arrived while no
    // listener was bound (or were queued behind another session's approval).
    if (listener != null) {
      for (final requestId in _undeliveredServerRequests.toList()) {
        _deliverUndelivered(requestId);
      }
    }
  }

  void _installAsyncEventBridge(WsClient client) {
    // Every socket greets us with gateway.ready; that greeting is where the
    // capability registry learns what this Hermes instance offers.
    _capabilities.bindTo(client);
    _serverRequestClientOrdinals.putIfAbsent(
      client,
      () => _nextServerRequestClientOrdinal++,
    );
    client.onServerRequest = (request) => _handleServerRequest(client, request);
    client.onConnectionClosed = () {
      _contextWindows.connectionLost(client);
      _forgetServerRequestsFrom(client);
    };
    client.onStreamEvent = (event) {
      // Remaining context rides session.usage and terminal frames, own turn
      // or not; the tracker keeps only this socket's bound sessions.
      _contextWindows.observe(client, event);
      if (event.type == ThreadEventType.sessionInfo) {
        // session.info carries the thread and coordinator capability keys.
        // It only feeds the registry; panes listen to that, not the event.
        _capabilities.ingestSessionInfo(event.data);
        // It also names the chat's Project / authoritative scope after an
        // authorized switch or sidebar move.
        final gatewaySessionId = event.data['session_id']?.toString() ?? '';
        if (gatewaySessionId.isNotEmpty) {
          final mobileSessionId = _mobileSessionIdFor(gatewaySessionId);
          if (mobileSessionId != null) {
            _sessionInfos[mobileSessionId] = Map<String, dynamic>.from(
              event.data,
            );
            final cwd = event.data['cwd']?.toString().trim() ?? '';
            if (cwd.isNotEmpty) {
              _workingDirectories[mobileSessionId] = cwd;
            }
            final parsedScope = SessionScope.tryParse(event.data['scope']);
            if (parsedScope != null) {
              _sessionScopes[mobileSessionId] = parsedScope;
              final existingIntent = _draftIntents[mobileSessionId];
              if (existingIntent != null &&
                  parsedScope.revision >
                      (existingIntent.acknowledgedRevision ?? 0)) {
                _draftIntents[mobileSessionId] = SessionScopeDraftIntent(
                  mode: parsedScope.mode,
                  projectId: parsedScope.projectId,
                  projectName: parsedScope.projectName,
                  workingDirectory: parsedScope.allowedRoots.isNotEmpty
                      ? parsedScope.allowedRoots.first
                      : (cwd.isNotEmpty ? cwd : null),
                  idempotencyKey: existingIntent.idempotencyKey,
                  enforceScopeContract: existingIntent.enforceScopeContract,
                  boundStoredSessionId:
                      _storedSessionIds[mobileSessionId] ??
                      existingIntent.boundStoredSessionId,
                  acknowledgedRevision: parsedScope.revision,
                );
              }
              _scopeListener?.call(mobileSessionId, parsedScope);
            }
            if (event.data.containsKey('project') ||
                event.data.containsKey('scope')) {
              _asyncEventListener?.call(mobileSessionId, event);
            }
          }
        }
        return;
      }
      // A ui.surface.* type this build does not know still reaches the chat,
      // which repairs the surface with a read.
      if (!_asyncEventTypes.contains(event.type) &&
          GatewayTurnStatus.compactionPhase(event.type, event.data) == null &&
          !SurfaceEventType.isSurfaceEvent(event.type)) {
        return;
      }
      var deliveredEvent = event;
      if (event.type == 'request.cancel') {
        final wireRequestId = event.data['id']?.toString() ?? '';
        final requestId = _findServerRequestKey(client, wireRequestId);
        if (requestId != null) {
          // The gateway ended it (answered, expired, withdrawn).
          final gatewayId = _approvalGatewayId(requestId);
          if (gatewayId != null) {
            pendingApprovalInbox.remove(_connectionId, gatewayId);
          }
          _forgetServerRequest(requestId);
          deliveredEvent = StreamEvent(
            type: event.type,
            data: {...event.data, 'id': requestId},
            sessionId: event.sessionId,
          );
        }
      }
      if (event.type == 'sessions.changed' ||
          event.type == 'projects.changed') {
        // Session-less and global: every bound chat re-reads its own title
        // (sessions.changed) or Project (projects.changed).
        for (final mobile in _gatewaySessionIds.keys.toList()) {
          _asyncEventListener?.call(mobile, deliveredEvent);
        }
        return;
      }
      final mobileSessionId = _mobileSessionIdFor(
        event.data['session_id']?.toString(),
      );
      if (mobileSessionId == null) return;
      if (event.type == 'connection.request' ||
          event.type == 'connection.update') {
        if (!_noteConnectionOperationFrame(client, mobileSessionId, event)) {
          return;
        }
      }
      _asyncEventListener?.call(mobileSessionId, deliveredEvent);
    };
  }

  /// Records a session-owned connection frame; false for account-owned
  /// updates (the Connectors page's, not a chat's) and malformed frames.
  bool _noteConnectionOperationFrame(
    WsClient client,
    String mobileSessionId,
    StreamEvent event,
  ) {
    final owner = event.data['owner'];
    if (owner is Map && owner['type'] != null && owner['type'] != 'session') {
      return false;
    }
    final opId = event.data['op_id']?.toString().trim() ?? '';
    if (opId.isEmpty) return false;
    final previous = _connectionOperationEvents[mobileSessionId];
    final previousOp = previous?.data['op_id']?.toString();
    final previousSeq = previous?.data['seq'];
    final seq = event.data['seq'];
    // Keep only the newest frame per session; an older one would restore a
    // card in a state the operation already left.
    if (previousOp != opId ||
        previousSeq is! num ||
        (seq is num && seq > previousSeq)) {
      if (previousOp != null && previousOp != opId) {
        _connectionOperationClients.remove(previousOp);
      }
      _connectionOperationEvents[mobileSessionId] = event;
    }
    _connectionOperationClients[opId] = client;
    if (event.data['settled'] == true) {
      _connectionOperationClients.remove(opId);
      if (_connectionOperationEvents[mobileSessionId]?.data['op_id'] == opId) {
        _connectionOperationEvents.remove(mobileSessionId);
      }
    }
    return true;
  }

  /// Delivers a resume snapshot's open connection operation
  /// (`pending_connection`) as a `connection.request`, so a chat that
  /// missed the event while disconnected restores the card with the
  /// server's deadline.
  void _deliverPendingConnection(
    String mobileSessionId,
    String runtimeSessionId,
    Map<String, dynamic> pending,
  ) {
    final client = _ws;
    if (client == null) return;
    final event = StreamEvent(
      type: 'connection.request',
      data: {...pending, 'session_id': runtimeSessionId, 'restored': true},
      sessionId: runtimeSessionId,
    );
    if (!_noteConnectionOperationFrame(client, mobileSessionId, event)) return;
    final listener = _asyncEventListener;
    final accepts = _asyncEventAcceptsSession;
    if (listener != null && (accepts == null || accepts(mobileSessionId))) {
      listener(mobileSessionId, event);
    }
  }

  /// Whether a connection operation with [opId] arrived on this client.
  bool ownsConnectionOperation(String opId) =>
      _connectionOperationClients.containsKey(opId);

  /// Answers one open connection operation (`connection.respond`).
  ///
  /// Sends exactly the user's [result] (per-row `approved` / `skipped`, or
  /// Continue), with the operation's own id and owning runtime session, on
  /// the socket the operation arrived on. Never retries an answer: a refusal
  /// surfaces as [GatewayConnectionRespondError] for the card to show.
  Future<bool> respondToConnection({
    required String sessionId,
    required String opId,
    required Map<String, dynamic> result,
    String? gatewaySessionId,
  }) async {
    // The operation's own session wins: it is the one the gateway opened
    // the operation on. The chat's binding is the fallback.
    final runtimeSessionId = (gatewaySessionId?.isNotEmpty ?? false)
        ? gatewaySessionId!
        : _gatewaySessionIds[sessionId] ?? '';
    if (runtimeSessionId.isEmpty) {
      throw const GatewayConnectionRespondError(
        message: 'This chat is not attached to the gateway session.',
      );
    }
    final owner = _connectionOperationClients[opId];
    final client = owner != null && owner.isConnected ? owner : _ws;
    if (client == null || !client.isConnected) {
      throw const GatewayConnectionRespondError(
        message: 'The Desktop gateway is not connected.',
      );
    }
    final response = await client.send('connection.respond', {
      'op_id': opId,
      'owner': {'type': 'session', 'session_id': runtimeSessionId},
      'result': result,
    });
    final error = response['error'];
    if (error is Map) {
      final data = error['data'];
      final code = error['code'];
      if (code == 4004) _connectionOperationClients.remove(opId);
      throw GatewayConnectionRespondError(
        code: code is int ? code : null,
        reason: data is Map ? data['reason']?.toString() : null,
        message: error['message']?.toString() ?? 'The gateway refused.',
      );
    }
    final payload = response['result'];
    return payload is Map && payload['settled'] == true;
  }

  String _serverRequestKey(WsClient client, String wireRequestId) =>
      '$_serverRequestNamespace.${_serverRequestClientOrdinals[client]}:'
      '$wireRequestId';

  String? _findServerRequestKey(WsClient client, String wireRequestId) {
    for (final entry in _serverRequestClients.entries) {
      if (identical(entry.value, client) &&
          _serverRequests[entry.key]?.id == wireRequestId) {
        return entry.key;
      }
    }
    return null;
  }

  String? _mobileSessionIdFor(String? gatewaySessionId) {
    if (gatewaySessionId != null && gatewaySessionId.isNotEmpty) {
      for (final entry in _gatewaySessionIds.entries) {
        if (entry.value == gatewaySessionId) return entry.key;
      }
    } else if (_gatewaySessionIds.length == 1) {
      return _gatewaySessionIds.keys.single;
    }
    return null;
  }

  bool _handleServerRequest(WsClient client, GatewayServerRequest request) {
    const supported = {
      'clarify',
      'approval',
      'sudo',
      'secret',
      'agent_credential',
      'scope_decision',
    };
    if (!supported.contains(request.method)) return false;

    final gatewaySessionId = request.params['session_id']?.toString();
    final mobileSessionId = _mobileSessionIdFor(gatewaySessionId);
    final requestId = _serverRequestKey(client, request.id);

    // Register every supported request even when no chat can present it right
    // now (watched/unmapped session, no listener attached, listener bound to
    // another session, or a second approval behind the active one). Returning
    // false here answers -32601, which makes the gateway withdraw the prompt
    // and the turn halts with no final message; a registered request instead
    // stays pending and is delivered when a listener attaches or the blocking
    // approval settles.
    _serverRequests[requestId] = request;
    _serverRequestClients[requestId] = client;
    _serverRequestMobileSessionIds[requestId] =
        mobileSessionId ?? gatewaySessionId ?? '';
    _serverRequestGatewaySessionIds[requestId] = gatewaySessionId ?? '';

    final data = Map<String, dynamic>.from(request.params);
    data['server_request_id'] = requestId;

    if (request.method == 'clarify') {
      data['request_id'] = requestId;
      final questions = data['questions'];
      final lockedAnswers = data['answers'];
      final lockedQuestionIds = lockedAnswers is Map
          ? lockedAnswers.keys.map((key) => key.toString()).toSet()
          : const <String>{};
      final qids = <String>{};
      final remainingQuestions = <dynamic>[];
      if (questions is List) {
        for (final raw in questions) {
          if (raw is! Map) continue;
          final qid = raw['qid']?.toString().trim() ?? '';
          if (qid.isEmpty || lockedQuestionIds.contains(qid)) continue;
          qids.add(qid);
          remainingQuestions.add(raw);
        }
      }
      if (qids.isEmpty) {
        _forgetServerRequest(requestId);
        return false;
      }
      data['questions'] = remainingQuestions;
      _serverClarifyRemaining[requestId] = qids;
    } else if (request.method == 'scope_decision') {
      // Preserve the gateway's canonical `request_id` (e.g. `sd_...`) for
      // `scope.decision.respond` fallback while keeping `server_request_id`
      // for direct JSON-RPC peer response.
      final existingReqId = data['request_id']?.toString().trim() ?? '';
      if (existingReqId.isEmpty) {
        data['request_id'] = requestId;
      }
    } else if (request.method != 'approval') {
      // Legacy event models key sensitive prompts by `request_id`; for the
      // peer-to-peer protocol the JSON-RPC id is the response correlation.
      data['request_id'] = requestId;
    }

    final event = StreamEvent(
      type: '${request.method}.request',
      data: data,
      sessionId: gatewaySessionId,
    );
    _serverRequestEvents[requestId] = event;

    if (request.method == 'approval') {
      // App-wide inbox: points at the chat whose card answers this request.
      pendingApprovalInbox.upsert(
        connectionId: _connectionId,
        sessionId: mobileSessionId ?? '',
        request: GatewayApprovalRequest.fromEventData(data),
      );
      final sessionKey = _serverRequestMobileSessionIds[requestId]!;
      final previous = _serverApprovalByMobileSession[sessionKey];
      if (previous != null && previous != requestId) {
        // ChatScreen presents one approval route at a time. Queue this one
        // behind the active request instead of rejecting it — a -32601 here
        // would make the gateway withdraw the prompt and halt the turn.
        _undeliveredServerRequests.add(requestId);
        return true;
      }
      _serverApprovalByMobileSession[sessionKey] = requestId;
    }

    final listener = _asyncEventListener;
    final acceptsSession = _asyncEventAcceptsSession;
    if (mobileSessionId != null &&
        listener != null &&
        (acceptsSession == null || acceptsSession(mobileSessionId))) {
      listener.call(mobileSessionId, event);
    } else {
      _undeliveredServerRequests.add(requestId);
    }
    return true;
  }

  /// Delivers a registered-but-undelivered request if a listener can now
  /// present it. Re-resolves the mobile session id, since the mapping may
  /// have appeared after the request arrived (e.g. the chat was opened).
  void _deliverUndelivered(String requestId) {
    final listener = _asyncEventListener;
    final event = _serverRequestEvents[requestId];
    if (listener == null || event == null) return;
    final gatewaySessionId = _serverRequestGatewaySessionIds[requestId] ?? '';
    final resolved = _mobileSessionIdFor(
      gatewaySessionId.isEmpty ? null : gatewaySessionId,
    );
    final mobileSessionId =
        resolved ?? _serverRequestMobileSessionIds[requestId] ?? '';
    final acceptsSession = _asyncEventAcceptsSession;
    if (mobileSessionId.isEmpty) return;
    if (acceptsSession != null && !acceptsSession(mobileSessionId)) return;
    if (resolved != null) _serverRequestMobileSessionIds[requestId] = resolved;
    _undeliveredServerRequests.remove(requestId);
    if (_serverRequests[requestId]?.method == 'approval') {
      _serverApprovalByMobileSession.putIfAbsent(
        mobileSessionId,
        () => requestId,
      );
    }
    listener.call(mobileSessionId, event);
  }

  void _forgetServerRequest(String requestId) {
    final sessionKey = _serverRequestMobileSessionIds[requestId];
    // If the settled request was the session's active approval, promote the
    // next queued approval for that session (if any) and deliver it.
    final promoteFor =
        sessionKey != null &&
            _serverApprovalByMobileSession[sessionKey] == requestId
        ? sessionKey
        : null;
    _serverRequests.remove(requestId);
    _serverRequestClients.remove(requestId);
    _serverRequestMobileSessionIds.remove(requestId);
    _serverRequestGatewaySessionIds.remove(requestId);
    _serverRequestEvents.remove(requestId);
    _serverClarifyRemaining.remove(requestId);
    _undeliveredServerRequests.remove(requestId);
    _serverApprovalByMobileSession.removeWhere((_, id) => id == requestId);
    if (promoteFor != null) {
      final queued = _undeliveredServerRequests
          .where(
            (id) =>
                _serverRequests[id]?.method == 'approval' &&
                _serverRequestMobileSessionIds[id] == promoteFor,
          )
          .toList();
      if (queued.isNotEmpty) {
        final next = queued.first;
        _serverApprovalByMobileSession[promoteFor] = next;
        _deliverUndelivered(next);
      }
    }
  }

  /// The gateway's own approval id behind server request [requestId].
  String? _approvalGatewayId(String requestId) {
    final request = _serverRequests[requestId];
    if (request?.method != 'approval') return null;
    final id = request!.params['request_id']?.toString().trim() ?? '';
    return id.isEmpty ? null : id;
  }

  void _forgetServerRequestsFrom(WsClient client) {
    final requestIds = _serverRequestClients.entries
        .where((entry) => identical(entry.value, client))
        .map((entry) => entry.key)
        .toList(growable: false);
    // A dropped socket is not an answer: the gateway still holds these, and
    // the reconnect replays them under the same gateway ids.
    pendingApprovalInbox.markReconnecting(_connectionId, [
      for (final requestId in requestIds) ?_approvalGatewayId(requestId),
    ]);
    for (final requestId in requestIds) {
      final request = _serverRequests[requestId];
      final mobileSessionId = _serverRequestMobileSessionIds[requestId];
      _forgetServerRequest(requestId);
      if (request != null && mobileSessionId != null) {
        _asyncEventListener?.call(
          mobileSessionId,
          StreamEvent(
            type: 'request.cancel',
            data: {'id': requestId, 'method': request.method},
          ),
        );
      }
    }
    _serverRequestClientOrdinals.remove(client);
  }

  /// Replays unresolved requests when a replacement route mounts.
  void replayServerRequestsForSession(String mobileSessionId) {
    final listener = _asyncEventListener;
    if (listener == null) return;
    for (final entry in _serverRequestMobileSessionIds.entries.toList()) {
      if (entry.value != mobileSessionId) continue;
      if (_undeliveredServerRequests.contains(entry.key)) {
        // Held while no route was mounted; deliver via the guarded path.
        _deliverUndelivered(entry.key);
        continue;
      }
      final event = _serverRequestEvents[entry.key];
      if (event != null) listener(mobileSessionId, event);
    }
    // The open connection card, at its newest frame.
    final connection = _connectionOperationEvents[mobileSessionId];
    if (connection != null) listener(mobileSessionId, connection);
  }

  /// Holds requests whose mounted route went away instead of answering -32601:
  /// the gateway withdraws the prompt on -32601 and the turn halts with no
  /// final message. Held requests are re-delivered when a listener re-attaches
  /// (see [setAsyncEventListener] / [replayServerRequestsForSession]).
  void rejectServerRequestsForSession(String mobileSessionId) {
    final requestIds = _serverRequestMobileSessionIds.entries
        .where((entry) => entry.value == mobileSessionId)
        .map((entry) => entry.key)
        .toList(growable: false);
    for (final requestId in requestIds) {
      _undeliveredServerRequests.add(requestId);
      _serverApprovalByMobileSession.removeWhere((_, id) => id == requestId);
    }
  }

  /// Whether this client owns an unresolved peer-to-peer request.
  bool ownsServerRequest(String requestId, String method) =>
      _serverRequests[requestId]?.method == method;

  /// Whether this client owns the active approval for [sessionId].
  ///
  /// When [requestId] is supplied, both identities must match. This lets a
  /// queued UI callback prove the request was not answered by another route
  /// before it opens a stale approval dialog.
  bool ownsApprovalRequest(String sessionId, {String? requestId}) {
    final activeRequestId = _serverApprovalByMobileSession[sessionId];
    return activeRequestId != null &&
        (requestId == null || activeRequestId == requestId) &&
        _serverRequests[activeRequestId]?.method == 'approval';
  }

  /// Interrupts the active turn in the Desktop gateway runtime.
  Future<bool> interruptPrompt({required String sessionId}) async {
    final gatewaySessionId = _gatewaySessionIds[sessionId];
    final client = _ws;
    if (gatewaySessionId == null || client == null || !client.isConnected) {
      return false;
    }
    await client.interruptSession(gatewaySessionId);
    return true;
  }

  /// Resolves a blocking owner-only `scope_decision` prompt.
  ///
  /// Uses the direct peer JSON-RPC response when this client owns the open
  /// server request, else falls back to the `scope.decision.respond` RPC.
  Future<Map<String, dynamic>> respondToScopeDecision({
    required String requestId,
    required String decision,
    String? serverRequestId,
    String? sessionId,
    int? revision,
    String? chosenProjectId,
  }) async {
    final payload = <String, dynamic>{
      'request_id': requestId,
      'decision': decision,
      'revision': ?revision,
      if (chosenProjectId != null && chosenProjectId.trim().isNotEmpty)
        'chosen_project_id': chosenProjectId.trim(),
    };
    final effectiveServerReqId = serverRequestId ?? requestId;
    final serverRequest = _serverRequests[effectiveServerReqId];
    // A card restored from `session.resume` under the consent id itself is
    // not a JSON-RPC request the gateway awaits: a response frame to it is
    // dropped, so it answers through `scope.decision.respond` (hmy-4wjj).
    final restoredConsent = serverRequest?.id == requestId;
    if (restoredConsent) _forgetServerRequest(effectiveServerReqId);
    if (serverRequest?.method == 'scope_decision' && !restoredConsent) {
      if (!serverRequest!.respond(payload)) {
        throw StateError('The server request socket is no longer connected');
      }
      _forgetServerRequest(effectiveServerReqId);
      return {'ok': true, 'decision': decision, 'request_id': requestId};
    }
    final client = _connectedClient();
    final gatewaySessionId = sessionId != null
        ? _gatewaySessionIds[sessionId]
        : null;
    final response = await client.send('scope.decision.respond', {
      ...payload,
      if (gatewaySessionId != null && gatewaySessionId.isNotEmpty)
        'session_id': gatewaySessionId,
    });
    final error = response['error'];
    if (error != null) {
      throw error is Map
          ? JsonRpcError.fromGateway(
              'scope.decision.respond',
              error,
              fallbackMessage: 'Scope decision failed',
            )
          : JsonRpcError('scope.decision.respond', 'Scope decision failed');
    }
    final result = response['result'];
    final resultMap = result is Map
        ? Map<String, dynamic>.from(result)
        : <String, dynamic>{'ok': true};
    final updatedScope = SessionScope.tryParse(resultMap['scope']);
    if (updatedScope != null && sessionId != null) {
      _sessionScopes[sessionId] = updatedScope;
      _scopeListener?.call(sessionId, updatedScope);
    }
    return resultMap;
  }

  /// Resolves an approval against an exact peer request when available, or
  /// falls back to the legacy session-keyed approval method.
  Future<void> respondToApproval({
    required String sessionId,
    required String choice,
    String? serverRequestId,
  }) async {
    final effectiveRequestId =
        serverRequestId ?? _serverApprovalByMobileSession[sessionId];
    final serverRequest = effectiveRequestId == null
        ? null
        : _serverRequests[effectiveRequestId];
    if (serverRequest != null) {
      if (serverRequest.method == 'approval' &&
          serverRequest.params['card_only'] == true &&
          choice != 'once' &&
          choice != 'deny') {
        // Card-only requests take one exact decision; the gateway refuses
        // anything else and would keep waiting.
        throw StateError('This approval only accepts Approve once or Deny');
      }
      if (!serverRequest.respond({'choice': choice})) {
        throw StateError('The server request socket is no longer connected');
      }
      final gatewayId = _approvalGatewayId(effectiveRequestId!);
      if (gatewayId != null) {
        pendingApprovalInbox.remove(_connectionId, gatewayId);
      }
      _forgetServerRequest(effectiveRequestId);
      return;
    }
    if (serverRequestId != null) {
      throw StateError('The approval request is no longer active');
    }
    final gatewaySessionId = _gatewaySessionIds[sessionId];
    final client = _ws;
    if (gatewaySessionId == null || client == null || !client.isConnected) {
      throw StateError('The Desktop gateway session is no longer connected');
    }
    await client.respondToApproval(sessionId: gatewaySessionId, choice: choice);
  }

  Future<void> respondToSudo({
    required String requestId,
    required String password,
  }) async {
    final serverRequest = _serverRequests[requestId];
    if (serverRequest?.method == 'sudo') {
      if (!serverRequest!.respond({'value': password})) {
        throw StateError('The server request socket is no longer connected');
      }
      _forgetServerRequest(requestId);
      return;
    }
    final client = _connectedClient();
    await client.respondToSudo(requestId: requestId, password: password);
  }

  Future<void> respondToSecret({
    required String requestId,
    required String value,
  }) async {
    final serverRequest = _serverRequests[requestId];
    if (serverRequest?.method == 'secret') {
      if (!serverRequest!.respond({'value': value})) {
        throw StateError('The server request socket is no longer connected');
      }
      _forgetServerRequest(requestId);
      return;
    }
    final client = _connectedClient();
    await client.respondToSecret(requestId: requestId, value: value);
  }

  /// Answers an `agent_credential.request` server request with the stored
  /// SUDO password when this client owns the request, else via the fallback
  /// socket. The value is never logged here.
  Future<void> respondToAgentCredential({
    required String requestId,
    required String value,
  }) async {
    final serverRequest = _serverRequests[requestId];
    if (serverRequest?.method == 'agent_credential') {
      if (!serverRequest!.respond({'value': value})) {
        throw StateError('The server request socket is no longer connected');
      }
      _forgetServerRequest(requestId);
      return;
    }
    final client = _connectedClient();
    await client.respondToAgentCredential(requestId: requestId, value: value);
  }

  /// Refuses an `agent_credential.request` with no credential material.
  Future<void> refuseAgentCredential({required String requestId}) async {
    final serverRequest = _serverRequests[requestId];
    if (serverRequest?.method == 'agent_credential') {
      if (!serverRequest!.respond({'error': 'fetch_disabled'})) {
        throw StateError('The server request socket is no longer connected');
      }
      _forgetServerRequest(requestId);
      return;
    }
    final client = _connectedClient();
    await client.refuseAgentCredential(requestId: requestId);
  }

  Future<void> respondToClarify({
    required String requestId,
    required String answer,
    String? questionId,
  }) async {
    final serverRequest = _serverRequests[requestId];
    final client = serverRequest?.method == 'clarify'
        ? _serverRequestClients[requestId]
        : _ws;
    if (client == null || !client.isConnected) {
      throw StateError('The Desktop gateway session is no longer connected');
    }
    if (serverRequest?.method == 'clarify') {
      final qid = questionId?.trim() ?? '';
      if (qid.isEmpty) {
        throw ArgumentError('questionId is required for a clarify request');
      }
      // Current Hermes locks each batch answer through clarify.lock; the last
      // lock resolves the original server request on the backend.
      final result = await client.respondToClarify(
        requestId: serverRequest!.id,
        answer: answer,
        questionId: qid,
        lockAnswer: true,
      );
      final status = result['status']?.toString();
      final rawRemaining = result['remaining'];
      final remaining =
          rawRemaining is List
                ? rawRemaining.map((value) => value.toString()).toSet()
                : status == 'expired'
                ? <String>{}
                : (_serverClarifyRemaining[requestId] ?? <String>{})
            ..remove(qid);
      _serverClarifyRemaining[requestId] = remaining;
      if (remaining.isNotEmpty) {
        final replayEvent = _serverRequestEvents[requestId];
        final rawQuestions = replayEvent?.data['questions'];
        if (replayEvent != null && rawQuestions is List) {
          _serverRequestEvents[requestId] = StreamEvent(
            type: replayEvent.type,
            data: {
              ...replayEvent.data,
              'questions': rawQuestions
                  .where(
                    (raw) =>
                        raw is Map &&
                        remaining.contains(raw['qid']?.toString()),
                  )
                  .toList(growable: false),
            },
            sessionId: replayEvent.sessionId,
          );
        }
      }
      final mobileSessionId = _serverRequestMobileSessionIds[requestId];
      if (mobileSessionId != null) {
        _asyncEventListener?.call(
          mobileSessionId,
          StreamEvent(
            type: 'clarify.remaining',
            data: {'id': requestId, 'remaining': remaining.toList()},
          ),
        );
      }
      if (remaining.isEmpty) {
        _forgetServerRequest(requestId);
      }
      return;
    }
    await client.respondToClarify(
      requestId: requestId,
      answer: answer,
      questionId: questionId,
    );
  }

  WsClient _connectedClient() {
    final client = _ws;
    if (client == null || !client.isConnected) {
      throw StateError('The Desktop gateway session is no longer connected');
    }
    return client;
  }

  /// The profile-scoped catalog and default shown by Hermes Desktop.  Keeping
  /// these reads on the Dashboard endpoint means Android never guesses model
  /// names or providers from the OpenAI-compatible API.
  Future<Map<String, dynamic>> getModelInfo() => _dashboard.getModelInfo();

  Future<Map<String, dynamic>> getModelOptions() =>
      _dashboard.getModelOptions();

  Future<void> setSessionModel({
    required String sessionId,
    required String provider,
    required String model,
  }) async {
    await _callSessionScoped(
      sessionId,
      (gateway) => gateway.client.setSessionModel(
        sessionId: gateway.sessionId,
        provider: provider,
        model: model,
      ),
    );
    // Another model can have another window: drop a sample measured for
    // the old one until a frame reports the new one.
    _contextWindows.modelChanged(sessionId, model);
  }

  /// The chat's remaining-context sample from the gateway's `usage` view;
  /// null while none is valid. See [ContextWindowTracker].
  ValueListenable<ContextWindowSample?> contextWindowFor(
    String mobileSessionId,
  ) => _contextWindows.watch(mobileSessionId);

  /// Reads the effective reasoning effort of an already-bound gateway session.
  ///
  /// Never calls `session.create` (hmy-v0fk): opening the model picker on an
  /// unsent draft must not prematurely materialize an unbound gateway session.
  /// Returns `'medium'` (the profile default fallback) when no session exists yet.
  Future<String> getSessionReasoning(String sessionId) async {
    try {
      return await _callSessionScoped(
        sessionId,
        (gateway) => gateway.client.getSessionReasoning(gateway.sessionId),
        createIfMissing: false,
      );
    } on _NoLegacyBinding {
      return 'medium';
    }
  }

  Future<void> setSessionReasoning({
    required String sessionId,
    required String effort,
  }) async {
    await _callSessionScoped(
      sessionId,
      (gateway) => gateway.client.setSessionReasoning(
        sessionId: gateway.sessionId,
        effort: effort,
      ),
    );
  }

  Future<void> renameSession({
    required String sessionId,
    required String title,
  }) async {
    await _callSessionScoped(
      sessionId,
      (gateway) => gateway.client.setSessionTitle(gateway.sessionId, title),
    );
  }

  Future<Map<String, dynamic>> branchSession({
    required String sessionId,
    required String name,
  }) async {
    return _callSessionScoped(
      sessionId,
      (gateway) => gateway.client.branchSession(gateway.sessionId, name: name),
    );
  }

  /// Branches [sessionId] into a new stored chat holding the history through
  /// the stored assistant row [throughMessageId], and nothing later.
  ///
  /// Throws [BranchThroughReplyUnsupported] without sending anything unless
  /// the current connection's `session.info` advertised exact branching: an
  /// older gateway must never be asked, as one could copy the whole chat.
  /// The check is repeated before a stale-binding retry, which may land on a
  /// different gateway. Reuse [idempotencyKey] to retry an attempt whose
  /// outcome is unknown; the gateway then returns the same child.
  ///
  /// The parent must already exist on the gateway: this never calls
  /// `session.create`, which would make a new, empty parent and branch that.
  /// A parent the gateway does not know throws
  /// [BranchThroughReplyUnsupported] with no branch sent. A chat owned by
  /// recovery v2 must not call this at all (ChatScreen refuses it first).
  Future<Map<String, dynamic>> branchSessionThroughReply({
    required String sessionId,
    required int throughMessageId,
    required String idempotencyKey,
  }) async {
    try {
      return await _callSessionScoped(sessionId, (gateway) {
        if (!_capabilities.advertisesSessionCapabilityOnConnection(
          WsClient.branchThroughMessageCapability,
        )) {
          throw const BranchThroughReplyUnsupported();
        }
        return gateway.client.branchSession(
          gateway.sessionId,
          throughMessageId: throughMessageId,
          idempotencyKey: idempotencyKey,
        );
      }, createIfMissing: false);
    } on _NoLegacyBinding {
      throw const BranchThroughReplyUnsupported();
    }
  }

  // ── UI surfaces ───────────────────────────────────────────────────────

  /// One surface of the chat bound to [sessionId], with its payload.
  Future<SurfaceEnvelope> getSurface({
    required String sessionId,
    required String surfaceId,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.getSurface(
      sessionId: gateway.sessionId,
      surfaceId: surfaceId,
    ),
  );

  /// The surfaces of the chat bound to [sessionId], without payloads.
  Future<SurfaceListResult> listSurfaces(String sessionId) =>
      _callSessionScoped(
        sessionId,
        (gateway) => gateway.client.listSurfaces(gateway.sessionId),
      );

  /// Sends one surface action. Reuse [requestId] when retrying.
  Future<SurfaceActionResult> sendSurfaceAction({
    required String sessionId,
    required String surfaceId,
    required int revision,
    required String action,
    required String requestId,
    required Map<String, dynamic> context,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.sendSurfaceAction(
      sessionId: gateway.sessionId,
      surfaceId: surfaceId,
      revision: revision,
      action: action,
      requestId: requestId,
      context: context,
    ),
  );

  // ── Canvas ────────────────────────────────────────────────────────────

  /// Creates an empty canvas in this chat. Reuse [requestId] on a retry.
  Future<SurfaceEnvelope> createCanvas({
    required String sessionId,
    required String title,
    required String requestId,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.createCanvas(
      sessionId: gateway.sessionId,
      title: title,
      requestId: requestId,
    ),
  );

  /// Applies one batch of canvas operations. Reuse [requestId] on a retry.
  Future<int> applyCanvasOps({
    required String sessionId,
    required String surfaceId,
    required int baseRevision,
    required String requestId,
    required List<Map<String, dynamic>> ops,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.applyCanvasOps(
      sessionId: gateway.sessionId,
      surfaceId: surfaceId,
      baseRevision: baseRevision,
      requestId: requestId,
      ops: ops,
    ),
  );

  /// Watches a canvas for facts. Send again after every reconnect.
  Future<CanvasWatchResult> watchCanvas({
    required String sessionId,
    required String surfaceId,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.watchCanvas(
      sessionId: gateway.sessionId,
      surfaceId: surfaceId,
    ),
  );

  Future<void> unwatchCanvas({
    required String sessionId,
    required String surfaceId,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.unwatchCanvas(
      sessionId: gateway.sessionId,
      surfaceId: surfaceId,
    ),
  );

  Future<CanvasImageResult> putCanvasImage({
    required String sessionId,
    required String surfaceId,
    required String dataBase64,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.putCanvasImage(
      sessionId: gateway.sessionId,
      surfaceId: surfaceId,
      dataBase64: dataBase64,
    ),
  );

  Future<CanvasImageResult> getCanvasImage({
    required String sessionId,
    required String surfaceId,
    required String imageId,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.getCanvasImage(
      sessionId: gateway.sessionId,
      surfaceId: surfaceId,
      imageId: imageId,
    ),
  );

  /// One of the owner's MockStudio calls on the chat bound to [sessionId]
  /// (`ui.mock.poster.get`, `ui.mock.waive`, `ui.mock.unwaive`,
  /// `ui.mock.targets`).
  Future<Map<String, dynamic>> mockCall(
    String sessionId,
    String method,
    Map<String, dynamic> params,
  ) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.mockCall(method, {
      ...params,
      'session_id': gateway.sessionId,
    }),
  );

  /// One MCP App host call on the chat bound to [sessionId] (`ui.mcp.*`,
  /// contract §14a). A refusal is a `JsonRpcError` with the gateway's code.
  Future<Map<String, dynamic>> mcpAppCall(
    String sessionId,
    String method,
    Map<String, dynamic> params, {
    Duration timeout = const Duration(seconds: 30),
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.mcpAppCall(method, {
      ...params,
      'session_id': gateway.sessionId,
    }, timeout: timeout),
  );

  // ── Threads (background subagents) and coordinator mode ───────────────

  /// Probes thread support once per connection on a gateway that has not
  /// advertised it, by reading the roster of the chat bound to [sessionId].
  /// Safe to call on every bind: the registry de-duplicates.
  Future<void> probeThreadSupport(String sessionId) =>
      _capabilities.probeThreadRoster(() => listThreads(sessionId));

  /// The live threads of the chat bound to [sessionId].
  Future<ThreadRosterSnapshot> listThreads(String sessionId) =>
      _callSessionScoped(
        sessionId,
        (gateway) => gateway.client.listSubagents(gateway.sessionId),
      );

  /// The Kanban cards the chat bound to [sessionId] launched, every page up
  /// to [maxPages]. Returns `null` on a gateway without `kanban.threads`;
  /// the verdict is kept for the connection, so it is asked only once.
  Future<List<KanbanThread>?> listKanbanThreads(
    String sessionId, {
    int maxPages = 5,
  }) async {
    if (_capabilities.isUnsupported(ThreadRpc.kanbanThreads)) return null;
    try {
      final threads = <KanbanThread>[];
      String? cursor;
      for (var page = 0; page < maxPages; page++) {
        final result = await _callSessionScoped(
          sessionId,
          (gateway) => gateway.client.listKanbanThreads(
            gateway.sessionId,
            cursor: cursor,
          ),
        );
        threads.addAll(result.threads);
        cursor = result.nextCursor;
        if (cursor == null) break;
      }
      _capabilities.recordSuccess(ThreadRpc.kanbanThreads);
      return threads;
    } catch (error) {
      _capabilities.recordFailure(ThreadRpc.kanbanThreads, error);
      if (_capabilities.isUnsupported(ThreadRpc.kanbanThreads)) return null;
      rethrow;
    }
  }

  Future<KanbanTranscriptSnapshot> kanbanTranscript({
    required String sessionId,
    required String board,
    required String taskId,
    int? runId,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.kanbanTranscript(
      sessionId: gateway.sessionId,
      board: board,
      taskId: taskId,
      runId: runId,
    ),
  );

  Future<ThreadTailSnapshot> tailThread({
    required String sessionId,
    required String subagentId,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.tailSubagent(
      sessionId: gateway.sessionId,
      subagentId: subagentId,
    ),
  );

  Future<ThreadTranscriptSnapshot> threadTranscript({
    required String sessionId,
    required String subagentId,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.transcriptSubagent(
      sessionId: gateway.sessionId,
      subagentId: subagentId,
    ),
  );

  Future<ThreadSteerResult> steerThread({
    required String sessionId,
    required String subagentId,
    required String text,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.steerSubagent(
      sessionId: gateway.sessionId,
      subagentId: subagentId,
      text: text,
    ),
  );

  Future<ThreadInterruptResult> interruptThread({
    required String sessionId,
    required String subagentId,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.interruptSubagent(
      sessionId: gateway.sessionId,
      subagentId: subagentId,
    ),
  );

  /// Gateway-wide: slots in use, the limit and the pause flag.
  Future<DelegationStatusSnapshot> delegationStatus() async =>
      (await _connectControl()).delegationStatus();

  /// Gateway-wide: pauses or resumes new threads for every chat.
  Future<bool> setDelegationPaused(bool paused) async =>
      (await _connectControl()).setDelegationPaused(paused);

  Future<CoordinatorModeResult> setCoordinatorMode({
    required String sessionId,
    required bool coordinator,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.setCoordinatorMode(
      sessionId: gateway.sessionId,
      coordinator: coordinator,
    ),
  );

  Future<void> replyToThread({
    required String sessionId,
    required String subagentId,
    required String questionId,
    required String text,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.replyToSubagent(
      sessionId: gateway.sessionId,
      subagentId: subagentId,
      questionId: questionId,
      text: text,
    ),
  );

  Future<ThreadContinueResult> continueThread({
    required String sessionId,
    required String subagentId,
    required String text,
  }) => _callSessionScoped(
    sessionId,
    (gateway) => gateway.client.continueSubagent(
      sessionId: gateway.sessionId,
      subagentId: subagentId,
      text: text,
    ),
  );

  void close() {
    // Idempotent: a double close must not re-enter or corrupt state.
    if (_closed) return;
    _closed = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _asyncEventListener = null;
    _asyncEventAcceptsSession = null;
    _connectionListener = null;
    _runningTurnListener = null;
    _projects = null;
    _releaseGateWait?.call();
    _releaseGateWait = null;
    _ws?.close();
    _ws = null;
    // Including one still connecting: it closes as soon as connect returns.
    for (final socket in _ownedSockets.toList(growable: false)) {
      socket.close();
    }
    _ownedSockets.clear();
    _contextWindows.clear();
    _gatewaySessionIds.clear();
    _storedSessionIds.clear();
    _workingDirectories.clear();
    _draftIntents.clear();
    _sessionScopes.clear();
    _sessionInfos.clear();
    _scopeListener = null;
    _serverRequests.clear();
    _serverRequestClients.clear();
    _serverRequestMobileSessionIds.clear();
    _serverRequestEvents.clear();
    _serverRequestClientOrdinals.clear();
    _serverClarifyRemaining.clear();
    _serverApprovalByMobileSession.clear();
    final turnCoordinatorRegistry = _turnCoordinatorRegistry;
    _turnCoordinatorRegistry = null;
    if (turnCoordinatorRegistry != null) {
      final closing = turnCoordinatorRegistry.closeAll();
      unawaited(closing.then<void>((_) {}, onError: (_, _) {}));
    }
    _dashboard.close();
  }
}

String documentIntakeProfileForConnection(SavedConnection connection) {
  final candidates = <String>[
    connection.gatewayPrefix ?? '',
    Uri.tryParse(connection.desktopGatewayUrl ?? '')?.path ?? '',
  ];
  final segments = candidates
      .expand((value) => value.toLowerCase().split('/'))
      .where((value) => value.isNotEmpty)
      .toSet();
  if (segments.contains('personal')) return 'personal';
  if (segments.contains('pro') || segments.contains('professional')) {
    return 'pro';
  }
  return 'organizator';
}

/// The gateway has not advertised branching at a specific reply; nothing was
/// sent.
class BranchThroughReplyUnsupported implements Exception {
  const BranchThroughReplyUnsupported();

  @override
  String toString() => 'Gateway cannot branch from a specific reply';
}

/// The chat has no legacy session to resume, and the caller may not create
/// one.
class _NoLegacyBinding implements Exception {
  const _NoLegacyBinding();
}

class _DesktopGatewaySession {
  final WsClient client;
  final String sessionId;

  const _DesktopGatewaySession(this.client, this.sessionId);
}

class _DesktopGatewayBinding {
  final String runtimeSessionId;
  final String storedSessionId;
  final ResumedGatewaySession? resumed;

  /// The session.info object the bind returned, when the gateway sent one.
  final Map<String, dynamic>? info;

  /// The authoritative project scope the gateway acknowledged, when supported.
  final SessionScope? scope;
  bool resumeStateDelivered = false;

  _DesktopGatewayBinding({
    required this.runtimeSessionId,
    required this.storedSessionId,
    this.resumed,
    this.info,
    this.scope,
  });
}

/// A `connection.respond` the gateway refused, or could not be sent.
class GatewayConnectionRespondError implements Exception {
  const GatewayConnectionRespondError({
    required this.message,
    this.code,
    this.reason,
  });

  /// The gateway's JSON-RPC error code (`connector_refusals.py`), if any.
  final int? code;

  /// `error.data.reason` (`ConnectorErrorReason`), if any.
  final String? reason;
  final String message;

  /// The operation is gone (settled, expired, or never this session's).
  bool get operationClosed {
    final why = reason?.toLowerCase();
    return code == 4004 || why == 'unknown_operation' || why == 'not_owner';
  }

  @override
  String toString() => message;
}

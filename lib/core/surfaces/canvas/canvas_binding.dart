import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';

import '../../services/ws_client.dart' show JsonRpcError;
import '../../trusted_host/t1_host_pool.dart';
import '../../trusted_host/trusted_host_controller.dart';
import '../../trusted_host/trusted_host_messages.dart';
import '../surface_store.dart';
import '../surface_wire.dart';
import 'canvas_document.dart';
import 'canvas_gateway.dart';
import 'canvas_images.dart';
import 'canvas_wire.dart';
import 'diagram_canvas.dart';

/// Whether the page may send edits.
enum CanvasMode {
  edit('edit'),
  read('read');

  const CanvasMode(this.wire);
  final String wire;
}

/// Why a canvas is read-only.
enum CanvasReadOnlyReason {
  /// The gateway does not serve `ui.canvas`.
  unsupported,

  /// The surface is removed, ended in error, or no longer exists.
  closed,

  /// Disconnected, and the queue of unsaved edits is full.
  offlineQueueFull,
}

/// A brief message for the owner about the open canvas.
enum CanvasNoteKind {
  /// Edits made offline (or in a race) were refused as stale and replaced
  /// by the gateway's document.
  editsNotSaved,

  /// A batch was refused for another reason.
  editRefused,

  /// A batch would pass a limit; [CanvasNote.detail] names it.
  limitExceeded,

  /// The gateway defines no such action for canvas surfaces.
  actionUnavailable,

  /// The thing a card refers to could not be opened.
  refUnavailable,

  /// The gateway could not read what a card refers to, so there is nothing
  /// known to open.
  refStale,
  exportFailed,
  imageFailed,

  /// An action on an element went to Hermes; the reply is in the chat.
  actionSent,

  /// An action on an element was not taken.
  actionFailed,

  /// The page's process ended. The document is intact.
  pageStopped,
}

class CanvasNote {
  const CanvasNote(this.kind, {this.detail});
  final CanvasNoteKind kind;
  final String? detail;
}

/// The selection of the open canvas: ids and labels, in the page's order.
class CanvasSelection {
  const CanvasSelection({
    required this.surfaceId,
    required this.ids,
    required this.labels,
  });

  final String surfaceId;
  final List<String> ids;
  final List<String> labels;

  bool get isEmpty => ids.isEmpty;
}

/// Something of this chat a new live card can show: what the page's "Add
/// live card" picker offers (bridge message `ref_options`).
class CanvasRefOption {
  const CanvasRefOption({
    required this.kind,
    required this.id,
    required this.title,
  });

  /// `thread`, `session`, `bead` or `artifact`.
  final String kind;
  final String id;
  final String title;

  static const _kinds = {'thread', 'bead', 'session', 'artifact'};

  /// The most options sent, and the longest id and title, as the page
  /// accepts them.
  static const maxOptions = 100;
  static const maxIdChars = 200;

  /// The options as the bridge carries them: bounded, and without any the
  /// page would refuse (which would drop the whole message).
  static List<Map<String, String>> wire(Iterable<CanvasRefOption> options) => [
    for (final option in options)
      if (_kinds.contains(option.kind) &&
          option.id.isNotEmpty &&
          option.id.length <= maxIdChars)
        {
          'kind': option.kind,
          'id': option.id,
          'title': String.fromCharCodes(
            option.title.runes.take(CanvasLimits.maxLabelChars),
          ),
        },
  ].take(maxOptions).toList();
}

/// Opens the real thing a live card refers to. Each returns `false` when it
/// could not be opened. A `null` opener means the app has no screen for
/// that kind here.
class CanvasRefOpeners {
  const CanvasRefOpeners({
    this.openThread,
    this.openSession,
    this.openArtifact,
    this.openBead,
  });

  final Future<bool> Function(BuildContext context, String subagentId)?
  openThread;
  final Future<bool> Function(BuildContext context, String sessionId)?
  openSession;
  final Future<bool> Function(BuildContext context, String path)? openArtifact;

  /// The app has no Beads screen: when this is `null` a small sheet with
  /// the card's facts is shown instead.
  final Future<bool> Function(BuildContext context, String beadId)? openBead;
}

/// Shows the facts of a card in a small sheet (used for a `bead` ref, which
/// has no screen of its own). Set by the canvas UI layer.
typedef CanvasFactsSheet =
    Future<void> Function(
      BuildContext context, {
      required CanvasElement card,
      required CanvasFact fact,
    });

/// Asks the owner before a card's `open_ref` leaves the canvas: [kind] and
/// [title] say what will be opened, as the gateway read it. Returns whether
/// to go on. Set by the canvas UI layer.
typedef CanvasOpenRefConfirm =
    Future<bool> Function(
      BuildContext context, {
      required String kind,
      required String title,
      required String id,
    });

/// Everything a chat needs for canvases, kept out of `ChatSurfacesBinding`
/// so that file only gains hook points.
///
/// It owns one [CanvasSession] per canvas surface the owner opened. The
/// sessions outlive the workspace widget: an unsaved batch, the selection
/// and the viewport stay here when the WebView goes.
class ChatCanvasBinding extends ChangeNotifier {
  ChatCanvasBinding({
    required this.store,
    CanvasGateway? gateway,
    this.sendAction,
    this.openWorkspace,
    String Function()? newRequestId,
    TrustedHostController Function()? newController,
    Future<String?> Function(Uint8List bytes)? displayCopy,
    this.retryDelay = const Duration(seconds: 3),
    // ignore: prefer_initializing_formals
  }) : _gateway = gateway,
       _newRequestId = newRequestId ?? const Uuid().v4,
       newController = newController ?? TrustedHostController.new,
       displayCopy = displayCopy ?? canvasDisplayDataUrl {
    _gateway?.supportChanges?.addListener(_onSupportChanged);
    store.addListener(_onStoreChanged);
  }

  /// The largest number of unsaved batches kept while disconnected. With
  /// the queue full and no connection the canvas turns read-only.
  static const maxQueuedBatches = 20;

  final SurfaceStore store;
  CanvasGateway? _gateway;
  String Function() _newRequestId;

  /// Makes request ids. Tests fix them.
  set newRequestId(String Function() value) => _newRequestId = value;

  /// Makes the controller of one open document. Tests pass a fake backend.
  TrustedHostController Function() newController;

  /// The chat's shared T1 host page (placement rule W3). Without one each
  /// workspace has its own page, destroyed when it closes.
  T1HostPool? hostPool;

  /// Makes the display copy of a stored image that fits one bridge message.
  Future<String?> Function(Uint8List bytes) displayCopy;

  /// How long to wait before sending an unanswered batch again.
  Duration retryDelay;

  /// Sends a `ui.surface.action` on a surface (the chat binding's own
  /// path, with its request ids and refusal handling).
  /// Completes with whether the gateway accepted it.
  Future<bool> Function(
    String surfaceId,
    String action,
    Map<String, dynamic> context,
  )?
  sendAction;

  /// Opens a surface in the workspace host.
  void Function(String surfaceId)? openWorkspace;

  /// A canvas this binding created arrived in the store: the chat places
  /// it in the transcript, as it does one the owner created.
  void Function(String surfaceId)? onCreated;

  /// The gateway accepted [action] (`ask_about`, `start_thread`) on a
  /// canvas: a reply is on its way in the chat. Set by the screen.
  bool Function(String surfaceId, String action)? onActionAccepted;

  /// Native navigation for `open_ref`.
  CanvasRefOpeners openers = const CanvasRefOpeners();

  /// Shows a card's facts (the fallback for a `bead` ref).
  CanvasFactsSheet? factsSheet;

  /// Asks before a card is opened. With none set, nothing is opened.
  CanvasOpenRefConfirm? confirmOpenRef;

  /// Takes the owner back to the composer to write about the selection:
  /// closes a workspace that covers it, and focuses it. Set by the screen.
  VoidCallback? returnToComposer;

  /// Whether the next message this chat sends can carry a
  /// `surface_context`: it goes out on the transport that has the param
  /// (the legacy `prompt.submit`, contract C9b). Asked each time; set by
  /// the screen. With none set it can.
  bool Function()? selectionTransport;

  /// Shares an exported PNG through the app's share flow.
  Future<void> Function(Uint8List png, String title)? shareImage;

  /// Lets the owner pick an image to add; returns its bytes or `null`.
  Future<Uint8List?> Function()? pickImage;

  final Map<String, CanvasSession> _sessions = {};
  final Map<String, Map<String, String>> _imageCache = {};
  bool _connected = true;
  bool _supportedSeen = false;
  bool _disposed = false;

  /// What of this chat a new live card can show (its threads, the chat
  /// itself). Set by the chat screen; `null` offers nothing.
  List<CanvasRefOption> Function()? refOptions;

  /// The selection of the canvas open in the workspace, for the chip above
  /// the composer. `null` when no canvas is open or nothing is selected.
  final ValueNotifier<CanvasSelection?> selection = ValueNotifier(null);

  CanvasGateway? get gateway => _gateway;

  /// Attaches the gateway after construction (the chat screen builds the
  /// surfaces binding first).
  set gateway(CanvasGateway? value) {
    if (identical(value, _gateway)) return;
    _gateway?.supportChanges?.removeListener(_onSupportChanged);
    _gateway = value;
    value?.supportChanges?.addListener(_onSupportChanged);
    _onSupportChanged();
  }

  /// The gateway serves canvases. Once seen it stays true for this chat:
  /// what a connection advertised is unknown for a moment while it
  /// reconnects, and that must not end an offline edit.
  bool get supported {
    if (_gateway?.canvasSupported ?? false) _supportedSeen = true;
    return _supportedSeen;
  }

  bool get connected => _connected;

  /// The chat's connection came or went.
  void setConnected(bool value) {
    if (_connected == value) return;
    _connected = value;
    for (final session in _sessions.values) {
      session._onConnectionChanged();
    }
    _notify();
  }

  /// The chat bound its gateway session: on open and after every
  /// reconnect. Watches are per connection, so each open canvas is watched
  /// again, and unsaved batches are sent.
  void onSessionBound() {
    _connected = true;
    for (final session in _sessions.values) {
      session._onSessionBound();
    }
    _notify();
  }

  void _onSupportChanged() {
    for (final session in _sessions.values) {
      session._refreshMode();
    }
    _notify();
  }

  void _onStoreChanged() {
    for (final session in _sessions.values.toList()) {
      session._onStoreChanged();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// The session of [surfaceId], created on first use.
  CanvasSession sessionFor(String surfaceId) =>
      _sessions.putIfAbsent(surfaceId, () => CanvasSession._(this, surfaceId));

  CanvasSession? session(String surfaceId) => _sessions[surfaceId];

  /// Whether [type] is a canvas event this binding takes.
  static bool handles(String type) => CanvasEventType.all.contains(type);

  /// Applies `ui.canvas.facts` or `ui.canvas.hint`. Returns false for any
  /// other type.
  bool applyEvent(String type, Map<String, dynamic> data) {
    switch (type) {
      case CanvasEventType.facts:
        final event = CanvasFactsEvent.parse(data);
        if (event == null) {
          store.log('canvas_event_unreadable', reason: 'facts');
          return true;
        }
        store.applyCanvasFacts(event.surfaceId, event.facts);
        _sessions[event.surfaceId]?._onFacts(event.facts);
        return true;
      case CanvasEventType.hint:
        final event = CanvasHintEvent.parse(data);
        if (event == null) {
          store.log('canvas_event_unreadable', reason: 'hint');
          return true;
        }
        _sessions[event.surfaceId]?._onHint(event);
        return true;
    }
    return false;
  }

  /// A `ui.surface.patch` is about to be applied by the store. The open
  /// canvas remembers its operations so it can hand them to the page.
  void notePatch(SurfacePatchEvent patch) {
    final ops = patch.ops;
    if (ops == null) return;
    _sessions[patch.surfaceId]?._notePatch(
      patch.baseRevision,
      patch.revision,
      ops,
    );
  }

  // ── Selection as context ────────────────────────────────────────────

  /// Whether the selection goes with the next message: the gateway
  /// advertised `ui.canvas.selection` (`surface_context` on
  /// `prompt.submit`, contract C9b) and this chat's messages take the
  /// transport that has the param. Otherwise nothing is attached, and the
  /// chip says so.
  bool get canAttachSelection {
    if (selection.value == null) return false;
    if (!(selectionTransport?.call() ?? true)) return false;
    final Object? gateway = _gateway;
    return gateway is CanvasGatewayExtras && gateway.takesSelection;
  }

  /// The `surface_context` for the message being sent, or `null` when there
  /// is no selection or it cannot be attached. The revision is the one the
  /// app is showing.
  Map<String, dynamic>? selectionContext() {
    final current = selection.value;
    if (current == null || !canAttachSelection) return null;
    final revision = store.envelope(current.surfaceId)?.revision;
    if (revision == null) return null;
    return CanvasSelectionWire.context(
      surfaceId: current.surfaceId,
      revision: revision,
      elementIds: current.ids,
      labels: current.labels,
    );
  }

  /// The owner dismissed the chip, or the message it went with was sent.
  /// The selection on the canvas itself stays as it is.
  void clearSelectionContext() => selection.value = null;

  /// Puts the open canvas's selection (back) on the chip and takes the
  /// owner to the composer.
  void askAboutSelection(String surfaceId) {
    _sessions[surfaceId]?._publishSelection();
    returnToComposer?.call();
  }

  void _setSelection(CanvasSelection? value) {
    if (_disposed) return;
    selection.value = value == null || value.isEmpty ? null : value;
  }

  // ── Creating a canvas ───────────────────────────────────────────────

  /// Whether "New canvas" is offered: the gateway advertised
  /// `ui.canvas.create`.
  bool get canCreate {
    final Object? gateway = _gateway;
    return gateway is CanvasGatewayExtras &&
        gateway.canCreateCanvas &&
        supported;
  }

  /// Creates an empty canvas titled [title] (`ui.canvas.create`). The
  /// envelope is put in the store and returned; `null` when the gateway
  /// cannot or the call failed. One request id per call: the gateway
  /// creates nothing twice for it.
  Future<SurfaceEnvelope?> create(String title) async {
    final Object? gateway = _gateway;
    final trimmed = title.trim();
    if (gateway is! CanvasGatewayExtras ||
        !gateway.canCreateCanvas ||
        trimmed.isEmpty ||
        trimmed.runes.length > CanvasCreateWire.maxTitleChars) {
      return null;
    }
    try {
      final surface = await gateway.createCanvas(
        title: trimmed,
        requestId: _newRequestId(),
      );
      if (_disposed) return null;
      store
        ..log('canvas_created', surfaceId: surface.surfaceId)
        ..applySnapshot(surface);
      return surface;
    } catch (_) {
      store.log('canvas_create_failed');
      return null;
    }
  }

  // ── Diagrams too large for their card (C3-D8) ────────────────────────

  /// The canvas linked to each diagram, by its create request id, once
  /// asked for in this chat.
  final Map<String, Future<String?>> _diagramCanvases = {};

  /// Opens the canvas linked to a diagram too large for its card. The first
  /// time it is created (`ui.canvas.create`) and filled with the diagram's
  /// nodes, groups and edges; the page lays them out once. After that the
  /// same canvas opens again, with whatever the owner moved. Completes with
  /// false when there is no canvas to open.
  Future<bool> openDiagram(DiagramCanvasSource source) async {
    final key = source.requestId;
    final linking = _diagramCanvases[key] ??= _linkDiagram(source);
    final surfaceId = await linking;
    if (surfaceId == null) {
      // Not made or not filled: the next tap tries again.
      if (identical(_diagramCanvases[key], linking)) {
        _diagramCanvases.remove(key);
      }
      return false;
    }
    if (_disposed) return false;
    openWorkspace?.call(surfaceId);
    return true;
  }

  Future<String?> _linkDiagram(DiagramCanvasSource source) async {
    final gateway = _gateway;
    if (gateway == null || gateway is! CanvasGatewayExtras || !supported) {
      return null;
    }
    final creator = gateway as CanvasGatewayExtras;
    if (!creator.canCreateCanvas) return null;
    final SurfaceEnvelope surface;
    try {
      // The same request id returns the canvas made for it before.
      surface = await creator.createCanvas(
        title: source.title,
        requestId: source.requestId,
      );
    } catch (_) {
      store.log('diagram_canvas_failed', reason: 'create');
      return null;
    }
    if (_disposed) return null;
    final surfaceId = surface.surfaceId;
    store
      ..log('diagram_canvas_linked', surfaceId: surfaceId)
      ..applySnapshot(surface);
    onCreated?.call(surfaceId);
    var held = store.envelope(surfaceId) ?? surface;
    final elements = CanvasDocument.ofPayload(held.payload)?.elements;
    // Filled already (this is a reopen): it is the owner's canvas now,
    // unless its fill was cut short (the fill mark is still on it). Then the
    // missing elements are added.
    if (elements == null ||
        elements.isNotEmpty &&
            !elements.any(
              (e) =>
                  e.json['data'] is Map &&
                  (e.json['data'] as Map).containsKey(diagramFillMark),
            )) {
      return surfaceId;
    }
    final batches = diagramCanvasFill(
      source,
    ).batches({for (final e in elements) e.id: e.json});
    var revision = held.revision;
    for (final ops in batches) {
      final int next;
      try {
        next = await gateway.apply(
          surfaceId: surfaceId,
          baseRevision: revision,
          // One batch per revision: a resumed fill sends new requests, and
          // a retry of the same one is answered once.
          requestId: '${source.requestId}_fill_$revision',
          ops: ops,
        );
      } catch (_) {
        store.log(
          'diagram_canvas_failed',
          surfaceId: surfaceId,
          reason: 'fill',
        );
        return null;
      }
      if (_disposed) return null;
      // The store's copy follows at once, as for the page's own edits; the
      // gateway's patch for this revision then arrives as a duplicate.
      held = store.envelope(surfaceId) ?? held;
      if (next > revision && held.revision == revision) {
        store.applyEvent(SurfaceEventType.patch, {
          'surface_id': surfaceId,
          'base_revision': revision,
          'revision': next,
          'ops': ops,
        });
      }
      revision = next;
    }
    return surfaceId;
  }

  @override
  void dispose() {
    _disposed = true;
    store.removeListener(_onStoreChanged);
    _gateway?.supportChanges?.removeListener(_onSupportChanged);
    for (final session in _sessions.values.toList()) {
      session._dispose();
    }
    _sessions.clear();
    _imageCache.clear();
    selection.dispose();
    super.dispose();
  }
}

class _Batch {
  _Batch({
    required this.localSeq,
    required this.baseRevision,
    required this.ops,
    required this.requestId,
  });
  final int localSeq;
  final int baseRevision;
  final List<Map<String, dynamic>> ops;

  /// Made once: a retry is the same request.
  final String requestId;
}

/// One canvas the owner opened: the state that must outlive the WebView.
///
/// It relays between the page (through a [TrustedHostController]) and the
/// gateway, by the canvas contract:
///
/// - the page's `ops` become `ui.canvas.apply` with a fresh `request_id`
///   (the same one on a retry), answered with `ack`, or with `reject` and
///   the gateway's document when refused;
/// - operations others made reach the page as `apply`, in revision order;
/// - facts and hints are forwarded;
/// - `viewport` and `selection` are kept here as view state and sent again
///   when the page is created anew;
/// - batches the page sends while disconnected wait in a bounded queue.
///
/// Geometry is not work: nothing here calls any gateway method but
/// `ui.canvas.*` and the surface read, except for the page's explicit
/// `action` messages.
class CanvasSession extends ChangeNotifier {
  CanvasSession._(this._binding, this.surfaceId);

  final ChatCanvasBinding _binding;
  final String surfaceId;

  ChatCanvasBinding get binding => _binding;

  // View state. Survives fold, rotation and a recreated WebView.
  List<String> _selectionIds = const [];
  List<String> _selectionLabels = const [];
  CanvasViewport? _viewport;

  List<String> get selectionIds => _selectionIds;
  List<String> get selectionLabels => _selectionLabels;
  CanvasViewport? get viewport => _viewport;

  TrustedHostController? _page;
  StreamSubscription<TrustedHostMessage>? _pageSub;
  Listenable? _pageChanges;
  bool _pageReady = false;
  int? _pageRevision;
  CanvasMode? _pageMode;
  Map<String, dynamic>? _theme;
  String? _sentTheme;
  BuildContext? Function()? _context;
  final Set<String> _sentImages = {};
  final Set<String> _loadingImages = {};

  final Queue<_Batch> _pending = Queue();
  bool _inFlight = false;
  Timer? _retry;
  final Map<int, (int, List<Map<String, dynamic>>)> _patches = {};
  bool _watching = false;
  bool _disposed = false;
  final Map<String, Completer<Uint8List?>> _exports = {};

  CanvasNote? _note;

  bool _pageDialog = false;
  EdgeInsets _insets = EdgeInsets.zero;
  String? _sentInsets;

  /// The page says one of its dialogs is open (`ui_state`).
  bool get pageDialogOpen => _pageDialog && _page != null;

  /// Asks the page to close its open dialog (`back`). Returns whether one
  /// was open.
  bool dismissPageDialog() {
    if (!pageDialogOpen) return false;
    _pageDialog = false;
    unawaited(_send({'type': 'back'}));
    _notify();
    return true;
  }

  /// What native chrome and the chat drawer cover of the page, so its
  /// toolbars and Fit stay clear of it (`insets`, physical sides).
  void setInsets(EdgeInsets insets) {
    _insets = insets;
    if (_pageReady) _sendInsets();
  }

  void _sendInsets() {
    final insets = {
      'top': _insets.top.roundToDouble(),
      'right': _insets.right.roundToDouble(),
      'bottom': _insets.bottom.roundToDouble(),
      'left': _insets.left.roundToDouble(),
    };
    final encoded = jsonEncode(insets);
    if (encoded == _sentInsets) return;
    _sentInsets = encoded;
    unawaited(_send({'type': 'insets', ...insets}));
  }

  /// The message to show, until [dismissNote] or the next saved edit.
  CanvasNote? get note => _note;

  void dismissNote() => _setNote(null);

  void _setNote(CanvasNote? note) {
    _note = note;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  SurfaceEnvelope? get _envelope => _binding.store.envelope(surfaceId);

  /// Unsaved batches waiting for the gateway.
  int get queuedBatches => _pending.length;

  /// The page is attached and has been initialised.
  bool get pageReady => _pageReady;

  CanvasReadOnlyReason? get readOnlyReason {
    final entry = _binding.store.entry(surfaceId);
    final status = entry?.status;
    if (!_binding.supported) return CanvasReadOnlyReason.unsupported;
    if (status == SurfaceStatus.removed ||
        status == SurfaceStatus.error ||
        entry?.failure == SurfaceLoadFailure.unknownSurface) {
      return CanvasReadOnlyReason.closed;
    }
    if (!_binding.connected &&
        _pending.length >= ChatCanvasBinding.maxQueuedBatches) {
      return CanvasReadOnlyReason.offlineQueueFull;
    }
    return null;
  }

  CanvasMode get mode =>
      readOnlyReason == null ? CanvasMode.edit : CanvasMode.read;

  /// Disconnected with edits still accepted: they wait in the queue.
  bool get offline => !_binding.connected;

  // ── The page ────────────────────────────────────────────────────────

  /// The workspace shows this canvas in [controller]'s page (new, or kept
  /// from an earlier workspace). [context] gives
  /// the workspace's context for native navigation.
  void attach(
    TrustedHostController controller, {
    BuildContext? Function()? context,
  }) {
    detach();
    _page = controller;
    _context = context;
    _pageReady = false;
    _pageRevision = null;
    _pageMode = null;
    _sentTheme = null;
    _sentInsets = null;
    _pageDialog = false;
    _sentImages.clear();
    _pageSub = controller.messages.listen(_onMessage);
    _pageChanges = controller.changes..addListener(_onPageFailed);
    // Not during the build that created the workspace.
    scheduleMicrotask(_publishSelection);
    // A page kept from an earlier workspace (W3) will not say `ready`
    // again: it is given this document now.
    if (controller.ready) {
      scheduleMicrotask(() {
        if (identical(_page, controller) && !_pageReady && !_disposed) {
          _sendInit();
        }
      });
    }
    _watch();
  }

  /// The workspace closed (or the chat was left). The WebView is the
  /// caller's to dispose. An unsaved batch stays queued here.
  void detach() {
    if (_page == null) return;
    unawaited(_pageSub?.cancel());
    _pageSub = null;
    _pageChanges?.removeListener(_onPageFailed);
    _pageChanges = null;
    _page = null;
    _context = null;
    _pageReady = false;
    _pageDialog = false;
    for (final export in _exports.values) {
      if (!export.isCompleted) export.complete(null);
    }
    _exports.clear();
    // The selection stays on the chip after the workspace closes: the owner
    // may have closed it to write about what they selected. It goes when
    // the message is sent or the chip is dismissed.
    _unwatch();
  }

  /// The page's process ended, or the page never loaded. What the session
  /// believed about the page is forgotten; the document, the unsaved
  /// batches, the selection and the viewport are the app's and stay.
  void _onPageFailed() {
    final page = _page;
    if (page == null || !page.failed || _disposed) return;
    final wasReady = _pageReady;
    _pageReady = false;
    _pageRevision = null;
    _pageMode = null;
    _sentTheme = null;
    _sentInsets = null;
    _pageDialog = false;
    _sentImages.clear();
    for (final export in _exports.values) {
      if (!export.isCompleted) export.complete(null);
    }
    _exports.clear();
    _binding.store.log(
      'canvas_page_gone',
      surfaceId: surfaceId,
      reason: wasReady ? 'after_ready' : 'before_ready',
    );
    _notify();
  }

  /// The page of this canvas stopped after it had loaded.
  bool get pageStopped => (_page?.gone ?? false) && !_pageReady;

  /// The app's colours for the page (contract section 4, "Theme"). Sent
  /// with `init`, and again whenever it changes.
  void setTheme(Map<String, dynamic> theme) {
    _theme = theme;
    if (_pageReady) _sendTheme();
  }

  void _sendTheme() {
    final theme = _theme;
    if (theme == null) return;
    final encoded = jsonEncode(theme);
    if (encoded == _sentTheme) return;
    _sentTheme = encoded;
    _send({'type': 'theme', 'theme': theme});
  }

  Future<bool> _send(Map<String, dynamic> message) async {
    final page = _page;
    if (page == null) return false;
    final sent = await page.send(message);
    if (!sent) {
      // Sizes and types only: never the message.
      _binding.store.log(
        'canvas_send_failed',
        surfaceId: surfaceId,
        reason: '${message['type']}',
      );
    }
    return sent;
  }

  void _onMessage(TrustedHostMessage message) {
    if (_disposed) return;
    final fields = message.fields;
    switch (message.type) {
      case 'ready':
        _sendInit();
      case 'ops':
        _onOps(fields);
      case 'selection':
        _selectionIds = List<String>.from(fields['ids'] as List);
        _selectionLabels = List<String>.from(fields['labels'] as List);
        _publishSelection();
        _notify();
      case 'viewport':
        _viewport = CanvasViewport.parse(fields);
        _notify();
      case 'action':
        unawaited(
          _onAction(fields['name'] as String, fields['element_id'] as String),
        );
      case 'ref_options_request':
        // What a new live card can show comes from the app's own roster,
        // never from the page or the document.
        List<CanvasRefOption> options;
        try {
          options = _binding.refOptions?.call() ?? const [];
        } catch (_) {
          options = const [];
        }
        _send({
          'type': 'ref_options',
          'id': fields['id'],
          'options': CanvasRefOption.wire(options),
        });
      case 'ui_state':
        _pageDialog = fields['dialog'] == true;
        _notify();
      case 'export_result':
        final pending = _exports.remove(fields['id']);
        if (pending != null && !pending.isCompleted) {
          Uint8List? bytes;
          try {
            bytes = base64Decode(
              (fields['png_data_url'] as String).substring(
                'data:image/png;base64,'.length,
              ),
            );
          } catch (_) {
            bytes = null;
          }
          pending.complete(bytes);
        }
      case 'error':
        // The page's text may quote the document: only its size is kept.
        _binding.store.log(
          'canvas_page_error',
          surfaceId: surfaceId,
          reason: 'chars:${(fields['message'] as String).length}',
        );
    }
  }

  void _publishSelection() {
    if (_page == null) return;
    _binding._setSelection(
      CanvasSelection(
        surfaceId: surfaceId,
        ids: _selectionIds,
        labels: _selectionLabels,
      ),
    );
  }

  /// Sends the whole document. Also the repair when the page cannot be
  /// brought up to date operation by operation.
  void _sendInit() {
    final envelope = _envelope;
    final document = CanvasDocument.ofPayload(envelope?.payload);
    if (_page == null || envelope == null || document == null) return;
    final mode = this.mode;
    _pageReady = true;
    _pageRevision = envelope.revision;
    _pageMode = mode;
    final theme = _theme;
    _sentTheme = theme == null ? null : jsonEncode(theme);
    unawaited(
      _send({
        'type': 'init',
        'document': document.json,
        'facts': canvasFactsOfPayload(envelope.payload),
        'revision': envelope.revision,
        'mode': mode.wire,
        'theme': ?theme,
        // The contract's `init` has no `images` field (images follow one
        // per message), but the page as built drops an `init` without the
        // key ("images is not an object"). Always empty.
        'images': const <String, dynamic>{},
      }).then((sent) {
        if (!sent || _disposed) return;
        _sentInsets = null;
        _sendInsets();
        _restoreView(document);
        _sentImages.clear();
        _sendImages(document);
      }),
    );
    _notify();
  }

  /// Puts the selection and the viewport back after the page was created
  /// anew. Ids that no longer exist are left out.
  void _restoreView(CanvasDocument document) {
    final ids = [
      for (final id in _selectionIds)
        if (document.element(id) != null) id,
    ];
    final viewport = _viewport;
    if (ids.isEmpty && viewport == null) return;
    _send({
      'type': 'hint',
      if (ids.isNotEmpty) 'select': ids,
      'viewport': ?viewport?.toJson(),
    });
  }

  void _sendImages(CanvasDocument document) {
    final gateway = _binding._gateway;
    if (gateway == null) return;
    final cache = _binding._imageCache.putIfAbsent(surfaceId, () => {});
    for (final imageId in document.imageIds) {
      if (_sentImages.contains(imageId) || _loadingImages.contains(imageId)) {
        continue;
      }
      final cached = cache[imageId];
      if (cached != null) {
        _sentImages.add(imageId);
        _send({'type': 'image', 'image_id': imageId, 'data_url': cached});
        continue;
      }
      _loadingImages.add(imageId);
      unawaited(() async {
        try {
          final image = await gateway.getImage(surfaceId, imageId);
          final url = await _binding.displayCopy(
            base64Decode(image.dataBase64 ?? ''),
          );
          if (url == null) {
            _binding.store.log(
              'canvas_image_unusable',
              surfaceId: surfaceId,
              reason: imageId,
            );
            return;
          }
          cache[imageId] = url;
          if (_disposed || !_pageReady) return;
          _sentImages.add(imageId);
          await _send({'type': 'image', 'image_id': imageId, 'data_url': url});
        } catch (_) {
          _binding.store.log(
            'canvas_image_failed',
            surfaceId: surfaceId,
            reason: imageId,
          );
        } finally {
          _loadingImages.remove(imageId);
        }
      }());
    }
  }

  // ── Edits from the page ─────────────────────────────────────────────

  void _onOps(Map<String, dynamic> fields) {
    final localSeq = fields['local_seq'] as int;
    final ops = [
      for (final op in fields['ops'] as List)
        Map<String, dynamic>.from(op as Map),
    ];
    if (mode == CanvasMode.read ||
        _pending.length >= ChatCanvasBinding.maxQueuedBatches) {
      // Editing gestures change nothing in read-only mode.
      unawaited(_reject(localSeq, 'read_only'));
      return;
    }
    _pending.add(
      _Batch(
        localSeq: localSeq,
        baseRevision: fields['base_revision'] as int,
        ops: ops,
        requestId: _binding._newRequestId(),
      ),
    );
    _relabelSelection(ops);
    _refreshMode();
    _notify();
    unawaited(_pump());
  }

  /// The owner's own edit renamed or deleted something that is selected:
  /// the chip follows at once. The page only reports the selection when
  /// which elements are selected changes.
  void _relabelSelection(List<Map<String, dynamic>> ops) {
    if (_selectionIds.isEmpty) return;
    final labels = {
      for (final (index, id) in _selectionIds.indexed)
        id: index < _selectionLabels.length ? _selectionLabels[index] : '',
    };
    var changed = false;
    for (final op in ops) {
      final id = op['id'];
      if (!labels.containsKey(id)) continue;
      final patch = op['patch'];
      if (op['op'] == 'delete') {
        labels.remove(id);
        changed = true;
      } else if (op['op'] == 'update' &&
          patch is Map &&
          patch['label'] is String &&
          patch['label'] != labels[id]) {
        labels[id as String] = patch['label'] as String;
        changed = true;
      }
    }
    if (!changed) return;
    _selectionIds = labels.keys.toList();
    _selectionLabels = labels.values.toList();
    _publishSelection();
  }

  Future<void> _pump() async {
    final gateway = _binding._gateway;
    if (_inFlight || _pending.isEmpty || gateway == null || _disposed) return;
    if (!_binding.connected) return;
    _retry?.cancel();
    final batch = _pending.first;
    _inFlight = true;
    try {
      final revision = await gateway.apply(
        surfaceId: surfaceId,
        baseRevision: batch.baseRevision,
        requestId: batch.requestId,
        ops: batch.ops,
      );
      if (_disposed) return;
      if (_pending.isNotEmpty && identical(_pending.first, batch)) {
        _pending.removeFirst();
      }
      _accepted(batch, revision);
    } on JsonRpcError catch (error) {
      if (_disposed) return;
      if (error.code == null) {
        _unanswered();
        return;
      }
      final refusal = CanvasRefusal.fromErrorData(error.data);
      _binding.store.log(
        'canvas_refused',
        surfaceId: surfaceId,
        reason: refusal.reason == CanvasRefusalReason.other
            ? 'error'
            : refusal.reason.wire,
      );
      await _refused(batch, refusal);
    } catch (_) {
      if (_disposed) return;
      _unanswered();
      return;
    } finally {
      _inFlight = false;
    }
    if (_disposed) return;
    _refreshMode();
    _notify();
    _onStoreChanged();
    unawaited(_pump());
  }

  /// No answer came back: the batch stays first in the queue and is sent
  /// again, with the same `request_id`, after a pause or on reconnect.
  void _unanswered() {
    _binding.store.log('canvas_unanswered', surfaceId: surfaceId);
    _retry?.cancel();
    if (_binding.connected) {
      _retry = Timer(_binding.retryDelay, () => unawaited(_pump()));
    }
    _notify();
  }

  void _accepted(_Batch batch, int revision) {
    _pageRevision = revision;
    // The store's copy, so the preview follows at once. The gateway's own
    // patch event for this revision then arrives as a duplicate.
    if (revision > batch.baseRevision &&
        _envelope?.revision == batch.baseRevision) {
      _binding.store.applyEvent(SurfaceEventType.patch, {
        'surface_id': surfaceId,
        'base_revision': batch.baseRevision,
        'revision': revision,
        'ops': batch.ops,
      });
    }
    _send({'type': 'ack', 'local_seq': batch.localSeq, 'revision': revision});
    if (_note?.kind == CanvasNoteKind.editsNotSaved ||
        _note?.kind == CanvasNoteKind.editRefused ||
        _note?.kind == CanvasNoteKind.limitExceeded) {
      _note = null;
    }
  }

  Future<void> _refused(_Batch batch, CanvasRefusal refusal) async {
    // The page drops everything it queued behind a rejected batch, and so
    // does the app: those batches were built on a document that is gone.
    _pending.clear();
    _note = switch (refusal.reason) {
      CanvasRefusalReason.staleRevision => const CanvasNote(
        CanvasNoteKind.editsNotSaved,
      ),
      CanvasRefusalReason.limitExceeded => CanvasNote(
        CanvasNoteKind.limitExceeded,
        detail: refusal.limit,
      ),
      _ => const CanvasNote(CanvasNoteKind.editRefused),
    };
    await _readAgain();
    if (_disposed) return;
    await _reject(
      batch.localSeq,
      refusal.reason == CanvasRefusalReason.other
          ? 'error'
          : refusal.reason.wire,
    );
  }

  /// Reads the surface from the gateway and waits for the store to hold
  /// the answer.
  Future<void> _readAgain() async {
    final store = _binding.store;
    await store.repair(surfaceId);
    if (!(store.entry(surfaceId)?.loading ?? false)) return;
    final done = Completer<void>();
    void listener() {
      if (!(store.entry(surfaceId)?.loading ?? false) && !done.isCompleted) {
        done.complete();
      }
    }

    store.addListener(listener);
    try {
      await done.future.timeout(const Duration(seconds: 20), onTimeout: () {});
    } finally {
      store.removeListener(listener);
    }
  }

  /// Tells the page its batch was refused, with the document to show.
  Future<void> _reject(int localSeq, String reason) async {
    final envelope = _envelope;
    final document = CanvasDocument.ofPayload(envelope?.payload);
    if (envelope == null || document == null) return;
    _pageRevision = envelope.revision;
    await _send({
      'type': 'reject',
      'local_seq': localSeq,
      'reason': reason,
      'document': document.json,
      'revision': envelope.revision,
    });
    _notify();
  }

  // ── Changes from the gateway ────────────────────────────────────────

  void _notePatch(int base, int revision, List<Map<String, dynamic>> ops) {
    _patches[revision] = (base, ops);
    if (_patches.length > 64) {
      _patches.remove(_patches.keys.reduce((a, b) => a < b ? a : b));
    }
  }

  void _onStoreChanged() {
    if (_disposed) return;
    _refreshMode();
    // While a batch of the page's is unanswered the page must not be moved:
    // its answer (ack or reject) settles what the page holds.
    if (!_pageReady || _inFlight || _pending.isNotEmpty) return;
    final envelope = _envelope;
    final held = _pageRevision;
    if (envelope == null || held == null || !envelope.hasPayload) return;
    if (envelope.revision == held) return;
    if (envelope.revision < held) {
      // The store missed the event for an edit the page already made.
      if (!(_binding.store.entry(surfaceId)?.loading ?? false)) {
        unawaited(_binding.store.repair(surfaceId));
      }
      return;
    }
    // Hand the page each recorded patch in revision order.
    final chain = <(int, List<Map<String, dynamic>>)>[];
    var cursor = held;
    while (cursor < envelope.revision) {
      final next = _patches.entries
          .where((entry) => entry.value.$1 == cursor)
          .map((entry) => (entry.key, entry.value.$2))
          .firstOrNull;
      if (next == null) break;
      chain.add(next);
      cursor = next.$1;
    }
    if (cursor != envelope.revision) {
      // A snapshot or a repair replaced the copy: the page starts over.
      _sendInit();
      return;
    }
    for (final (revision, ops) in chain) {
      _send({'type': 'apply', 'ops': ops, 'revision': revision});
    }
    _pageRevision = envelope.revision;
    final document = CanvasDocument.ofPayload(envelope.payload);
    if (document != null) _sendImages(document);
    // Labels of the selection may have changed, or its elements gone.
    if (document != null && _selectionIds.isNotEmpty) {
      final ids = <String>[], labels = <String>[];
      for (final id in _selectionIds) {
        final element = document.element(id);
        if (element == null) continue;
        ids.add(id);
        labels.add(element.label);
      }
      _selectionIds = ids;
      _selectionLabels = labels;
      _publishSelection();
    }
    _notify();
  }

  void _refreshMode() {
    final mode = this.mode;
    if (_pageReady && _pageMode != mode) {
      _pageMode = mode;
      _send({'type': 'set_mode', 'mode': mode.wire});
      _notify();
    }
  }

  void _onFacts(Map<String, dynamic> facts) {
    if (_pageReady && facts.isNotEmpty) {
      _send({'type': 'facts', 'facts': facts});
    }
  }

  void _onHint(CanvasHintEvent hint) {
    final document = CanvasDocument.ofPayload(_envelope?.payload);
    if (hint.viewport != null) _viewport = hint.viewport;
    if (hint.select case final ids?) {
      _selectionIds = ids;
      _selectionLabels = [
        for (final id in ids) document?.element(id)?.label ?? '',
      ];
      _publishSelection();
    }
    if (_pageReady) {
      _send({
        'type': 'hint',
        'select': ?hint.select,
        'viewport': ?hint.viewport?.toJson(),
      });
    }
    _notify();
  }

  void _onConnectionChanged() {
    _refreshMode();
    if (!_binding.connected) {
      _watching = false;
      _retry?.cancel();
    }
    _notify();
  }

  void _onSessionBound() {
    _watching = false;
    if (_page != null) _watch();
    _refreshMode();
    unawaited(_pump());
    _notify();
  }

  void _watch() {
    final gateway = _binding._gateway;
    if (gateway == null || _watching || !_binding.connected) return;
    _watching = true;
    unawaited(() async {
      try {
        final result = await gateway.watch(surfaceId);
        if (_disposed) return;
        _binding.store.applyCanvasFacts(
          surfaceId,
          result.facts,
          replaceAll: true,
        );
        _onFacts(result.facts);
      } catch (_) {
        _watching = false;
        _binding.store.log('canvas_watch_failed', surfaceId: surfaceId);
      }
    }());
  }

  void _unwatch() {
    final gateway = _binding._gateway;
    final was = _watching;
    _watching = false;
    if (gateway == null || !was) return;
    unawaited(gateway.unwatch(surfaceId).then<void>((_) {}, onError: (_) {}));
  }

  // ── Explicit actions ────────────────────────────────────────────────

  /// The page's `action` message: the only path from the canvas to
  /// anything outside its document.
  Future<void> _onAction(String name, String elementId) async {
    final envelope = _envelope;
    final document = CanvasDocument.ofPayload(envelope?.payload);
    final element = document?.element(elementId);
    if (envelope == null || element == null) {
      _setNote(const CanvasNote(CanvasNoteKind.refUnavailable));
      return;
    }
    if (name == CanvasAction.openRef) {
      await _openRef(element, envelope);
      return;
    }
    // `start_thread` and `ask_about` are surface actions for the agent
    // (contract C9a). The envelope lists what the surface takes: an action
    // it does not list would be refused, so it is not sent.
    final send = _binding.sendAction;
    if (send == null || !envelope.actions.contains(name)) {
      _binding.store.log(
        'canvas_action_unavailable',
        surfaceId: surfaceId,
        reason: name,
      );
      _setNote(const CanvasNote(CanvasNoteKind.actionUnavailable));
      return;
    }
    final accepted = await send(
      surfaceId,
      name,
      CanvasAction.context(elementId: element.id, label: element.label),
    );
    if (_disposed) return;
    // The chat drawer shows an Ask and its reply itself (openspec
    // android-canvas-chat-drawer): no note then.
    final shown =
        accepted && (_binding.onActionAccepted?.call(surfaceId, name) ?? false);
    if (shown) return;
    // The reply comes in the chat, which a full-screen workspace covers.
    _setNote(
      CanvasNote(
        accepted ? CanvasNoteKind.actionSent : CanvasNoteKind.actionFailed,
      ),
    );
  }

  /// Opens what a card refers to. The id in `ref` was written by the model
  /// (or typed by the owner), so it is not followed on its word:
  ///
  /// - the gateway must have read the thing, and said so in the card's
  ///   fact (`stale: false`). A ref it could not resolve opens nothing;
  /// - the owner is shown what will be opened (its kind, and the title the
  ///   gateway read, not the card's own label) and has to agree.
  ///
  /// A `bead` has no screen: its facts are shown in a sheet, which is the
  /// same information and navigates nowhere.
  Future<void> _openRef(CanvasElement element, SurfaceEnvelope envelope) async {
    final ref = element.ref;
    final context = _context?.call();
    if (ref == null || context == null || !context.mounted) {
      _setNote(const CanvasNote(CanvasNoteKind.refUnavailable));
      return;
    }
    final fact = CanvasFact.parse(
      canvasFactsOfPayload(envelope.payload)[element.id],
    );
    if (fact.stale) {
      _binding.store.log(
        'canvas_ref_stale',
        surfaceId: surfaceId,
        reason: ref.kind,
      );
      _setNote(const CanvasNote(CanvasNoteKind.refStale));
      return;
    }
    final openers = _binding.openers;
    var opened = false;
    try {
      if (ref.kind == 'bead' && openers.openBead == null) {
        final sheet = _binding.factsSheet;
        if (sheet != null) {
          await sheet(context, card: element, fact: fact);
          opened = true;
        }
      } else {
        final open = switch (ref.kind) {
          'thread' => openers.openThread,
          'session' => openers.openSession,
          'artifact' => openers.openArtifact,
          'bead' => openers.openBead,
          _ => null,
        };
        final confirm = _binding.confirmOpenRef;
        if (open != null && confirm != null) {
          final title = (fact.title ?? '').trim();
          final agreed = await confirm(
            context,
            kind: ref.kind,
            title: title,
            id: ref.id,
          );
          if (!agreed) return;
          final still = _context?.call();
          if (_disposed || still == null || !still.mounted) return;
          opened = await open(still, ref.id);
        }
      }
    } catch (_) {
      opened = false;
    }
    if (!opened && !_disposed) {
      _binding.store.log(
        'canvas_ref_unavailable',
        surfaceId: surfaceId,
        reason: ref.kind,
      );
      _setNote(const CanvasNote(CanvasNoteKind.refUnavailable));
    }
  }

  // ── Export and images ───────────────────────────────────────────────

  /// Asks the page for a PNG and offers it to the share sheet.
  Future<void> exportAndShare() async {
    final share = _binding.shareImage;
    if (!_pageReady || share == null) {
      _setNote(const CanvasNote(CanvasNoteKind.exportFailed));
      return;
    }
    final id = _binding._newRequestId();
    final result = Completer<Uint8List?>();
    _exports[id] = result;
    Uint8List? png;
    if (await _send({'type': 'export_request', 'id': id})) {
      png = await result.future.timeout(
        const Duration(seconds: 20),
        onTimeout: () => null,
      );
    }
    _exports.remove(id);
    if (_disposed) return;
    if (png == null) {
      _setNote(const CanvasNote(CanvasNoteKind.exportFailed));
      return;
    }
    try {
      await share(png, _envelope?.title ?? '');
    } catch (_) {
      _setNote(const CanvasNote(CanvasNoteKind.exportFailed));
    }
  }

  /// Lets the owner pick an image, stores it with the gateway and hands
  /// the page its display copy. The page then offers it for placing.
  Future<void> addImage() async {
    final gateway = _binding._gateway;
    final pick = _binding.pickImage;
    if (gateway == null || pick == null || mode == CanvasMode.read) return;
    try {
      final bytes = await pick();
      if (bytes == null || _disposed) return;
      if (bytes.length > CanvasLimits.maxImageBytes) {
        _setNote(
          const CanvasNote(
            CanvasNoteKind.limitExceeded,
            detail: CanvasLimits.imageBytes,
          ),
        );
        return;
      }
      if (canvasImageType(bytes) == null) {
        _setNote(
          const CanvasNote(
            CanvasNoteKind.limitExceeded,
            detail: CanvasLimits.imageTypesName,
          ),
        );
        return;
      }
      final stored = await gateway.putImage(surfaceId, bytes);
      final url = await _binding.displayCopy(bytes);
      if (_disposed) return;
      if (url == null) {
        _setNote(const CanvasNote(CanvasNoteKind.imageFailed));
        return;
      }
      _binding._imageCache.putIfAbsent(surfaceId, () => {})[stored.imageId] =
          url;
      _sentImages.add(stored.imageId);
      await _send({
        'type': 'image',
        'image_id': stored.imageId,
        'data_url': url,
      });
    } on JsonRpcError catch (error) {
      final refusal = CanvasRefusal.fromErrorData(error.data);
      _setNote(
        refusal.reason == CanvasRefusalReason.limitExceeded
            ? CanvasNote(CanvasNoteKind.limitExceeded, detail: refusal.limit)
            : const CanvasNote(CanvasNoteKind.imageFailed),
      );
    } catch (_) {
      _setNote(const CanvasNote(CanvasNoteKind.imageFailed));
    }
  }

  void _dispose() {
    detach();
    _disposed = true;
    _retry?.cancel();
    super.dispose();
  }
}

/// Gives the canvas renderer its chat's [ChatCanvasBinding]. Placed around
/// every surface card and workspace by the chat's surfaces binding.
class CanvasScope extends InheritedWidget {
  const CanvasScope({required this.binding, required super.child, super.key});

  final ChatCanvasBinding binding;

  static ChatCanvasBinding? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CanvasScope>()?.binding;

  @override
  bool updateShouldNotify(CanvasScope oldWidget) =>
      !identical(oldWidget.binding, binding);
}

// Chat screen with real-time streaming via REST API.
// Uses REST endpoints: POST /api/sessions/{id}/chat and
// GET /api/sessions/{id}/messages.
import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart'
    show
        RenderSliverMultiBoxAdaptor,
        ScrollDirection,
        SliverMultiBoxAdaptorParentData;
import 'package:flutter/semantics.dart'
    show CustomSemanticsAction, FocusSemanticEvent, SemanticsService;

import '../artifacts/artifact_full_view.dart';
import '../artifacts/chat_visual_controller.dart';
import '../artifacts/chat_visual_scope.dart';
import '../artifacts/design_artifact.dart';
import '../expressive/expressive.dart';
import '../theme/hermes_theme.dart';
import '../widgets/markdown_tables.dart';
import '../widgets/reply_footer.dart';
import '../widgets/reply_quote_view.dart';
import '../widgets/text_only_turn_mark.dart';
import '../widgets/hermes_components.dart';
import '../widgets/scope_decision_card.dart';
import '../widgets/session_name_dialog.dart';

import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

import '../controllers/voice_composer_controller.dart';
import '../services/connection_manager.dart';
import '../services/attachment_draft_service.dart';
import '../services/composer_draft_store.dart';
import '../services/chat_model_override_store.dart';
import '../services/agent_credential_service.dart';
import '../services/agent_threads_controller.dart';
import '../services/chat_density_preference.dart';
import '../services/chat_history_window.dart';
import '../services/desktop_gateway_client.dart';
import '../services/session_scope_draft_store.dart';
import '../services/reply_branch.dart';
import '../services/gateway_turn_application_controller.dart';
import '../services/gateway_turn_coordinator.dart';
import '../services/gateway_turn_recovery.dart';
import '../services/gateway_turn_ui_projection.dart';
import '../services/remote_files_client.dart';
import '../services/turn_notification_service.dart';
import '../services/notification_prefs.dart';
import '../services/thread_wire.dart';
import '../services/voice_composer_adapter.dart';
import '../services/ws_client.dart';
import '../utils/session_title_sync.dart';
import '../utils/prompt_send_outcome.dart';
import '../utils/chat_header.dart';
import '../utils/chat_inline_images.dart';
import '../utils/media_tags.dart';
import '../utils/reply_quote.dart';
import '../utils/copy_feedback.dart';
import '../models/attachment_draft.dart';
import '../models/session_scope.dart';
import '../models/chat_connection_status.dart';
import '../models/context_window.dart';
import '../models/gateway_activity.dart';
import '../models/gateway_approval.dart';
import '../models/connection_card_record.dart';
import '../services/approval_card_controller.dart';
import '../services/approval_card_store.dart';
import '../widgets/terminal_approval_card.dart';
import '../widgets/approval_notice.dart';
import '../services/approval_notice.dart';
import '../services/app_notices.dart';
import '../services/model_progress.dart';
import '../widgets/model_progress_line.dart';
import '../widgets/live_step_card.dart';
import '../widgets/legacy_transport_notice.dart';
import '../widgets/now_line.dart';
import '../models/gateway_connection_request.dart';
import '../services/connection_card_store.dart';
import '../services/gateway_notice_store.dart';
import '../widgets/gateway_connection_card.dart';
import '../models/gateway_clarify.dart';
import '../models/gateway_insight.dart';
import '../models/gateway_sensitive_prompt.dart';
import '../models/gateway_turn_contract.dart';
import '../models/projects_tree_overview.dart';
import '../services/turn_fold_pins.dart';
import '../utils/chat_display_items.dart';
import '../utils/chat_history_scroll.dart';
import '../utils/message_content.dart';
import '../utils/reader_anchor.dart';
import '../utils/responsive.dart';
import '../utils/tool_activity_summary.dart';
import '../utils/turn_recovery_fallback.dart';
import 'files_screen.dart';
import '../widgets/activity_detail_sheet.dart';
import '../widgets/activity_row.dart';
import '../widgets/improvement_bubble.dart';
import '../widgets/chat_title_block.dart';
import '../widgets/markdown_code_block.dart';
import '../widgets/chat_composer.dart';
import '../widgets/chat_model_sheet.dart';
import '../widgets/route_error_row.dart';
import '../widgets/floating_composer.dart';
import '../utils/model_picker_filter.dart';
import '../utils/model_routes.dart';
import '../widgets/chat_end_affordance.dart';
import '../surfaces/canvas/canvas_binding.dart';
import '../surfaces/canvas/canvas_chrome.dart';
import '../surfaces/canvas/canvas_gateway.dart';
import '../surfaces/canvas/canvas_reply_tracker.dart';
import '../surfaces/canvas/canvas_wire.dart' show CanvasAction;
import '../surfaces/mcp_app/mcp_app_binding.dart';
import '../surfaces/mock/mock_binding.dart';
import '../surfaces/mock/mock_device_posters.dart';
import '../surfaces/chat_surfaces_binding.dart';
import '../surfaces/chat_view_restoration.dart';
import '../surfaces/surface_file_ref.dart';
import '../surfaces/surface_follow_up.dart';
import '../surfaces/surface_wire.dart'
    show SurfaceCloseReason, SurfaceEvent, SurfaceStatus, SurfaceStatusEvent;
import '../surfaces/workspace/surface_workspace.dart';
import '../surfaces/workspace/workspace_chat_drawer.dart';
import '../trusted_host/trusted_host_controller.dart';
import '../widgets/chat_threads_binding.dart';
import '../widgets/gateway_clarify_card.dart';
import '../models/inline_request.dart';
import '../widgets/gateway_insight_card.dart';
import '../widgets/gateway_secret_card.dart';
import '../widgets/chat_inline_image.dart';
import '../widgets/media_artifact_card.dart';
import '../widgets/message_copy_pill.dart';
import '../widgets/message_selection_area.dart';
import '../widgets/sent_image_wrap.dart';
import '../widgets/transcript_edge_fade.dart';
import '../models/agent_thread.dart';
import '../widgets/thread_tray.dart';
import '../widgets/turn_fold.dart';

import 'package:hermes_android/core/l10n/l10n.dart';

import '../chat_icons/chat_icon_labeller.dart';
import '../chat_icons/chat_icon_store.dart';
import '../chat_icons/chat_mark.dart';
import '../../main.dart';
import 'restorable_routes.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The user's bubble sits on the scheme's primary container with its paired
/// on-color, so it follows the active palette and keeps the contrast Material
/// guarantees for that pair.
Color hermesUserMessageBubbleBackground(ColorScheme scheme) =>
    scheme.primaryContainer;
Color hermesUserMessageForeground(ColorScheme scheme) =>
    scheme.onPrimaryContainer;

/// The assistant's bubble: a tonal surface container with on-surface text.
Color hermesAssistantMessageBubbleBackground(ColorScheme scheme) =>
    scheme.surfaceContainerHigh;

/// Recovery v2 opens a new server session and cannot yet target an existing
/// Gateway session. Keep it confined to locally-created drafts; a session from
/// `GET /sessions` must submit through the legacy transport that accepts its
/// exact session id. A Project draft also uses legacy until `session.open`
/// supports `cwd`, since stock Hermes files it by the creation cwd.
@visibleForTesting
bool shouldUseRecoveryV2ForSession(
  Session session, {
  String? projectWorkingDirectory,
}) =>
    session.isLocalDraft &&
    (projectWorkingDirectory?.trim().isNotEmpty != true);

/// Avoid opening the same local draft once through the legacy client's
/// `session.create` path and again through recovery v2's `session.open` path.
/// If recovery v2 is explicitly unsupported, the local draft may safely fall
/// back to the legacy transport and establish its first server session there.
@visibleForTesting
bool shouldEstablishLegacyDesktopSession(
  Session session, {
  required bool legacyTransportFallback,
}) => !session.isLocalDraft || legacyTransportFallback;

/// Whether a reply branch goes to the legacy gateway session. Only a new
/// chat that the recovery transport owns has no legacy session to branch
/// from; a new chat without one (a Project draft, a gateway with no
/// recovery transport) is created and run through the legacy client, so it
/// branches there like any stored chat.
@visibleForTesting
bool replyBranchUsesLegacySession(
  Session session, {
  required bool hasRecoverySession,
  required bool legacyTransportFallback,
}) =>
    !hasRecoverySession ||
    shouldEstablishLegacyDesktopSession(
      session,
      legacyTransportFallback: legacyTransportFallback,
    );

const _reasoningEffortOptions = <String>[
  'none',
  'minimal',
  'low',
  'medium',
  'high',
  'xhigh',
  'max',
  'ultra',
];

enum _ResponseTransport { none, rest, desktop }

/// How far the chat's own turn has got on the gateway, read from the order
/// of the session's frames: none seen yet (`idle`), its `message.start` seen
/// (`started`), its terminal frame seen (`ended`), or another turn started
/// after that (`passed`). The gateway runs one turn of a session at a time,
/// so a turn that starts after `ended` is another turn, even while the chat
/// is still settling its own.
enum _OwnTurnWire { idle, started, ended, passed }

/// mock: a send of the Studio's comments in flight (openspec mock-studio
/// MS7).
typedef _MockSend = ({
  Map<String, dynamic>? context,
  Completer<bool> sent,
  VoidCallback? onRefused,
});

@visibleForTesting
typedef TestRemotePromptSubmit = Future<void> Function({
  required String sessionId,
  required String text,
  required StreamCallback onEvent,
  required void Function() onSent,
});

@visibleForTesting
typedef TestRemotePromptSurfaceContext = void Function(
  Map<String, dynamic>? surfaceContext,
);

@visibleForTesting
typedef TestRemoteAttachmentUpload = Future<AttachmentUploadReceipt> Function({
  required AttachmentDraft draft,
  required String dataUrl,
});

/// Loads the gateway's authoritative chat-to-Project placement in tests.
@visibleForTesting
typedef TestProjectOverviewLoader = Future<ProjectsTreeOverview> Function();

/// The result of looking up a chat in an authoritative Projects tree.
///
/// [known] distinguishes a chat explicitly filed under Home (known, with no
/// Project name) from a chat absent from a response that may have raced its
/// first server-side persistence (unknown). The latter must not erase a valid
/// navigation-time Project label.
@visibleForTesting
class ChatProjectHeaderResolution {
  final bool known;
  final String? projectName;

  const ChatProjectHeaderResolution._({
    required this.known,
    required this.projectName,
  });

  static const unknown = ChatProjectHeaderResolution._(
    known: false,
    projectName: null,
  );

  const ChatProjectHeaderResolution.known(this.projectName) : known = true;
}

/// Resolves the first canonical session id present in [overview].
///
/// Callers pass the gateway's stored id before any draft/mobile id. This makes
/// the durable record authoritative after `session.open` reconciliation while
/// still supporting existing sessions whose app id is already the stored id.
@visibleForTesting
ChatProjectHeaderResolution resolveChatProjectHeader(
  ProjectsTreeOverview overview,
  Iterable<String> sessionIds,
) {
  for (final rawId in sessionIds) {
    final id = rawId.trim();
    if (id.isEmpty) continue;
    final ownerId = overview.sessionProjects[id];
    if (ownerId == null) continue;
    if (ownerId == ProjectsTreeOverview.noProjectId) {
      return const ChatProjectHeaderResolution.known(null);
    }
    return ChatProjectHeaderResolution.known(overview.ownerLabelOf(id));
  }
  return ChatProjectHeaderResolution.unknown;
}

@visibleForTesting
typedef TestComposerDraftReader = Future<String?> Function({
  required String connectionId,
  required String sessionId,
});

/// Mutable holder that lets a test reach the ChatScreen's Desktop
/// connection-state handler when no real gateway is configured. The screen
/// fills [handler] in `initState`; the test then calls it with the state
/// transitions a reconnecting `DesktopGatewayClient` would emit.
@visibleForTesting
class TestDesktopConnectionHook {
  void Function(DesktopConnectionState state)? handler;
}

/// Test seam for session-scoped terminal events that arrive after the
/// prompt.submit listener was detached by a socket close.
@visibleForTesting
class TestDesktopAsyncEventHook {
  void Function(StreamEvent event)? handler;

  /// The same handler with the mobile session id the transport resolved,
  /// so a test can deliver another chat's event.
  void Function(String mobileSessionId, StreamEvent event)? sessionHandler;
}

class _PendingSensitivePrompt {
  final GatewaySensitivePromptRequest request;
  final int responseGeneration;

  const _PendingSensitivePrompt(this.request, this.responseGeneration);
}

class _PendingClarifyPrompt {
  final GatewayClarifyRequest request;
  final int responseGeneration;

  const _PendingClarifyPrompt(this.request, this.responseGeneration);
}

/// The widest the transcript's text column grows: longer lines are hard
/// to read on the unfolded screen.
const double kChatReadingWidth = 720;

/// What a chat starts as it opens, besides showing the transcript.
enum ChatOpenAction {
  none,

  /// Start dictation in the composer.
  voice,

  /// Open the attachment picker.
  attach,
}

class ChatScreen extends StatefulWidget {
  final SavedConnection connection;
  final Session session;

  /// The server-owned Project ID this chat was opened from, when known.
  final String? projectId;

  /// The server-owned Project this chat was opened from, when known.
  /// `null` stays explicit as Unassigned in the sticky context header.
  final String? projectName;

  /// The owning Project's working directory on the gateway host. Forwarded as
  /// `cwd` when this chat's session is created, so a Project chat runs inside
  /// the project folder — stock Hermes derives project membership from the
  /// session cwd (`project_for_path`), so the cwd is the filing.
  final String? projectWorkingDirectory;

  /// True when opened explicitly as a projectless Quick Chat.
  final bool isQuickChat;

  /// Raises the keyboard in the composer as the chat opens: Home's "Ask
  /// Hermes" promises a chat ready to type into.
  final bool autofocusComposer;

  /// Optional text supplied by Android's share sheet. It only prefills the
  /// composer; sending remains an explicit user action.
  final String? initialComposerText;

  /// What the chat starts as it opens: Home's launcher composer opens a new
  /// chat already listening (its mic) or picking an attachment (its +).
  final ChatOpenAction openAction;

  /// Validated app-private files supplied by Android's share sheet.
  final List<AttachmentDraft> initialAttachmentDrafts;

  final GatewayTurnApplicationController? turnApplicationController;

  @visibleForTesting
  final GatewayTurnApplicationSession? testTurnApplicationSession;

  @visibleForTesting
  final ApiClient? testApiClient;

  @visibleForTesting
  final AttachmentDraftService? testAttachmentDraftService;

  @visibleForTesting
  final TestRemotePromptSubmit? testRemotePromptSubmit;

  /// The `surface_context` a send over [testRemotePromptSubmit] carries,
  /// as the gateway transport would send it on `prompt.submit`.
  @visibleForTesting
  final TestRemotePromptSurfaceContext? testRemotePromptSurfaceContext;

  @visibleForTesting
  final Future<String?> Function()? testServerFilePicker;

  @visibleForTesting
  final TestRemoteAttachmentUpload? testRemoteAttachmentUpload;

  @visibleForTesting
  final List<AttachmentDraft> testInitialAttachmentDrafts;

  @visibleForTesting
  final TestComposerDraftReader? testComposerDraftReader;

  @visibleForTesting
  final VoiceComposerAdapter? testVoiceComposerAdapter;

  /// Lets a test observe what the chat posts to Android when a turn settles,
  /// without touching the notification platform channel.
  @visibleForTesting
  final TurnNotificationService? testTurnNotifications;

  /// Passed by tests when no real Desktop gateway is configured: the
  /// screen attaches its connection-state handler to this hook in
  /// `initState`, so a test can drive drop-during-turn → reconnect →
  /// resync transitions without a live socket.
  @visibleForTesting
  final TestDesktopConnectionHook? testDesktopConnectionHook;

  @visibleForTesting
  final ChatConnectionStatus? testChatConnectionStatus;

  @visibleForTesting
  final TestDesktopAsyncEventHook? testDesktopAsyncEventHook;

  /// Test seam: the chat's remaining-context samples, in place of the
  /// desktop gateway's tracker.
  @visibleForTesting
  final ValueListenable<ContextWindowSample?>? testContextWindow;

  /// Test hook: the clock the connection card's deadline is read against.
  final DateTime Function()? testConnectionClock;

  /// Supplies an authoritative Projects tree without a real gateway.
  @visibleForTesting
  final TestProjectOverviewLoader? testProjectOverviewLoader;

  /// Invoked on every `_ensureDesktopSession()` call so a test can assert
  /// the reattach resync actually re-bound the session.
  @visibleForTesting
  final VoidCallback? testDesktopSessionEnsured;

  /// Observes the project-cwd binding before a legacy draft's first prompt.
  @visibleForTesting
  final Future<void> Function(String sessionId, String cwd)?
  testLegacyProjectSessionEnsure;

  /// Stands in for the REST read of the stored session the title sync
  /// reconciles against.
  @visibleForTesting
  final Future<Map<String, dynamic>> Function(String storedSessionId)?
  testSessionTitleReader;

  /// Test seam mirroring `DesktopGatewayClient.storedSessionKeyFor`: maps
  /// the mobile session id to the gateway's stored DB key so a test can
  /// assert the reattach history refetch targets the stored identity.
  @visibleForTesting
  final String? Function(String mobileSessionId)? testStoredSessionKey;

  /// Lets widget tests observe the exact stored-session scope bound to an
  /// artifact tap without opening a real dashboard connection.
  @visibleForTesting
  final RemoteFilesDataSource Function(String storedSessionId)?
  testMediaFilesClient;

  /// Stands in for the artifact WebView in full view (widget tests cannot
  /// run a platform view).
  @visibleForTesting
  final Widget Function(Uint8List bytes)? testArtifactPreviewBuilder;

  /// Stands in for the gateway's thread and coordinator-mode calls. The
  /// screen treats the session as bound from the start.
  @visibleForTesting
  final AgentThreadsGateway? testThreadsGateway;

  /// Test seam: stands in for the gateway's UI surface calls.
  final SurfacesGateway? testSurfacesGateway;

  /// Stands in for the canvas page's WebView (tests).
  final TrustedHostBackend Function()? testCanvasPageBackend;

  /// Stands in for the gateway's exact branch at a reply.
  @visibleForTesting
  final ReplyBranchRequest? testReplyBranchRequest;

  /// Observes opening the chat a reply branch created, instead of pushing
  /// a real chat screen.
  @visibleForTesting
  final void Function(BuildContext context, ReplyBranchResult branch)?
  testOpenBranchedChat;

  @visibleForTesting
  final SessionScopeDraftStore? testScopeDraftStore;

  @visibleForTesting
  final ScopeDecisionSubmit? testScopeDecisionSubmit;

  const ChatScreen({
    required this.connection,
    required this.session,
    this.projectId,
    this.projectName,
    this.projectWorkingDirectory,
    this.isQuickChat = false,
    this.autofocusComposer = false,
    this.initialComposerText,
    this.initialAttachmentDrafts = const [],
    this.openAction = ChatOpenAction.none,
    this.turnApplicationController,
    this.testTurnApplicationSession,
    this.testApiClient,
    this.testAttachmentDraftService,
    this.testRemotePromptSubmit,
    this.testRemotePromptSurfaceContext,
    this.testServerFilePicker,
    this.testRemoteAttachmentUpload,
    this.testInitialAttachmentDrafts = const [],
    this.testComposerDraftReader,
    this.testVoiceComposerAdapter,
    this.testTurnNotifications,
    this.testDesktopConnectionHook,
    this.testChatConnectionStatus,
    this.testDesktopAsyncEventHook,
    this.testContextWindow,
    this.testConnectionClock,
    this.testProjectOverviewLoader,
    this.testDesktopSessionEnsured,
    this.testLegacyProjectSessionEnsure,
    this.testStoredSessionKey,
    this.testSessionTitleReader,
    this.testMediaFilesClient,
    this.testArtifactPreviewBuilder,
    this.testThreadsGateway,
    this.testSurfacesGateway,
    this.testCanvasPageBackend,
    this.testReplyBranchRequest,
    this.testOpenBranchedChat,
    this.testScopeDraftStore,
    this.testScopeDecisionSubmit,
    super.key,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  List<Map<String, dynamic>> _messages = [];
  final ChatHistoryWindow _historyWindow = ChatHistoryWindow();
  bool _loadingOlder = false;
  final List<GatewayToolActivity> _toolActivities = [];
  final ReplyBranchController _replyBranches = ReplyBranchController();

  /// Which finished turns the user unfolded or re-folded, keyed by turn id so
  /// the choice survives row eviction and a history refresh.
  final TurnFoldPins _turnFoldPins = TurnFoldPins();

  /// The chat's threads and coordinator-mode setting.
  late final ChatThreadsBinding _threads;
  late final ChatSurfacesBinding _surfaces;
  final GlobalKey _appBarKey = GlobalKey();
  double _chatTitleToolbarHeight = ChatTitleBlock.baseToolbarHeight;

  /// Held here, above the layout switch in [SurfaceWorkspaceHost], so an
  /// open workspace survives folding, unfolding and rotation.
  final SurfaceWorkspaceController _workspace = SurfaceWorkspaceController();

  /// Contextual visual replies: artifact history, what is on screen, the
  /// draft's referent and the artifact full view.
  final ChatVisualController _visual = ChatVisualController();
  final GlobalKey _transcriptKey = GlobalKey(debugLabel: 'chat-transcript');
  final GlobalKey _chatComposerKey = GlobalKey(debugLabel: 'chat-composer');
  final GlobalKey _fullViewComposerKey = GlobalKey(
    debugLabel: 'full-view-composer',
  );
  String? _lastWorkspaceId;

  // Canvas chat drawer (openspec android-canvas-chat-drawer).
  final WorkspaceChatDrawerController _canvasDrawer =
      WorkspaceChatDrawerController();
  final CanvasReplyTracker _canvasReplies = CanvasReplyTracker();
  final Expando<BuildContext> _canvasReplyProbes = Expando(
    'canvas-reply-probe',
  );
  bool _lastCanvasDrawerShown = false;
  bool _canvasDrawerWasOpen = false;
  bool _canvasReadCheckScheduled = false;
  bool _canvasScrollToEndOnOpen = false;

  /// The reply the "New" line is above, by its place after the ask.
  int? _canvasNewDividerIndex;
  Timer? _canvasSettleTimer;
  late final Listenable _threadsChanges;
  Timer? _threadHistoryRefreshTimer;
  bool _threadHistoryRefreshOwed = false;

  /// Whether a turn we did not submit has started on this session. Its
  /// history, not a potentially suppressed status notification, tells us
  /// whether it contains a process report.
  bool _externalTurnStarted = false;

  /// The own turn's place on the wire (see [_OwnTurnWire]), for the submit
  /// of [_ownTurnWireGeneration]; a new submit starts again at `idle`.
  _OwnTurnWire _ownTurnWire = _OwnTurnWire.idle;
  int _ownTurnWireGeneration = -1;

  /// The `turn_id`s the own turn's `message.start` carried, so a replayed
  /// copy of it is never taken for another turn's start.
  final Set<String> _ownTurnIds = {};
  final Map<String, GatewayNotification> _gatewayNotifications = {};
  final Map<String, Timer> _notificationTimers = {};
  late final List<GatewayNotice> _gatewayNotices;

  /// Display ids of the improvement bubbles the user opened; kept here so a
  /// bubble scrolled out of view and back keeps its state.
  final Set<String> _expandedNotices = {};
  bool _loading = true;
  late String _sessionTitle;
  late final SessionTitleSync _titleSync;
  Timer? _titleReadDebounce;
  bool _renaming = false;
  String? _error;
  late final ApiClient _client;
  late final GatewayChatClient _gateway;
  late final AttachmentDraftService _attachmentDraftService;
  late final AttachmentDraftSendCoordinator _attachmentSendCoordinator;
  late final Future<ChatModelOverrideStore> _chatModelStore;
  late final Future<AgentCredentialService> _agentCredentials;
  late final Future<void> _sessionModelRestore;
  DesktopGatewayClient? _desktopGateway;
  GatewayTurnApplicationSession? _turnApplicationSession;
  Object? _turnApplicationAsyncEventRegistration;
  Object? _turnApplicationSettledRegistration;
  Object? _turnApplicationBoundRegistration;
  DesktopConnectionState _desktopConnectionState =
      DesktopConnectionState.disconnected;
  bool _appInBackground = false;

  // Chat sending state
  final _textController = TextEditingController();

  /// Focus of the chat composer's field. The composer folds to one row
  /// while it does not have focus (chat-review-and-compose D7); a tap on
  /// the transcript that no message control takes gives it up.
  final _composerFocus = FocusNode();
  int _composerRevision = 0;
  int _clearedComposerRevision = 0;
  String? _pendingComposerPrompt;

  /// The Hermes reply the next message answers, shown above the draft
  /// (assistant-reply-actions: Reply to a specific reply). In memory only:
  /// a new chat screen starts without one.
  ReplyQuote? _replyQuote;
  final _imagePicker = ImagePicker();
  final List<AttachmentDraft> _attachmentDrafts = [];
  String? _sessionModel;
  String? _sessionProvider;
  String? _sessionReasoningEffort;
  String? _projectName;
  String? _storedSessionId;
  late final SessionScopeDraftStore _scopeDraftStore;
  SessionScope? _acknowledgedScope;
  SessionScopeDraftIntent? _draftScopeIntent;

  /// Scope decisions are transcript items at the turn that asked
  /// (hmy-06un), in arrival order.
  final List<ScopeDecisionEntry> _scopeDecisionQueue = [];
  final Map<String, String> _settledScopeDecisions = {};
  int _projectNameRefreshGeneration = 0;
  Timer? _projectNameRefreshDebounce;

  /// The workspace (cwd and Project id) the last `session.info` for this
  /// chat named. `null` until the first one, which always re-reads.
  String? _sessionInfoPlacement;
  bool _sessionModelOverride = false;
  bool _loadingModelOptions = false;
  bool _changingModel = false;
  bool _sending = false;
  bool _streaming = false;
  bool _preparingSend = false;
  GatewayTurnStatus? _gatewayTurnStatus;

  // Local model progress (hmy-zl8d): the latest `model.progress` report of
  // the running turn, the model it named, and the timing line of each
  // finished reply (by its text, so it survives a history re-read).
  ModelProgress? _modelProgress;

  /// The gateway's current step for the running turn (`status.update` kind
  /// `step`, hmy-gz1l.1) and the response it belongs to, so a step from an
  /// earlier turn never shows under a new one.
  String? _nowStep;
  int _nowStepGeneration = -1;
  int _modelProgressGeneration = -1;

  /// The turn (by response generation) whose reply already started: its
  /// later reports (a read after a tool call) show nothing.
  int _modelProgressEndedGeneration = -1;
  String? _turnModelName;
  final Map<String, ModelTurnTimings> _timingsByReply = {};
  bool _compactingValue = false;
  bool get _compacting => _compactingValue;
  set _compacting(bool value) {
    if (_compactingValue == value) return;
    _compactingValue = value;
    _syncContextWindowView();
  }

  /// The gateway's remaining-context sample for this chat; null without a
  /// desktop gateway, which hides the ring.
  ValueListenable<ContextWindowSample?>? _contextSampleSource;
  final ValueNotifier<ContextWindowView> _contextWindowView = ValueNotifier(
    ContextWindowView.unavailable,
  );
  bool _contextWindowDisposed = false;
  _ResponseTransport _activeResponseTransport = _ResponseTransport.none;
  String? _activeClientTurnId;
  bool _recoveringTurn = false;
  bool _legacyTransportFallback = false;
  LegacyTransportNotice _legacyTransportNotice = LegacyTransportNotice.none;
  bool _legacyHistoryResyncPending = false;
  bool _legacyHistoryResyncing = false;

  /// Set when a submitted legacy prompt loses its socket before completion.
  /// The server keeps the turn running detached, so authoritative history is
  /// polled until a terminal row beyond the pre-submit durable ID appears.
  bool _pendingReattachResync = false;
  bool _reattachResyncing = false;
  bool _reattachImmediateRetryRequested = false;
  bool _legacyDesktopPromptSubmitted = false;

  /// The pending reattach follows a send whose admission was never answered
  /// (hmy-mf90): until server history shows a user row past the watermark,
  /// history without it must not replace the local bubble.
  bool _reattachAwaitingUserTurn = false;
  int _reattachGeneration = 0;
  int _reattachMessageIdWatermark = 0;
  int _reattachLegacyTerminalWatermark = 0;
  int _reattachRetryAttempt = 0;
  Timer? _reattachRetryTimer;
  static const _reattachRetryBaseDelay = Duration(milliseconds: 500);
  static const _reattachRetryMaxDelay = Duration(seconds: 30);

  /// Backstop for [releaseClientAfterStreamSettles] on the dispose path: a
  /// stream that never settles must not hold this screen's HTTP client open
  /// for the life of the process.
  static const _detachedStreamCloseDeadline = Duration(minutes: 30);

  /// Bumped every time authoritative history replaces [_messages]. The submit
  /// catch path compares it against the value captured at send time to tell
  /// whether a reattach resync already made the server history
  /// authoritative before it restores the composer.
  int _historyGeneration = 0;
  int _responseGeneration = 0;
  bool _deferredHistoryRefreshPending = false;
  bool _deferredHistoryRefreshing = false;
  bool _stopResponseInFlight = false;
  final Set<String> _cancelledInteractiveRequestIds = {};
  final List<_PendingSensitivePrompt> _sensitivePromptQueue = [];
  final Set<String> _expiredSensitivePromptIds = {};
  final Set<String> _autoAnswerAttemptedIds = {};
  _PendingSensitivePrompt? _activeSensitivePrompt;
  final List<_PendingClarifyPrompt> _clarifyPromptQueue = [];
  _PendingClarifyPrompt? _activeClarifyPrompt;

  /// Clarify prompts whose answer the user submitted from their own card.
  ///
  /// The batch transport locks one answer at a time and reports the remaining
  /// question ids while that answer is still in flight, so the reconcile sees
  /// the card's own question leave the pending set. Without this record it
  /// would close the card as "no longer needed" under the answer being sent,
  /// and open the next question before the lock lands.
  final Set<String> _selfAnsweredClarifyIdentities = {};

  // Voice input / spoken replies
  final FlutterTts _flutterTts = FlutterTts();
  late final VoiceComposerController _voiceComposer;
  bool _voiceReplyEnabled = true;
  bool _awaitingVoiceReply = false;
  String? _voiceStatus;
  String? _sttLocaleId;

  // Verbose mode
  bool _verboseMode = false;

  // Chat density (bubble geometry and sender labels)
  ChatDensity _chatDensity = chatDensitySelection.value;

  // Scroll management. Short of its end, rows that grow never move the
  // line being read (transcript-placement-and-streaming P6).
  late final _scrollController = ReaderAnchorScrollController(
    holdReader: _holdReaderLine,
  );
  final _scrollCoordinator = ChatScrollCoordinator();
  final _endAffordanceController = ChatEndAffordanceController();
  bool _streamFollowScheduled = false;

  /// The transcript was at its end the last time its position moved, so it
  /// is kept there when the keyboard opens, the history is read again or a
  /// card is laid out. Scrolling away by hand clears it; content that grows
  /// below the viewport does not.
  bool _stickToEnd = true;

  /// Height of the floating composer region (card plus its margins and any
  /// canvas selection chip), measured after layout. The transcript pads its
  /// end by this much. Starts at a one-line estimate so the first frame is
  /// close.
  double _composerOverlayHeight = 132;
  double? _lastViewportDimension;

  /// The identity of each drawn transcript item, by list index, for
  /// [_holdScrollAnchor].
  List<String?> _displayItemIds = const [];
  int _displayIndexOffset = 0;
  bool _initialEndFrameScheduled = false;
  double? _initialEndLastExtent;
  int _initialEndStableFrames = 0;
  int _initialEndFramesRemaining = 0;
  // Frame budget for the initial jump-to-end: covers composer/text-field
  // layout settling at open (the composer's startup padding tween can move
  // the list extent for more frames than this once the turn-status bar is
  // gone), stopping early once the extent is stable.
  static const _initialEndFrameBudget = 30;
  static const _requiredStableEndFrames = 2;
  static const _stableExtentTolerance = 0.5;
  static final Map<String, List<GatewayNotice>> _savedGatewayNotices = {};

  late final TurnNotificationService _turnNotifications;

  @override
  void initState() {
    super.initState();
    _sessionTitle = widget.session.title;
    _titleSync = SessionTitleSync(_sessionTitle);
    WidgetsBinding.instance.addObserver(this);
    _projectName = _normalisedProjectName(widget.projectName);
    _scopeDraftStore = widget.testScopeDraftStore ?? SessionScopeDraftStore();
    _draftScopeIntent = _buildInitialScopeDraftIntent();
    _textController.addListener(_onComposerChanged);
    _workspace.addListener(_onWorkspaceChanged);
    _canvasDrawer.addListener(_onCanvasDrawerChanged);
    if (widget.initialComposerText case final shared?) {
      _textController.text = shared;
      _textController.selection = TextSelection.collapsed(
        offset: shared.length,
      );
    } else {
      // Restore this session's draft: leaving the chat must never lose it.
      final composerRevision = _composerRevision;
      final readDraft =
          widget.testComposerDraftReader ?? ComposerDraftStore.read;
      unawaited(
        readDraft(
          connectionId: widget.connection.id,
          sessionId: widget.session.id,
        ).then((draft) {
          if (!mounted || draft == null) return;
          // The user may have started typing while the read was in flight:
          // even if they cleared or sent that newer text, never resurrect the
          // older stored value just because the composer is empty again.
          if (_composerRevision != composerRevision ||
              _textController.text.isNotEmpty) {
            return;
          }
          _textController.text = draft;
          _textController.selection = TextSelection.collapsed(
            offset: draft.length,
          );
        }),
      );
    }
    _turnNotifications =
        widget.testTurnNotifications ?? TurnNotificationService.shared;
    unawaited(_turnNotifications.ensureInitialized());
    // A notification action that could not answer directly (the request is
    // owned by this screen's gateway, not the app-level controller) lands in
    // the shared store; consume it on mount and whenever it changes while
    // this chat is open — the already-mounted owner must observe it too.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _consumePendingNotificationApproval(),
    );
    pendingNotificationApprovals.addListener(
      _consumePendingNotificationApproval,
    );
    _client =
        widget.testApiClient ??
        ApiClient(
          baseUrl: widget.connection.baseUrl,
          apiKey: widget.connection.apiKey,
          pathPrefix: widget.connection.gatewayPrefix ?? '',
        );
    _gateway = GatewayChatClient(_client);
    _attachmentDraftService =
        widget.testAttachmentDraftService ?? AttachmentDraftService();
    _attachmentSendCoordinator = AttachmentDraftSendCoordinator(
      _attachmentDraftService,
    );
    _voiceComposer = VoiceComposerController(
      textController: _textController,
      adapter:
          widget.testVoiceComposerAdapter ?? SpeechToTextVoiceComposerAdapter(),
    )..addListener(_onVoiceComposerChanged);
    _attachmentDrafts
      ..addAll(widget.initialAttachmentDrafts)
      ..addAll(widget.testInitialAttachmentDrafts);
    _gatewayNotices = List<GatewayNotice>.from(
      _savedGatewayNotices[_gatewayNoticeIdentity] ?? const [],
    );
    _chatModelStore = ChatModelOverrideStore.open();
    _agentCredentials = AgentCredentialService.open();
    _sessionModelRestore = _restoreSessionModelOverride();
    final hasDashboardAuth =
        widget.connection.dashboardProxied ||
        (widget.connection.dashboardUsername?.trim().isNotEmpty == true &&
            widget.connection.dashboardPassword?.trim().isNotEmpty == true);
    if (widget.connection.desktopGatewayUrl?.trim().isNotEmpty == true ||
        hasDashboardAuth) {
      try {
        _desktopGateway = DesktopGatewayClient.fromConnection(
          widget.connection,
        );
        if (_draftScopeIntent != null) {
          _desktopGateway!.registerDraftIntent(
            widget.session.id,
            _draftScopeIntent!,
          );
        }
        _desktopGateway!.setScopeListener(_onDesktopScopeChanged);
        _desktopGateway!.setAsyncEventListener(_handleDesktopAsyncEvent);
        _desktopGateway!.setConnectionListener(_onDesktopConnectionChanged);
        _desktopGateway!.setSessionBoundListener(_onDesktopSessionBound);
        _desktopGateway!.setRunningTurnListener(_onDesktopRunningTurn);
      } on ArgumentError {
        // The regular mobile chat remains usable; selection surfaces the
        // actionable configuration error when Desktop attachments are needed.
        _desktopGateway = null;
      }
    }
    final desktopGateway = _desktopGateway;
    _threads = ChatThreadsBinding(
      gateway:
          widget.testThreadsGateway ??
          (desktopGateway == null
              ? null
              : DesktopThreadsGateway(
                  desktopGateway,
                  sessionId: widget.session.id,
                  workingDirectory: widget.projectWorkingDirectory,
                )),
      connectionIdentity: _connectionIdentity,
      connectionId: widget.connection.id,
      sessionId: widget.session.id,
      isNewChat: widget.session.isLocalDraft,
      chatTitle: () => _sessionTitle,
      isAppInBackground: () => _appInBackground,
      notifications: _turnNotifications,
      notificationText: () => ThreadNotificationText(
        finishedTitle: context.l10n.thread_notification_finished_title,
        failedTitle: context.l10n.thread_notification_failed_title,
        questionTitle: context.l10n.thread_notification_question_title,
        privateFinished: context.l10n.thread_notification_private_finished,
        privateAttention: context.l10n.thread_notification_private_attention,
      ),
      loadHistory: (childSessionId, {required limit, required offset}) =>
          _client.getMessages(
            childSessionId,
            limit: limit,
            offset: offset,
            latest: true,
          ),
      sendCoordinatorPrompt: _sendThreadCoordinatorPrompt,
      onThreadActivity: _scheduleThreadHistoryRefresh,
      mediaFilesClient: () =>
          widget.testMediaFilesClient?.call(_storedSessionKey) ??
          RemoteFilesClient.fromConnection(
            widget.connection,
            sessionId: _storedSessionKey,
          ),
    );
    _surfaces =
        ChatSurfacesBinding(
            gateway:
                widget.testSurfacesGateway ??
                (desktopGateway == null
                    ? null
                    : DesktopSurfacesGateway(
                        desktopGateway,
                        sessionId: widget.session.id,
                      )),
            connectionIdentity: _connectionIdentity,
            fileRefBuilder: mediaFileRefBuilder(
              () =>
                  widget.testMediaFilesClient?.call(_storedSessionKey) ??
                  RemoteFilesClient.fromConnection(
                    widget.connection,
                    sessionId: _storedSessionKey,
                  ),
            ),
          )
          ..workspace = _workspace
          ..subjectRegistry = _visual.registry;
    _attachCanvas(desktopGateway); // canvas
    _attachMock(desktopGateway); // mock
    _attachMcpApps(desktopGateway); // mcp_app
    // Only now: opening the socket reports "connecting" to the listeners
    // above before this call returns, and they use the bindings just made.
    if (desktopGateway != null) unawaited(_ensureDesktopSession());
    _threadsChanges = Listenable.merge([_threads, _threads.threads, _surfaces])
      ..addListener(_onThreadsChanged);
    // Typing closes the threads tray back to its pill before the keyboard
    // rises (thread-composer-tray D6).
    _composerFocus.addListener(_closeThreadTrayOnFocus);
    if (widget.autofocusComposer) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _composerFocus.requestFocus();
      });
    }
    if (widget.openAction != ChatOpenAction.none) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        switch (widget.openAction) {
          case ChatOpenAction.voice:
            unawaited(_startVoiceInput());
          case ChatOpenAction.attach:
            unawaited(_showAttachmentPicker());
          case ChatOpenAction.none:
            break;
        }
      });
    }
    if (widget.testThreadsGateway != null) _threads.onSessionBound();
    // Test seam: with no real gateway, hand the same handler to the test
    // hook so it can simulate reconnect transitions.
    widget.testDesktopConnectionHook?.handler = _onDesktopConnectionChanged;
    widget.testDesktopAsyncEventHook
      ?..handler = (event) {
        _handleDesktopAsyncEvent(widget.session.id, event);
      }
      ..sessionHandler = _handleDesktopAsyncEvent;
    _watchContextWindow();
    // The experimental recovery-v2 session.open contract carries no cwd.
    // Project drafts must use stock session.create(cwd), or the server files
    // them as unassigned even when their header names a Project.
    _turnApplicationSession =
        widget.testTurnApplicationSession ??
        (_desktopGateway != null &&
                shouldUseRecoveryV2ForSession(
                  widget.session,
                  projectWorkingDirectory: widget.projectWorkingDirectory,
                )
            ? widget.turnApplicationController?.sessionFor(widget.connection)
            : null);
    final turnApplicationSession = _turnApplicationSession;
    if (turnApplicationSession != null) {
      _turnApplicationAsyncEventRegistration = turnApplicationSession
          .setAsyncEventListener(widget.session.id, _handleDesktopAsyncEvent);
      _turnApplicationSettledRegistration = turnApplicationSession
          .setTurnSettledListener(widget.session.id, _onTurnSettled);
      _turnApplicationBoundRegistration = turnApplicationSession
          .setSessionBoundListener(widget.session.id, _onSessionBound);
    }
    unawaited(_hydratePersistedScopeIntent());
    unawaited(_refreshProjectName());
    unawaited(_initializeChat());
    _loadVerboseMode();
    _loadChatDensity();
    unawaited(_loadConnectionCards());
    unawaited(_loadApprovalCards());
    answeredNotificationApprovals.addListener(_applyAnsweredNotifications);
    // A notification tap may ask this chat to show a request's card.
    approvalRevealRequests.addListener(_onApprovalRevealRequested);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _onApprovalRevealRequested(),
    );
    unawaited(_loadGatewayNotices());
    chatDensitySelection.addListener(_onChatDensityChanged);
    _initVoice();
    _recoverLostImage();
    _scrollController.addListener(_onScroll);
  }

  String get _connectionIdentity =>
      '${widget.connection.baseUrl}|'
      '${widget.connection.gatewayPrefix ?? ''}|'
      '${widget.connection.desktopGatewayUrl ?? ''}';

  String get _gatewayNoticeIdentity =>
      '$_connectionIdentity|${widget.session.id}';

  void _onComposerChanged() {
    _composerRevision += 1;
    // D5 / R8: the referent is fixed when a draft begins and dropped when
    // the draft is cleared without sending.
    if (_textController.text.isNotEmpty) {
      _visual.snapshot.begin(_visibleSubject);
    } else if (!_voiceComposer.listening) {
      _visual.snapshot.clear();
    }
  }

  /// What is on screen (design D5): the artifact or surface open in full
  /// view first, otherwise the card or surface most visible in the
  /// transcript above the composer, otherwise none.
  ChatReferent? _visibleSubject() {
    final open = _workspace.current;
    if (open != null) {
      return _visual.fullViewReferent(
        open.id,
        (surfaceId) => _surfaces.store.entry(surfaceId)?.revision,
      );
    }
    final box = _transcriptKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    final origin = box.localToGlobal(Offset.zero);
    final height = (box.size.height - _composerOverlayHeight).clamp(
      0.0,
      box.size.height,
    );
    return _visual.registry.mostVisible(origin & Size(box.size.width, height));
  }

  /// Opens an artifact in the workspace with the composer (D11, R4, R12).
  void _openArtifactFullView(
    MediaTagRef ref,
    DesignArtifactRef? design,
    BuildContext origin,
  ) {
    final id = artifactWorkspaceId(ref, design);
    final view = ArtifactFullView(
      workspaceId: id,
      ref: ref,
      design: design,
      origin: origin,
    );
    _visual.openFullView(view);
    RemoteFilesDataSource filesClient() =>
        widget.testMediaFilesClient?.call(_storedSessionKey) ??
        RemoteFilesClient.fromConnection(
          widget.connection,
          sessionId: _storedSessionKey,
        );
    _workspace.open(
      SurfaceWorkspace(
        id: id,
        title: design?.slug ?? ref.filename,
        builder: (context) => ArtifactFullViewBody(
          shown: view.shown,
          filesClient: filesClient,
          previewBuilder: widget.testArtifactPreviewBuilder,
          targeting: view.targeting,
          // A long press picks the element under it (placement rule G5),
          // so full view adds no Target button (D11).
          targetByLongPress: true,
          onTarget: (target) {
            // A pick ends Target mode, should a toggle have turned it on.
            view.targeting.value = false;
            _pointComposerAt(target.describe());
          },
        ),
        // Full view adds no button beyond the composer and close (D11):
        // Download and Share stay in the artifact's actions sheet, opened
        // by a long press on the title as on the card, and are screen
        // reader actions on the title.
        onTitleLongPress: () => unawaited(
          _showFullViewActions(filesClient: filesClient, view: view),
        ),
        titleSemanticsActions: {
          CustomSemanticsAction(label: context.l10n.media_card_download): () =>
              unawaited(_shareFullViewDocument(filesClient, view)),
          CustomSemanticsAction(label: context.l10n.media_card_share): () =>
              unawaited(_shareFullViewDocument(filesClient, view)),
        },
      ),
    );
  }

  /// Puts a reference to an element picked in Target mode at the end of
  /// the draft and focuses the composer that is on screen, so the owner can
  /// say what to do with it.
  void _pointComposerAt(String reference) {
    if (!mounted) return;
    final text = _textController.text;
    final gap = text.isEmpty || RegExp(r'\s$').hasMatch(text) ? '' : ' ';
    final next = '$text$gap$reference ';
    _textController.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    _focusComposerIn(
      MediaQuery.sizeOf(context).width < SurfaceWorkspaceHost.splitBreakpoint
          ? _fullViewComposerKey
          : _chatComposerKey,
    );
  }

  Future<void> _showFullViewActions({
    required RemoteFilesDataSource Function() filesClient,
    required ArtifactFullView view,
  }) async {
    final action = await showMediaActionsSheet(
      context,
      filename: view.shown.value.filename,
    );
    if (!mounted || action == null) return;
    await _shareFullViewDocument(filesClient, view);
  }

  Future<void> _shareFullViewDocument(
    RemoteFilesDataSource Function() filesClient,
    ArtifactFullView view,
  ) =>
      downloadAndShareMediaFile(
        filesClient: filesClient,
        ref: view.shown.value,
      ).catchError((Object e) {
        debugPrint('full view share failed: $e');
      });

  /// Shows another revision from a card's actions sheet: scrolls to its
  /// card, paging the transcript when it is not built yet.
  void _openArtifactRevision(DesignArtifactRef ref) =>
      _scrollToRevision(ref, _revisionScrollMaxSteps, null);

  /// Pages through the lazily built transcript towards [ref]'s card (D6:
  /// choosing a sibling scrolls to its card, even when it is far away and
  /// not built yet). Revision numbers rise with time, so a lower number is
  /// further up. Opens full view only when the card cannot be reached.
  static const int _revisionScrollMaxSteps = 60;

  void _scrollToRevision(DesignArtifactRef ref, int stepsLeft, bool? up) {
    if (!mounted) return;
    final target = _visual.registry.contextForPath(ref.path);
    if (target != null) {
      final reduceMotion =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      unawaited(
        Scrollable.ensureVisible(
          target,
          alignment: 0.2,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 300),
        ),
      );
      return;
    }
    final siblings = [
      for (final path in _visual.registry.builtPaths)
        if (DesignArtifactRef.fromPath(path) case final built?
            when built.artifactKey == ref.artifactKey)
          built.n,
    ];
    final direction = siblings.isEmpty
        ? up
        : siblings.every((n) => n > ref.n)
        ? true
        : siblings.every((n) => n < ref.n)
        ? false
        : null;
    final position = _scrollController.hasClients
        ? _scrollController.position
        : null;
    final atLimit =
        position == null ||
        direction == null ||
        (direction && position.pixels <= position.minScrollExtent) ||
        (!direction && position.pixels >= position.maxScrollExtent);
    if (stepsLeft <= 0 || atLimit) {
      _openArtifactFullView(MediaTagRef(path: ref.path), ref, context);
      return;
    }
    // From here on the reader is looking at history, not the end.
    _stickToEnd = false;
    _initialEndFramesRemaining = 0;
    final step = position.viewportDimension * 0.8;
    position.jumpTo(
      (position.pixels + (direction ? -step : step)).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToRevision(ref, stepsLeft - 1, direction),
    );
    WidgetsBinding.instance.scheduleFrame();
  }

  void _onWorkspaceChanged() {
    final drawer = _canvasDrawerShown;
    if (drawer != _lastCanvasDrawerShown) {
      _lastCanvasDrawerShown = drawer;
      if (!drawer) {
        _canvasReplies.reset();
        _canvasNewDividerIndex = null;
        _canvasDrawer.setStatus(pending: false, unread: 0);
      }
      // The transcript moves between the chat and the drawer in the same
      // frame as the host changes layout (design D3).
      if (mounted) setState(() {});
    }
    final id = _workspace.current?.id;
    final previous = _lastWorkspaceId;
    _lastWorkspaceId = id;
    if (previous == null || previous == id) return;
    // Full view closed or replaced: Back restores the chat (D11, R10). The
    // transcript kept its place underneath; the draft and its snapshot live
    // in the shared composer and are untouched.
    // Opening another artifact already replaced the view (see
    // _openArtifactFullView); anything else ends it.
    final closed = id == null || !isArtifactWorkspaceId(id)
        ? _visual.closeFullView()
        : null;
    if (id != null) return;
    final hadFocus = _visual.footerComposerFocused;
    _visual.footerComposerFocused = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (hadFocus) {
        _focusComposerIn(_chatComposerKey);
        return;
      }
      final origin = closed?.origin;
      if (origin != null && origin.mounted) {
        origin.findRenderObject()?.sendSemanticsEvent(
          const FocusSemanticEvent(),
        );
      }
    });
  }

  /// Puts the keyboard focus in the composer under [key].
  void _focusComposerIn(GlobalKey key) {
    final root = key.currentContext;
    if (root is! Element) return;
    EditableTextState? field;
    void visit(Element element) {
      if (field != null) return;
      if (element is StatefulElement && element.state is EditableTextState) {
        field = element.state as EditableTextState;
        return;
      }
      element.visitChildren(visit);
    }

    root.visitChildren(visit);
    field?.requestKeyboard();
  }

  /// The chat's composer under full view, with the reply to a message sent
  /// there above it (D11, R11).
  Widget _buildFullViewFooter(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focused) => _visual.footerComposerFocused = focused,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FullViewReply(reply: _visual.fullViewReply),
          KeyedSubtree(
            key: _fullViewComposerKey,
            child: SafeArea(
              top: false,
              child: _buildInputBar(
                availableHeight: MediaQuery.sizeOf(context).height * 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// After the transcript changed: the reply shown in full view and the
  /// in-place swap (D11, D14).
  void _syncFullView() {
    _visual.syncWithMessages(
      _messages,
      openWorkspaceId: _workspace.current?.id,
    );
  }

  // ── Canvas chat drawer (openspec android-canvas-chat-drawer) ─────────

  /// The open workspace is a canvas shown with the chat drawer.
  bool get _canvasDrawerShown => _workspace.current?.chatDrawer ?? false;

  /// A turn that could still bring the awaited reply is running.
  bool get _canvasReplyBusy =>
      _sending || _streaming || _surfaces.followUpReplyAwaited;

  /// The drawer around the canvas: the chat's own transcript (moved here
  /// by its GlobalKey) and the shared composer with the selection chip.
  Widget _buildCanvasDrawer(BuildContext context, Widget canvas) {
    return WorkspaceChatDrawer(
      controller: _canvasDrawer,
      canvas: canvas,
      preview: _canvasDrawerPreview(),
      transcript: GestureDetector(
        key: const Key('canvas-chat-transcript-tap'),
        // A tap on the transcript folds the composer, as in the chat.
        onTap: () {
          if (_visual.footerComposerFocused) {
            FocusManager.instance.primaryFocus?.unfocus();
          }
        },
        excludeFromSemantics: true,
        child: _buildBody(),
      ),
      composer: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) => _visual.footerComposerFocused = focused,
        child: Column(
          key: const Key('canvas-chat-composer'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CanvasSelectionChip(binding: _surfaces.canvas),
            KeyedSubtree(
              key: _fullViewComposerKey,
              child: _buildInputBar(
                availableHeight: MediaQuery.sizeOf(context).height * 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The last message, for the handle when nothing is awaited or unread.
  String _canvasDrawerPreview() {
    for (final message in _messages.reversed) {
      final role = message['role'];
      if (role != 'assistant' && role != 'user') continue;
      if (role == 'user' && message['display_kind'] != null) continue;
      final text = stripToolResultText(
        messageContentToText(message['content']),
      );
      final shown = role == 'user'
          ? splitReplyQuote(stripReferentContext(text)).body
          : text;
      final line = shown.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (line.isEmpty) continue;
      return line.length > 80 ? '${line.substring(0, 80)}…' : line;
    }
    return '';
  }

  /// System Back over the canvas: the keyboard, then a page dialog, then
  /// the drawer; otherwise the workspace closes (design D9).
  bool _onCanvasDrawerBack() {
    if (_visual.footerComposerFocused) {
      FocusManager.instance.primaryFocus?.unfocus();
      return true;
    }
    final id = _workspace.current?.id;
    final session = id == null ? null : _surfaces.canvas.session(id);
    if (session != null && session.dismissPageDialog()) return true;
    if (_canvasDrawer.isOpen) {
      _canvasDrawer.collapse();
      return true;
    }
    return false;
  }

  /// The gateway accepted Ask on a canvas element: the reply is awaited
  /// and the drawer opens to peek with the end of the transcript in view.
  ///
  /// Returns whether the drawer shows it, so the canvas adds no note.
  bool _onCanvasActionAccepted(String surfaceId, String action) {
    if (!mounted || action != CanvasAction.askAbout) return false;
    if (!_canvasDrawerShown || _workspace.current?.id != surfaceId) {
      return false;
    }
    _canvasReplies.expect(_messages, busy: _canvasReplyBusy);
    _openCanvasDrawerAtEnd();
    final session = _surfaces.canvas.session(surfaceId);
    final labels = session?.selectionLabels ?? const <String>[];
    final label = labels.isEmpty ? '' : labels.first;
    _announceCanvas(
      label.isEmpty
          ? context.l10n.canvas_chat_waiting
          : context.l10n.canvas_chat_asked(label),
    );
    return true;
  }

  /// A message is being sent from the drawer's composer.
  void _onCanvasDrawerSend() {
    _canvasReplies.expect(_messages, busy: true);
    _openCanvasDrawerAtEnd();
  }

  void _openCanvasDrawerAtEnd() {
    _canvasDrawer.setStatus(
      pending: _canvasReplies.pending,
      unread: _canvasReplies.unread,
    );
    if (_canvasDrawer.isOpen) {
      _stickToEnd = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _goToEnd();
      });
      return;
    }
    _canvasScrollToEndOnOpen = true;
    _canvasDrawer.open();
  }

  /// The drawer opened or collapsed. Opening brings the first unread reply
  /// into view under a "New" line, or the end after Ask; otherwise the
  /// transcript is where the owner left it (design D7).
  void _onCanvasDrawerChanged() {
    if (!mounted) return;
    final open = _canvasDrawer.isOpen;
    if (open == _canvasDrawerWasOpen) return;
    _canvasDrawerWasOpen = open;
    _canvasSettleTimer?.cancel();
    if (!open) {
      _canvasScrollToEndOnOpen = false;
      if (_canvasNewDividerIndex != null) {
        setState(() => _canvasNewDividerIndex = null);
      }
      return;
    }
    final first = _canvasReplies.firstUnreadIndex;
    // The row as it is when placing: a live reply may have been replaced
    // by its stored row in the meantime.
    Map<String, dynamic>? firstRow() => first == null
        ? null
        : _canvasReplies.replyAt(
            _messages,
            busy: _canvasReplyBusy,
            index: first,
          );
    final toEnd = _canvasScrollToEndOnOpen;
    _canvasScrollToEndOnOpen = false;
    void place() {
      if (!mounted || !_canvasDrawer.isOpen) return;
      if (first != null) {
        _stickToEnd = false;
        final row = firstRow();
        final probe = row == null ? null : _canvasReplyProbes[row];
        if (probe != null && probe.mounted) {
          Scrollable.ensureVisible(probe, alignment: 0.0);
        } else if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final again = firstRow();
            final againProbe = again == null ? null : _canvasReplyProbes[again];
            if (mounted && againProbe != null && againProbe.mounted) {
              Scrollable.ensureVisible(againProbe, alignment: 0.0);
            }
          });
        }
      } else if (toEnd) {
        _stickToEnd = true;
        _goToEnd();
      }
      _scheduleCanvasReadCheck();
    }

    if (first != null) setState(() => _canvasNewDividerIndex = first);
    WidgetsBinding.instance.addPostFrameCallback((_) => place());
    // Once the drawer has finished moving.
    _canvasSettleTimer = Timer(const Duration(milliseconds: 320), place);
  }

  /// After the transcript changed: replies that arrived, and the handle.
  void _syncCanvasDrawer() {
    if (!_canvasDrawerShown) return;
    final sync = _canvasReplies.sync(
      _messages,
      busy: _canvasReplyBusy,
      visible: _canvasReplyVisible,
    );
    final l10n = context.l10n;
    if (sync.arrivedUnread > 0) {
      _canvasDrawer.cueArrival();
      _announceCanvas(
        l10n.canvas_chat_replied(
          l10n.canvas_chat_unread_semantics(_canvasReplies.unread),
        ),
      );
    } else if (sync.any) {
      _announceCanvas(l10n.canvas_chat_replied_read);
    }
    _canvasDrawer.setStatus(
      pending: _canvasReplies.pending,
      unread: _canvasReplies.unread,
    );
  }

  void _announceCanvas(String message) {
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        message,
        Directionality.of(context),
      ),
    );
  }

  /// Checks once, after the next frame, which unread replies are on screen.
  void _scheduleCanvasReadCheck() {
    if (_canvasReadCheckScheduled) return;
    _canvasReadCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _canvasReadCheckScheduled = false;
      if (!mounted || !_canvasDrawerShown) return;
      if (_canvasReplies.markVisible(_canvasReplyVisible)) {
        _canvasDrawer.setStatus(
          pending: _canvasReplies.pending,
          unread: _canvasReplies.unread,
        );
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Whether [reply] is on screen in the open drawer: at least half of it,
  /// or half the transcript's visible height (at most 90dp), shows (D7).
  bool _canvasReplyVisible(Map<String, dynamic> reply) {
    if (!_canvasDrawer.isOpen) return false;
    final probe = _canvasReplyProbes[reply];
    if (probe == null || !probe.mounted) return false;
    final box = probe.findRenderObject();
    final viewport = _transcriptKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    if (viewport is! RenderBox || !viewport.attached || !viewport.hasSize) {
      return false;
    }
    final item = box.localToGlobal(Offset.zero) & box.size;
    final view = viewport.localToGlobal(Offset.zero) & viewport.size;
    final overlap =
        math.min(item.bottom, view.bottom) - math.max(item.top, view.top);
    if (overlap <= 0) return false;
    final needed = math.min(
      math.min(item.height * 0.5, view.height * 0.5),
      90.0,
    );
    return overlap >= needed;
  }

  String get _storedSessionKey =>
      _desktopGateway?.storedSessionKeyFor(widget.session.id) ??
      widget.testStoredSessionKey?.call(widget.session.id) ??
      widget.session.id;

  /// The id this chat's stored transcript is read under. A phone draft
  /// keeps its local `mob-` id after the gateway binds it, but the server
  /// files its rows under the stored id, so a read by the local id 404s.
  /// The recovery-v2 transport reports the binding only through
  /// [_onSessionBound], never to `storedSessionKeyFor`, so the bound id is
  /// checked first. A chat that was never bound keeps its own id.
  String get _historySessionId => _storedSessionId ?? _storedSessionKey;

  /// The id a full transcript read uses. A chat opened from the server
  /// list is addressed by its own explicit id, as before; only a phone
  /// draft switches to the id it was bound to.
  String get _openedHistorySessionId =>
      widget.session.isLocalDraft ? _historySessionId : widget.session.id;

  static String? _normalisedProjectName(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Refreshes the sticky header from the same server Projects tree used by
  /// the workspace. A response that does not yet contain a newly persisted
  /// chat is inconclusive and therefore keeps the navigation-time label.
  Future<void> _refreshProjectName() async {
    final loader = widget.testProjectOverviewLoader;
    final gateway = _desktopGateway;
    if (loader == null && gateway == null) return;

    final generation = ++_projectNameRefreshGeneration;
    try {
      final overview = await (loader?.call() ?? gateway!.projects.tree());
      if (!mounted || generation != _projectNameRefreshGeneration) return;
      final candidates = <String>[];
      void addCandidate(String? value) {
        final id = value?.trim() ?? '';
        if (id.isNotEmpty && !candidates.contains(id)) candidates.add(id);
      }

      // The stored id is the canonical identity once a draft has been bound.
      addCandidate(_storedSessionId);
      addCandidate(gateway?.storedSessionKeyFor(widget.session.id));
      addCandidate(widget.testStoredSessionKey?.call(widget.session.id));
      addCandidate(widget.session.id);

      final resolution = resolveChatProjectHeader(overview, candidates);
      if (!resolution.known || resolution.projectName == _projectName) return;
      setState(() => _projectName = resolution.projectName);
    } catch (_) {
      // Project metadata is additive. Chat and recovery remain usable when an
      // older gateway lacks projects.tree or the control socket is offline.
    }
  }

  String get _scopeEndpointDigest =>
      DesktopGatewayClient.endpointDigestFor(widget.connection) ??
      widget.connection.id;

  String get _scopeProfile => widget.connection.gatewayProfile?.trim() ?? '';

  SessionScopeDraftIntent? _buildInitialScopeDraftIntent() {
    final pid = widget.projectId?.trim() ?? '';
    final wd = widget.projectWorkingDirectory?.trim() ?? '';
    final hasProject = pid.isNotEmpty || wd.isNotEmpty;
    if (!widget.isQuickChat && !hasProject && !widget.session.isLocalDraft) {
      return null;
    }
    final mode = widget.isQuickChat
        ? 'quick_chat'
        : (hasProject ? 'project' : 'unscoped');
    return SessionScopeDraftIntent(
      mode: mode,
      projectId: pid.isEmpty ? null : pid,
      projectName: _normalisedProjectName(widget.projectName),
      workingDirectory: wd.isEmpty ? null : wd,
      idempotencyKey:
          'draft:$_scopeEndpointDigest:$_scopeProfile:${widget.session.id}',
      enforceScopeContract: hasProject,
    );
  }

  Future<void> _hydratePersistedScopeIntent() async {
    final saved = await _scopeDraftStore.load(
      endpointDigest: _scopeEndpointDigest,
      profile: _scopeProfile,
      mobileSessionId: widget.session.id,
    );
    if (!mounted) return;
    if (saved != null) {
      _draftScopeIntent = saved;
      _desktopGateway?.registerDraftIntent(widget.session.id, saved);
      final savedStored = saved.boundStoredSessionId?.trim() ?? '';
      final savedProject = _normalisedProjectName(saved.projectName);
      setState(() {
        if (savedStored.isNotEmpty && (_storedSessionId?.isEmpty ?? true)) {
          _storedSessionId = savedStored;
        }
        if (savedProject != null && (_projectName?.isEmpty ?? true)) {
          _projectName = savedProject;
        }
      });
      return;
    }
    final initial = _draftScopeIntent;
    if (initial != null &&
        (initial.isProject || initial.mode == 'quick_chat')) {
      await _persistScopeDraftIntent(initial);
    }
  }

  Future<void> _persistScopeDraftIntent(SessionScopeDraftIntent intent) {
    return _scopeDraftStore.save(
      endpointDigest: _scopeEndpointDigest,
      profile: _scopeProfile,
      mobileSessionId: widget.session.id,
      intent: intent,
    );
  }

  void _onDesktopScopeChanged(String localSessionId, SessionScope scope) {
    if (!mounted || localSessionId != widget.session.id) return;
    final storedId =
        _storedSessionId ??
        _desktopGateway?.storedSessionKeyFor(localSessionId);
    final updatedIntent = SessionScopeDraftIntent(
      mode: scope.mode,
      projectId: scope.projectId,
      projectName: scope.projectName,
      workingDirectory: scope.allowedRoots.isNotEmpty
          ? scope.allowedRoots.first
          : _draftScopeIntent?.workingDirectory,
      idempotencyKey: _draftScopeIntent?.idempotencyKey,
      enforceScopeContract: scope.isProject,
      boundStoredSessionId: storedId,
      acknowledgedRevision: scope.revision,
    );
    _draftScopeIntent = updatedIntent;
    unawaited(_persistScopeDraftIntent(updatedIntent));
    setState(() {
      _acknowledgedScope = scope;
      if (scope.isProject && (scope.projectName?.trim().isNotEmpty ?? false)) {
        _projectName = scope.projectName!.trim();
      } else if (scope.isQuickChat || scope.isUnscoped) {
        _projectName = null;
      }
    });
  }

  void _enqueueScopeDecision(Map<String, dynamic> data) {
    final req = ScopeDecisionRequest.fromEventData(data);
    if (req.requestId.isEmpty) return;
    if (_scopeDecisionQueue.any(
      (item) => item.request.requestId == req.requestId,
    )) {
      return;
    }
    _revealChatOverWorkspace();
    final atEnd = _stickToEnd;
    setState(() {
      _scopeDecisionQueue.add(
        ScopeDecisionEntry(
          request: req,
          createdAt: _connectionClock(),
          anchorMessageId: _noticeAnchor(),
        ),
      );
    });
    _keepEndAfterApprovalCardChange(atEnd);
  }

  Future<void> _handleScopeDecisionChoice(
    ScopeDecisionRequest request,
    String decision, {
    String? chosenProjectId,
  }) async {
    final testSubmit = widget.testScopeDecisionSubmit;
    if (testSubmit != null) {
      await testSubmit(request, decision, chosenProjectId: chosenProjectId);
    } else {
      final gateway = _desktopGateway;
      if (gateway == null) {
        throw StateError('Desktop gateway is not connected.');
      }
      await gateway.respondToScopeDecision(
        requestId: request.requestId,
        serverRequestId: request.serverRequestId,
        decision: decision,
        sessionId: widget.session.id,
        revision: request.revision,
        chosenProjectId: chosenProjectId,
      );
    }
    if (!mounted) return;
    setState(() {
      _settledScopeDecisions[request.requestId] = decision;
    });
  }

  /// The legacy Desktop transport bound this chat's session: on open and
  /// after every reconnect. That is when the roster is read and coordinator
  /// mode re-applied.
  void _onDesktopSessionBound(String localSessionId, String storedSessionId) {
    _onSessionBound(localSessionId, storedSessionId);
    if (localSessionId == widget.session.id) {
      final existingIntent = _draftScopeIntent;
      if (existingIntent != null &&
          existingIntent.boundStoredSessionId != storedSessionId) {
        final nextIntent = existingIntent.copyWith(
          boundStoredSessionId: storedSessionId,
        );
        _draftScopeIntent = nextIntent;
        unawaited(_persistScopeDraftIntent(nextIntent));
      }
      _threads.onSessionBound(storedSessionId);
      _surfaces.onSessionBound();
    }
  }

  void _onThreadsChanged() {
    if (!mounted) return;
    setState(() {});
    // A thread that starts needing the user, or fails, is announced once
    // (thread-composer-tray D11). This can run during initState, so the
    // words are looked up after the frame.
    final announce = ThreadSeenStore.takeAnnouncements(
      _threads.seenKey,
      _threads.threads.threadsInStartOrder,
    );
    if (announce.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final l10n = context.l10n;
        for (final thread in announce) {
          final title = threadTitle(context, thread);
          _announceCanvas(
            thread.state == AgentThreadState.needsYou
                ? l10n.thread_announce_needs_you(title)
                : l10n.thread_announce_failed(title),
          );
        }
      });
    }
    // A card that was just placed is read and laid out after this.
    _followSurfaceContent();
    // A card at the end of the transcript that was just read grows over
    // the next frames: a transcript that is at its end stays there.
    if (_stickToEnd &&
        _surfaces.active &&
        _scrollCoordinator.initialEndAlignmentConsumed) {
      _startEndAlignment();
    }
  }

  /// The session was resumed while a turn is running in it. When that turn
  /// is not one this screen submitted (the app was restarted while a form
  /// waited, say), its reply is followed live and Stop is offered.
  void _onDesktopRunningTurn(String localSessionId, String partialText) {
    if (!mounted || localSessionId != widget.session.id || _ownTurnRunning) {
      return;
    }
    _surfaces.attachRunningTurn(partialText: partialText);
  }

  /// Ends the rows of tool calls that are still shown as running: nothing
  /// more will be heard of them. After Stop the turn's later events are not
  /// read, and a form that closed has no call waiting on it any more.
  /// Call inside `setState`.
  void _settleRunningTools({
    required bool failed,
    bool stopped = false,
    String? named,
  }) {
    for (var i = 0; i < _toolActivities.length; i++) {
      final activity = _toolActivities[i];
      if (activity.isTerminal || (named != null && activity.name != named)) {
        continue;
      }
      _toolActivities[i] = activity.settled(failed: failed, stopped: stopped);
    }
  }

  /// A turn this screen did not submit is being followed.
  bool get _attachedTurnRunning =>
      _surfaces.attachedTurnRunning && !_ownTurnRunning;

  /// Stop, for a turn found running: it is interrupted on the gateway.
  Future<void> _stopAttachedTurn() async {
    var interrupted = false;
    try {
      interrupted =
          await _desktopGateway?.interruptPrompt(
            sessionId: widget.session.id,
          ) ??
          false;
    } catch (_) {
      interrupted = false;
    }
    if (!mounted) return;
    setState(() {
      _surfaces.detachRunningTurn(_messages);
      _settleRunningTools(failed: true, stopped: true);
    });
    _scheduleThreadHistoryRefresh();
    appNotices.info(
      interrupted
          ? context.l10n.response_stopped
          : context
                .l10n
                .response_closed_locally_no_active_gateway_turn_was_found,
    );
  }

  // canvas: begin
  /// "New canvas": asks for a title, creates an empty canvas with the
  /// gateway, places it in the transcript and opens it in the workspace.
  Future<void> _newCanvas() async {
    // The composer gives up the focus first. Otherwise the menu's and the
    // dialog's routes hand it back when they close, and the keyboard stays
    // open over the new canvas. The chat's own focus scope is asked: the
    // menu that was just closed may still hold the primary focus.
    FocusScope.of(context).focusedChild?.unfocus();
    final title = await askCanvasTitle(context);
    if (title == null || !mounted) return;
    FocusScope.of(context).focusedChild?.unfocus();
    // A chat with no message yet has no session on the gateway: it is made
    // now, the way the first send makes it (a project chat with its cwd).
    final gateway = _desktopGateway;
    if (gateway != null &&
        widget.session.isLocalDraft &&
        _storedSessionId == null) {
      try {
        await gateway.ensureSession(
          widget.session.id,
          workingDirectory: widget.projectWorkingDirectory,
        );
      } catch (_) {
        // createCanvas below reports the failure.
      }
      if (!mounted) return;
    }
    final created = await _surfaces.createCanvas(
      title,
      anchor: () => _anchorForToolActivity(seal: false),
    );
    if (!mounted) return;
    if (!created) {
      appNotices.error(context.l10n.canvas_new_failed);
      return;
    }
    _scheduleStreamingFollow();
  }

  /// "New canvas" is in the menu. A new chat that will open its session
  /// through the recovery transport has none the canvas could belong to
  /// until its first message; the entry waits for that.
  bool get _offersNewCanvas =>
      _surfaces.canCreateCanvas &&
      (!widget.session.isLocalDraft ||
          _storedSessionId != null ||
          _turnApplicationSession == null ||
          _legacyTransportFallback);

  /// What the canvas's "Add live card" picker offers: this chat's threads,
  /// newest first, then the chat itself.
  List<CanvasRefOption> _canvasRefOptions() {
    final sessionKey = _storedSessionId ?? _storedSessionKey;
    return [
      for (final thread in _threads.threads.threadsInStartOrder.reversed)
        CanvasRefOption(kind: 'thread', id: thread.id, title: thread.goal),
      if (sessionKey.isNotEmpty)
        CanvasRefOption(kind: 'session', id: sessionKey, title: _sessionTitle),
    ];
  }

  /// mcp_app: gives the chat's MCP App views their gateway (openspec
  /// `mcp-apps-host`, contract §14a).
  void _attachMcpApps(DesktopGatewayClient? desktopGateway) {
    final Object? test = widget.testSurfacesGateway;
    _surfaces.mcpApps.gateway = test is McpAppsGateway
        ? test
        : desktopGateway == null
        ? null
        : DesktopMcpAppsGateway(desktopGateway, sessionId: widget.session.id);
  }

  // mock: begin
  /// Gives the chat's mocks their gateway and the way comments are sent.
  void _attachMock(DesktopGatewayClient? desktopGateway) {
    final Object? test = widget.testSurfacesGateway;
    _surfaces.mock
      ..gateway = test is MockGateway
          ? test
          : desktopGateway == null
          ? null
          : DesktopMockGateway(desktopGateway, sessionId: widget.session.id)
      ..submit = _sendMockComments;
    // A real gateway's mocks draw their own posters when the Mac's are
    // missing (mock-studio MS8a); a test gateway keeps the text fallback.
    if (test is! MockGateway && desktopGateway != null) {
      _surfaces.mock.devicePosters ??= MockDevicePosters();
    }
  }

  /// The comments being sent from the Studio, for the next prompt.submit:
  /// their C9b context, whether the prompt was written, and what to do when
  /// the gateway refuses it after it was written.
  _MockSend? _pendingMockSend;

  /// Sends the owner's numbered comments on a mock as one message, with
  /// `surface_context.comments` (openspec mock-studio MS7). A send during a
  /// turn follows the same rule as a typed one. Completes with whether the
  /// prompt was written. [onRefused] runs when the gateway refuses the
  /// written prompt: the comments go back to the tray.
  Future<bool> _sendMockComments(
    String text,
    Map<String, dynamic>? surfaceContext, {
    VoidCallback? onRefused,
  }) async {
    if (!mounted || text.trim().isEmpty) return false;
    if (_voiceComposer.listening || _preparingSend || _pendingReattachResync) {
      return false;
    }
    if ((_sending && !_streaming) || _transcriptLoadBlocksComposer) {
      return false;
    }
    // The context travels on the legacy prompt.submit only.
    final selectionTransport =
        (_desktopGateway != null || widget.testRemotePromptSubmit != null) &&
        (_turnApplicationSession == null || _legacyTransportFallback);
    if (!selectionTransport) return false;
    final sent = Completer<bool>();
    _pendingMockSend = (
      context: surfaceContext,
      sent: sent,
      onRefused: onRefused,
    );
    _threads.onUserSent();
    setState(() => _sending = true);
    unawaited(
      _submitMessage(
        text: text,
        attachments: const [],
        speakResponse: false,
      ).whenComplete(() {
        _pendingMockSend = null;
        if (!sent.isCompleted) sent.complete(false);
      }),
    );
    return sent.future;
  }
  // mock: end

  /// Gives the chat's canvases their gateway and the native screens a live
  /// card opens.
  void _attachCanvas(DesktopGatewayClient? desktopGateway) {
    final Object? test = widget.testSurfacesGateway;
    final CanvasGateway? gateway = test is CanvasGateway
        ? test
        : desktopGateway == null
        ? null
        : DesktopCanvasGateway(desktopGateway, sessionId: widget.session.id);
    final pageBackend = widget.testCanvasPageBackend;
    if (pageBackend != null) {
      _surfaces.canvas.newController = () =>
          TrustedHostController(backend: pageBackend());
    }
    _surfaces.canvas
      ..gateway = gateway
      ..pickImage = pickCanvasImage
      ..refOptions = _canvasRefOptions
      // A selection travels on the legacy prompt.submit only: the
      // recovery transport's submit has no such param.
      ..selectionTransport = (() =>
          (_desktopGateway != null || widget.testRemotePromptSubmit != null) &&
          (_turnApplicationSession == null || _legacyTransportFallback))
      // Full view keeps the chat's composer (contextual visual replies,
      // owner decision R4): focus it there instead of closing the
      // workspace. Beside the chat the chat's composer is on screen.
      ..onActionAccepted = _onCanvasActionAccepted
      ..returnToComposer = () {
        if (!mounted) return;
        if (_canvasDrawerShown) {
          _focusComposerIn(_fullViewComposerKey);
          return;
        }
        if (MediaQuery.sizeOf(context).width <
            SurfaceWorkspaceHost.splitBreakpoint) {
          _focusComposerIn(_fullViewComposerKey);
        } else {
          _focusComposerIn(_chatComposerKey);
        }
      }
      ..openers = CanvasRefOpeners(
        openThread: (context, subagentId) async {
          if (_threads.threads.thread(subagentId) == null) return false;
          unawaited(_threads.openThread(context, subagentId));
          return true;
        },
        openSession: (context, sessionId) async {
          // One direct read of that session. The id was written on a card:
          // it is never looked for by paging through the whole chat list.
          final Session session;
          try {
            session = Session.fromJson(await _client.getSession(sessionId));
          } catch (_) {
            return false;
          }
          if (session.id != sessionId || !context.mounted) return false;
          unawaited(
            pushRestorableChat(
              Navigator.of(context),
              connection: widget.connection,
              session: session,
              turnApplicationController: widget.turnApplicationController,
            ),
          );
          return true;
        },
        openArtifact: (context, path) async {
          unawaited(
            showCanvasArtifactSheet(
              context,
              path: path,
              filesClient: () =>
                  widget.testMediaFilesClient?.call(_storedSessionKey) ??
                  RemoteFilesClient.fromConnection(
                    widget.connection,
                    sessionId: _storedSessionKey,
                  ),
            ),
          );
          return true;
        },
      );
  }
  // canvas: end

  /// A thread finished or sent a message, so the gateway starts a parent
  /// turn this chat did not submit. Read the history once the chat is idle
  /// so the turn's card and the coordinator's reply appear.
  ///
  /// [keepWhileBusy]: a known external completion must be read even if a
  /// turn of the chat's own is still settling when the refresh falls due.
  void _scheduleThreadHistoryRefresh({bool keepWhileBusy = false}) {
    if (keepWhileBusy) _threadHistoryRefreshOwed = true;
    _threadHistoryRefreshTimer?.cancel();
    _threadHistoryRefreshTimer = Timer(const Duration(seconds: 2), () {
      final owed = _threadHistoryRefreshOwed;
      _threadHistoryRefreshOwed = false;
      if (!mounted) return;
      if (_sending || _streaming || _loading || _pendingReattachResync) {
        // A turn of the chat's own refreshes the history when it settles,
        // unless it was over before the read became due: then the read
        // waits for it to settle.
        if (owed) _deferHistoryRefresh();
        return;
      }
      unawaited(_fetchMessages());
    });
  }

  /// Sends [prompt] to the coordinator as the user, without disturbing an
  /// unsent draft. Returns false when the chat cannot send right now.
  Future<bool> _sendThreadCoordinatorPrompt(String prompt) async {
    if (_sending ||
        _streaming ||
        _preparingSend ||
        _pendingReattachResync ||
        _voiceComposer.listening ||
        _attachmentDrafts.isNotEmpty) {
      return false;
    }
    final draft = _textController.text;
    _textController.text = prompt;
    // _sendMessage captures and clears the composer before its first await.
    // The prompt is the coordinator's, so the draft's quote stays put.
    final sending = _sendMessage(withComposerQuote: false);
    if (draft.isNotEmpty) {
      _textController
        ..text = draft
        ..selection = TextSelection.collapsed(offset: draft.length);
    }
    await sending;
    return true;
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A reply quote belongs to the chat it was taken in; never carry it
    // into another session's composer.
    if (oldWidget.session.id != widget.session.id) {
      _replyQuote = null;
      _compacting = false;
    }
  }

  void _onSessionBound(String localSessionId, String storedSessionId) {
    if (localSessionId != widget.session.id) return;
    if (!mounted) return;
    setState(() => _storedSessionId = storedSessionId);
    unawaited(_hydratePersistedScopeIntent());
    unawaited(_refreshProjectName());
    // Open, reconnect, resume or rebind: adopt the stored title.
    unawaited(_reconcileStoredTitle());
  }

  /// The ids this chat's own session goes by: stored id and key, and the
  /// mobile id a draft starts with.
  List<String> get _ownSessionKeys => [
    ?_storedSessionId,
    _storedSessionKey,
    widget.session.id,
  ];

  void _showTitle(String? title) {
    if (title == null || !mounted) return;
    setState(() => _sessionTitle = title);
  }

  /// Reads the authoritative stored title and shows it when it is newer
  /// than what the header has. A failed read (an older or offline gateway)
  /// keeps the current title.
  Future<void> _reconcileStoredTitle() async {
    // A local draft has no stored row to read until its first bind.
    if (widget.session.isLocalDraft && _storedSessionId == null) return;
    final id = _storedSessionId ?? _storedSessionKey;
    final token = _titleSync.beginRead();
    try {
      final session =
          await (widget.testSessionTitleReader?.call(id) ??
              _client.getSession(id));
      if (!mounted) return;
      _showTitle(
        _titleSync.applyRead(
          token,
          responseSessionId: session['id']?.toString(),
          ownKeys: _ownSessionKeys,
          title: session['title'],
        ),
      );
    } catch (_) {
      // Title sync is additive; the current title stays usable.
    }
  }

  void _scheduleStoredTitleRead() {
    _titleReadDebounce?.cancel();
    _titleReadDebounce = Timer(
      const Duration(milliseconds: 300),
      () => unawaited(_reconcileStoredTitle()),
    );
  }

  /// Coalesces the signals that the chat's Project may have changed into one
  /// read of the Projects tree, the same source the header uses on open.
  void _scheduleProjectNameRefresh() {
    _projectNameRefreshDebounce?.cancel();
    _projectNameRefreshDebounce = Timer(
      const Duration(milliseconds: 300),
      () => unawaited(_refreshProjectName()),
    );
  }

  /// A `session.info` for this chat carries its live workspace: the cwd and
  /// the Project owning it (`null` when none). `desktop_project` and the
  /// sidebar's move send one when they re-home an open chat (hmy-s90m); the
  /// gateway also sends one at every turn end. The tree stays the authority
  /// for the label (it also files worktrees and auto-grouped repos), so a
  /// changed workspace only triggers a read of it.
  void _noteSessionInfoPlacement(Map<String, dynamic> info) {
    final project = info['project'];
    if (project != null && project is! Map) return;
    final projectId = project is Map ? project['id']?.toString() ?? '' : '';
    final placement = '${info['cwd'] ?? ''}\u0000$projectId';
    if (placement == _sessionInfoPlacement) return;
    _sessionInfoPlacement = placement;
    _scheduleProjectNameRefresh();
  }

  Future<void> _restoreSessionModelOverride() async {
    final store = await _chatModelStore;
    final override = store.read(
      connectionIdentity: _connectionIdentity,
      sessionId: widget.session.id,
    );
    if (!mounted || override == null) return;
    setState(() {
      _sessionModel = override.model;
      _sessionProvider = override.provider;
      _sessionReasoningEffort = override.reasoningEffort;
      _sessionModelOverride = true;
    });
  }

  Future<void> _loadVerboseMode() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _verboseMode = prefs.getBool('verbose_mode') ?? false);
  }

  Future<void> _loadChatDensity() async {
    final prefs = await SharedPreferences.getInstance();
    final density = ChatDensityStore(prefs).read();
    if (!mounted || density == _chatDensity) return;
    setState(() => _chatDensity = density);
  }

  /// Settings can change the density while this chat is already mounted, so the
  /// selection is broadcast rather than read once per launch.
  void _onChatDensityChanged() {
    final density = chatDensitySelection.value;
    if (!mounted || density == _chatDensity) return;
    setState(() => _chatDensity = density);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectionDeadlineTimer?.cancel();
    chatDensitySelection.removeListener(_onChatDensityChanged);
    _projectNameRefreshGeneration += 1;
    pendingNotificationApprovals.removeListener(
      _consumePendingNotificationApproval,
    );
    answeredNotificationApprovals.removeListener(_applyAnsweredNotifications);
    approvalRevealRequests.removeListener(_onApprovalRevealRequested);
    _revealRetry?.cancel();
    _disposeInlineRequests();
    _clearPendingReattachResync();
    widget.testDesktopConnectionHook?.handler = null;
    widget.testDesktopAsyncEventHook?.handler = null;
    _contextSampleSource?.removeListener(_onContextSample);
    _contextWindowDisposed = true;
    _contextWindowView.dispose();
    _savedGatewayNotices[_gatewayNoticeIdentity] = List.unmodifiable(
      _gatewayNotices,
    );
    _voiceComposer
      ..removeListener(_onVoiceComposerChanged)
      ..dispose();
    if (widget.testVoiceComposerAdapter == null) {
      _flutterTts.stop();
    }
    for (final timer in _notificationTimers.values) {
      timer.cancel();
    }
    _releaseClientAfterStreamSettles();
    unawaited(
      _attachmentDraftService.removeAll(
        List<AttachmentDraft>.from(_attachmentDrafts),
      ),
    );
    _threadHistoryRefreshTimer?.cancel();
    _threadsChanges.removeListener(_onThreadsChanged);
    _threads.dispose();
    _surfaces.dispose();
    _workspace.removeListener(_onWorkspaceChanged);
    _workspace.dispose();
    _canvasSettleTimer?.cancel();
    _canvasDrawer
      ..removeListener(_onCanvasDrawerChanged)
      ..dispose();
    _visual.dispose();
    _desktopGateway?.setAsyncEventListener(null);
    _titleReadDebounce?.cancel();
    _projectNameRefreshDebounce?.cancel();
    _desktopGateway?.setSessionBoundListener(null);
    _desktopGateway?.setRunningTurnListener(null);
    _desktopGateway?.close();
    final registration = _turnApplicationAsyncEventRegistration;
    if (registration != null) {
      _turnApplicationSession?.removeAsyncEventListener(
        widget.session.id,
        registration,
      );
    }
    final settledRegistration = _turnApplicationSettledRegistration;
    if (settledRegistration != null) {
      _turnApplicationSession?.removeTurnSettledListener(
        widget.session.id,
        settledRegistration,
      );
    }
    final boundRegistration = _turnApplicationBoundRegistration;
    if (boundRegistration != null) {
      _turnApplicationSession?.removeSessionBoundListener(
        widget.session.id,
        boundRegistration,
      );
    }
    unawaited(
      ComposerDraftStore.save(
        connectionId: widget.connection.id,
        sessionId: widget.session.id,
        text: _composerDraftForPersistence,
      ),
    );
    _textController.dispose();
    _composerFocus
      ..removeListener(_closeThreadTrayOnFocus)
      ..dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  /// Closes this screen's HTTP client — but not while a turn is streaming.
  ///
  /// Closing the client aborts the in-flight SSE request, and the API server
  /// treats a client disconnect as an agent interrupt ("SSE client
  /// disconnected" → hard interrupt): the turn and every tool call it had made
  /// were destroyed server-side, so leaving the chat mid-turn came back as a
  /// bare `Operation interrupted.` with the work gone. Detach instead — the turn
  /// finishes on the server, where the transcript is persisted anyway, and the
  /// client closes as soon as the stream settles.
  void _releaseClientAfterStreamSettles() {
    final client = _client;
    final gateway = _gateway;
    if (!gateway.isStreaming) {
      client.close();
      return;
    }
    unawaited(
      gateway
          .whenStreamSettles()
          // Backstop: a stream that never settles must not hold the client
          // open for the life of the process.
          .timeout(_detachedStreamCloseDeadline, onTimeout: () {})
          .whenComplete(client.close),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _appInBackground = true;
      unawaited(_surfaces.flushLocalState());
      // Persist the draft on the way out: a process kill must not lose it.
      unawaited(
        ComposerDraftStore.save(
          connectionId: widget.connection.id,
          sessionId: widget.session.id,
          text: _composerDraftForPersistence,
        ),
      );
      _pauseReattachRetry();
      if (_legacyTransportFallback && (_sending || _streaming)) {
        _legacyHistoryResyncPending = true;
      }
    } else if (state == AppLifecycleState.resumed) {
      _appInBackground = false;
      unawaited(_turnNotifications.cancelAll());
      unawaited(_threads.threads.seed());
      if (_pendingReattachResync) {
        // The transport's autonomous loop is normally enough, but an app
        // resume is also an explicit recovery signal. Force the session path
        // to restart a socket immediately after any prolonged offline period;
        // the history retry itself remains gated on the connected callback.
        unawaited(_ensureDesktopSession());
        _requestImmediateReattachResync();
      } else if (_desktopGateway != null) {
        unawaited(_ensureDesktopSession());
      }
      if (_legacyTransportFallback) {
        unawaited(_resyncLegacyHistoryAfterResume());
      } else if (_turnApplicationSession != null) {
        unawaited(_recoverPendingTurn());
      }
    }
  }

  Future<void> _initializeChat() async {
    await _fetchMessages();
    if (!mounted) return;
    // Restoring a chat adopts its stored title on every transport.
    unawaited(_reconcileStoredTitle());
    await _recoverPendingTurn(allowLegacyFallback: true);
  }

  /// Desktop gateway connection-state transitions.
  ///
  /// A deliberate connection switch or a dropped socket detaches the WS
  /// mid-turn. The gateway no longer cancels the running turn at the
  /// orphan-reap grace (activity-staleness gate); it completes detached
  /// and the client re-resumes the stored session on the fresh socket.
  /// Say so — the bare silence read as "your reply was lost" (issue
  /// #94196's `Operation interrupted.` UX) — and remember the drop so the
  /// eventual `connected` transition actually re-binds and refetches.
  void _onDesktopConnectionChanged(DesktopConnectionState state) {
    if (!mounted) return;
    final previousState = _desktopConnectionState;
    final connectionChanged = previousState != state;
    final lostSubmittedLegacyPrompt =
        previousState == DesktopConnectionState.connected &&
        _legacyDesktopPromptSubmitted &&
        (state == DesktopConnectionState.reconnecting ||
            state == DesktopConnectionState.disconnected);
    if (lostSubmittedLegacyPrompt) {
      final newlyPending = !_pendingReattachResync;
      _markPendingReattachResync();
      if (newlyPending) {
        appNotices.info(
          context
              .l10n
              .connection_switched_the_running_reply_continues_on_the_server_and,
        );
      }
    }
    if (state != DesktopConnectionState.connected) {
      _externalTurnStarted = false;
      _compacting = false;
      _pauseReattachRetry();
    }
    setState(() => _desktopConnectionState = state);
    // canvas: edits made while disconnected wait in the canvas's queue.
    _surfaces.canvas.setConnected(state == DesktopConnectionState.connected);
    if (connectionChanged && state == DesktopConnectionState.connected) {
      unawaited(_hydratePersistedScopeIntent());
      unawaited(_refreshProjectName());
      _requestImmediateReattachResync();
      // A notification tap that landed before this route-local gateway was
      // ready stays pending; retry it now that the connection is back.
      _consumePendingNotificationApproval();
    }
  }

  Future<void> _ensureDesktopSession() async {
    if (!shouldEstablishLegacyDesktopSession(
      widget.session,
      legacyTransportFallback: _legacyTransportFallback,
    )) {
      return;
    }
    final gateway = _desktopGateway;
    widget.testDesktopSessionEnsured?.call();
    if (gateway == null) {
      unawaited(_hydratePersistedScopeIntent());
      unawaited(_refreshProjectName());
      return;
    }
    try {
      await gateway.ensureSession(
        widget.session.id,
        workingDirectory: widget.projectWorkingDirectory,
      );
    } catch (_) {
      // The composer remains available. The next send retries with a fresh
      // single-use ticket and surfaces an actionable error if it still fails.
      return;
    }
    unawaited(_hydratePersistedScopeIntent());
    unawaited(_refreshProjectName());
  }

  /// Puts a sent message back in the composer for editing: the user's own
  /// words in the draft and, when it replied to a Hermes reply, that quote
  /// above it. The draft is replaced as a whole, so its quote is too.
  void _editAndResend(String text, {ReplyQuote? quote}) {
    _textController
      ..text = text
      ..selection = TextSelection.collapsed(offset: text.length);
    setState(() => _replyQuote = quote);
    FocusScope.of(context).nextFocus();
  }

  /// Regenerate: resends [text], the stored prompt. A quote it carried goes
  /// again as part of it; the composer's own quote is neither sent nor
  /// cleared, and the raw quote never appears in the draft.
  /// A route failure's row (after any text the model streamed first):
  /// Retry resends the prompt, Change model opens the model sheet.
  Widget _routeErrorReply(
    RouteErrorSurface error, {
    required Widget? bubble,
    required String retryPrompt,
  }) {
    final row = RouteErrorRow(
      error: error,
      onRetry: retryPrompt.trim().isEmpty
          ? null
          : () => unawaited(_retryPrompt(retryPrompt)),
      onChangeModel: () => unawaited(_showModelSelector()),
    );
    if (bubble == null) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [bubble, row],
    );
  }

  Future<void> _retryPrompt(String text) async {
    if (_sending ||
        _streaming ||
        _pendingReattachResync ||
        text.trim().isEmpty) {
      return;
    }
    final prompt = splitReplyQuote(text);
    // A quote sent with attachments and no words has nothing to resend
    // unless the composer holds attachments now; stored attachments are not
    // replayed (hmy-e1a). Leave the user's draft, selection, focus and quote
    // untouched rather than clear them for a send that cannot happen.
    if (prompt.body.trim().isEmpty && _attachmentDrafts.isEmpty) return;
    _textController
      ..text = prompt.body
      ..selection = TextSelection.collapsed(offset: prompt.body.length);
    FocusScope.of(context).nextFocus();
    await _sendMessage(withComposerQuote: false, quote: prompt.quote);
  }

  /// Reply on one completed Hermes reply: quote exactly that reply above the
  /// draft. The draft, attachments and focus stay as they are, and nothing
  /// is sent until the user presses Send. Choosing another reply switches
  /// the quote.
  void _selectReplyQuote(Map<String, dynamic> reply, String content) {
    final quote = ReplyQuote.ofReply(
      content,
      sourceId: storedReplyRowId(reply),
    );
    if (quote.text.isEmpty) return;
    setState(() => _replyQuote = quote);
  }

  void _removeReplyQuote() => setState(() => _replyQuote = null);

  bool get _canRename =>
      !_renaming &&
      !_sending &&
      !_pendingReattachResync &&
      (!widget.session.isLocalDraft ||
          _storedSessionId != null ||
          _storedSessionKey != widget.session.id ||
          _messages.isNotEmpty);

  Future<void> _renameSession() async {
    if (!_canRename) return;
    setState(() => _renaming = true);
    try {
      // Let the popup route finish closing before presenting another route.
      await Future<void>.delayed(kThemeAnimationDuration);
      if (!mounted) return;
      final title = await showSessionNameDialog(
        context: context,
        title: context.l10n.rename_chat,
        initialValue: _sessionTitle,
        actionLabel: context.l10n.rename,
      );
      if (!mounted || title == null || title == _sessionTitle.trim()) return;
      final savedTitle = await _client.renameSession(
        sessionId: _storedSessionId ?? _storedSessionKey,
        title: title,
      );
      final applied = _titleSync.applyLocalRename(savedTitle);
      if (mounted && applied != null) setState(() => _sessionTitle = applied);
    } catch (error) {
      if (!mounted) return;
      appNotices.error(context.l10n.could_not_rename_chat(error));
    } finally {
      if (mounted) setState(() => _renaming = false);
    }
  }

  Future<void> _exportConversation() async {
    final l10n = context.l10n;
    final text = conversationExportText(
      title: _sessionTitle,
      messages: _messages,
      youHeading: l10n.you_heading,
      hermesHeading: l10n.hermes_heading,
      processFallback: l10n.process_complete_fallback,
    );
    await SharePlus.instance.share(
      ShareParams(subject: _sessionTitle, text: text),
    );
  }

  Future<void> _initVoice({bool requestSpeechPermission = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final voiceName = prefs.getString('voice_name');
      final voiceLocale = prefs.getString('voice_locale');

      if (widget.testVoiceComposerAdapter == null) {
        if (voiceName != null && voiceName.isNotEmpty) {
          if (voiceName == voiceLocale) {
            await _flutterTts.setLanguage(voiceName);
          } else {
            await _flutterTts.setVoice({
              'name': voiceName,
              'locale': voiceLocale ?? '',
            });
          }
          _sttLocaleId = voiceLocale?.replaceAll('-', '_');
        } else {
          _sttLocaleId = null;
        }
        await _flutterTts.setSpeechRate(0.48);
        await _flutterTts.setVolume(1.0);
        await _flutterTts.setPitch(1.0);
      } else {
        _sttLocaleId = voiceLocale?.replaceAll('-', '_');
      }

      await _voiceComposer.initialize(
        requestPermission: requestSpeechPermission,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _voiceStatus = context.l10n.voice_setup_failed(e));
    }
  }

  Future<void> _startVoiceInput() async {
    if (_streaming ||
        _sending ||
        _transcriptLoadBlocksComposer ||
        _pendingReattachResync) {
      return;
    }
    if (widget.testVoiceComposerAdapter == null) {
      await _flutterTts.stop();
    }
    if (!mounted) return;
    // D5 / R8: dictation starting begins a draft.
    _visual.snapshot.begin(_visibleSubject);
    final started = await _voiceComposer.start(localeId: _sttLocaleId);
    if (!started && mounted) {
      appNotices.error(
        _voiceComposer.status ??
            _voiceStatus ??
            context.l10n.speech_recognition_is_unavailable,
      );
    }
  }

  void _onVoiceComposerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _speakAssistantText(String text) async {
    if (!_voiceReplyEnabled) return;
    await _readAssistantText(text);
  }

  Future<void> _readAssistantText(String text, {bool announce = false}) async {
    final spokenText = text.trim();
    if (spokenText.isEmpty) return;
    if (announce && mounted) {
      appNotices.info(context.l10n.reading_response_aloud);
    }
    try {
      await _flutterTts.stop();
      await _flutterTts.speak(spokenText);
    } catch (_) {
      if (!announce || !mounted) return;
      appNotices.info(context.l10n.read_aloud_is_unavailable_on_this_device);
    }
  }

  void _onTurnSettled(GatewayTurnRecoveryState state) {
    if (!mounted || !_appInBackground) return;
    final turnId = state.turnId ?? state.clientTurnId;
    final completed =
        !state.isFailClosed &&
        state.status == GatewayRecoveryTurnStatus.completed;
    final kind = completed
        ? HermesNotificationKind.turnDone
        : HermesNotificationKind.turnError;
    if (!notificationKindEnabled(kind)) return;
    final summary = completed
        ? context.l10n.response_ready
        : context.l10n.turn_failed;
    unawaited(
      completed
          ? _turnNotifications.showTurnCompleted(
              title: context.l10n.hermes_response_ready,
              turnSummary: '$_sessionTitle: $summary',
              turnId: turnId,
              sessionId: widget.session.id,
              connectionId: widget.connection.id,
            )
          : _turnNotifications.showTurnFailed(
              title: context.l10n.the_turn_failed,
              turnSummary: '$_sessionTitle: $summary',
              turnId: turnId,
              sessionId: widget.session.id,
              connectionId: widget.connection.id,
            ),
    );
  }

  /// Mirrors a blocking approval to a native notification (with approve/deny
  /// buttons) while the app is in the background — the one prompt class that
  /// must not wait for the user to come back on their own.
  void _notifyApprovalRequest(
    GatewayApprovalRequest request,
    String? serverRequestId,
  ) {
    if (!_appInBackground || serverRequestId == null) return;
    final command = request.command.trim();
    // Card-only: the notification only points at the card. It carries no
    // command text and no approve/deny actions; a tap opens the chat.
    final body = command.isEmpty || request.cardOnly
        ? request.description.trim()
        : (command.length > 140 ? '${command.substring(0, 140)}…' : command);
    unawaited(
      _turnNotifications.showKind(
        kind: HermesNotificationKind.approval,
        // Names the chat, and the thread when a thread raised the request.
        title: [
          '${context.l10n.approval_needed} — $_sessionTitle',
          ?request.thread?.goal,
        ].join(' · '),
        body: body,
        eventId: serverRequestId,
        sessionId: widget.session.id,
        connectionId: widget.connection.id,
        actions: request.cardOnly
            ? const []
            : [
                TurnNotificationAction(
                  id: 'approve',
                  label: context.l10n.approve,
                ),
                TurnNotificationAction(id: 'reject', label: context.l10n.deny),
              ],
        payload: jsonEncode({
          'sessionId': widget.session.id,
          'connectionId': widget.connection.id,
          'requestId': serverRequestId,
          'gatewayRequestId': ?request.gatewayRequestId,
          if (request.cardOnly) 'cardOnly': true,
        }),
      ),
    );
  }

  /// Mirrors a clarify/sudo/secret prompt to a native notification while the
  /// app is in the background. Its inline card waits in the chat for the
  /// return.
  void _notifyInputRequest({required String eventId, required String body}) {
    if (!_appInBackground) return;
    final trimmed = body.trim();
    unawaited(
      _turnNotifications.showKind(
        kind: HermesNotificationKind.input,
        title: '${context.l10n.input_needed} — $_sessionTitle',
        body: trimmed.length > 140 ? '${trimmed.substring(0, 140)}…' : trimmed,
        eventId: eventId,
        sessionId: widget.session.id,
        connectionId: widget.connection.id,
        payload: jsonEncode({
          'sessionId': widget.session.id,
          'connectionId': widget.connection.id,
        }),
      ),
    );
  }

  /// Gateway notices mirror the desktop split: credit state changes are the
  /// only native notice class (credits.depleted / credits.restored); every
  /// other notice posts as a plugin notice while the app is away.
  void _notifyGatewayNotice(GatewayNotification notification) {
    if (!_appInBackground) return;
    final isCredits =
        notification.key == 'credits.depleted' ||
        notification.key == 'credits.restored';
    unawaited(
      _turnNotifications.showKind(
        kind: isCredits
            ? HermesNotificationKind.credits
            : HermesNotificationKind.plugin,
        title: isCredits
            ? context.l10n.credit_notifications
            : context.l10n.plugin_notifications,
        body: notification.text,
        eventId: notification.key,
        sessionId: widget.session.id,
        connectionId: widget.connection.id,
        payload: jsonEncode({
          'sessionId': widget.session.id,
          'connectionId': widget.connection.id,
        }),
      ),
    );
  }

  /// Background task completions and review summaries arrive as GatewayNotice
  /// insights; mirror them to a native notification while the app is away —
  /// completions as background work, reviews as gateway notices.
  void _notifyBackgroundNotice(GatewayNotice notice) {
    if (!_appInBackground || notice.kind == GatewayNoticeKind.route) return;
    final isBackground = notice.kind == GatewayNoticeKind.background;
    unawaited(
      _turnNotifications.showKind(
        kind: isBackground
            ? HermesNotificationKind.backgroundDone
            : HermesNotificationKind.plugin,
        title: isBackground
            ? context.l10n.background_task_completed
            : context.l10n.plugin_notifications,
        body: notice.text,
        eventId: notice.identity,
        sessionId: widget.session.id,
        connectionId: widget.connection.id,
        payload: jsonEncode({
          'sessionId': widget.session.id,
          'connectionId': widget.connection.id,
        }),
      ),
    );
  }

  void _closeThreadTrayOnFocus() {
    if (_composerFocus.hasFocus) _threads.closeTray();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    // At its end (within about two lines) the transcript follows what
    // arrives; farther up it holds still for the reader (hmy-cf2g).
    _stickToEnd =
        position.maxScrollExtent - position.pixels <=
        ChatScrollCoordinator.followThreshold;
    _syncEndAffordance(position);
  }

  /// The floating composer changed height (a longer draft, attachments, the
  /// voice indicator, the keyboard toggling the safe-area inset). The list
  /// end padding follows it; a transcript at its end stays at its end.
  void _onComposerOverlaySize(Size size) {
    if (!mounted) return;
    if ((size.height - _composerOverlayHeight).abs() < 0.5) return;
    final followEnd = _stickToEnd;
    setState(() => _composerOverlayHeight = size.height);
    if (followEnd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) _startEndAlignment();
      });
    }
  }

  /// The viewport or its content changed size. A viewport that got shorter
  /// or taller (the keyboard, a composer that grew) keeps showing the end
  /// of the transcript when it was at its end.
  bool _handleScrollMetricsNotification(
    ScrollMetricsNotification notification,
  ) {
    // A table or diagram inside a card scrolls too; it is not the transcript.
    if (notification.depth != 0) return false;
    final dimension = notification.metrics.viewportDimension;
    final previous = _lastViewportDimension;
    _lastViewportDimension = dimension;
    final resized = previous != null && (dimension - previous).abs() > 0.5;
    if (resized && _stickToEnd) {
      _startEndAlignment();
      return false;
    }
    // Content that grows between stream events (a card or footer that
    // animates open) is followed too, or a followed transcript would be
    // left short of its end with the end button showing.
    final metrics = notification.metrics;
    if (_scrollCoordinator.shouldFollowStreaming &&
        !_ownerScrolling &&
        metrics.maxScrollExtent - metrics.pixels > 0.5) {
      _scheduleStreamingFollow();
    } else if (_stickToEnd &&
        !_ownerScrolling &&
        metrics.maxScrollExtent - metrics.pixels > 0.5) {
      // At its end, the transcript stays at its end whatever grows and
      // whenever: a card or row that settles its height long after the
      // turn (hmy-lt7.20) is followed too.
      _scheduleEndHold();
    }
    _syncEndAffordance(metrics, clearUnreadAtEnd: false);
    return false;
  }

  RenderSliverMultiBoxAdaptor? _transcriptSliver() {
    if (!_scrollController.hasClients) return null;
    final root = _scrollController.position.context.notificationContext
        ?.findRenderObject();
    RenderSliverMultiBoxAdaptor? found;
    void visit(RenderObject object) {
      if (found != null) return;
      if (object is RenderSliverMultiBoxAdaptor) {
        found = object;
        return;
      }
      object.visitChildren(visit);
    }

    root?.visitChildren(visit);
    return found;
  }

  ({RenderBox child, int index})? _transcriptChildWhere(
    bool Function(int index, double offset, double extent) test,
  ) {
    final sliver = _transcriptSliver();
    if (sliver == null) return null;
    var child = sliver.firstChild;
    while (child != null) {
      final data = child.parentData;
      if (data is SliverMultiBoxAdaptorParentData) {
        final index = data.index;
        final offset = data.layoutOffset;
        if (index != null &&
            offset != null &&
            child.hasSize &&
            test(index, offset, child.size.height)) {
          return (child: child, index: index);
        }
      }
      child = sliver.childAfter(child);
    }
    return null;
  }

  /// Call just before the transcript's rows are replaced. When the owner
  /// has scrolled up, the first item in view is found again after the next
  /// layout and put back exactly where it was, whatever was added, removed
  /// or resized above it. At its end the transcript is not held: it stays
  /// at its end instead.
  void _holdScrollAnchor() {
    if (_stickToEnd || !_scrollController.hasClients) return;
    final pixels = _scrollController.position.pixels;
    String? anchorId;
    double? anchorOffset;
    _transcriptChildWhere((index, offset, extent) {
      if (offset + extent <= pixels) return false;
      final at = index - _displayIndexOffset;
      final id = at >= 0 && at < _displayItemIds.length
          ? _displayItemIds[at]
          : null;
      if (id == null) return false;
      anchorId = id;
      anchorOffset = offset - pixels;
      return true;
    });
    final id = anchorId;
    final held = anchorOffset;
    if (id == null || held == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _stickToEnd || !_scrollController.hasClients) return;
      final at = _displayItemIds.indexOf(id);
      if (at < 0) return;
      final wanted = at + _displayIndexOffset;
      double? now;
      _transcriptChildWhere((index, offset, extent) {
        if (index != wanted) return false;
        now = offset;
        return true;
      });
      final offset = now;
      if (offset == null) return;
      final position = _scrollController.position;
      final target = (offset - held).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if ((target - position.pixels).abs() > 0.5) {
        _scrollController.jumpTo(target);
      }
    });
  }

  static String? _displayItemId(Object? item) {
    if (item is ChatTurnFold) return 'turn-fold:${item.id}';
    if (item is ChatActivityStep) return 'activity:${item.id}';
    if (item is ChatActivityGroupItem) return 'activity:${item.id}';
    if (item is ChatSurfaceItem) return 'surface:${item.id}';
    if (item is GatewayNotice) return 'notice:${item.identity}';
    if (item is ChatProcessCompleteItem) return item.id;
    if (item is ChatConnectionCardItem) return item.id;
    if (item is ChatApprovalCardItem) return item.id;
    if (item is ChatTextOnlyMarkItem) return item.id;
    final id = chatBubbleMessage(item)?['id'];
    return id == null ? null : 'message:$id';
  }

  bool _isNearEnd([ScrollMetrics? metrics]) {
    if (metrics == null && !_scrollController.hasClients) return true;
    final current = metrics ?? _scrollController.position;
    return _scrollCoordinator.isNearEnd(
      pixels: current.pixels,
      maxScrollExtent: current.maxScrollExtent,
    );
  }

  void _syncEndAffordance(
    ScrollMetrics metrics, {
    bool clearUnreadAtEnd = true,
  }) {
    final changed = _endAffordanceController.updatePosition(
      pixels: metrics.pixels,
      maxScrollExtent: metrics.maxScrollExtent,
      clearUnreadAtEnd: clearUnreadAtEnd,
      following: _followingToEnd,
    );
    if (changed && mounted) setState(() {});
  }

  /// Whether rows that grow are kept from moving the line being read:
  /// whenever the transcript is not at, or being taken to, its end.
  bool _holdReaderLine() =>
      !_stickToEnd &&
      !_followingToEnd &&
      !(_surfaceFollowUntil?.isAfter(DateTime.now()) ?? false);

  /// The transcript is being taken to its end by itself: a stream it
  /// follows, or the end alignment after opening, "go to end" or a turn
  /// that ended at the end. Content that grew a moment ago is about to be
  /// followed, so the end button stays hidden meanwhile.
  bool get _followingToEnd =>
      _scrollCoordinator.shouldFollowStreaming ||
      (_initialEndFramesRemaining > 0 && _stickToEnd);

  /// The owner's own scroll (a drag and the fling after it) is under way.
  bool _ownerScrolling = false;

  void _registerMaterializedAssistantMessage() {
    _endAffordanceController.registerMaterializedMessage(
      willFollow: _scrollCoordinator.shouldFollowStreaming,
    );
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    // A table or diagram inside a card scrolls too; it is not the transcript.
    if (notification.depth != 0) return false;
    if (_canvasDrawerShown) _scheduleCanvasReadCheck();
    // The owner went back to reading: a focused composer folds, as on a tap
    // on the transcript. Only its own focus is given up.
    if (isTranscriptDragStart(notification) && _composerFocus.hasFocus) {
      _composerFocus.unfocus();
    }
    final isDirectUserScroll =
        (notification is ScrollUpdateNotification &&
            notification.dragDetails != null) ||
        (notification is OverscrollNotification &&
            notification.dragDetails != null);
    // A fling keeps moving after the finger lifts: the follow choice is
    // made again until the owner's scroll comes to rest, so a flick up
    // from the end is not pulled back by the next streamed line
    // (hmy-cf2g).
    if (notification is UserScrollNotification) {
      _ownerScrolling = notification.direction != ScrollDirection.idle;
    }
    final ownerMotion =
        _ownerScrolling ||
        (notification is UserScrollNotification &&
            notification.direction == ScrollDirection.idle);
    if (ownerMotion && !isDirectUserScroll) {
      _scrollCoordinator.updateFromUserScroll(
        isNearEnd: _isNearEnd(notification.metrics),
      );
    }
    if (isDirectUserScroll) {
      _scrollCoordinator.updateFromUserScroll(
        isNearEnd: _isNearEnd(notification.metrics),
      );
      // The owner took the scroll position: a card that grows is not
      // followed any more.
      _surfaceFollowUntil = null;
      // ...and a notification's reveal stops: the owner is scrolling.
      _cancelApprovalReveal();
      // The owner's own scroll ends any end alignment still settling.
      if (!_isNearEnd(notification.metrics)) _initialEndFramesRemaining = 0;
    }
    if (ownerMotion || isDirectUserScroll) {
      // The follow choice may have changed with this scroll.
      _syncEndAffordance(notification.metrics);
    }
    return false;
  }

  /// Until when a card, a form or the reply to an action that arrived
  /// while the transcript was at its end is kept in view. A surface is
  /// drawn in steps (placed, then read, then laid out), and a reply to an
  /// action streams in a turn this screen did not submit, so the streaming
  /// follow does not cover either.
  DateTime? _surfaceFollowUntil;
  bool _surfaceFollowScheduled = false;
  static const _surfaceFollowWindow = Duration(seconds: 4);

  /// Something a surface shows arrived. When the transcript is at (or
  /// near) its end, it stays at its end while that is drawn, like a new
  /// message; when the owner has scrolled up, nothing moves.
  void _noteSurfaceContentArrived() {
    if (!_scrollController.hasClients) return;
    final following = _surfaceFollowUntil?.isAfter(DateTime.now()) ?? false;
    if (following || _isNearEnd(_scrollController.position)) {
      _surfaceFollowUntil = DateTime.now().add(_surfaceFollowWindow);
      _followSurfaceContent();
    }
  }

  void _followSurfaceContent() {
    final until = _surfaceFollowUntil;
    if (until == null || _surfaceFollowScheduled) return;
    if (until.isBefore(DateTime.now())) {
      _surfaceFollowUntil = null;
      return;
    }
    _surfaceFollowScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _surfaceFollowScheduled = false;
      if (!mounted || _surfaceFollowUntil == null) return;
      _applyScrollTarget(const ChatScrollTarget.end());
    });
  }

  void _applyScrollTarget(ChatScrollTarget target) {
    if (!_scrollController.hasClients) return;
    final maxExtent = _scrollController.position.maxScrollExtent;
    _scrollController.jumpTo(maxExtent);
    _syncEndAffordance(_scrollController.position);
  }

  void _goToEnd() {
    // The owner asked for the end: what streams in next is followed again.
    _scrollCoordinator.resumeFollowing();
    _applyScrollTarget(const ChatScrollTarget.end());
    // An explicit "go to end" should stay pinned through late layout settling
    // (async bubble sizing, composer tween), same as the initial open.
    _startEndAlignment();
  }

  void _scheduleInitialEndAlignment() {
    if (_scrollCoordinator.consumeInitialEndAlignment() == null) {
      // Not the opening: the rows were read again. At its end the
      // transcript stays at its end; anywhere else it is left alone.
      if (_stickToEnd) {
        _startEndAlignment();
      } else {
        _scheduleScrollTarget(null);
      }
      return;
    }
    _stickToEnd = true;
    _initialEndFramesRemaining = _initialEndFrameBudget;
    _initialEndStableFrames = 0;
    _initialEndLastExtent = null;
    _scheduleNextInitialEndFrame();
  }

  void _startEndAlignment() {
    _initialEndFramesRemaining = _initialEndFrameBudget;
    _initialEndStableFrames = 0;
    _initialEndLastExtent = null;
    _scheduleNextInitialEndFrame();
  }

  /// The turn ended. A transcript that was following it stays at its end
  /// while the finished reply settles (its footer, folded activity, the
  /// rendered final text), as after "go to end"; anywhere else it is left
  /// where the owner is reading.
  void _finishStreamingScroll() {
    final target = _scrollCoordinator.endStreaming();
    _scheduleScrollTarget(target);
    if (target != null) _startEndAlignment();
  }

  void _scheduleScrollTarget(ChatScrollTarget? target) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (target != null) {
        _applyScrollTarget(target);
      } else if (_scrollController.hasClients) {
        _syncEndAffordance(_scrollController.position, clearUnreadAtEnd: false);
      }
    });
  }

  bool _endHoldScheduled = false;

  void _scheduleEndHold() {
    if (_endHoldScheduled) return;
    _endHoldScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _endHoldScheduled = false;
      // Asked again: the owner (or a restored position) may have moved it.
      if (!mounted || !_stickToEnd || _ownerScrolling) return;
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (position.maxScrollExtent - position.pixels <= 0.5) return;
      _applyScrollTarget(const ChatScrollTarget.end());
    });
  }

  void _scheduleStreamingFollow() {
    if (_streamFollowScheduled) return;
    _streamFollowScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _streamFollowScheduled = false;
      if (!mounted) return;
      final target = _scrollCoordinator.streamingContentChanged();
      if (target != null) {
        _applyScrollTarget(target);
      } else if (_scrollController.hasClients) {
        _syncEndAffordance(_scrollController.position, clearUnreadAtEnd: false);
        // Something arrived below a reader who is above it: offer the way
        // down, "New activity" (hmy-cf2g).
        if (_endAffordanceController.registerActivity(willFollow: false)) {
          setState(() {});
        }
      }
    });
  }

  void _scheduleNextInitialEndFrame() {
    if (_initialEndFrameScheduled || _initialEndFramesRemaining <= 0) return;
    _initialEndFrameScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialEndFrameScheduled = false;
      if (!mounted || _initialEndFramesRemaining <= 0) return;
      if (!_stickToEnd) {
        // The owner scrolled away while the layout was settling.
        _initialEndFramesRemaining = 0;
        return;
      }
      _initialEndFramesRemaining -= 1;

      if (!_scrollController.hasClients) {
        _scheduleNextInitialEndFrame();
        return;
      }

      final extent = _scrollController.position.maxScrollExtent;
      final previousExtent = _initialEndLastExtent;
      final extentIsStable =
          previousExtent != null &&
          (extent - previousExtent).abs() <= _stableExtentTolerance;
      _applyScrollTarget(const ChatScrollTarget.end());
      _initialEndStableFrames = extentIsStable
          ? _initialEndStableFrames + 1
          : 0;
      _initialEndLastExtent = extent;

      if (_initialEndStableFrames >= _requiredStableEndFrames ||
          _initialEndFramesRemaining <= 0) {
        // Settled: the end alignment is over (see _followingToEnd).
        _initialEndFramesRemaining = 0;
        _syncEndAffordance(_scrollController.position, clearUnreadAtEnd: false);
        return;
      }
      _scheduleNextInitialEndFrame();
    });
  }

  Future<void> _fetchMessages({String? sessionId}) async {
    if (_pendingReattachResync && sessionId == null) return;
    final responseGeneration = _responseGeneration;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final batch = await _historyWindow.fetchRecent(
        (offset) => _client.getMessages(
          sessionId ?? _openedHistorySessionId,
          limit: ChatHistoryWindow.pageSize,
          offset: offset,
          latest: true,
        ),
        shouldContinue: () =>
            mounted && responseGeneration == _responseGeneration,
      );
      if (!mounted) return;
      // A remote turn can start while history is still hydrating. Its local
      // optimistic messages and stream are newer than this response, so never
      // replace them with a stale transcript page.
      if (responseGeneration != _responseGeneration) {
        setState(() => _loading = false);
        _deferHistoryRefresh();
        return;
      }
      _historyWindow.acceptRecent(batch);
      final messages = _historyWindow.rows;
      _extractToolMessages(messages);
      final completedPendingReattach =
          _pendingReattachResync &&
          _hasTerminalAssistantAfterWatermark(messages);
      _holdScrollAnchor();
      setState(() {
        _messages = messages;
        // Server history is now authoritative; a submit catch that starts
        // after this point must not clobber it with composer-restore.
        _historyGeneration++;
        _loading = false;
      });
      _scheduleInitialEndAlignment();
      if (completedPendingReattach) _clearPendingReattachResync();
    } catch (e) {
      if (!mounted) return;
      if (responseGeneration != _responseGeneration) {
        setState(() => _loading = false);
        _deferHistoryRefresh();
        return;
      }
      final errStr = e.toString();
      if (errStr.contains('404') || errStr.contains('not found')) {
        if (_pendingReattachResync) {
          setState(() => _loading = false);
          return;
        }
        if (_messages.isNotEmpty) {
          setState(() => _loading = false);
          return;
        }
        setState(() {
          _messages = [];
          _historyGeneration++;
          _loading = false;
        });
        _scheduleInitialEndAlignment();
        return;
      }
      setState(() {
        _error = errStr;
        _loading = false;
      });
    }
  }

  Future<List<Map<String, dynamic>>> _getRecentMessages(String sessionId) =>
      _client.getMessages(
        sessionId,
        limit: ChatHistoryWindow.pageSize,
        latest: true,
      );

  void _acceptRecentMessages(List<Map<String, dynamic>> recent) {
    final previous = List<Map<String, dynamic>>.from(_messages);
    _historyWindow.acceptRecent(
      ChatHistoryPageBatch(
        recent,
        recent.length,
        recent.length == ChatHistoryWindow.pageSize,
      ),
    );
    restorePostedImages(previous, _historyWindow.rows);
    _extractToolMessages(_historyWindow.rows);
  }

  Future<void> _loadOlderMessages() async {
    if (_loadingOlder || !_historyWindow.hasOlder) return;
    final responseGeneration = _responseGeneration;
    final offset = _historyWindow.olderOffset;
    final sessionId = _historySessionId;
    final oldExtent = _scrollController.hasClients
        ? _scrollController.position.maxScrollExtent
        : 0.0;
    final oldPixels = _scrollController.hasClients
        ? _scrollController.position.pixels
        : 0.0;
    setState(() => _loadingOlder = true);
    try {
      final older = await _client.getMessages(
        sessionId,
        limit: ChatHistoryWindow.pageSize,
        offset: offset,
        latest: true,
      );
      if (!mounted ||
          sessionId != _historySessionId ||
          responseGeneration != _responseGeneration ||
          _sending ||
          _streaming) {
        return;
      }
      _historyWindow.acceptOlder(older);
      _extractToolMessages(_historyWindow.rows);
      setState(() => _messages = _historyWindow.rows);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        final delta = _scrollController.position.maxScrollExtent - oldExtent;
        _scrollController.jumpTo(
          (oldPixels + delta).clamp(
            0.0,
            _scrollController.position.maxScrollExtent,
          ),
        );
      });
    } catch (_) {
      // Leave the control available for a retry without hiding loaded rows.
    } finally {
      if (mounted) setState(() => _loadingOlder = false);
    }
  }

  /// A remote turn may start while the initial bounded transcript request is
  /// still in flight. Its stale response must not overwrite optimistic or
  /// streamed messages, but dropping it permanently would leave the existing
  /// transcript blank. Refresh once the turn is idle, using the authoritative
  /// post-turn page instead.
  void _deferHistoryRefresh() {
    _deferredHistoryRefreshPending = true;
    unawaited(_refreshDeferredHistoryIfIdle());
  }

  Future<void> _refreshDeferredHistoryIfIdle() async {
    if (!mounted ||
        !_deferredHistoryRefreshPending ||
        _deferredHistoryRefreshing ||
        _sending ||
        _streaming ||
        _stopResponseInFlight ||
        _pendingReattachResync) {
      return;
    }
    _deferredHistoryRefreshPending = false;
    _deferredHistoryRefreshing = true;
    final responseGeneration = _responseGeneration;
    var retryAfterSettlement = false;
    try {
      final messages = await _getRecentMessages(_historySessionId);
      if (!mounted) return;
      if (responseGeneration != _responseGeneration ||
          _sending ||
          _streaming ||
          _stopResponseInFlight ||
          _pendingReattachResync) {
        _deferredHistoryRefreshPending = true;
        retryAfterSettlement = true;
        return;
      }
      _acceptRecentMessages(messages);
      _holdScrollAnchor();
      setState(() {
        _messages = _historyWindow.rows;
        _historyGeneration += 1;
        _error = null;
      });
      _scheduleInitialEndAlignment();
    } catch (_) {
      // Keep the refresh pending. A later terminal/rollback transition can
      // retry without turning background hydration into a composer blocker.
      _deferredHistoryRefreshPending = true;
    } finally {
      _deferredHistoryRefreshing = false;
      if (retryAfterSettlement &&
          mounted &&
          !_sending &&
          !_streaming &&
          !_stopResponseInFlight &&
          !_pendingReattachResync) {
        unawaited(_refreshDeferredHistoryIfIdle());
      }
    }
  }

  /// Reattach resync: the socket came back after a mid-turn drop. Re-bind
  /// the session on the fresh socket (single-flights with the client's own
  /// reconnect rebind) and refetch history so a reply that completed
  /// server-side while the socket was down lands in the transcript.
  ///
  /// Two production-ordering facts shape this:
  /// - WsClient rejects every pending RPC the instant the socket closes,
  ///   so the submit catch fires BEFORE the reconnect — the composer may
  ///   already be restored and the optimistic turn stripped by the time
  ///   this runs. The detached server turn may also still be settling, so
  ///   a single immediate fetch can read history that lacks the reply.
  ///   Retry with capped exponential backoff until authoritative terminal
  ///   evidence lands; there is no attempt-count deadline.
  /// - The watermark is NOT a list index, length, or assistant count: stock
  ///   `prompt.submit` persists the user row SYNCHRONOUSLY before the
  ///   model worker starts, so the first refetch after the optimistic turn
  ///   was stripped can grow by exactly one — the user row alone. Waiting
  ///   on length would then end the resync while the assistant reply is
  ///   still detached and in flight, with no listener or retry left to
  ///   ever surface it. The endpoint also returns a capped latest-history
  ///   window, whose length and role counts can remain constant as old rows
  ///   roll off. The authoritative signal is therefore a terminal assistant
  ///   row (role assistant/agent, no tool_calls) with a durable numeric row
  ///   ID beyond the highest ID present before the drop.
  /// - Retry timers pause while disconnected or backgrounded and resume
  ///   immediately on reconnect/resume. Delay is capped at 30 seconds, but
  ///   the recovery itself remains pending until terminal evidence arrives.
  /// - A newly created stock session lives in the DB under the gateway-
  ///   minted STORED key, not the mobile session id (the mobile id never
  ///   survives into gateway-side lookups). Fetching by `widget.session.id`
  ///   404s and would wipe the transcript, so the refetch targets
  ///   `storedSessionKeyFor()` after the rebind, falling back to the
  ///   mobile id only when no stored binding exists.
  /// - A 404 here NEVER clears the transcript: it means the stored row
  ///   isn't readable yet (turn still settling), not that the chat is
  ///   empty. Only a successful fetch replaces `_messages`.
  static int? _messageRowId(Map<String, dynamic> message) {
    final raw = message['id'];
    if (raw is int) return raw;
    if (raw is num && raw.isFinite && raw == raw.truncate()) {
      return raw.toInt();
    }
    return int.tryParse(raw?.toString() ?? '');
  }

  static int _highestMessageRowId(Iterable<Map<String, dynamic>> messages) {
    var highest = 0;
    for (final message in messages) {
      final id = _messageRowId(message);
      if (id != null && id > highest) highest = id;
    }
    return highest;
  }

  static bool _isTerminalAssistant(Map<String, dynamic> message) {
    final role = message['role'];
    if (role != 'assistant' && role != 'agent') return false;
    final toolCalls = message['tool_calls'];
    return toolCalls is! List || toolCalls.isEmpty;
  }

  static int _legacyTerminalCount(
    Iterable<Map<String, dynamic>> messages,
  ) => messages.where((message) {
    if (_messageRowId(message) != null || !_isTerminalAssistant(message)) {
      return false;
    }
    // Exclude the local optimistic assistant placeholder captured at detach.
    return message['content']?.toString().isNotEmpty ?? false;
  }).length;

  bool _hasTerminalAssistantAfterWatermark(
    Iterable<Map<String, dynamic>> messages,
  ) {
    var legacyTerminalCount = 0;
    for (final message in messages) {
      if (!_isTerminalAssistant(message)) continue;
      final id = _messageRowId(message);
      if (id != null) {
        if (id > _reattachMessageIdWatermark) return true;
      } else if (message['content']?.toString().isNotEmpty ?? false) {
        legacyTerminalCount += 1;
      }
    }
    // Conservative fallback for legacy gateways that omit durable row IDs.
    // It may retry longer under capped-window rollover, but never accepts an
    // old terminal row or a tool-call intermediate as fresh completion.
    return legacyTerminalCount > _reattachLegacyTerminalWatermark;
  }

  /// Whether authoritative history holds a user row newer than the reattach
  /// watermark: the unconfirmed send reached the gateway. A history without
  /// durable row ids cannot say, so it is trusted as before.
  bool _hasUserTurnAfterWatermark(Iterable<Map<String, dynamic>> messages) {
    var sawRowId = false;
    for (final message in messages) {
      final id = _messageRowId(message);
      if (id == null) continue;
      sawRowId = true;
      if (message['role'] == 'user' && id > _reattachMessageIdWatermark) {
        return true;
      }
    }
    return !sawRowId;
  }

  void _markPendingReattachResync({bool awaitUserTurn = false}) {
    if (awaitUserTurn) _reattachAwaitingUserTurn = true;
    if (_pendingReattachResync) return;
    _reattachRetryTimer?.cancel();
    _reattachRetryTimer = null;
    _pendingReattachResync = true;
    _reattachGeneration += 1;
    _reattachMessageIdWatermark = _highestMessageRowId(_messages);
    _reattachLegacyTerminalWatermark = _legacyTerminalCount(_messages);
    _reattachRetryAttempt = 0;
    _reattachImmediateRetryRequested = false;
  }

  void _pauseReattachRetry() {
    _reattachRetryTimer?.cancel();
    _reattachRetryTimer = null;
    _reattachImmediateRetryRequested = false;
  }

  void _clearPendingReattachResync() {
    _pauseReattachRetry();
    _pendingReattachResync = false;
    _legacyDesktopPromptSubmitted = false;
    _reattachAwaitingUserTurn = false;
    _reattachMessageIdWatermark = 0;
    _reattachLegacyTerminalWatermark = 0;
    _reattachRetryAttempt = 0;
    _reattachGeneration += 1;
  }

  bool get _canRunReattachResync =>
      mounted &&
      _pendingReattachResync &&
      !_appInBackground &&
      _desktopConnectionState == DesktopConnectionState.connected;

  Duration _nextReattachRetryDelay() {
    var milliseconds = _reattachRetryBaseDelay.inMilliseconds;
    for (var i = 0; i < _reattachRetryAttempt; i += 1) {
      milliseconds *= 2;
      if (milliseconds >= _reattachRetryMaxDelay.inMilliseconds) {
        milliseconds = _reattachRetryMaxDelay.inMilliseconds;
        break;
      }
    }
    _reattachRetryAttempt += 1;
    return Duration(milliseconds: milliseconds);
  }

  void _scheduleReattachRetry(int generation) {
    if (!_canRunReattachResync || generation != _reattachGeneration) return;
    _reattachRetryTimer?.cancel();
    _reattachRetryTimer = Timer(_nextReattachRetryDelay(), () {
      _reattachRetryTimer = null;
      if (generation != _reattachGeneration) return;
      _requestImmediateReattachResync();
    });
  }

  void _requestImmediateReattachResync() {
    if (!_canRunReattachResync) return;
    _reattachRetryTimer?.cancel();
    _reattachRetryTimer = null;
    if (_reattachResyncing) {
      _reattachImmediateRetryRequested = true;
      return;
    }
    unawaited(_resyncAfterReattach(_reattachGeneration));
  }

  Future<void> _resyncAfterReattach(int generation) async {
    if (_reattachResyncing ||
        !_canRunReattachResync ||
        generation != _reattachGeneration) {
      return;
    }
    _reattachResyncing = true;
    _reattachImmediateRetryRequested = false;
    try {
      await _ensureDesktopSession();
      if (!_canRunReattachResync || generation != _reattachGeneration) return;
      final messages = await _getRecentMessages(_historySessionId);
      if (!_canRunReattachResync || generation != _reattachGeneration) return;
      if (_reattachAwaitingUserTurn) {
        // The gateway has not recorded the unconfirmed send (yet): keep the
        // local bubble and look again. Never resend it.
        if (!_hasUserTurnAfterWatermark(messages)) return;
        _reattachAwaitingUserTurn = false;
      }
      final completed = _hasTerminalAssistantAfterWatermark(messages);
      _acceptRecentMessages(messages);
      _holdScrollAnchor();
      setState(() {
        _messages = _historyWindow.rows;
        _historyGeneration += 1;
        _loading = false;
        _error = null;
      });
      _scheduleInitialEndAlignment();
      if (completed) _clearPendingReattachResync();
    } catch (_) {
      // A temporary 404 or transport failure is not an empty transcript and
      // not terminal turn evidence. Keep the current UI and retry later.
      if (mounted && generation == _reattachGeneration) {
        setState(() => _loading = false);
      }
    } finally {
      _reattachResyncing = false;
      if (_canRunReattachResync) {
        // A terminal event can clear generation A while its history request is
        // still in flight, then a later turn can create generation B. Hand the
        // single-flight slot directly to B instead of discarding its queued
        // reconnect request when A finally unwinds.
        if (generation != _reattachGeneration ||
            _reattachImmediateRetryRequested) {
          _reattachImmediateRetryRequested = false;
          _requestImmediateReattachResync();
        } else {
          _scheduleReattachRetry(generation);
        }
      }
    }
  }

  Future<void> _resyncLegacyHistoryAfterResume() async {
    if (!mounted ||
        !_legacyTransportFallback ||
        !_legacyHistoryResyncPending ||
        _appInBackground ||
        _legacyHistoryResyncing ||
        _loading ||
        _sending ||
        _streaming) {
      return;
    }

    _legacyHistoryResyncing = true;
    try {
      final messages = await _getRecentMessages(_openedHistorySessionId);
      if (!mounted || _appInBackground) return;
      // An unconfirmed send keeps its bubble until history records it.
      if (_reattachAwaitingUserTurn && !_hasUserTurnAfterWatermark(messages)) {
        return;
      }
      final completedPendingReattach =
          _pendingReattachResync &&
          _hasTerminalAssistantAfterWatermark(messages);
      _acceptRecentMessages(messages);
      _holdScrollAnchor();
      setState(() {
        _messages = _historyWindow.rows;
        _legacyHistoryResyncPending = false;
      });
      _scheduleInitialEndAlignment();
      if (completedPendingReattach) _clearPendingReattachResync();
    } catch (_) {
      // Keep the pending watermark so the next resume can retry. The composer
      // remains usable and the normal screen reload path still fetches history.
    } finally {
      _legacyHistoryResyncing = false;
    }
  }

  Future<void> _recoverPendingTurn({bool allowLegacyFallback = false}) async {
    final turnSession = _turnApplicationSession;
    if (turnSession == null || _recoveringTurn || _legacyTransportFallback) {
      return;
    }
    _recoveringTurn = true;
    if (mounted && !_streaming) {
      setState(() {
        _sending = true;
        _gatewayTurnStatus = GatewayTurnStatus(
          kind: 'recovery',
          text: context.l10n.recovering_hermes,
        );
      });
    }
    try {
      final states = await turnSession.recoverPending(
        widget.session.id,
        onState: _applyGatewayTurnState,
      );
      if (!mounted) return;
      for (final state in states) {
        _applyGatewayTurnState(state);
      }
      if (states.isEmpty && _activeClientTurnId == null) {
        setState(() {
          _sending = false;
          _gatewayTurnStatus = null;
        });
      }
    } catch (error) {
      if (!mounted) return;
      final fallback = classifyTurnRecoveryFailure(
        error,
        allowLegacyFallback: allowLegacyFallback,
      );
      if (fallback == TurnRecoveryFallback.legacyTransport) {
        setState(() {
          _legacyTransportFallback = true;
          _legacyTransportNotice = legacyTransportNoticeFor(error);
          _sending = false;
          _streaming = false;
          _gatewayTurnStatus = null;
          _compacting = false;
          _activeResponseTransport = _ResponseTransport.none;
        });
        return;
      }
      setState(() {
        _gatewayTurnStatus = GatewayTurnStatus(
          kind: 'recovery',
          text: context.l10n.hermes_recovery_is_unavailable(error),
        );
      });
    } finally {
      _recoveringTurn = false;
    }
  }

  void _applyGatewayTurnState(GatewayTurnRecoveryState state) {
    if (!mounted) return;
    final projection = GatewayTurnUiProjection.fromState(state);
    final messageIndex = _gatewayAssistantMessageIndex(projection);
    final shouldCreateMessage =
        messageIndex == null &&
        (projection.hasAssistantMaterial || projection.isActive);
    final previousText = messageIndex == null
        ? ''
        : _messages[messageIndex]['content']?.toString() ?? '';
    final nextText = projection.assistantText;
    final materialized = previousText.isEmpty && nextText.isNotEmpty;
    final speakTerminalResponse =
        projection.isTerminal &&
        !projection.isFailClosed &&
        _awaitingVoiceReply &&
        nextText.isNotEmpty;

    setState(() {
      final message = messageIndex == null
          ? <String, dynamic>{
              'role': 'assistant',
              'content': nextText,
              '_gateway_pending_response': projection.isActive,
            }
          : _messages[messageIndex];
      message
        ..['content'] = nextText
        ..['_gateway_client_turn_id'] = projection.clientTurnId
        ..['_gateway_message_id'] = projection.messageId
        ..['_gateway_last_seq'] = projection.lastSeq
        ..['_gateway_pending_response'] = projection.isActive;
      if (projection.finalMessageRef != null) {
        message['_gateway_final_message_ref'] = projection.finalMessageRef;
      }
      if (shouldCreateMessage) _messages.add(message);

      if (projection.isActive) {
        _activeClientTurnId = projection.clientTurnId;
        _activeResponseTransport = _ResponseTransport.desktop;
        _sending = true;
        _streaming = true;
        _gatewayTurnStatus = GatewayTurnStatus(
          kind: 'recovery',
          text: _gatewayRecoveryStatusText(projection.status),
        );
      } else if (_activeClientTurnId == null ||
          _activeClientTurnId == projection.clientTurnId) {
        _activeClientTurnId = null;
        _compacting = false;
        _activeResponseTransport = _ResponseTransport.none;
        _sending = false;
        _streaming = false;
        _awaitingVoiceReply = false;
        _gatewayTurnStatus = projection.isFailClosed
            ? GatewayTurnStatus(
                kind: 'recovery_failed',
                text: context
                    .l10n
                    .hermes_stopped_recovery_safely_no_prompt_was_resent,
              )
            : null;
      }
    });
    if (materialized) _registerMaterializedAssistantMessage();
    if (speakTerminalResponse) unawaited(_speakAssistantText(nextText));
    if (projection.isActive) {
      _scrollCoordinator.continueStreaming(isNearEnd: _isNearEnd());
      _scheduleStreamingFollow();
    } else {
      _finishStreamingScroll();
      unawaited(_refreshDeferredHistoryIfIdle());
    }
  }

  int? _gatewayAssistantMessageIndex(GatewayTurnUiProjection projection) {
    for (var index = _messages.length - 1; index >= 0; index--) {
      final message = _messages[index];
      if (message['role'] != 'assistant') continue;
      if (message['_gateway_client_turn_id'] == projection.clientTurnId) {
        return index;
      }
      if (projection.messageId != null &&
          (message['_gateway_message_id'] == projection.messageId ||
              message['message_id'] == projection.messageId ||
              message['id'] == projection.messageId)) {
        return index;
      }
    }
    for (var index = _messages.length - 1; index >= 0; index--) {
      final message = _messages[index];
      if (message['role'] == 'assistant' &&
          message['_gateway_pending_response'] == true) {
        return index;
      }
    }
    if (projection.assistantText.isNotEmpty) {
      for (var index = _messages.length - 1; index >= 0; index--) {
        final message = _messages[index];
        if (message['role'] == 'assistant' &&
            message['content']?.toString() == projection.assistantText) {
          return index;
        }
      }
    }
    return null;
  }

  String _gatewayRecoveryStatusText(GatewayRecoveryTurnStatus? status) {
    return switch (status) {
      GatewayRecoveryTurnStatus.waitingInput =>
        context.l10n.hermes_is_waiting_for_input,
      GatewayRecoveryTurnStatus.running => context.l10n.hermes_is_responding,
      _ => context.l10n.recovering_hermes,
    };
  }

  /// Row id of the newest message that has one — during a live turn the last
  /// message is a not-yet-stored bubble without an id, so connection cards
  /// anchor to the last stored message instead (notices: [_noticeAnchor]).
  String? _lastAnchoredRowId() {
    for (var i = _messages.length - 1; i >= 0; i--) {
      final id = messageRowId(_messages[i]);
      if (id != null) return id;
    }
    return null;
  }

  /// The key of the newest transcript row that will keep its key once the
  /// turn is stored: a live tool call started after the last stored message
  /// (its stored result row carries the same call id), else that message.
  /// Text still streaming has no key yet, so a notice that arrives during it
  /// sits just before it, where it stays after the reload.
  String? _noticeAnchor() {
    var lastStored = -1;
    for (var i = _messages.length - 1; i >= 0; i--) {
      if (messageRowId(_messages[i]) != null) {
        lastStored = i;
        break;
      }
    }
    final storedRows = _messages.where(isToolResultMessage).length;
    for (var i = _toolActivities.length - 1; i >= storedRows; i--) {
      final activity = _toolActivities[i];
      final id = activity.toolId;
      if (id == null || id.isEmpty) continue;
      final at = activity.anchorMessageIndex;
      if (at != null && at < lastStored) break;
      // Text shown after the call (the turn's reply, before history gives
      // it a row id) is newer than the call: a notice arriving now, like a
      // background review after the turn, goes below it, where the stored
      // record will sit, not between the call and the reply.
      if (at != null && _visibleTextAfter(at)) break;
      return GatewayNotice.callAnchor(id);
    }
    return lastStored < 0 ? null : messageRowId(_messages[lastStored]);
  }

  /// Whether an assistant message after [index] already shows text.
  bool _visibleTextAfter(int index) {
    for (var i = index + 1; i < _messages.length; i++) {
      final message = _messages[i];
      if (message['role'] != 'assistant' || isReviewSummaryRow(message)) {
        continue;
      }
      if (messageContentToText(message['content']).trim().isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  /// Where [anchor] sits in [_messages] now, or `null` when it is not there.
  int? _noticeAnchorIndex(String? anchor) {
    if (anchor == null) return null;
    final callPrefix = GatewayNotice.callAnchor('');
    final callId = anchor.startsWith(callPrefix)
        ? anchor.substring(callPrefix.length)
        : null;
    for (var i = _messages.length - 1; i >= 0; i--) {
      final message = _messages[i];
      if (messageRowId(message) == anchor) return i;
      if (callId != null && message['tool_call_id'] == callId) return i;
    }
    if (callId == null) return null;
    for (final activity in _toolActivities) {
      if (activity.toolId == callId) {
        return activity.anchorMessageIndex ?? _messages.length - 1;
      }
    }
    return null;
  }

  /// Whether [notice] is a frame the chat already shows delivered again
  /// (a reconnect or replay), as opposed to a new event.
  ///
  /// Text alone never decides. The gateway stamps every event frame with a
  /// per-session `seq` and keeps it when it replays its ring, so when both
  /// frames carry one, the same `seq` (with the same wording) is a replay,
  /// wherever later turns moved the anchor, and a different `seq` is a
  /// distinct event even with identical wording.
  ///
  /// Upstream limit: a frame without `seq` (an older gateway or a path that
  /// does not stamp it) has no identity of its own. Then the same wording
  /// at the same anchor, or in the same turn (no user row between), is
  /// taken as a replay, so two identical unstamped reviews in one turn
  /// show once. Tracked in Beads; see the chat-review-and-compose review
  /// notes.
  static int? _positiveSeq(Object? raw) => raw is int && raw > 0 ? raw : null;

  /// Whether [notice] is a review this chat already shows under the same
  /// gateway review id. It is then the same review delivered again: it keeps
  /// its first slot and identity, and only fills in a headline or
  /// explanation the shown copy lacks (never replaced or duplicated).
  bool _mergeKnownReview(GatewayNotice notice) {
    if (notice.reviewId == null) return false;
    final at = _gatewayNotices.indexWhere(notice.sameReview);
    if (at < 0) return false;
    final shown = _gatewayNotices[at];
    if (shown.headline != null ||
        (notice.headline == null && notice.explanation == null)) {
      return true;
    }
    setState(() {
      _gatewayNotices[at] = GatewayNotice(
        kind: shown.kind,
        text: shown.text,
        taskId: shown.taskId,
        anchorMessageId: shown.anchorMessageId,
        receivedAt: shown.receivedAt,
        gatewaySeq: shown.gatewaySeq,
        reviewId: shown.reviewId,
        headline: notice.headline,
        explanation: notice.explanation,
      );
    });
    _persistGatewayNotices();
    return true;
  }

  /// Whether the loaded history holds the gateway's stored record of review
  /// [reviewId] (a `review_summary` row).
  bool _reviewStored(String? reviewId) =>
      reviewId != null &&
      _messages.any(
        (message) =>
            isReviewSummaryRow(message) &&
            GatewayNotice.fromStoredReviewRow(message)?.reviewId == reviewId,
      );

  bool _isNoticeReplay(GatewayNotice notice) {
    final newIndex = _noticeAnchorIndex(notice.anchorMessageId);
    for (final shown in _gatewayNotices) {
      // Two gateway review ids decide on their own: same id, same review.
      if (shown.reviewId != null && notice.reviewId != null) {
        if (shown.reviewId == notice.reviewId) return true;
        continue;
      }
      if (!shown.sameWording(notice)) continue;
      final shownSeq = shown.gatewaySeq;
      final newSeq = notice.gatewaySeq;
      if (shownSeq != null && newSeq != null) {
        if (shownSeq == newSeq) return true;
        continue;
      }
      if (shown.identity == notice.identity) return true;
      final shownIndex = _noticeAnchorIndex(shown.anchorMessageId);
      if (shownIndex == null || newIndex == null) continue;
      final from = shownIndex < newIndex ? shownIndex : newIndex;
      final to = shownIndex < newIndex ? newIndex : shownIndex;
      var userBetween = false;
      for (var i = from + 1; i <= to; i++) {
        if (_messages[i]['role'] == 'user') {
          userBetween = true;
          break;
        }
      }
      if (!userBetween) return true;
    }
    return false;
  }

  GatewayNoticeStore? _gatewayNoticeStore;

  /// Restores the chat's notices saved on an earlier run, behind any this
  /// screen already holds, once each.
  Future<void> _loadGatewayNotices() async {
    final store = await GatewayNoticeStore.open();
    _gatewayNoticeStore = store;
    final stored = store.read(
      connectionIdentity: _connectionIdentity,
      sessionId: widget.session.id,
    );
    if (!mounted || stored.isEmpty) return;
    final known = {for (final notice in _gatewayNotices) notice.identity};
    final restored = [
      for (final notice in stored)
        if (!known.contains(notice.identity)) notice,
    ];
    if (restored.isEmpty) return;
    // A frame replayed live before the record was read is the same gateway
    // event (same seq): the record keeps its original slot, the replay goes.
    bool replayOfRestored(GatewayNotice live) => restored.any(
      (saved) =>
          saved.sameReview(live) ||
          (saved.gatewaySeq != null &&
              saved.gatewaySeq == live.gatewaySeq &&
              saved.sameWording(live)),
    );
    setState(() {
      _gatewayNotices.removeWhere(replayOfRestored);
      _gatewayNotices.insertAll(0, restored);
      while (_gatewayNotices.length > GatewayNoticeStore.maxPerChat) {
        _gatewayNotices.removeAt(0);
      }
      _savedGatewayNotices[_gatewayNoticeIdentity] = List.unmodifiable(
        _gatewayNotices,
      );
    });
  }

  void _persistGatewayNotices() {
    final notices = List<GatewayNotice>.unmodifiable(_gatewayNotices);
    _savedGatewayNotices[_gatewayNoticeIdentity] = notices;
    final store = _gatewayNoticeStore;
    if (store == null) {
      unawaited(
        GatewayNoticeStore.open().then((opened) {
          _gatewayNoticeStore = opened;
          _persistGatewayNotices();
        }),
      );
      return;
    }
    for (final sessionId in {widget.session.id, ?_storedSessionId}) {
      unawaited(
        store.save(
          connectionIdentity: _connectionIdentity,
          sessionId: sessionId,
          notices: notices,
        ),
      );
    }
  }

  void _extractToolMessages(List<Map<String, dynamic>> messages) {
    final observedByToolId = {
      for (final activity in _toolActivities)
        if (activity.toolId != null) activity.toolId!: activity,
    };
    _toolActivities.clear();
    // Stored tool-result rows carry the call id but not the args; the args
    // live on the assistant message's tool_calls, joined here by id.
    final argsByToolCallId = toolCallArgsById(messages);
    final displayByToolCallId = toolCallDisplayById(messages);
    for (final msg in messages) {
      if (!isToolResultMessage(msg)) continue;

      final name =
          (msg['name'] as String?) ??
          (msg['tool_name'] as String?) ??
          (msg['toolCallName'] as String?) ??
          '';
      final toolCallId = (msg['tool_call_id'] as String?) ?? '';
      final content = messageContentToText(msg['content']);

      String toolName = name.isNotEmpty ? name : '';
      if (toolName.isEmpty && content.isNotEmpty) {
        final match = RegExp(r'source="([^"]+)"').firstMatch(content);
        if (match != null) toolName = match.group(1)!;
      }
      if (toolName.isEmpty) toolName = 'tool';

      _toolActivities.add(
        GatewayToolActivity.fromStoredResult(
          toolId: toolCallId.isEmpty ? null : toolCallId,
          name: toolName,
          timestamp: msg['timestamp'],
          observedStart: observedByToolId[toolCallId]?.startedAt,
          observedLastActivity: observedByToolId[toolCallId]?.lastActivityAt,
          args:
              argsByToolCallId[toolCallId] ??
              (msg['args'] is Map
                  ? (msg['args'] as Map).cast<String, dynamic>()
                  : null),
          contextPreview: msg['context'] is String
              ? msg['context'] as String
              : null,
          resultContent: content,
          // The stored record is authoritative; a purpose seen live for the
          // same call keeps the row's wording when history has none yet.
          display: _mergedToolDisplay(
            displayByToolCallId[toolCallId],
            observedByToolId[toolCallId],
          ),
        ),
      );
    }
  }

  static ToolCallDisplay? _mergedToolDisplay(
    ToolCallDisplay? stored,
    GatewayToolActivity? observed,
  ) {
    // Purpose and category travel as a pair: a refined purpose seen live
    // (`tool.purpose`) for a call whose stored record predates it brings
    // its own category, not the stored deterministic one.
    final display = stored?.purpose != null || observed?.purpose == null
        ? ToolCallDisplay(
            purpose: stored?.purpose ?? observed?.purpose,
            purposeDone: stored?.purpose != null
                ? stored?.purposeDone
                : observed?.purposeDone,
            category: stored?.category ?? observed?.actionCategory,
            step: stored?.step ?? observed?.step,
          )
        : ToolCallDisplay(
            purpose: observed!.purpose,
            purposeDone: observed.purposeDone,
            category: observed.actionCategory ?? stored?.category,
            step: stored?.step ?? observed.step,
          );
    return display.isEmpty ? null : display;
  }

  Future<void> _showAttachmentPicker() async {
    if (_transcriptLoadBlocksComposer ||
        _streaming ||
        _sending ||
        _pendingReattachResync) {
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(HermesIcons.photoLibrary),
              title: Text(
                _desktopGateway == null
                    ? context.l10n.choose_image
                    : context.l10n.choose_images,
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickGalleryImages();
              },
            ),
            ListTile(
              leading: const Icon(HermesIcons.photoCamera),
              title: Text(context.l10n.take_photo),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickCameraImage();
              },
            ),
            ListTile(
              leading: const Icon(HermesIcons.cloud),
              title: Text(context.l10n.browse_server_files),
              subtitle: Text(context.l10n.insert_a_remote_file_reference),
              onTap: () {
                Navigator.pop(sheetContext);
                unawaited(_pickServerFile());
              },
            ),
            if (_desktopGateway != null)
              ListTile(
                leading: const Icon(HermesIcons.description),
                title: Text(context.l10n.choose_files),
                subtitle: Text(
                  context.l10n.documents_archives_audio_video_or_data,
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickFiles();
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickServerFile() async {
    String? path;
    final testPicker = widget.testServerFilePicker;
    if (testPicker != null) {
      path = await testPicker();
    } else {
      final files = RemoteFilesClient.fromConnection(widget.connection);
      try {
        if (!mounted) return;
        path = await Navigator.of(context).push<String>(
          MaterialPageRoute<String>(
            builder: (_) => FilesScreen(
              files: files,
              onAddToChat: (selectedPath) =>
                  Navigator.of(context).pop(selectedPath),
            ),
          ),
        );
      } finally {
        files.close();
      }
    }
    if (!mounted || path == null || path.trim().isEmpty) return;
    final current = _textController.text.trimRight();
    final reference = '@file ${path.trim()} ';
    final next = current.isEmpty ? reference : '$current\n$reference';
    _textController.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  Future<void> _pickGalleryImages() async {
    try {
      final mode = _desktopGateway == null
          ? AttachmentDraftMode.rest
          : AttachmentDraftMode.remoteGateway;
      if (!allowsMultipleImageSelection(mode)) {
        final image = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 75,
          maxWidth: 1600,
          maxHeight: 1600,
        );
        if (image != null) await _preparePickedImages([image]);
        return;
      }
      final images = await _imagePicker.pickMultiImage(
        imageQuality: 75,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (images.isNotEmpty) await _preparePickedImages(images);
    } catch (_) {
      if (!mounted) return;
      _showAttachmentError(
        context.l10n.unable_to_prepare_this_image_try_another_one,
      );
    }
  }

  Future<void> _pickCameraImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 75,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (image != null) await _preparePickedImages([image]);
    } catch (_) {
      if (!mounted) return;
      _showAttachmentError(
        context.l10n.unable_to_prepare_this_image_try_another_one,
      );
    }
  }

  Future<void> _recoverLostImage() async {
    final response = await _imagePicker.retrieveLostData();
    if (response.isEmpty) return;

    final files = response.files;
    if (files == null || files.isEmpty) {
      if (!mounted) return;
      _showAttachmentError(
        context.l10n.image_selection_was_interrupted_try_again,
      );
      return;
    }

    await _preparePickedImages(_desktopGateway == null ? [files.first] : files);
  }

  Future<void> _preparePickedImages(List<XFile> images) async {
    final l10n = context.l10n;
    final isRemote = _desktopGateway != null;
    final prepared = <AttachmentDraft>[];
    final errors = <String>[];
    for (final image in images) {
      try {
        final draft = await _attachmentDraftService.prepareImage(
          sourcePath: image.path,
          displayName: image.name,
          existingDrafts: isRemote
              ? [..._attachmentDrafts, ...prepared]
              : const <AttachmentDraft>[],
          mode: isRemote
              ? AttachmentDraftMode.remoteGateway
              : AttachmentDraftMode.rest,
        );
        prepared.add(draft);
        if (!isRemote) break;
      } on AttachmentDraftException catch (error) {
        errors.add(error.message);
      } catch (_) {
        errors.add(l10n.unable_to_prepare(image.name));
      }
    }
    if (!mounted) {
      await _attachmentDraftService.removeAll(prepared);
      return;
    }
    if (prepared.isNotEmpty) {
      if (isRemote) {
        setState(() => _attachmentDrafts.addAll(prepared));
      } else {
        final replaced = List<AttachmentDraft>.from(_attachmentDrafts);
        setState(() {
          _attachmentDrafts
            ..clear()
            ..add(prepared.single);
        });
        unawaited(_attachmentDraftService.removeAll(replaced));
      }
    }
    if (errors.isNotEmpty) {
      _showAttachmentError(errors.first);
    }
  }

  Future<void> _pickFiles() async {
    if (_desktopGateway == null) {
      _showAttachmentError(
        context
            .l10n
            .configure_a_valid_desktop_gateway_url_before_attaching_files,
      );
      return;
    }
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: true,
        withData: false,
      );
      final files = result?.files ?? const [];
      if (files.isEmpty) return;
      final available = maxRemoteAttachmentDrafts - _attachmentDrafts.length;
      if (available <= 0) {
        if (!mounted) return;
        _showAttachmentError(
          context.l10n.you_can_attach_up_to_items(maxRemoteAttachmentDrafts),
        );
        return;
      }
      final prepared = <AttachmentDraft>[];
      var rejected = 0;
      for (final file in files.take(available)) {
        final path = file.path;
        if (path == null) {
          rejected++;
          continue;
        }
        try {
          prepared.add(
            await _attachmentDraftService.prepareGenericFile(
              sourcePath: path,
              displayName: file.name,
              existingDrafts: [..._attachmentDrafts, ...prepared],
            ),
          );
        } catch (_) {
          rejected++;
        }
      }
      if (!mounted) {
        await _attachmentDraftService.removeAll(prepared);
        return;
      }
      setState(() => _attachmentDrafts.addAll(prepared));
      if (files.length > available || rejected > 0) {
        _showAttachmentError(
          context.l10n.files_skipped(files.length - prepared.length),
        );
      }
    } catch (_) {
      _showAttachmentError(
        context.l10n.unable_to_prepare_this_file_try_another_one,
      );
    }
  }

  void _showAttachmentError(String message) {
    if (!mounted) return;
    appNotices.error(message);
  }

  Future<void> _removeAttachment(AttachmentDraft draft) async {
    await _attachmentDraftService.removeCachedFile(draft);
    if (!mounted) return;
    setState(
      () => _attachmentDrafts.removeWhere((item) => item.id == draft.id),
    );
  }

  void _moveAttachment(AttachmentDraft draft, int offset) {
    final index = _attachmentDrafts.indexOf(draft);
    setState(() {
      _attachmentDraftService.moveDraft(
        _attachmentDrafts,
        fromIndex: index,
        offset: offset,
      );
    });
  }

  Future<AttachmentUploadReceipt> _uploadAttachmentDraft(
    DesktopGatewayClient desktopGateway,
    AttachmentDraft draft,
    String dataUrl,
  ) async {
    final attachment = await desktopGateway.attachFile(
      sessionId: widget.session.id,
      name: draft.name,
      dataUrl: dataUrl,
    );
    return AttachmentUploadReceipt(
      refText: attachment.refText,
      atlasIntakeAccepted: attachment.atlasIntakeAccepted,
    );
  }

  Future<void> _retryAttachment(AttachmentDraft draft) async {
    final desktopGateway = _desktopGateway;
    if (desktopGateway == null ||
        _sending ||
        _streaming ||
        _pendingReattachResync) {
      return;
    }
    setState(() {
      _sending = true;
      _gatewayTurnStatus = GatewayTurnStatus(
        kind: 'upload',
        text: context.l10n.retrying(draft.name),
      );
    });
    try {
      final receipt = await _attachmentSendCoordinator.retryFailed(
        draft: draft,
        upload: ({required draft, required dataUrl}) =>
            _uploadAttachmentDraft(desktopGateway, draft, dataUrl),
        onChanged: (_) {
          if (mounted) setState(() {});
        },
      );
      if (!mounted) return;
      if (receipt.atlasIntakeAccepted == false) {
        appNotices.info(
          context.l10n.file_attached_document_catalog_registration_is_pending,
        );
      }
    } catch (error) {
      _showAttachmentError(
        context.l10n.retry_failed_for_the_draft_and_prompt_were_kept(
          draft.name,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
          _gatewayTurnStatus = null;
        });
      }
    }
  }

  Future<void> _showModelSelector() async {
    if (_pendingReattachResync || _loadingModelOptions) return;
    setState(() => _loadingModelOptions = true);
    try {
      await _sessionModelRestore;
      if (!mounted || _pendingReattachResync) return;
      final desktopGateway = _desktopGateway;

      // API-server-only connections deliberately stay on port 8642. The API
      // server exposes both the model inventory and the current session model;
      // no Dashboard client or :9119 transport is needed for the picker.
      late final Map<String, dynamic> sessionOrModelInfo;
      late final Map<String, dynamic> modelOptions;
      if (desktopGateway != null) {
        final results = await Future.wait([
          desktopGateway.getModelInfo(),
          desktopGateway.getModelOptions(),
        ]);
        sessionOrModelInfo = results[0];
        modelOptions = results[1];
      } else if (widget.session.isLocalDraft) {
        // A new chat deliberately has no server row until its first turn (or
        // until a selected model is persisted below), so an exact-session GET
        // would be a guaranteed 404. The API model inventory contains the
        // profile default needed to initialise the picker.
        sessionOrModelInfo = const {};
        modelOptions = await _client.getModelOptions();
      } else {
        final results = await Future.wait([
          _client.getSession(widget.session.id),
          _client.getModelOptions(),
        ]);
        sessionOrModelInfo = results[0];
        modelOptions = results[1];
      }
      if (!mounted || _pendingReattachResync) return;
      final modelInfo = desktopGateway != null
          ? sessionOrModelInfo
          : modelOptions;
      final choices = _parseModelChoices(modelOptions);
      if (choices.isEmpty) {
        throw StateError(
          'The active profile did not return any selectable models.',
        );
      }

      var currentEffort =
          _sessionReasoningEffort ??
          WsClient.normalizeReasoningEffort(modelInfo['reasoning_effort']);
      try {
        if (desktopGateway != null) {
          currentEffort = await desktopGateway.getSessionReasoning(
            widget.session.id,
          );
        }
      } catch (_) {
        // Older gateways may not expose session-scoped config.get. The model
        // selector remains usable with the profile/default effort.
      }
      if (!mounted || _pendingReattachResync) return;

      final apiSessionModel =
          desktopGateway == null && !widget.session.isLocalDraft
          ? sessionOrModelInfo['model']?.toString().trim()
          : null;
      final selectedModel = apiSessionModel?.isNotEmpty == true
          ? apiSessionModel!
          : (_sessionModel ??
                (widget.session.isLocalDraft
                    ? modelOptions['model']?.toString().trim()
                    : null) ??
                widget.session.model);
      final providerHint =
          _sessionProvider ??
          (widget.session.isLocalDraft
              ? modelOptions['provider']?.toString().trim()
              : desktopGateway != null
              ? modelInfo['provider']?.toString().trim()
              : null);
      final selectedChoice = _initialModelChoice(
        choices,
        selectedModel: selectedModel,
        provider: providerHint,
      );
      final providerChoiceRequired = selectedChoice == null;
      final defaultModel = modelInfo['model']?.toString().trim() ?? '';
      final defaultProvider = modelInfo['provider']?.toString().trim() ?? '';
      ModelChoice? defaultChoice;
      if (defaultModel.isNotEmpty) {
        for (final choice in choices) {
          if (choice.model != defaultModel) continue;
          if (defaultProvider.isEmpty || choice.provider == defaultProvider) {
            defaultChoice = choice;
            break;
          }
        }
      }
      final selection = await ChatModelSheet.show(
        context,
        builder: (sheetContext) => ChatModelSheet(
          choices: choices,
          initialChoice: selectedChoice,
          initialEffort: currentEffort,
          effortOptions: _reasoningEffortOptions,
          defaultChoice: defaultChoice,
          providerChoiceRequired: providerChoiceRequired,
          profileDefaultModel: defaultModel.isEmpty ? 'unknown' : defaultModel,
          profileDefaultProvider: defaultProvider.isEmpty
              ? null
              : defaultProvider,
          contextWindow: _contextSampleSource == null
              ? null
              : _contextWindowView,
          routes: parseModelRoutes(modelOptions),
        ),
      );
      if (selection != null && mounted && !_pendingReattachResync) {
        await _setSessionModel(selection);
      }
    } catch (error) {
      if (!mounted) return;
      appNotices.error(
        context.l10n.could_not_load_models_for_this_profile(error),
      );
    } finally {
      if (mounted) setState(() => _loadingModelOptions = false);
    }
  }

  List<ModelChoice> _parseModelChoices(Map<String, dynamic> options) =>
      parseModelChoices(options);

  ModelChoice? _initialModelChoice(
    List<ModelChoice> choices, {
    required String selectedModel,
    String? provider,
  }) {
    final candidates = choices
        .where((choice) => choice.model == selectedModel)
        .toList(growable: false);
    final cleanProvider = provider?.trim() ?? '';
    if (cleanProvider.isNotEmpty) {
      for (final choice in candidates) {
        if (choice.provider == cleanProvider) return choice;
      }
    }
    if (candidates.length == 1) return candidates.single;
    if (candidates.length > 1) {
      // GET /api/sessions/{id} intentionally omits model_config, so an API
      // session whose model id exists under multiple providers has no
      // authoritative provider unless this client saved one. Never guess the
      // first provider: require an explicit tap before Apply is enabled.
      return null;
    }
    if (choices.isEmpty) return null;
    // Never start on a row the gateway says cannot be used.
    return choices.firstWhere(
      (choice) => choice.available,
      orElse: () => choices.first,
    );
  }

  Future<void> _setSessionModel(ChatModelSelection selection) async {
    final desktopGateway = _desktopGateway;
    if (_changingModel || _pendingReattachResync) return;
    final choice = selection.choice;
    setState(() => _changingModel = true);
    try {
      if (desktopGateway != null) {
        await desktopGateway.setSessionModel(
          sessionId: widget.session.id,
          provider: choice.provider,
          model: choice.model,
        );
        if (!mounted || _pendingReattachResync) return;
        await desktopGateway.setSessionReasoning(
          sessionId: widget.session.id,
          effort: selection.reasoningEffort,
        );
      } else {
        // The API Server owns this session, so persist the same per-session
        // lock over :8642 instead of activating the Dashboard transport.
        // Reasoning effort remains a Desktop Gateway-only control.
        await _client.setSessionModel(
          sessionId: widget.session.id,
          provider: choice.provider,
          model: choice.model,
          createSessionIfMissing: widget.session.isLocalDraft,
        );
      }
      final store = await _chatModelStore;
      await store.save(
        connectionIdentity: _connectionIdentity,
        sessionId: widget.session.id,
        provider: choice.provider,
        model: choice.model,
        reasoningEffort: selection.reasoningEffort,
      );
      if (!mounted) return;
      setState(() {
        _sessionModel = choice.model;
        _sessionProvider = choice.provider;
        _sessionReasoningEffort = selection.reasoningEffort;
        _sessionModelOverride = true;
      });
    } catch (error) {
      if (!mounted) return;
      appNotices.error(context.l10n.model_was_not_changed(error));
    } finally {
      if (mounted) setState(() => _changingModel = false);
    }
  }

  /// Send message via SSE streaming (Gateway API Server).
  ///
  /// Sends the composer's draft. A user send carries the composer's reply
  /// quote ([withComposerQuote]); other callers pass their own [quote], if
  /// any, and leave the composer's alone.
  Future<void> _sendMessage({
    bool speakResponse = false,
    bool withComposerQuote = true,
    ReplyQuote? quote,
  }) async {
    if (_voiceComposer.listening || _preparingSend) return;
    final text = _textController.text.trim();
    final attachments = List<AttachmentDraft>.from(_attachmentDrafts);
    if (text.isEmpty && attachments.isEmpty) return;
    if (_pendingReattachResync) return;
    // A send while streaming is allowed: the gateway's busy_input_mode
    // (interrupt/queue/steer) decides what the text does to the running turn.
    if (_sending && !_streaming) return;
    if (_transcriptLoadBlocksComposer) return;
    if (_loading || _error != null) {
      // Remote transports own their session history server-side. Let a prompt
      // proceed independently of a slow or failed visible transcript request.
      setState(() {
        _loading = false;
        _error = null;
      });
    }
    final usesRemoteTransport =
        (_turnApplicationSession != null && !_legacyTransportFallback) ||
        _desktopGateway != null ||
        widget.testRemotePromptSubmit != null;
    try {
      if (usesRemoteTransport) {
        _attachmentDraftService.validateRemoteDrafts(attachments);
      } else {
        _attachmentDraftService.validateRestDrafts(attachments);
      }
    } on AttachmentDraftException catch (error) {
      _showAttachmentError(error.message);
      return;
    }

    // An all-ended thread pill has done its job once the user writes again
    // (thread-composer-tray D7).
    _threads.onUserSent();
    // A reply carries the exact quoted Hermes reply ahead of the user's
    // words, in the prompt text itself (see attachReplyQuote).
    final replyQuote = withComposerQuote ? _replyQuote : quote;
    // D5: attach what was on screen when this draft began, references only.
    // The head flag is re-read now: a revision that arrived while the
    // draft was in progress makes the snapshot a non-head referent (D10).
    _visual.historyFor(_messages);
    final referent = _visual.referentForSend(_visual.snapshot.take());
    final wireText = attachReplyQuote(
      text.isEmpty ? text : attachReferentContext(text, referent),
      replyQuote,
    );
    if (_canvasDrawerShown) _onCanvasDrawerSend();
    final openWorkspace = _workspace.current?.id;
    if (openWorkspace != null) {
      _visual.recordFullViewSend(
        workspaceId: openWorkspace,
        wireText: wireText,
        referent: referent,
        messages: _messages,
      );
    }

    // Own this submission before the first await. Only the captured prompt is
    // consumed; setup, uploads and stream callbacks must not clear newer text.
    _preparingSend = true;
    setState(() {
      _sending = true;
      // The quote goes with this send; a rejected send gives it back.
      if (withComposerQuote) _replyQuote = null;
    });
    _clearComposerForSend(text);
    try {
      await _sessionModelRestore;
    } catch (error) {
      if (!mounted) return;
      _restoreComposerAfterRejectedSend(wireText);
      _handleSendError(error);
      return;
    } finally {
      _preparingSend = false;
    }
    if (!mounted) return;
    await _submitMessage(
      text: wireText,
      attachments: attachments,
      speakResponse: speakResponse,
    );
  }

  Future<void> _submitMessage({
    required String text,
    required List<AttachmentDraft> attachments,
    required bool speakResponse,
  }) async {
    // A remote-gateway profile uses one transport for every prompt. Images and
    // arbitrary files are both attached with the official `file.attach` RPC.
    if (_turnApplicationSession != null && !_legacyTransportFallback) {
      await _sendRecoverableGatewayMessage(
        text: text,
        attachments: attachments,
        speakResponse: speakResponse,
      );
      return;
    }
    if (_desktopGateway != null || widget.testRemotePromptSubmit != null) {
      await _sendDesktopGatewayMessage(
        text: text,
        attachments: attachments,
        speakResponse: speakResponse,
      );
      return;
    }

    final pendingImage = attachments.firstOrNull;
    String? imageDataUrl;
    if (pendingImage != null) {
      setState(() => _sending = true);
      try {
        imageDataUrl = await _attachmentDraftService.readDataUrl(pendingImage);
      } catch (_) {
        if (mounted) setState(() => _sending = false);
        if (!mounted) return;
        _restoreComposerAfterRejectedSend(text);
        _showAttachmentError(
          context.l10n.unable_to_read_the_selected_image_the_selection_was_kept,
        );
        return;
      }
      if (!mounted) return;
    }

    final localContent = pendingImage == null
        ? text
        : <Map<String, dynamic>>[
            if (text.isNotEmpty) {'type': 'text', 'text': text},
            {
              'type': 'image_url',
              'image_url': {'url': imageDataUrl},
            },
          ];

    _commitComposerForSend();
    _awaitingVoiceReply = speakResponse && _voiceReplyEnabled;
    final responseGeneration = ++_responseGeneration;
    _activeResponseTransport = _ResponseTransport.rest;

    // The server returns oldest-to-newest history. Preserve that order; the
    // gateway client appends the current prompt exactly once.
    final history = buildRestChatHistory(_messages);
    _scrollCoordinator.beginStreaming(isNearEnd: _isNearEnd());

    setState(() {
      _sending = true;
      _streaming = true;
      _gatewayTurnStatus = GatewayTurnStatus(
        kind: 'starting',
        text: context.l10n.starting_hermes,
      );
      _messages.add({'role': 'user', 'content': localContent});
      // Insert a placeholder streaming message
      _messages.add({
        'role': 'assistant',
        'content': '',
        '_gateway_pending_response': true,
      });
    });

    _scheduleStreamingFollow();

    // Accumulate tokens into the streaming placeholder
    await _gateway.sendMessageStreaming(
      message: text,
      sessionId: widget.session.id,
      // The OpenAI-compatible endpoint does not consume the API session's
      // persisted Browser lock. Carry both ids on API-only turns so duplicate
      // model names cannot silently fall back to another provider. Desktop
      // Gateway keeps its existing model-only request behaviour.
      model: _sessionModelOverride ? _sessionModel : null,
      provider: _desktopGateway == null && _sessionModelOverride
          ? _sessionProvider
          : null,
      history: history,
      imageDataUrl: imageDataUrl,
      onToken: (token) {
        if (!mounted || responseGeneration != _responseGeneration) return;
        setState(() {
          if (_messages.isNotEmpty && _messages.last['role'] == 'assistant') {
            final assistant = _messages.last;
            final current = assistant['content'] as String;
            if (current.isEmpty && token.isNotEmpty) {
              _registerMaterializedAssistantMessage();
            }
            assistant['content'] = current + token;
          }
        });
        _scheduleStreamingFollow();
      },
      onToolProgress: (progress) {
        if (!mounted || responseGeneration != _responseGeneration) return;
        _upsertToolProgress(progress);
      },
      onDone: () async {
        if (!mounted || responseGeneration != _responseGeneration) return;
        // Refresh messages to get the final server-side state
        try {
          final messages = await _getRecentMessages(widget.session.id);
          if (!mounted || responseGeneration != _responseGeneration) return;
          if (pendingImage != null) {
            await _attachmentDraftService.removeCachedFile(pendingImage);
          }
          if (!mounted || responseGeneration != _responseGeneration) return;
          _acceptRecentMessages(messages);
          setState(() {
            _messages = _historyWindow.rows;
            if (pendingImage != null) {
              _attachmentDrafts.removeWhere(
                (draft) => draft.id == pendingImage.id,
              );
            }
            _streaming = false;
            _sending = false;
            _gatewayTurnStatus = null;
            _activeResponseTransport = _ResponseTransport.none;
          });
          _finishStreamingScroll();
          if (_awaitingVoiceReply) {
            _awaitingVoiceReply = false;
            final assistant = messages.reversed.firstWhere(
              (message) =>
                  message['role'] == 'assistant' &&
                  !isReviewSummaryRow(message),
              orElse: () => const <String, dynamic>{},
            );
            final assistantText = assistant['content']?.toString();
            if (assistantText != null) {
              await _speakAssistantText(assistantText);
            }
          }
        } catch (_) {
          if (!mounted || responseGeneration != _responseGeneration) return;
          _scrollCoordinator.cancelStreaming();
          setState(() {
            if (_messages.isNotEmpty && _messages.last['role'] == 'assistant') {
              _messages.last['_gateway_pending_response'] = false;
            }
            _streaming = false;
            _sending = false;
            _gatewayTurnStatus = null;
            _activeResponseTransport = _ResponseTransport.none;
          });
          // The SSE response completed, so the server accepted the prompt.
          // A follow-up history read failing must not resurrect it as a draft.
          _deferHistoryRefresh();
        }
      },
      onError: (error) {
        if (!mounted || responseGeneration != _responseGeneration) return;
        // No streamed content means the request never reached the server
        // (connection failure, non-200): restore the draft so nothing typed
        // is lost. Content already flowing means the prompt was accepted.
        final hadContent =
            _messages.isNotEmpty &&
            _messages.last['role'] == 'assistant' &&
            ((_messages.last['content']?.toString().isNotEmpty ?? false) ||
                // Earlier text was sealed above a tool row (D2).
                _messages.last['_gateway_interim_boundary'] == true);
        // Remove the placeholder assistant message
        setState(() {
          if (_messages.isNotEmpty && _messages.last['role'] == 'assistant') {
            _messages.removeLast();
          }
        });
        if (!hadContent) _restoreComposerAfterRejectedSend(text);
        _handleSendError(error, removePendingUserMessage: true);
      },
    );
  }

  Future<void> _sendDesktopGatewayMessage({
    required String text,
    required List<AttachmentDraft> attachments,
    required bool speakResponse,
  }) async {
    final desktopGateway = _desktopGateway;
    final testRemotePromptSubmit = widget.testRemotePromptSubmit;
    if (desktopGateway == null && testRemotePromptSubmit == null) {
      _showAttachmentError(
        context.l10n.desktop_gateway_is_not_configured_for_this_connection,
      );
      return;
    }
    _awaitingVoiceReply = speakResponse && _voiceReplyEnabled;
    final responseGeneration = ++_responseGeneration;
    // History generation at send time: if a reattach resync replaces
    // _messages while this submit is in flight, the catch path below must
    // not clobber the fresh server history with composer-restore.
    final historyAtSend = _historyGeneration;
    _activeResponseTransport = _ResponseTransport.desktop;
    var turnAdded = false;
    var promptSubmitted = false;
    // mock: the Studio's comments this send carries, if any.
    _MockSend? mockSendInFlight;

    setState(() {
      _sending = true;
      _gatewayTurnStatus = GatewayTurnStatus(
        kind: 'upload',
        text: context.l10n.preparing_attachments,
      );
    });

    // Stock-gateway coverage: this transport carries every stock send and
    // every stored chat, and never enters the recovery-v2 coordinator —
    // register the turn app-wide so the keep-alive can bound itself to it.
    // Released in the finally at the end of this method, so every settle
    // and error path ends it exactly once.
    final turnController = widget.turnApplicationController;
    final legacyTurnToken = turnController?.beginLegacyTurn();
    // hmy-mf90: one diagnostic id per send, logged here and (when the gateway
    // takes it) by the gateway, so an unknown outcome can be traced.
    final clientSendId = newPromptClientSendId();
    try {
      // Local drafts skip the eager legacy bind while recovery-v2 capability
      // detection is pending. Once this send has selected the legacy path,
      // bind a Project draft *before* model overrides, file.attach or prompt
      // can create a default-cwd session. Stock Hermes derives membership
      // from the cwd supplied on session.create; a later ensure cannot move it.
      final projectCwd = widget.projectWorkingDirectory?.trim();
      if (widget.session.isLocalDraft &&
          projectCwd != null &&
          projectCwd.isNotEmpty) {
        if (desktopGateway != null) {
          await desktopGateway.ensureSession(
            widget.session.id,
            workingDirectory: projectCwd,
          );
        } else {
          await widget.testLegacyProjectSessionEnsure?.call(
            widget.session.id,
            projectCwd,
          );
        }
      }
      if (desktopGateway != null) {
        await _applySessionModelOverride(desktopGateway);
      }
      // Coordinator mode is a session flag, never prompt text.
      await _threads.applyCoordinatorModeBeforeSend();
      // Read the pictures for the bubble before uploading: a successful
      // upload deletes the cached file, so reading afterwards finds nothing
      // and the bubble would fall back to "[Attached file: …]".
      final imageUrls = <String, String>{};
      for (final attachment in attachments) {
        if (!attachment.isImage) continue;
        try {
          imageUrls[attachment.id] = await _attachmentDraftService.readDataUrl(
            attachment,
          );
        } catch (_) {}
      }
      if (!mounted || responseGeneration != _responseGeneration) return;
      await _attachmentSendCoordinator.uploadThenSubmit(
        drafts: attachments,
        upload: ({required draft, required dataUrl}) async {
          if (desktopGateway == null) {
            final testUpload = widget.testRemoteAttachmentUpload;
            if (testUpload == null) {
              throw StateError('Test remote transport does not upload files');
            }
            return testUpload(draft: draft, dataUrl: dataUrl);
          }
          return _uploadAttachmentDraft(desktopGateway, draft, dataUrl);
        },
        onChanged: (draft) {
          if (!mounted || responseGeneration != _responseGeneration) return;
          setState(() {
            if (draft.status == AttachmentDraftStatus.uploading) {
              final index = attachments.indexOf(draft);
              _gatewayTurnStatus = GatewayTurnStatus(
                kind: 'upload',
                text: context.l10n.uploading(
                  index + 1,
                  draft.name,
                  attachments.length,
                ),
              );
            }
          });
        },
        submitPrompt: (refTexts) async {
          if (!mounted || responseGeneration != _responseGeneration) return;
          if (attachments.any((draft) => draft.atlasIntakeAccepted == false)) {
            appNotices.info(
              context
                  .l10n
                  .file_attached_document_catalog_registration_is_pending,
            );
          }
          final prompt = [
            text,
            refTexts.join('\n'),
          ].where((part) => part.trim().isNotEmpty).join('\n\n');
          final localContent = postedAttachmentContent(
            text: text,
            fileLabel: context.l10n.attached_file,
            attachments: [
              for (final attachment in attachments)
                (
                  id: attachment.id,
                  name: attachment.name,
                  isImage: attachment.isImage,
                  dataUrl: imageUrls[attachment.id],
                ),
            ],
          );
          _commitComposerForSend();
          _scrollCoordinator.beginStreaming(isNearEnd: _isNearEnd());
          setState(() {
            _streaming = true;
            _gatewayTurnStatus = GatewayTurnStatus(
              kind: 'starting',
              text: context.l10n.starting_hermes,
            );
            _attachmentDrafts.clear();
            _messages.add({'role': 'user', 'content': localContent});
            _messages.add({
              'role': 'assistant',
              'content': '',
              '_gateway_pending_response': true,
            });
            turnAdded = true;
          });
          _scheduleStreamingFollow();
          void onEvent(StreamEvent event) {
            _handleDesktopGatewayEvent(event, responseGeneration);
          }

          // mock: comments from the Studio go with this message only.
          final mockSend = _pendingMockSend;
          _pendingMockSend = null;
          mockSendInFlight = mockSend;
          void markPromptSent() {
            promptSubmitted = true;
            if (mockSend != null && !mockSend.sent.isCompleted) {
              mockSend.sent.complete(true);
            }
            if (mounted && responseGeneration == _responseGeneration) {
              _legacyDesktopPromptSubmitted = true;
            }
          }

          try {
            if (testRemotePromptSubmit != null) {
              // Only the context a mock send carries is reported here.
              widget.testRemotePromptSurfaceContext?.call(mockSend?.context);
              await testRemotePromptSubmit(
                sessionId: widget.session.id,
                text: prompt,
                onEvent: onEvent,
                onSent: markPromptSent,
              );
            } else {
              // canvas: what is selected on the canvas goes with this
              // message (`surface_context`), when the gateway takes one.
              final selection = mockSend != null
                  ? mockSend.context
                  : _surfaces.active
                  ? _surfaces.canvas.selectionContext()
                  : null;
              await desktopGateway!.submitPrompt(
                sessionId: widget.session.id,
                text: prompt,
                onEvent: onEvent,
                onSent: () {
                  markPromptSent();
                  // Sent with this message, and with no other.
                  if (selection != null && mockSend == null) {
                    _surfaces.canvas.clearSelectionContext();
                  }
                },
                surfaceContext: selection,
                // mcp_app: the app views on screen; their model context
                // goes with this message (contract §14a).
                mcpAppSurfaceIds: _surfaces.active
                    ? _surfaces.mcpApps.contextSurfaceIds()
                    : const [],
                clientSendId: clientSendId,
              );
            }
          } finally {
            _legacyDesktopPromptSubmitted = false;
          }
        },
      );
      _logPromptSend(clientSendId, 'completed');
      if (!mounted || responseGeneration != _responseGeneration) return;
      setState(() {
        final assistant = _lastAssistantMessage();
        if (assistant != null) {
          assistant['_gateway_pending_response'] = false;
        }
        _streaming = false;
        _sending = false;
        _gatewayTurnStatus = null;
        _compacting = false;
        _activeResponseTransport = _ResponseTransport.none;
      });
      unawaited(_refreshDeferredHistoryIfIdle());
      unawaited(_resyncLegacyHistoryAfterResume());
      _finishStreamingScroll();
      if (_awaitingVoiceReply) {
        _awaitingVoiceReply = false;
        final assistantText = _messages.isNotEmpty
            ? _messages.last['content']?.toString()
            : null;
        if (assistantText != null && assistantText.isNotEmpty) {
          await _speakAssistantText(assistantText);
        }
      }
    } catch (error) {
      final outcome = classifyPromptSendFailure(
        error,
        written: promptSubmitted,
      );
      _logPromptSend(clientSendId, outcome.name, error: error);
      if (!mounted || responseGeneration != _responseGeneration) return;
      _scrollCoordinator.cancelStreaming();
      if (outcome != PromptSendOutcome.failed) {
        _holdUnconfirmedSend(outcome);
        return;
      }
      // A reattach resync replaced _messages while this submit was in
      // flight: the server history is now authoritative (it already
      // carries the user prompt and, if the detached turn finished, the
      // reply). Restoring the composer and stripping the local turn would
      // clobber it, so skip the restore and just surface the error state.
      final resyncLanded = turnAdded && _historyGeneration != historyAtSend;
      // The gateway answered the written request with an error: nothing was
      // admitted, so the draft comes back like an unsent one (hmy-mf90). A
      // turn's own error frame carries no code; that turn ran.
      final refusedByGateway =
          promptSubmitted && error is JsonRpcError && error.code != null;
      // mock: refused comments go back to the Studio's tray, not the
      // composer, which never held them.
      final mockSend = mockSendInFlight;
      if (mockSend != null && refusedByGateway) mockSend.onRefused?.call();
      if (!resyncLanded && (!promptSubmitted || refusedByGateway)) {
        setState(() {
          if (turnAdded &&
              _messages.isNotEmpty &&
              _messages.last['role'] == 'assistant' &&
              (_messages.last['content']?.toString().isEmpty ?? true)) {
            _messages.removeLast();
          }
          if (turnAdded &&
              _messages.isNotEmpty &&
              _messages.last['role'] == 'user') {
            _messages.removeLast();
          }
          if (mockSend == null) _restoreComposerAfterRejectedSend(text);
          _attachmentDrafts
            ..clear()
            ..addAll(attachments);
        });
      }
      _handleSendError(error);
      unawaited(_refreshDeferredHistoryIfIdle());
      unawaited(_resyncLegacyHistoryAfterResume());
    } finally {
      if (turnController != null && legacyTurnToken != null) {
        turnController.endLegacyTurn(legacyTurnToken);
      }
    }
  }

  Future<void> _sendRecoverableGatewayMessage({
    required String text,
    required List<AttachmentDraft> attachments,
    required bool speakResponse,
  }) async {
    final turnSession = _turnApplicationSession;
    if (turnSession == null) return;
    _awaitingVoiceReply = speakResponse && _voiceReplyEnabled;
    final responseGeneration = ++_responseGeneration;
    _activeResponseTransport = _ResponseTransport.desktop;
    final staged = <GatewayTurnAttachmentReceipt>[];
    var attachmentCacheReleased = false;

    void releaseAcceptedAttachmentCache(GatewayTurnRecoveryState state) {
      if (attachmentCacheReleased ||
          state.turnId == null ||
          state.ackUncertain) {
        return;
      }
      attachmentCacheReleased = true;
      unawaited(_attachmentDraftService.removeAll(attachments));
    }

    void onState(GatewayTurnRecoveryState state) {
      releaseAcceptedAttachmentCache(state);
      if (!mounted || responseGeneration != _responseGeneration) return;
      _applyGatewayTurnState(state);
    }

    setState(() {
      _sending = true;
      _gatewayTurnStatus = GatewayTurnStatus(
        kind: 'upload',
        text: context.l10n.preparing_attachments,
      );
    });

    try {
      for (var index = 0; index < attachments.length; index++) {
        final draft = attachments[index];
        setState(() {
          draft
            ..status = AttachmentDraftStatus.uploading
            ..error = null;
          _gatewayTurnStatus = GatewayTurnStatus(
            kind: 'upload',
            text: context.l10n.uploading(
              index + 1,
              draft.name,
              attachments.length,
            ),
          );
        });
        final dataUrl = await _attachmentDraftService.readDataUrl(draft);
        final receipt = await turnSession.stageAttachment(
          localSessionId: widget.session.id,
          clientAttachmentId: draft.id,
          name: draft.name,
          dataUrl: dataUrl,
          byteLength: draft.byteLength,
          mediaType: draft.mediaType,
          kind: draft.isImage
              ? GatewayTurnAttachmentKind.image
              : GatewayTurnAttachmentKind.file,
        );
        staged.add(receipt);
        if (!mounted || responseGeneration != _responseGeneration) return;
        setState(() => draft.status = AttachmentDraftStatus.attached);
      }
    } catch (error) {
      if (staged.isNotEmpty) {
        try {
          await turnSession.detachAttachments(
            localSessionId: widget.session.id,
            attachments: staged,
          );
        } catch (_) {
          // Closing or quarantining the coordinator also invalidates receipts.
        }
      }
      if (!mounted || responseGeneration != _responseGeneration) return;
      for (final draft in attachments) {
        draft
          ..status = AttachmentDraftStatus.ready
          ..error = null;
      }
      _restoreComposerAfterRejectedSend(text);
      _handleSendError(error);
      unawaited(_refreshDeferredHistoryIfIdle());
      return;
    }

    final attachedFileLabel = context.l10n.attached_file;
    final imageUrls = <String, String>{};
    for (final attachment in attachments) {
      if (!attachment.isImage) continue;
      try {
        imageUrls[attachment.id] = await _attachmentDraftService.readDataUrl(
          attachment,
        );
      } catch (_) {}
    }
    final localContent = postedAttachmentContent(
      text: text,
      fileLabel: attachedFileLabel,
      attachments: [
        for (final attachment in attachments)
          (
            id: attachment.id,
            name: attachment.name,
            isImage: attachment.isImage,
            dataUrl: imageUrls[attachment.id],
          ),
      ],
    );
    _commitComposerForSend();
    _scrollCoordinator.beginStreaming(isNearEnd: _isNearEnd());
    setState(() {
      _streaming = true;
      _gatewayTurnStatus = GatewayTurnStatus(
        kind: 'starting',
        text: context.l10n.starting_hermes,
      );
      _attachmentDrafts.clear();
      _messages.add({'role': 'user', 'content': localContent});
      _messages.add({
        'role': 'assistant',
        'content': '',
        '_gateway_pending_response': true,
      });
    });
    _scheduleStreamingFollow();

    try {
      final state = await turnSession.submit(
        localSessionId: widget.session.id,
        text: text,
        attachments: staged,
        onState: onState,
      );
      releaseAcceptedAttachmentCache(state);
      if (!mounted || responseGeneration != _responseGeneration) return;
      _applyGatewayTurnState(state);
    } catch (error) {
      if (!mounted || responseGeneration != _responseGeneration) return;
      if (gatewayTurnSubmissionWasDefinitelyRejected(error)) {
        setState(() {
          if (_messages.isNotEmpty &&
              _messages.last['role'] == 'assistant' &&
              _messages.last['_gateway_pending_response'] == true) {
            _messages.removeLast();
          }
          if (_messages.isNotEmpty && _messages.last['role'] == 'user') {
            _messages.removeLast();
          }
          _restoreComposerAfterRejectedSend(text);
          for (final draft in attachments) {
            draft
              ..status = AttachmentDraftStatus.ready
              ..error = null;
          }
          _attachmentDrafts
            ..clear()
            ..addAll(attachments);
        });
        _handleSendError(error);
        unawaited(_refreshDeferredHistoryIfIdle());
        return;
      }
      setState(() {
        _gatewayTurnStatus = GatewayTurnStatus(
          kind: 'recovery',
          text: context.l10n.delivery_is_uncertain_recovering_without_resending,
        );
      });
      await _recoverPendingTurn();
    }
  }

  /// Notes when a turn starts and ends on this device, so a turn that
  /// finished in this session can state how long it worked before the server
  /// history (which carries its own timestamps) replaces the local messages.
  @override
  void setState(VoidCallback fn) {
    final wasStreaming = _streaming;
    super.setState(fn);
    if (wasStreaming != _streaming) _stampObservedTurnTime(started: _streaming);
  }

  void _stampObservedTurnTime({required bool started}) {
    for (var index = _messages.length - 1; index >= 0; index--) {
      final message = _messages[index];
      final isUser = message['role'] == 'user';
      if (started) {
        if (!isUser) continue;
        if (message['timestamp'] == null) {
          message['_turn_started_at'] ??= DateTime.now();
        }
        return;
      }
      if (isUser) return;
      if (message['role'] != 'assistant' ||
          (message['content']?.toString() ?? '').isEmpty) {
        continue;
      }
      if (message['timestamp'] == null) {
        message['_turn_ended_at'] = DateTime.now();
      }
      return;
    }
  }

  /// Where a tool call that is starting now sits in the chat: after the last
  /// message that renders something (a user message, a stored tool result, or
  /// an assistant message with text or reasoning).
  ///
  /// With [seal], an assistant message that is still streaming is closed
  /// through the interim-boundary path first, exactly as `message.interim`
  /// does, so text that arrives after the tool starts a new message below
  /// the tool's row instead of growing the one above it.
  int? _anchorForToolActivity({required bool seal}) {
    for (var index = _messages.length - 1; index >= 0; index--) {
      final message = _messages[index];
      final role = message['role'];
      if (role == 'user' || isToolResultMessage(message)) return index;
      if (role != 'assistant' && role != 'agent') continue;
      final hasText = (message['content']?.toString() ?? '').trim().isNotEmpty;
      final hasReasoning = (message['_gateway_reasoning']?.toString() ?? '')
          .trim()
          .isNotEmpty;
      if (!hasText && !hasReasoning) continue;
      if (seal &&
          _streaming &&
          index == _messages.length - 1 &&
          message['_gateway_pending_response'] == true &&
          // A recovery-projected message is rewritten whole from the turn
          // state; it has no deltas to split.
          message['_gateway_client_turn_id'] == null) {
        message['_gateway_interim'] = true;
        message['_gateway_tool_sealed'] = true;
        message['_gateway_pending_response'] = false;
        _messages.add({
          'role': 'assistant',
          'content': '',
          '_gateway_pending_response': true,
          '_gateway_interim_boundary': true,
        });
      }
      return index;
    }
    return null;
  }

  /// The message a tool start sealed just before [placeholder], if
  /// [placeholder] is the still-empty message that followed it.
  Map<String, dynamic>? _toolSealedMessageBefore(
    Map<String, dynamic> placeholder,
  ) {
    if ((placeholder['content']?.toString() ?? '').isNotEmpty ||
        (placeholder['_gateway_reasoning']?.toString() ?? '').isNotEmpty) {
      return null;
    }
    final index = _messages.lastIndexOf(placeholder);
    if (index < 1) return null;
    final previous = _messages[index - 1];
    return previous['_gateway_tool_sealed'] == true ? previous : null;
  }

  void _updateCompaction(StreamEvent event) {
    final phase = GatewayTurnStatus.compactionPhase(event.type, event.data);
    final resumed =
        event.type == 'message.delta' &&
        event.data['text'] is String &&
        (event.data['text'] as String).isNotEmpty;
    final compacting =
        phase ??
        (resumed || _turnTerminalEventTypes.contains(event.type)
            ? false
            : null);
    if (compacting != null && compacting != _compacting) {
      setState(() => _compacting = compacting);
      if (compacting && _stickToEnd) _startEndAlignment();
    }
  }

  /// The reply's place before its first token: "Loading …" or "Reading
  /// your message" while the running turn's model reports progress, until
  /// its first text (hmy-zl8d).
  /// The newest user message in the loaded history: the running turn's
  /// opening row, whose time starts the Now line's clock.
  Map<String, dynamic>? _lastUserMessage() {
    for (var i = _messages.length - 1; i >= 0; i--) {
      if (_messages[i]['role'] == 'user') return _messages[i];
    }
    return null;
  }

  ModelProgress? get _visibleModelProgress {
    final progress = _modelProgress;
    if (progress == null ||
        _modelProgressGeneration != _responseGeneration ||
        !(_sending || _streaming)) {
      return null;
    }
    final assistant = _lastAssistantMessage();
    if (assistant != null &&
        assistant['_gateway_pending_response'] == true &&
        (assistant['content']?.toString() ?? '').isNotEmpty) {
      return null;
    }
    return progress;
  }

  /// Follows local model progress and timings (hmy-zl8d). Returns true for a
  /// `model.progress` report, which nothing else reads.
  bool _noteModelEvent(StreamEvent event) {
    final ids = [widget.session.id, _storedSessionId, event.sessionId];
    if (event.type == 'model.progress') {
      final progress = ModelProgress.fromPayload(event.data);
      if (progress == null) return true;
      modelProgress.record(ids, progress);
      // Only the first load and read before the reply's first text show;
      // each later model call in the turn (after a tool) reads again.
      if (_modelProgressEndedGeneration == _responseGeneration) return true;
      if (progress != _modelProgress ||
          _modelProgressGeneration != _responseGeneration) {
        setState(() {
          _modelProgress = progress;
          _modelProgressGeneration = _responseGeneration;
          if (progress.model != null) _turnModelName = progress.model;
        });
        _scheduleStreamingFollow();
      }
      return true;
    }
    if (event.type == 'message.complete') {
      final timings = ModelTurnTimings.fromComplete(
        event.data,
        model: _turnModelName,
      );
      if (timings != null) {
        for (final text in [event.data['text'], event.data['rendered']]) {
          if (text is String && text.trim().isNotEmpty) {
            _timingsByReply.putIfAbsent(text.trim(), () => timings);
          }
        }
      }
    }
    final text = event.data['text'];
    final replyStarted =
        (event.type == 'message.delta' && text is String && text.isNotEmpty) ||
        event.type == 'message.interim' ||
        event.type.startsWith('tool.') ||
        _turnTerminalEventTypes.contains(event.type);
    if (replyStarted) _modelProgressEndedGeneration = _responseGeneration;
    if (replyStarted && _modelProgress != null) {
      setState(() => _modelProgress = null);
      modelProgress.clear(ids);
    }
    if (_turnTerminalEventTypes.contains(event.type)) _turnModelName = null;
    return false;
  }

  /// The timing line for [reply], when its model reported one.
  ModelTurnTimings? _timingsFor(Map<String, dynamic> reply, String content) {
    if (_timingsByReply.isEmpty) return null;
    final raw = reply['content'];
    return (raw is String ? _timingsByReply[raw.trim()] : null) ??
        _timingsByReply[content.trim()];
  }

  void _handleDesktopGatewayEvent(StreamEvent event, int responseGeneration) {
    if (!mounted || responseGeneration != _responseGeneration) return;
    if (_noteModelEvent(event)) return;
    _updateCompaction(event);
    // The async copy of a frame usually comes first; this keeps the own
    // turn's place when it did not.
    final ownTurnFrame = _noteOwnTurnFrame(event, fromOwnStream: true);
    // A card this turn creates shows while the chat is open (hmy-942).
    if (event.type.startsWith('tool.')) {
      _threads.noteToolEvent(
        event.type,
        event.data,
        ownTurn: responseGeneration,
      );
    } else if (ownTurnFrame && _turnTerminalEventTypes.contains(event.type)) {
      _threads.noteOwnTurnEnded(responseGeneration);
    }
    final reasoning = GatewayReasoningUpdate.fromGatewayEvent(
      event.type,
      event.data,
    );
    if (reasoning != null) {
      setState(() {
        _gatewayTurnStatus = null;
        var assistant = _lastAssistantMessage();
        if (assistant == null) return;
        // The full text of a thought whose deltas a tool start already
        // sealed replaces that thought, not the empty message after it.
        if (reasoning.mode == GatewayReasoningEventMode.replace) {
          final sealed = _toolSealedMessageBefore(assistant);
          final sealedText =
              sealed?['_gateway_reasoning']?.toString().trim() ?? '';
          final fullText = reasoning.text.trim();
          if (sealedText.isNotEmpty &&
              (fullText.startsWith(sealedText) ||
                  sealedText.startsWith(fullText))) {
            assistant = sealed!;
          }
        }
        final current = assistant['_gateway_reasoning']?.toString() ?? '';
        assistant['_gateway_reasoning'] = reasoning.applyTo(current);
        assistant['_gateway_reasoning_verbose'] = reasoning.verbose;
        assistant['_gateway_reasoning_replaces'] =
            assistant['_gateway_reasoning_replaces'] == true ||
            reasoning.mode == GatewayReasoningEventMode.replace;
      });
      _scheduleStreamingFollow();
      return;
    }
    // A route's one-line note (Antigravity's fresh session, the Gemini API
    // budget notices) stays in the chat; the status line shows it too.
    if (event.type == 'status.update') {
      final routeNotice = GatewayNotice.fromGatewayEvent(
        event.type,
        event.data,
      );
      if (routeNotice != null) _addGatewayNotice(routeNotice, event);
    }
    final turnStatus = GatewayTurnStatus.fromGatewayEvent(
      event.type,
      event.data,
    );
    if (turnStatus != null) {
      setState(() {
        _gatewayTurnStatus = turnStatus;
        if (turnStatus.kind == 'step') {
          _nowStep = turnStatus.text;
          _nowStepGeneration = _responseGeneration;
        }
      });
      _scheduleStreamingFollow();
      return;
    }
    if (event.type == 'connection.request' ||
        event.type == 'connection.update') {
      _applyConnectionFrame(event);
      return;
    }
    if (event.type == 'approval.request') {
      _showGatewayApproval(event.data, responseGeneration);
      return;
    }
    if (event.type == 'scope_decision.request') {
      _enqueueScopeDecision(event.data);
      return;
    }
    if (event.type == 'clarify.request') {
      _queueClarifyPrompt(event.data, responseGeneration);
      return;
    }
    if (event.type == 'clarify.remaining') {
      _reconcileClarifyPrompts(event);
      return;
    }
    if (event.type == 'sudo.request' || event.type == 'secret.request') {
      _queueSensitivePrompt(event, responseGeneration);
      return;
    }
    if (event.type == 'agent_credential.request') {
      unawaited(_handleAgentCredentialFetch(event));
      return;
    }
    if (event.type == 'sudo.expire' ||
        event.type == 'secret.expire' ||
        event.type == 'agent_credential.expire') {
      _expireSensitivePrompt(event);
      return;
    }
    if (event.type == 'request.cancel') {
      _cancelGatewayServerRequest(event);
      return;
    }
    if (event.type == 'message.start') {
      _lastAssistantMessage()?.remove('_gateway_interim_boundary');
      return;
    }
    if (event.type == 'message.delta') {
      final token = event.data['text']?.toString() ?? '';
      if (token.isEmpty) return;
      setState(() {
        _gatewayTurnStatus = null;
        final assistant = _lastAssistantMessage();
        if (assistant == null) return;
        final current = assistant['content']?.toString() ?? '';
        if (current.isEmpty) _registerMaterializedAssistantMessage();
        assistant['content'] = '$current$token';
      });
      _scheduleStreamingFollow();
      return;
    }
    if (event.type == 'message.interim') {
      final interim = event.data['text']?.toString() ?? '';
      setState(() {
        _gatewayTurnStatus = null;
        final assistant = _lastAssistantMessage();
        if (assistant == null) return;
        final current = assistant['content']?.toString() ?? '';
        // A tool start may already have sealed this same text (D2). Sealing
        // it again would repeat it in the message below the tool's row.
        final sealed = _toolSealedMessageBefore(assistant);
        if (sealed != null) {
          final sealedText = sealed['content']?.toString() ?? '';
          final safeInterim = interim.replaceAll('\u0000', '');
          if (sealedText.isNotEmpty && safeInterim.isNotEmpty) {
            if (sealedText == safeInterim || sealedText.endsWith(safeInterim)) {
              return;
            }
            if (safeInterim.startsWith(sealedText)) {
              sealed['content'] = safeInterim;
              return;
            }
          }
        }
        final transition = GatewayInterimTransition.resolve(
          currentText: current,
          interimText: interim,
          alreadyStreamed: event.data['already_streamed'] == true,
        );
        if (current.isEmpty && transition.sealedText.isNotEmpty) {
          _registerMaterializedAssistantMessage();
        }
        assistant['content'] = transition.sealedText;
        if (transition.startsNewMessage) {
          assistant['_gateway_interim'] = true;
          assistant['_gateway_pending_response'] = false;
          _messages.add({
            'role': 'assistant',
            'content': '',
            '_gateway_pending_response': true,
            '_gateway_interim_boundary': true,
          });
        }
      });
      _scheduleStreamingFollow();
      return;
    }
    if (event.type == 'message.complete') {
      // Automatic naming runs in the turn; a transport that did not deliver
      // its session.title event still converges on the stored title.
      _scheduleStoredTitleRead();
      final completeText =
          event.data['rendered']?.toString() ??
          event.data['text']?.toString() ??
          '';
      // A route's own failure (gemini-chat-routes GR11, GR15): its line,
      // Retry and Change model, drawn as an error row.
      final routeError = RouteErrorSurface.tryParse(
        event.data['error_surface'],
      );
      setState(() {
        final assistant = _completionAssistantMessage(
          event.data,
          event.data['text']?.toString() ?? completeText,
        );
        if (assistant != null) {
          assistant['_gateway_pending_response'] = false;
          final shown = completeText.isNotEmpty
              ? completeText
              : routeError?.message ?? '';
          if (shown.isNotEmpty) {
            final current = assistant['content']?.toString() ?? '';
            if (current.isEmpty) _registerMaterializedAssistantMessage();
            assistant['content'] = shown;
          }
          if (routeError != null) {
            assistant[RouteErrorSurface.messageField] = routeError.toJson();
          }
        }
      });
      if (completeText.isNotEmpty) {
        _scheduleStreamingFollow();
      }
      return;
    }
    if (event.type.startsWith('tool.')) {
      _upsertToolProgress(event.data, eventType: event.type);
      _surfaces.noteToolEvent(
        event.type,
        event.data,
        anchor: () => _anchorForToolActivity(seal: false),
      );
      return;
    }
    if (event.type.startsWith('subagent.')) {
      _upsertSubagent(event.type, event.data);
    }
  }

  Map<String, dynamic>? _completionAssistantMessage(
    Map<String, dynamic> data,
    String rawCompleteText,
  ) {
    final pendingIndex = _messages.lastIndexWhere(
      (message) => message['role'] == 'assistant',
    );
    if (pendingIndex < 0) return null;
    final pending = _messages[pendingIndex];
    if (pending['_gateway_pending_response'] != true ||
        (pending['content']?.toString() ?? '').isNotEmpty ||
        pending['_gateway_interim_boundary'] != true) {
      return pending;
    }
    // Flags describe the final response, but do not identify which interim
    // it settles. Only an exact raw-text match may consume a sealed interim.
    if (data['response_previewed'] != true &&
        data['response_transformed'] != true &&
        data['response_reused'] != true) {
      return pending;
    }
    if (rawCompleteText.isEmpty) return pending;

    // A completion settles a matching preview from this turn, not the empty
    // bubble prepared for a continuation or distinct interim commentary.
    for (var index = pendingIndex - 1; index >= 0; index--) {
      final candidate = _messages[index];
      if (candidate['role'] == 'user') break;
      if (candidate['role'] != 'assistant' ||
          candidate['_gateway_interim'] != true ||
          candidate['content'] != rawCompleteText) {
        continue;
      }
      final pendingReasoning = pending['_gateway_reasoning']?.toString() ?? '';
      if (pendingReasoning.isNotEmpty) {
        final currentReasoning =
            candidate['_gateway_reasoning']?.toString() ?? '';
        candidate['_gateway_reasoning'] = GatewayReasoningUpdate(
          text: pendingReasoning,
          mode: pending['_gateway_reasoning_replaces'] == true
              ? GatewayReasoningEventMode.replace
              : GatewayReasoningEventMode.append,
          verbose: pending['_gateway_reasoning_verbose'] == true,
        ).applyTo(currentReasoning);
        candidate['_gateway_reasoning_verbose'] =
            pending['_gateway_reasoning_verbose'] == true;
      }
      _messages.removeAt(pendingIndex);
      candidate.remove('_gateway_interim');
      return candidate;
    }
    return pending;
  }

  Map<String, dynamic>? _lastAssistantMessage() {
    for (var index = _messages.length - 1; index >= 0; index--) {
      final message = _messages[index];
      if (message['role'] == 'assistant' && !isReviewSummaryRow(message)) {
        return message;
      }
    }
    return null;
  }

  /// A turn this chat submitted is running, being sent, or being recovered.
  /// Its `message.*` events are its own and are never read as the reply to
  /// a surface action.
  bool get _ownTurnRunning =>
      _sending || _streaming || _pendingReattachResync || _recoveringTurn;

  static const _turnTerminalEventTypes = {
    'message.complete',
    'turn.end',
    'turn.error',
    'error',
  };

  /// Whether [event], a `message.start` or terminal frame of this chat's
  /// session, belongs to the chat's own turn, and notes where that turn is.
  ///
  /// The gateway sends its own turn's terminal frame and may start the next
  /// turn (the wake for a finished process) right away, while the chat is
  /// still settling its own. So "the own turn is running" alone would take
  /// that next turn's frames for its own. A start that carries a `turn_id`
  /// the own turn's start carried is a copy of it; otherwise frame order
  /// decides, which also holds for gateways that send no ids.
  bool _noteOwnTurnFrame(StreamEvent event, {bool fromOwnStream = false}) {
    final type = event.type;
    final isStart = type == 'message.start';
    if (!isStart && !_turnTerminalEventTypes.contains(type)) {
      return _ownTurnRunning;
    }
    final turnId = switch (event.data['turn_id']) {
      final String id when id.isNotEmpty => id,
      _ => event.turnId,
    };
    if (isStart && turnId != null && _ownTurnIds.contains(turnId)) {
      return true;
    }
    if (!_ownTurnRunning) return false;
    if (_ownTurnWireGeneration != _responseGeneration) {
      _ownTurnWireGeneration = _responseGeneration;
      _ownTurnWire = _OwnTurnWire.idle;
      _ownTurnIds.clear();
    }
    switch (_ownTurnWire) {
      case _OwnTurnWire.idle:
        if (isStart) {
          _ownTurnWire = _OwnTurnWire.started;
          if (turnId != null) _ownTurnIds.add(turnId);
          return true;
        }
        // Before the own turn starts, a terminal frame ends the turn that
        // was already running when it was sent, if one was observed.
        // An admission error from our submit listener is authoritative even
        // if there was no start; an async terminal alone isn't.
        if (fromOwnStream && !_externalTurnStarted) {
          _ownTurnWire = _OwnTurnWire.ended;
        }
        return !_externalTurnStarted;
      case _OwnTurnWire.started:
        if (!isStart) _ownTurnWire = _OwnTurnWire.ended;
        return true;
      case _OwnTurnWire.ended:
        if (!isStart) return true;
        _ownTurnWire = _OwnTurnWire.passed;
        return false;
      case _OwnTurnWire.passed:
        return false;
    }
  }

  void _handleDesktopAsyncEvent(String mobileSessionId, StreamEvent event) {
    if (!mounted || mobileSessionId != widget.session.id) return;
    if (_noteModelEvent(event)) return;
    // Workspace signals only re-read the Project; they are not turn frames.
    if (event.type == 'session.info' &&
        (event.data.containsKey('project') ||
            event.data.containsKey('scope'))) {
      final parsedScope = SessionScope.tryParse(event.data['scope']);
      if (parsedScope != null) {
        _onDesktopScopeChanged(mobileSessionId, parsedScope);
      }
      if (event.data.containsKey('project')) {
        _noteSessionInfoPlacement(event.data);
      }
      return;
    }
    if (event.type == 'projects.changed') {
      _scheduleProjectNameRefresh();
      return;
    }
    _updateCompaction(event);
    if (event.type == 'session.title') {
      _showTitle(
        _titleSync.applyEvent(
          eventSessionKey: event.data['payload_session_id']?.toString(),
          ownKeys: _ownSessionKeys,
          title: event.data['title'],
        ),
      );
      return;
    }
    if (event.type == 'sessions.changed') {
      _scheduleStoredTitleRead();
      return;
    }
    const interactiveTypes = {
      'connection.request',
      'connection.update',
      'approval.request',
      'scope_decision.request',
      'clarify.request',
      'clarify.remaining',
      'sudo.request',
      'secret.request',
      'request.cancel',
    };
    if (interactiveTypes.contains(event.type)) {
      _handleDesktopGatewayEvent(event, _responseGeneration);
      return;
    }
    // Only a Kanban create of this session is read here (hmy-942); the own
    // turn's copy on its stream draws the tool row.
    if (event.type == 'tool.complete') {
      _threads.noteToolEvent(event.type, event.data);
      return;
    }
    // A refined purpose for a call the chat already shows. The gateway may
    // send it after the turn's message.complete, when no prompt listener is
    // left, so the async copy is the one that lands; it updates that row in
    // place and is a no-op when the own stream already applied it.
    if (event.type == 'tool.purpose') {
      _upsertToolProgress(event.data, eventType: event.type);
      return;
    }
    // Refresh only after an observed external turn ends. The gateway can
    // omit its standalone diagnostic status and still save a process
    // completion, so that status is not a reliable history signal.
    final ownTurnFrame = _noteOwnTurnFrame(event);
    if (event.type == 'message.start' && !ownTurnFrame) {
      _externalTurnStarted = true;
    }
    if (_turnTerminalEventTypes.contains(event.type)) {
      final externalTurnEnded = _externalTurnStarted && !ownTurnFrame;
      if (externalTurnEnded) _externalTurnStarted = false;
      if (externalTurnEnded ||
          (_threads.threads.hasThreads &&
              (event.type == 'message.complete' || event.type == 'turn.end'))) {
        _scheduleThreadHistoryRefresh(keepWhileBusy: externalTurnEnded);
      }
    }
    // The reply to a surface action runs in a turn the gateway started.
    final followUp = _surfaces.applyFollowUpEvent(
      event.type,
      event.data,
      _messages,
      ownTurn: _ownTurnRunning,
    );
    if (followUp != SurfaceFollowUpChange.none) {
      _noteSurfaceContentArrived();
      setState(() {});
      _scheduleStreamingFollow();
      if (followUp == SurfaceFollowUpChange.finished ||
          followUp == SurfaceFollowUpChange.refresh) {
        _scheduleThreadHistoryRefresh();
      }
    }
    if (ChatSurfacesBinding.isFollowUpOnlyEvent(event.type)) return;
    if (_handlePendingReattachTerminalEvent(event)) return;
    if (_surfaces.applyEvent(
      event.type,
      event.data,
      anchor: () => _anchorForToolActivity(seal: false),
    )) {
      if (_surfaces.active) {
        // Surface events are applied together at the next frame.
        _surfaces.whenEventsApplied(_noteSurfaceContentArrived);
        // A form that was answered or ended has no ui_ask call waiting on
        // it. The call's own completion may never be read here (the turn
        // was stopped, or was not submitted by this screen).
        final parsed = SurfaceEvent.parse(event.type, event.data);
        // A form closed because the turn was stopped did not fail.
        final interrupted =
            parsed is SurfaceStatusEvent &&
            parsed.reason == SurfaceCloseReason.interrupted;
        final closed = switch (parsed) {
          SurfaceStatusEvent(:final status) =>
            status == SurfaceStatus.error
                ? true
                : status == SurfaceStatus.answered
                ? false
                : null,
          _ => null,
        };
        if (closed != null &&
            _toolActivities.any((a) => !a.isTerminal && a.name == 'ui_ask')) {
          setState(
            () => _settleRunningTools(
              failed: closed,
              stopped: closed && interrupted,
              named: 'ui_ask',
            ),
          );
        }
        _scheduleStreamingFollow();
      }
      return;
    }
    if (event.type == 'notification.show') {
      final notification = GatewayNotification.fromEventData(event.data);
      if (notification == null) return;
      _notifyGatewayNotice(notification);
      _notificationTimers.remove(notification.key)?.cancel();
      setState(() => _gatewayNotifications[notification.key] = notification);
      _scheduleStreamingFollow();
      if (notification.ttl case final ttl?) {
        _notificationTimers[notification.key] = Timer(ttl, () {
          if (!mounted) return;
          setState(() => _gatewayNotifications.remove(notification.key));
          _notificationTimers.remove(notification.key);
        });
      }
      return;
    }
    if (event.type == 'notification.clear') {
      final key = event.data['key']?.toString().trim();
      setState(() {
        if (key == null || key.isEmpty) {
          _gatewayNotifications.clear();
          for (final timer in _notificationTimers.values) {
            timer.cancel();
          }
          _notificationTimers.clear();
        } else {
          _gatewayNotifications.remove(key);
          _notificationTimers.remove(key)?.cancel();
        }
      });
      _scheduleStreamingFollow();
      return;
    }
    if (event.type.startsWith('subagent.')) {
      _upsertSubagent(event.type, event.data);
      return;
    }
    final notice = GatewayNotice.fromGatewayEvent(event.type, event.data);
    if (notice == null) return;
    _addGatewayNotice(notice, event);
  }

  /// Draws [notice] in the chat once, in the slot it arrived in, and saves it.
  void _addGatewayNotice(GatewayNotice notice, StreamEvent event) {
    // The notice keeps the slot it arrived in for good: after the gateway's
    // own anchor when it names a message this chat has loaded, else after
    // the newest row with a stable key (see _noticeAnchor), else by its
    // arrival time.
    final gatewayAnchor = notice.kind == GatewayNoticeKind.review
        ? GatewayNotice.gatewayAnchorOf(event.data)
        : null;
    final anchored = notice
        .withAnchor(
          gatewayAnchor != null && _noticeAnchorIndex(gatewayAnchor) != null
              ? gatewayAnchor
              : _noticeAnchor(),
        )
        .withReceivedAt(DateTime.now())
        .withGatewaySeq(event.seq ?? _positiveSeq(event.data['seq']));
    // The gateway stores the review before it notifies: a copy whose
    // record this chat already loaded (a reconnect replay, a late delivery
    // after a history read) is drawn at that row and announced no more.
    if (_reviewStored(anchored.reviewId)) return;
    if (_mergeKnownReview(anchored)) return;
    if (_isNoticeReplay(anchored)) return;
    _notifyBackgroundNotice(anchored);
    setState(() {
      _gatewayNotices.add(anchored);
      if (_gatewayNotices.length > GatewayNoticeStore.maxPerChat) {
        _gatewayNotices.removeAt(0);
      }
    });
    _persistGatewayNotices();
    _scheduleStreamingFollow();
  }

  bool _handlePendingReattachTerminalEvent(StreamEvent event) {
    if (!_turnTerminalEventTypes.contains(event.type)) return false;
    // Active turns receive terminal events through prompt.submit. The async
    // bridge intentionally duplicates only these frames so detached legacy
    // recovery can still observe them after reconnect.
    if (!_pendingReattachResync) return true;

    final status = event.data['status']?.toString().trim().toLowerCase();
    final rawError = event.data['error'] ?? event.data['message'];
    final error = rawError?.toString().trim() ?? '';
    const failureStatuses = {
      'error',
      'failed',
      'interrupted',
      'cancelled',
      'canceled',
    };
    final failed =
        event.type == 'error' ||
        event.type == 'turn.error' ||
        failureStatuses.contains(status);
    if (failed) {
      _clearPendingReattachResync();
      setState(() {
        _sending = false;
        _streaming = false;
        _gatewayTurnStatus = null;
      });
      appNotices.error(
        error.isEmpty
            ? context.l10n.the_detached_reply_failed
            : context.l10n.the_detached_reply_failed_2(error),
      );
      return true;
    }

    // A success event says history should now contain the durable terminal
    // row. Fetch immediately, but let the row-ID watermark remain the sole
    // completion authority in case persistence trails the event slightly.
    _requestImmediateReattachResync();
    return true;
  }

  void _upsertSubagent(String eventType, Map<String, dynamic> data) {
    // The threads controller owns the roster; it notifies the screen.
    if (!mounted || !_threads.applyEvent(eventType, data)) return;
    final progress = ThreadProgressEvent.parse(eventType, data);
    if (progress != null && !progress.isComplete) {
      setState(() {
        _gatewayTurnStatus = GatewayTurnStatus(
          kind: 'subagent',
          text: context.l10n.delegated_task(progress.goal ?? 'Delegated task'),
        );
      });
    }
    _scheduleStreamingFollow();
  }

  Future<void> _respondToGatewayApproval(
    String choice, {
    String? requestId,
  }) async {
    final handled =
        await _turnApplicationSession?.tryRespondToApproval(
          sessionId: widget.session.id,
          choice: choice,
          requestId: requestId,
        ) ??
        false;
    if (handled) return;
    final gateway = _desktopGateway;
    if (gateway == null) {
      throw StateError('The Desktop gateway session is no longer connected');
    }
    await gateway.respondToApproval(
      sessionId: widget.session.id,
      choice: choice,
      serverRequestId: requestId,
    );
  }

  /// Answers approvals that notification actions left pending for this
  /// connection. Entries are removed only after the gateway confirms the
  /// answer: a cold start (no route-local session yet) or a throw keeps the
  /// tap pending for a later retry instead of losing it.
  void _consumePendingNotificationApproval() {
    final mine = [
      for (final approval in pendingNotificationApprovals.value)
        if (approval.connectionId == widget.connection.id &&
            approval.sessionId == widget.session.id)
          approval,
    ];
    for (final approval in mine) {
      unawaited(_answerPendingNotificationApproval(approval));
    }
  }

  /// Approvals whose answer is in flight, so a notifier change cannot
  /// dispatch the same request twice.
  final Set<String> _answeringPendingApprovals = {};

  Future<void> _answerPendingNotificationApproval(
    PendingNotificationApproval approval,
  ) async {
    final key =
        '${approval.connectionId}|${approval.sessionId}|${approval.requestId}';
    if (_answeringPendingApprovals.contains(key)) return;
    final choice = GatewayApprovalChoice.fromWireValue(approval.choice);
    final card = _approvalCards[approval.requestId];
    if (choice == null ||
        (card != null && (card.record.settled || card.record.cardOnly))) {
      // Card-only requests are answered only by a tap on the card itself:
      // a notification choice is dropped without sending anything.
      // Answered already (in the app, or the gateway ended it): a stale tap
      // sends nothing and is dropped.
      removePendingNotificationApproval(approval);
      return;
    }
    // The same guard as a tap on the card: only a live card answers. Until
    // its request reaches this chat (cold start, reconnect) the tap waits.
    if (!_approvalCards.isLive(approval.requestId)) return;
    _answeringPendingApprovals.add(key);
    try {
      // A failed send keeps the entry for a later retry; the card shows the
      // error and offers its choices again meanwhile.
      if (await _chooseApproval(approval.requestId, choice)) {
        removePendingNotificationApproval(approval);
      }
    } finally {
      _answeringPendingApprovals.remove(key);
    }
  }

  /// Sends the answer the user submitted from a clarify card.
  ///
  /// Records the prompt as self-answered for the duration of the send so the
  /// remaining-questions reconcile does not close the card under its own
  /// answer (see [_selfAnsweredClarifyIdentities]).
  Future<void> _answerClarifyPrompt(
    GatewayClarifyRequest request,
    String answer,
  ) async {
    _selfAnsweredClarifyIdentities.add(request.identityKey);
    try {
      await _respondToGatewayClarify(
        requestId: request.requestId,
        questionId: request.questionId,
        answer: answer,
      );
    } catch (_) {
      // A failed send keeps the card open for a retry, so the reconcile may
      // own the route again.
      _selfAnsweredClarifyIdentities.remove(request.identityKey);
      rethrow;
    }
  }

  Future<void> _respondToGatewayClarify({
    required String requestId,
    required String answer,
    String? questionId,
  }) async {
    final handled =
        await _turnApplicationSession?.tryRespondToClarify(
          requestId: requestId,
          answer: answer,
          questionId: questionId,
        ) ??
        false;
    if (handled) return;
    final gateway = _desktopGateway;
    if (gateway == null) {
      throw StateError('The Desktop gateway session is no longer connected');
    }
    await gateway.respondToClarify(
      requestId: requestId,
      answer: answer,
      questionId: questionId,
    );
  }

  Future<void> _respondToGatewaySudo({
    required String requestId,
    required String password,
  }) async {
    final handled =
        await _turnApplicationSession?.tryRespondToSudo(
          requestId: requestId,
          password: password,
        ) ??
        false;
    if (handled) return;
    final gateway = _desktopGateway;
    if (gateway == null) {
      throw StateError('The Desktop gateway session is no longer connected');
    }
    await gateway.respondToSudo(requestId: requestId, password: password);
  }

  Future<void> _respondToGatewaySecret({
    required String requestId,
    required String value,
  }) async {
    final handled =
        await _turnApplicationSession?.tryRespondToSecret(
          requestId: requestId,
          value: value,
        ) ??
        false;
    if (handled) return;
    final gateway = _desktopGateway;
    if (gateway == null) {
      throw StateError('The Desktop gateway session is no longer connected');
    }
    await gateway.respondToSecret(requestId: requestId, value: value);
  }

  bool _ownsGatewayApproval(String requestId) {
    final turnSession = _turnApplicationSession;
    if (turnSession != null &&
        turnSession.ownsApprovalRequest(
          sessionId: widget.session.id,
          requestId: requestId,
        )) {
      return true;
    }
    return _desktopGateway?.ownsApprovalRequest(
          widget.session.id,
          requestId: requestId,
        ) ??
        false;
  }

  // ── manage_connections card (hmy-bvh, hmy-7ps) ─────────────────────────
  //
  // The gateway runs the operation and streams connection.request /
  // connection.update; the card answers through connection.respond with the
  // operation's own id and session. Nothing here answers on the user's
  // behalf: no default, no Dismiss, no answer on leaving the chat.
  //
  // Each operation is one card in the transcript, placed after its tool
  // call. An acknowledged answer is recorded on the card and persisted, so
  // the outcome replaces the controls in place and a reopened chat shows it
  // without reviving them. Controls need a live frame for the operation.

  /// Every card this chat shows, by op id, in arrival order.
  final Map<String, ConnectionCardRecord> _connectionCards = {};

  /// The newest live frame per operation: what answers are checked against.
  final Map<String, GatewayConnectionRequest> _liveConnectionRequests = {};

  /// The operation an answer is in flight for, if any.
  String? _connectionSendingOp;
  String? _connectionErrorOp;
  String? _connectionError;
  Timer? _connectionDeadlineTimer;
  ConnectionCardStore? _connectionCardStore;

  DateTime _connectionClock() =>
      widget.testConnectionClock?.call() ?? DateTime.now();

  Future<void> _loadConnectionCards() async {
    final store = await ConnectionCardStore.open();
    _connectionCardStore = store;
    final stored = store.read(
      connectionIdentity: _connectionIdentity,
      sessionId: widget.session.id,
    );
    if (!mounted || stored.isEmpty) return;
    setState(() {
      final merged = <String, ConnectionCardRecord>{};
      for (final record in stored) {
        final live = _connectionCards[record.opId];
        merged[record.opId] = live == null
            ? record
            : _mergeConnectionDecisions(live, record);
      }
      for (final entry in _connectionCards.entries) {
        merged.putIfAbsent(entry.key, () => entry.value);
      }
      _connectionCards
        ..clear()
        ..addAll(merged);
    });
    _scheduleConnectionDeadline();
  }

  /// A live card keeps every answer the stored one recorded.
  static ConnectionCardRecord _mergeConnectionDecisions(
    ConnectionCardRecord live,
    ConnectionCardRecord stored,
  ) {
    var merged = live;
    for (final row in stored.rows) {
      final decision = row.decision;
      if (decision != null) merged = merged.withDecision(row.name, decision);
    }
    if (stored.continued) merged = merged.withContinued();
    if (stored.closed) merged = merged.withClosed();
    return merged;
  }

  void _persistConnectionCards() {
    final store = _connectionCardStore;
    if (store == null) {
      unawaited(
        ConnectionCardStore.open().then((opened) {
          _connectionCardStore = opened;
          _persistConnectionCards();
        }),
      );
      return;
    }
    final records = _connectionCards.values.toList();
    for (final sessionId in {widget.session.id, ?_storedSessionId}) {
      unawaited(
        store.save(
          connectionIdentity: _connectionIdentity,
          sessionId: sessionId,
          records: records,
        ),
      );
    }
  }

  List<ChatConnectionAnchor> get _connectionAnchors => [
    for (final record in _connectionCards.values)
      ChatConnectionAnchor(
        opId: record.opId,
        toolCallId: record.toolCallId,
        anchorMessageId: record.anchorMessageId,
        createdAt: record.createdAt,
      ),
  ];

  void _applyConnectionFrame(StreamEvent event) {
    final gatewaySessionId =
        event.sessionId ?? event.data['session_id']?.toString() ?? '';
    final next = GatewayConnectionRequest.fromPayload(
      event.data,
      gatewaySessionId: gatewaySessionId,
    );
    if (next == null) return;
    final opId = next.opId;
    final record = _connectionCards[opId];
    final live = _liveConnectionRequests[opId];
    final change = event.type == 'connection.update' ? event.data : null;
    var opened = false;
    GatewayConnectionRequest? nextLive;
    ConnectionCardRecord? nextRecord;
    if (live == null) {
      if (next.settled) {
        // A settled frame for an operation this chat never showed opens
        // nothing; one for a restored card only moves its rows.
        if (record == null) return;
        nextRecord = record.applyFrame(next, change: change);
      } else {
        nextLive = next;
        if (record == null) {
          opened = true;
          nextRecord = ConnectionCardRecord.open(
            next,
            createdAt: _connectionClock(),
            anchorMessageId: _lastAnchoredRowId(),
          );
        } else {
          nextRecord = record.applyFrame(next, change: change);
        }
      }
    } else {
      final (folded, frame) = GatewayConnectionRequest.fold(live, next);
      if (frame == GatewayConnectionFrame.stale || folded == null) return;
      nextLive = folded;
      nextRecord =
          (record ??
                  ConnectionCardRecord.open(
                    folded,
                    createdAt: _connectionClock(),
                    anchorMessageId: _lastAnchoredRowId(),
                  ))
              .applyFrame(next, change: change);
    }
    if (identical(nextRecord, record) && nextLive == null) return;
    // A card that just became answerable (a new operation, or a restored
    // card whose operation is live again) must not wait behind full view:
    // the chat comes back as on Back, with the draft kept, as for approvals.
    if (live == null && nextLive != null && next.isOpen(_connectionClock())) {
      _revealChatOverWorkspace();
    }
    setState(() {
      if (nextLive != null) _liveConnectionRequests[opId] = nextLive;
      _connectionCards[opId] = nextRecord!;
    });
    _persistConnectionCards();
    _scheduleConnectionDeadline();
    if (opened && next.isOpen(_connectionClock())) {
      final names = next.targets.map((target) => target.label).join(', ');
      _notifyInputRequest(
        eventId: 'connection:$opId',
        body: names.isEmpty ? context.l10n.connection_card_title : names,
      );
    }
  }

  void _scheduleConnectionDeadline() {
    _connectionDeadlineTimer?.cancel();
    final now = _connectionClock();
    DateTime? next;
    for (final opId in _liveConnectionRequests.keys) {
      final record = _connectionCards[opId];
      if (record == null || !record.isOpen(now)) continue;
      if (next == null || record.deadline.isBefore(next)) {
        next = record.deadline;
      }
    }
    if (next == null) return;
    final remaining = next.difference(now);
    // Re-render at the deadline so the controls go away even if the
    // settlement frame is lost with the socket.
    _connectionDeadlineTimer = Timer(
      remaining.isNegative ? Duration.zero : remaining,
      () {
        if (!mounted) return;
        setState(() {});
        _scheduleConnectionDeadline();
      },
    );
  }

  /// Sends one answer for [opId]. The card records [decision] for [target]
  /// (or Continue) only once the gateway acknowledges it.
  Future<void> _answerConnection(
    String opId,
    Map<String, dynamic> result, {
    String? target,
    ConnectionDecision? decision,
    bool continuing = false,
  }) async {
    final request = _liveConnectionRequests[opId];
    final record = _connectionCards[opId];
    final now = _connectionClock();
    if (request == null ||
        record == null ||
        _connectionSendingOp != null ||
        !record.isOpen(now) ||
        !request.isOpen(now)) {
      return;
    }
    if (target != null) {
      final row = record.rows.where((row) => row.name == target).firstOrNull;
      // Nothing is answered twice.
      if (row == null || row.decision != null) return;
    }
    if (decision == ConnectionDecision.approved &&
        !request.targets.any(
          (candidate) => candidate.name == target && candidate.canApprove,
        )) {
      // Fail closed: an approval only for a row the phone can present.
      return;
    }
    setState(() {
      _connectionSendingOp = opId;
      _connectionErrorOp = null;
      _connectionError = null;
    });
    void settle(
      ConnectionCardRecord Function(ConnectionCardRecord) update, {
      String? error,
    }) {
      // The answer is recorded even if the chat closed meanwhile, so the
      // reopened card shows it.
      final current = _connectionCards[opId];
      if (current != null) _connectionCards[opId] = update(current);
      _connectionSendingOp = null;
      _connectionErrorOp = error == null ? null : opId;
      _connectionError = error;
      if (mounted) setState(() {});
      _persistConnectionCards();
    }

    try {
      final handled = await _turnApplicationSession?.tryRespondToConnection(
        sessionId: widget.session.id,
        opId: opId,
        result: result,
        gatewaySessionId: request.gatewaySessionId,
      );
      if (handled == null) {
        final gateway = _desktopGateway;
        if (gateway == null) {
          throw const GatewayConnectionRespondError(
            message: 'The Desktop gateway is not connected.',
          );
        }
        await gateway.respondToConnection(
          sessionId: widget.session.id,
          opId: opId,
          result: result,
          gatewaySessionId: request.gatewaySessionId,
        );
      }
      // Acknowledged: the outcome takes the controls' place.
      settle((current) {
        if (continuing) return current.withContinued();
        if (target != null && decision != null) {
          return current.withDecision(target, decision);
        }
        return current;
      });
    } on GatewayConnectionRespondError catch (error) {
      settle(
        (current) => error.operationClosed ? current.withClosed() : current,
        error: error.message,
      );
    } catch (error) {
      settle((current) => current, error: error.toString());
    }
  }

  Widget _buildConnectionCard(ChatConnectionCardItem item) {
    final record = _connectionCards[item.opId];
    if (record == null) return const SizedBox.shrink();
    final opId = record.opId;
    return GatewayConnectionCard(
      key: ValueKey<String>('connection-card-$opId'),
      record: record,
      now: _connectionClock(),
      live: _liveConnectionRequests.containsKey(opId),
      sending: _connectionSendingOp == opId,
      error: _connectionErrorOp == opId ? _connectionError : null,
      onApprove: (row) => unawaited(
        _answerConnection(
          opId,
          GatewayConnectionRequest.answerFor(row.name, approve: true),
          target: row.name,
          decision: ConnectionDecision.approved,
        ),
      ),
      onDecline: (row) => unawaited(
        _answerConnection(
          opId,
          GatewayConnectionRequest.answerFor(row.name, approve: false),
          target: row.name,
          decision: ConnectionDecision.declined,
        ),
      ),
      onContinue: () => unawaited(
        _answerConnection(
          opId,
          GatewayConnectionRequest.continueAnswer,
          continuing: true,
        ),
      ),
    );
  }

  // ── Inline approval cards (hmy-ksqj.1) ──────────────────────────────────
  //
  // Each live approval.request is one card in the transcript, placed
  // directly below the tool call that was running when it arrived (the call
  // waiting on the answer), else after the newest stored message. The card
  // answers only from an explicit tap while it is live (see
  // ApprovalCardController); Back,
  // leaving the chat, reconnect, replay, request.cancel and restoring a card
  // send nothing. The gateway owns the timeout, so a request stays pending
  // until the user answers it or the gateway withdraws it. Outcomes are kept
  // on this device without the command text, so a reopened chat redraws the
  // card read-only.

  late final ApprovalCardController _approvalCards = ApprovalCardController(
    ownsServerRequest: _ownsGatewayApproval,
    hasActiveServerApproval: _hasActiveServerApproval,
    currentGeneration: () => _responseGeneration,
  );
  ApprovalCardStore? _approvalCardStore;

  /// Whether a peer-to-peer approval is active for this chat: on the legacy
  /// path the session-keyed fallback would answer it instead, so a legacy
  /// card must not send while one is.
  bool _hasActiveServerApproval() {
    if (_desktopGateway?.ownsApprovalRequest(widget.session.id) ?? false) {
      return true;
    }
    for (final entry in _approvalCards.entries) {
      if (!entry.legacy &&
          entry.hasLiveFrame &&
          !entry.record.settled &&
          _ownsGatewayApproval(entry.key)) {
        return true;
      }
    }
    return false;
  }

  Future<void> _loadApprovalCards() async {
    final store = await ApprovalCardStore.open();
    _approvalCardStore = store;
    final stored = store.read(
      connectionIdentity: _connectionIdentity,
      sessionId: widget.session.id,
    );
    if (!mounted) return;
    if (stored.isNotEmpty) {
      final atEnd = _stickToEnd;
      setState(() {
        _approvalCards.restore(stored);
        // A card restored past its gateway deadline expired while the app
        // was away; it must not read as still waiting.
        _approvalCards.expireOverdue(_connectionClock());
      });
      // A reader at the end stays there when restored cards join the list.
      _keepEndAfterApprovalCardChange(atEnd);
    }
    _applyAnsweredNotifications();
  }

  void _persistApprovalCards() {
    final store = _approvalCardStore;
    if (store == null) {
      unawaited(
        ApprovalCardStore.open().then((opened) {
          _approvalCardStore = opened;
          _persistApprovalCards();
        }),
      );
      return;
    }
    final records = _approvalCards.records;
    for (final sessionId in {widget.session.id, ?_storedSessionId}) {
      unawaited(
        store.save(
          connectionIdentity: _connectionIdentity,
          sessionId: sessionId,
          records: records,
        ),
      );
    }
  }

  /// A card joining or growing in the list keeps a reader who was at the end
  /// at the end, through late layout, as the composer does.
  void _keepEndAfterApprovalCardChange(bool wasAtEnd) {
    if (!wasAtEnd) {
      _scheduleStreamingFollow();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) _startEndAlignment();
    });
  }

  /// A card in this chat waits for the owner's answer (an approval that can
  /// still be answered, or a question or secret prompt). The turn is paused
  /// on them, so the Now line steps aside: its clock and "No progress"
  /// would blame the agent for the owner's turn.
  bool get _waitingOnOwner =>
      _approvalCards.entries.any(
        (entry) => switch (_approvalCards.phaseOf(entry.key)) {
          ApprovalCardPhase.live || ApprovalCardPhase.sending => true,
          ApprovalCardPhase.settled || ApprovalCardPhase.inactive => false,
        },
      ) ||
      _inlineRequests.values.any((entry) => entry.waiting) ||
      _scopeDecisionQueue.any(
        (entry) => !_settledScopeDecisions.containsKey(entry.request.requestId),
      );

  List<ChatApprovalAnchor> get _approvalAnchors => [
    for (final entry in _approvalCards.entries)
      ChatApprovalAnchor(
        requestKey: entry.key,
        anchorMessageId: entry.record.anchorMessageId,
        createdAt: entry.record.createdAt,
      ),
    // Question and secret cards (hmy-v3iy) use the same placement.
    for (final entry in _inlineRequests.values)
      ChatApprovalAnchor(
        requestKey: entry.key,
        anchorMessageId: entry.anchorMessageId,
        createdAt: entry.createdAt,
      ),
    // Scope decisions (hmy-06un) too.
    for (final entry in _scopeDecisionQueue)
      ChatApprovalAnchor(
        requestKey: entry.key,
        anchorMessageId: entry.anchorMessageId,
        createdAt: entry.createdAt,
      ),
  ];

  /// A request that needs the owner's answer is never left behind a
  /// workspace that covers the chat (full view on a phone): its card is in
  /// the transcript, so the chat comes back, as on Back, with the draft and
  /// its referent kept. Beside the chat, the card is already on screen.
  void _revealChatOverWorkspace() {
    if (!_workspace.isOpen || !mounted) return;
    if (_canvasDrawerShown && _canvasDrawer.trailing) {
      // The card is in the transcript, which the trailing drawer shows.
      _canvasDrawer.open();
      return;
    }
    final width = MediaQuery.sizeOf(context).width;
    if (SurfaceWorkspaceHost.showsChatBeside(
      windowWidth: width,
      hostWidth: width,
    )) {
      return;
    }
    _workspace.close();
  }

  /// Takes a live or replayed `approval.request` into its inline card.
  void _showGatewayApproval(
    Map<String, dynamic> eventData,
    int responseGeneration,
  ) {
    if (!mounted || responseGeneration != _responseGeneration) return;
    final request = GatewayApprovalRequest.fromEventData(eventData);
    final serverRequestId = request.serverRequestId;
    // A request cancelled before it reached this chat is no longer owned by
    // the transport, so the intake opens nothing for it.
    final intake = _approvalCards.intake(
      request,
      responseGeneration: responseGeneration,
      now: _connectionClock(),
      // Directly below the tool call waiting on this answer when one is
      // running (the newest live call), else after the newest stored row.
      anchorMessageId: _noticeAnchor(),
    );
    if (intake == null) return;
    if (intake.opened) _revealChatOverWorkspace();
    final atEnd = _stickToEnd;
    setState(() {});
    if (intake.opened) _notifyApprovalRequest(request, serverRequestId);
    _persistApprovalCards();
    // Keep the newest card in view when the reader was at the end (a
    // notification body tap opens the chat at its end, where the card is).
    _keepEndAfterApprovalCardChange(atEnd);
    // A notification tap may have been waiting for this card to go live.
    _consumePendingNotificationApproval();
  }

  /// Sends [choice] for the card [key], only from a live card. The outcome
  /// replaces the buttons once the transport call returns without error; a
  /// failure brings the buttons back with the error inside the card.
  /// Resolves `true` only once the gateway acknowledged the choice.
  Future<bool> _chooseApproval(String key, GatewayApprovalChoice choice) async {
    final entry = _approvalCards[key];
    if (entry == null || !_approvalCards.beginSend(key, choice)) return false;
    setState(() {});
    final legacy = entry.legacy;
    String? failure;
    try {
      await _respondToGatewayApproval(
        choice.wireValue,
        requestId: legacy ? null : key,
      );
      _approvalCards.acknowledge(key, choice, _connectionClock());
    } catch (error) {
      failure = error.toString();
      final message = mounted
          ? context.l10n.could_not_send_the_approval(failure)
          : failure;
      _approvalCards.fail(key, message, now: _connectionClock());
    }
    // The outcome is recorded even if the chat closed meanwhile, so the
    // reopened card shows it.
    if (mounted) setState(() {});
    _persistApprovalCards();
    return failure == null;
  }

  /// `request.cancel` for an approval: expiry or withdrawal by the gateway
  /// (or a dropped transport) makes the card inert. Never sends anything.
  void _cancelApprovalCard(String requestId, String? reason) {
    final changed = _approvalCards.cancel(
      requestId,
      reason: reason,
      now: _connectionClock(),
    );
    if (!changed) return;
    if (mounted) setState(() {});
    _persistApprovalCards();
  }

  /// Notification answers the app-level controller already delivered: move
  /// this chat's cards to their outcomes.
  void _applyAnsweredNotifications() {
    var changed = false;
    for (final answered in answeredNotificationApprovals.value) {
      if (answered.connectionId != widget.connection.id ||
          answered.sessionId != widget.session.id) {
        continue;
      }
      final choice = GatewayApprovalChoice.fromWireValue(answered.choice);
      if (choice == null) continue;
      changed =
          _approvalCards.applyExternalAnswer(
            answered.requestId,
            choice,
            _connectionClock(),
          ) ||
          changed;
    }
    if (!changed) return;
    if (mounted) setState(() {});
    _persistApprovalCards();
  }

  // ── Notification reveal (task 1.5) ────────────────────────────────────
  //
  // A notification tap opens the owning chat and asks it to show the
  // request's card, wherever later messages pushed it. Revealing only
  // scrolls the transcript: it never sends a choice, never focuses a
  // control and never opens another prompt.

  ApprovalRevealRequest? _pendingReveal;
  Timer? _revealRetry;
  bool _revealFrameScheduled = false;
  int _revealSteps = 0;
  int? _revealSettleStepsLeft;

  /// The pause between reveal checks while waiting or settling.
  static const _revealRetryDelay = Duration(milliseconds: 120);

  /// How many checks a reveal waits for its card (a live replay after a
  /// reconnect, or the device record) before it gives up: about 20 s.
  static const _revealMaxSteps = 170;

  /// After the card is first in view, late layout (history read, restored
  /// cards, end alignment) may move it; it is brought back for this many
  /// more checks (about 3 s).
  static const _revealSettleSteps = 25;

  void _onApprovalRevealRequested() {
    final request = approvalRevealRequests.value;
    if (!mounted || request == null) return;
    if (request.connectionId != widget.connection.id) return;
    if (request.sessionId != widget.session.id &&
        request.sessionId != _storedSessionId) {
      return;
    }
    _pendingReveal = request;
    _revealSettleStepsLeft = null;
    _revealSteps = 0;
    _scheduleApprovalRevealFrame();
  }

  void _cancelApprovalReveal() {
    final request = _pendingReveal;
    if (request == null) return;
    _pendingReveal = null;
    _revealRetry?.cancel();
    _revealRetry = null;
    clearApprovalReveal(request);
  }

  /// The card a reveal names: by its request key, else (after a reconnect
  /// re-keyed it) by the gateway's own approval id.
  String? _revealCardKey(ApprovalRevealRequest request) {
    if (_approvalCards[request.requestId] != null) return request.requestId;
    if (_inlineRequests.containsKey(request.requestId)) {
      return request.requestId;
    }
    final gatewayId = request.gatewayRequestId;
    if (gatewayId == null) return null;
    for (final entry in _approvalCards.entries) {
      if (entry.record.gatewayRequestId == gatewayId) return entry.key;
    }
    return null;
  }

  void _scheduleApprovalRevealFrame() {
    if (_revealFrameScheduled || _pendingReveal == null) return;
    _revealFrameScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _revealFrameScheduled = false;
      _stepApprovalReveal();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _retryApprovalRevealLater() {
    _revealRetry?.cancel();
    _revealRetry = Timer(_revealRetryDelay, _scheduleApprovalRevealFrame);
  }

  void _stepApprovalReveal() {
    final request = _pendingReveal;
    if (!mounted || request == null) return;
    final settleLeft = _revealSettleStepsLeft;
    if (++_revealSteps > _revealMaxSteps ||
        (settleLeft != null && settleLeft <= 0)) {
      _cancelApprovalReveal();
      return;
    }
    final key = _revealCardKey(request);
    final at = key == null
        ? -1
        : _displayItemIds.indexOf(ChatApprovalCardItem(requestKey: key).id);
    if (at < 0 || !_scrollController.hasClients) {
      // The card is not in the list yet: wait for its live frame or record.
      _retryApprovalRevealLater();
      return;
    }
    // From here on the reader is looking at the card, not the end.
    _stickToEnd = false;
    _initialEndFramesRemaining = 0;
    _surfaceFollowUntil = null;
    final wanted = at + _displayIndexOffset;
    final position = _scrollController.position;
    final viewport = position.viewportDimension;
    ({double offset, double extent})? card;
    int? first;
    int? last;
    _transcriptChildWhere((index, offset, extent) {
      first ??= index;
      last = index;
      if (index == wanted) card = (offset: offset, extent: extent);
      return false;
    });
    final found = card;
    if (found == null) {
      // Not built (the list is lazy): step a screen towards it.
      final up = first != null && wanted < first!;
      final down = last != null && wanted > last!;
      if (!up && !down) {
        _retryApprovalRevealLater();
        return;
      }
      final next = (position.pixels + (up ? -viewport : viewport)).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if ((next - position.pixels).abs() < 0.5) {
        _retryApprovalRevealLater();
        return;
      }
      _scrollController.jumpTo(next);
      _scheduleApprovalRevealFrame();
      return;
    }
    // In view when the whole card (or, for a tall card, its top) shows.
    final top = found.offset;
    final bottom = found.offset + found.extent;
    final visibleBottom = position.pixels + viewport - _composerOverlayHeight;
    final inView =
        top >= position.pixels - 0.5 &&
        (bottom <= visibleBottom + 0.5 ||
            found.extent > viewport - _composerOverlayHeight);
    if (!inView) {
      final target = (top - viewport * 0.15).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      _scrollController.jumpTo(target);
      _syncEndAffordance(_scrollController.position, clearUnreadAtEnd: false);
    }
    _revealSettleStepsLeft = (settleLeft ?? _revealSettleSteps) - 1;
    _retryApprovalRevealLater();
  }

  Widget _buildApprovalCard(ChatApprovalCardItem item) {
    final key = item.requestKey;
    if (InlineRequestEntry.isInlineKey(key)) {
      return _buildInlineRequestCard(key);
    }
    if (ScopeDecisionEntry.isScopeKey(key)) {
      final scope = _scopeDecisionQueue
          .where((entry) => entry.key == key)
          .firstOrNull;
      if (scope == null) return const SizedBox.shrink();
      return ScopeDecisionCard(
        request: scope.request,
        settledDecision: _settledScopeDecisions[scope.request.requestId],
        onDecide: _handleScopeDecisionChoice,
      );
    }
    final entry = _approvalCards[key];
    if (entry == null) return const SizedBox.shrink();
    return TerminalApprovalCard(
      key: ValueKey<String>('approval-card-$key'),
      record: entry.record,
      command: entry.request?.command,
      phase: _approvalCards.phaseOf(key),
      sending: entry.sending,
      error: entry.error,
      onChoose: (choice) => unawaited(_chooseApproval(key, choice)),
    );
  }

  void _queueSensitivePrompt(StreamEvent event, int responseGeneration) {
    final kind = event.type == 'sudo.request'
        ? GatewaySensitivePromptKind.sudo
        : GatewaySensitivePromptKind.secret;
    final request = GatewaySensitivePromptRequest.fromEventData(
      kind: kind,
      data: event.data,
      l10n: context.l10n,
    );
    if (request == null) return;
    if (kind == GatewaySensitivePromptKind.sudo) {
      // Sudo requests may be answered from the stored credential when the
      // user enabled auto-answer for this connection.
      unawaited(_handleSudoRequest(request, responseGeneration));
      return;
    }
    _enqueueSensitivePrompt(request, responseGeneration);
  }

  /// Answers a sudo request from the stored SUDO password when auto-answer is
  /// enabled for this connection, at most once per request id. Any failure
  /// falls back to the manual dialog and is never retried automatically.
  Future<void> _handleSudoRequest(
    GatewaySensitivePromptRequest request,
    int responseGeneration,
  ) async {
    final autoAnsweredNotice = context.l10n.agent_sudo_auto_answered_notice;
    if (_autoAnswerAttemptedIds.add(request.requestId)) {
      try {
        final service = await _agentCredentials;
        if (await service.canAutoAnswer(_connectionIdentity)) {
          final password = await service.readSudoPassword(_connectionIdentity);
          if (password != null) {
            await _respondToGatewaySudo(
              requestId: request.requestId,
              password: password,
            );
            await service.recordAutoAnswer(
              connectionLabel: widget.connection.label,
              requestId: request.requestId,
            );
            if (mounted) {
              // Mirror to a local notification when backgrounded; the body
              // is a fixed notice string and never contains the password.
              _notifyInputRequest(
                eventId: request.requestId,
                body: autoAnsweredNotice,
              );
              appNotices.info(autoAnsweredNotice);
            }
            return;
          }
        }
      } catch (_) {
        // The request may have expired or the gateway dropped; fall through
        // to the manual dialog. Never include a sensitive value here.
      }
    }
    if (mounted) {
      _enqueueSensitivePrompt(request, responseGeneration);
    }
  }

  /// Answers an `agent_credential.request` from the paired Mac: serves the
  /// stored SUDO password when fetch is enabled for this connection, otherwise
  /// sends a value-free refusal. The value is never logged or displayed.
  Future<void> _handleAgentCredentialFetch(StreamEvent event) async {
    final requestId = event.data['request_id']?.toString().trim() ?? '';
    if (requestId.isEmpty) return;
    final fetchNotice = context.l10n.agent_sudo_fetch_notice;
    String? value;
    try {
      final service = await _agentCredentials;
      if (await service.canFetch(_connectionIdentity)) {
        value = await service.readSudoPassword(_connectionIdentity);
      }
    } catch (_) {
      // Fail closed: refuse rather than serve from unreadable state.
      value = null;
    }
    try {
      final handled =
          await _turnApplicationSession?.tryRespondToAgentCredential(
            requestId: requestId,
            value: value,
          ) ??
          false;
      if (!handled) {
        final gateway = _desktopGateway;
        if (gateway == null) return;
        if (value == null) {
          await gateway.refuseAgentCredential(requestId: requestId);
        } else {
          await gateway.respondToAgentCredential(
            requestId: requestId,
            value: value,
          );
        }
      }
      if (value != null) {
        final service = await _agentCredentials;
        await service.recordAutoAnswer(
          connectionLabel: widget.connection.label,
          requestId: requestId,
          kind: AgentSudoAuditEntry.kindFetch,
        );
        if (mounted) {
          _notifyInputRequest(eventId: requestId, body: fetchNotice);
          appNotices.info(fetchNotice);
        }
      }
    } catch (_) {
      // Never include the credential value in an error or diagnostic.
    }
  }

  // ── Inline question and secret cards (hmy-v3iy) ─────────────────────────
  //
  // A clarify question or a secret/sudo prompt is a card in the transcript,
  // directly below the tool call that was running when it arrived (the turn
  // that asked), never a modal. One question and one secret are open at a
  // time, as with the dialogs they replace; the next one in the queue opens
  // when the active card settles. A card answers only from its own explicit
  // Continue, Skip or submit, once; a gateway cancellation or expiry closes
  // it without sending. Settled cards stay where they are with their
  // outcome. A secret is never kept: it leaves the card's field as it is
  // sent and nothing about it is recorded.

  /// The question and secret cards of this chat, in arrival order.
  final Map<String, InlineRequestEntry> _inlineRequests = {};

  /// The open question card, and what completes when it settles (`true`
  /// when it was answered from the card).
  String? _activeClarifyCardKey;
  Completer<bool>? _clarifyCardDone;

  /// The open secret card, and what completes when it settles.
  String? _activeSecretCardKey;
  Completer<bool>? _secretCardDone;

  /// Identifies this chat's entries in [pendingInputRequests].
  final Object _inputRequestOwner = Object();

  bool _ownsCard(String key, String? activeKey, Completer<bool>? done) =>
      activeKey == key && done != null && !done.isCompleted;

  /// Puts [entry] into the transcript as a live card.
  void _openInlineRequest(InlineRequestEntry entry) {
    _inlineRequests[entry.key] = entry;
    _revealChatOverWorkspace();
    final atEnd = _stickToEnd;
    setState(() {});
    _publishInputRequests();
    _keepEndAfterApprovalCardChange(atEnd);
  }

  /// Tells the app-wide notice which of this chat's cards wait on the owner,
  /// so it can point at them while this chat is not the screen in front.
  void _publishInputRequests() {
    publishPendingInputRequests(_inputRequestOwner, [
      for (final entry in _inlineRequests.values)
        if (entry.waiting)
          PendingInputRequest(
            connectionId: widget.connection.id,
            sessionId: widget.session.id,
            requestKey: entry.key,
            kind: entry.isClarify
                ? PendingInputKind.question
                : PendingInputKind.secret,
            detail: entry.detail,
            open: _bringChatToFront,
          ),
    ]);
  }

  /// Review on the notice: back to this chat (it is still open underneath
  /// whatever covers it) with the card in view.
  void _bringChatToFront() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && route.isActive && !route.isCurrent) {
      Navigator.of(context).popUntil((candidate) => candidate == route);
    }
    _revealChatOverWorkspace();
  }

  void _settleInlineRequest(
    InlineRequestEntry entry,
    InlineRequestPhase phase,
  ) {
    entry
      ..phase = phase
      ..error = null;
    if (phase == InlineRequestPhase.answered ||
        phase == InlineRequestPhase.skipped) {
      entry.decidedAt = _connectionClock();
    }
    if (mounted) setState(() {});
    _publishInputRequests();
  }

  Widget _buildInlineRequestCard(String key) {
    final entry = _inlineRequests[key];
    if (entry == null) return const SizedBox.shrink();
    final clarify = entry.clarify;
    if (clarify != null) {
      return GatewayClarifyCard(
        key: ValueKey<String>('inline-card-$key'),
        request: clarify,
        phase: entry.phase,
        answer: entry.answer,
        decidedAt: entry.decidedAt,
        error: entry.error,
        onRespond: (answer) => unawaited(_submitClarifyCard(entry, answer)),
      );
    }
    return GatewaySecretCard(
      key: ValueKey<String>('inline-card-$key'),
      request: entry.secret!,
      phase: entry.phase,
      decidedAt: entry.decidedAt,
      error: entry.error,
      onSubmit: (value) => unawaited(_submitSecretCard(entry, value)),
      onSkip: () => unawaited(_submitSecretCard(entry, '')),
    );
  }

  /// Sends the owner's answer (empty for Skip) from the open question card,
  /// once. A card the gateway closed meanwhile stays closed.
  Future<void> _submitClarifyCard(
    InlineRequestEntry entry,
    String answer,
  ) async {
    if (!entry.live ||
        !_ownsCard(entry.key, _activeClarifyCardKey, _clarifyCardDone)) {
      return;
    }
    final done = _clarifyCardDone!;
    final failure =
        context.l10n.hermes_could_not_accept_the_answer_please_try_again;
    setState(() {
      entry
        ..phase = InlineRequestPhase.sending
        ..error = null;
    });
    try {
      await _answerClarifyPrompt(entry.clarify!, answer);
    } catch (_) {
      if (entry.phase == InlineRequestPhase.sending) {
        entry
          ..phase = InlineRequestPhase.live
          ..error = failure;
        if (mounted) setState(() {});
      }
      return;
    }
    if (entry.phase == InlineRequestPhase.sending) {
      entry.answer = answer.isEmpty ? null : answer;
      _settleInlineRequest(
        entry,
        answer.isEmpty
            ? InlineRequestPhase.skipped
            : InlineRequestPhase.answered,
      );
    }
    if (!done.isCompleted) done.complete(true);
  }

  /// Sends the typed value (empty for Skip) from the open secret card,
  /// once. [value] is held only by this call; it is never logged, stored or
  /// put in an error.
  Future<void> _submitSecretCard(InlineRequestEntry entry, String value) async {
    if (!entry.live ||
        !_ownsCard(entry.key, _activeSecretCardKey, _secretCardDone)) {
      return;
    }
    final done = _secretCardDone!;
    final request = entry.secret!;
    final failure =
        context.l10n.hermes_did_not_accept_the_response_please_try_again;
    setState(() {
      entry
        ..phase = InlineRequestPhase.sending
        ..error = null;
    });
    try {
      switch (request.kind) {
        case GatewaySensitivePromptKind.sudo:
          await _respondToGatewaySudo(
            requestId: request.requestId,
            password: value,
          );
        case GatewaySensitivePromptKind.secret:
          await _respondToGatewaySecret(
            requestId: request.requestId,
            value: value,
          );
      }
    } catch (_) {
      // Never include the value in an error or diagnostic.
      if (entry.phase == InlineRequestPhase.sending) {
        entry
          ..phase = InlineRequestPhase.live
          ..error = failure;
        if (mounted) setState(() {});
      }
      return;
    }
    if (entry.phase == InlineRequestPhase.sending) {
      _settleInlineRequest(
        entry,
        value.isEmpty
            ? InlineRequestPhase.skipped
            : InlineRequestPhase.answered,
      );
    }
    if (!done.isCompleted) done.complete(true);
  }

  /// The gateway withdrew the open question: its card closes without
  /// sending anything, and the next question may open.
  void _closeActiveClarifyCard() {
    final done = _clarifyCardDone;
    final entry = _inlineRequests[_activeClarifyCardKey];
    if (entry != null && entry.waiting) {
      _settleInlineRequest(entry, InlineRequestPhase.closed);
    }
    if (done != null && !done.isCompleted) done.complete(false);
  }

  /// The gateway withdrew or expired the open secret prompt.
  void _closeActiveSecretCard() {
    final done = _secretCardDone;
    final entry = _inlineRequests[_activeSecretCardKey];
    if (entry != null && entry.waiting) {
      _settleInlineRequest(entry, InlineRequestPhase.closed);
    }
    if (done != null && !done.isCompleted) done.complete(false);
  }

  /// A closing chat answers nothing (as with approval cards); the waits end
  /// so nothing is left pending on a disposed screen.
  void _disposeInlineRequests() {
    for (final done in [_clarifyCardDone, _secretCardDone]) {
      if (done != null && !done.isCompleted) done.complete(false);
    }
    // After the frame's teardown: the notice host rebuilds on this, and the
    // tree is locked while this screen is disposed.
    final owner = _inputRequestOwner;
    scheduleMicrotask(() => publishPendingInputRequests(owner, const []));
  }

  void _enqueueSensitivePrompt(
    GatewaySensitivePromptRequest request,
    int responseGeneration,
  ) {
    final duplicate =
        _expiredSensitivePromptIds.contains(request.requestId) ||
        _activeSensitivePrompt?.request.requestId == request.requestId ||
        _sensitivePromptQueue.any(
          (pending) => pending.request.requestId == request.requestId,
        );
    if (duplicate) return;
    _sensitivePromptQueue.add(
      _PendingSensitivePrompt(request, responseGeneration),
    );
    _drainSensitivePromptQueue();
  }

  void _drainSensitivePromptQueue() {
    if (!mounted ||
        _activeClarifyPrompt != null ||
        _activeSensitivePrompt != null ||
        _sensitivePromptQueue.isEmpty) {
      return;
    }
    final pending = _sensitivePromptQueue.removeAt(0);
    _activeSensitivePrompt = pending;
    _notifyInputRequest(
      eventId: pending.request.requestId,
      body: pending.request.description.isNotEmpty
          ? pending.request.description
          : pending.request.title,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted ||
          pending.responseGeneration != _responseGeneration ||
          _expiredSensitivePromptIds.contains(pending.request.requestId) ||
          _activeSensitivePrompt?.request.requestId !=
              pending.request.requestId) {
        _expiredSensitivePromptIds.remove(pending.request.requestId);
        _activeSensitivePrompt = null;
        _drainSensitivePromptQueue();
        return;
      }
      final desktopGateway = _desktopGateway;
      if (desktopGateway == null) {
        _activeSensitivePrompt = null;
        _drainSensitivePromptQueue();
        return;
      }

      final entry = InlineRequestEntry.secret(
        pending.request,
        responseGeneration: pending.responseGeneration,
        createdAt: _connectionClock(),
        anchorMessageId: _noticeAnchor(),
      );
      final done = Completer<bool>();
      _activeSecretCardKey = entry.key;
      _secretCardDone = done;
      _openInlineRequest(entry);
      await done.future;
      if (_secretCardDone == done) {
        _secretCardDone = null;
        _activeSecretCardKey = null;
      }
      _expiredSensitivePromptIds.remove(pending.request.requestId);
      if (_activeSensitivePrompt?.request.requestId ==
          pending.request.requestId) {
        _activeSensitivePrompt = null;
      }
      if (!mounted) return;
      _drainClarifyPromptQueue();
      _drainSensitivePromptQueue();
    });
  }

  void _expireSensitivePrompt(StreamEvent event) {
    final requestId = event.data['request_id']?.toString().trim() ?? '';
    if (requestId.isEmpty) return;
    _expiredSensitivePromptIds.add(requestId);
    _autoAnswerAttemptedIds.remove(requestId);
    _sensitivePromptQueue.removeWhere(
      (pending) => pending.request.requestId == requestId,
    );
    if (_activeSensitivePrompt?.request.requestId == requestId &&
        _secretCardDone != null) {
      _closeActiveSecretCard();
    } else if (_activeSensitivePrompt?.request.requestId != requestId) {
      _expiredSensitivePromptIds.remove(requestId);
    }
  }

  void _cancelGatewayServerRequest(StreamEvent event) {
    final requestId = event.data['id']?.toString().trim() ?? '';
    final method = event.data['method']?.toString().trim() ?? '';
    if (requestId.isEmpty) return;

    if (method == 'sudo' ||
        method == 'secret' ||
        method == 'agent_credential') {
      _expireSensitivePrompt(
        StreamEvent(type: '$method.expire', data: {'request_id': requestId}),
      );
      return;
    }

    if (method == 'approval') {
      _cancelApprovalCard(requestId, event.data['reason']?.toString());
      return;
    }

    if (method == 'scope_decision') {
      setState(() {
        _scopeDecisionQueue.removeWhere(
          (item) =>
              item.request.requestId == requestId ||
              item.request.serverRequestId == requestId,
        );
      });
      return;
    }

    _cancelledInteractiveRequestIds.add(requestId);
    if (method == 'clarify') {
      _clarifyPromptQueue.removeWhere(
        (pending) => pending.request.requestId == requestId,
      );
      if (_activeClarifyPrompt?.request.requestId == requestId &&
          _clarifyCardDone != null) {
        _closeActiveClarifyCard();
      } else if (_activeClarifyPrompt?.request.requestId != requestId) {
        _cancelledInteractiveRequestIds.remove(requestId);
      }
      return;
    }
  }

  void _reconcileClarifyPrompts(StreamEvent event) {
    final requestId = event.data['id']?.toString().trim() ?? '';
    final rawRemaining = event.data['remaining'];
    if (requestId.isEmpty || rawRemaining is! List) return;
    final remaining = rawRemaining.map((value) => value.toString()).toSet();
    _clarifyPromptQueue.removeWhere(
      (pending) =>
          pending.request.requestId == requestId &&
          !remaining.contains(pending.request.questionId),
    );
    final active = _activeClarifyPrompt;
    if (active?.request.requestId != requestId ||
        remaining.contains(active?.request.questionId)) {
      return;
    }
    // An answer the user sent from this card settles its own card once the
    // lock lands. The reconcile is for questions resolved elsewhere, so leave
    // the card alone here instead of closing it under the answer.
    if (_selfAnsweredClarifyIdentities.remove(active!.request.identityKey)) {
      return;
    }
    _cancelledInteractiveRequestIds.add(requestId);
    if (_clarifyCardDone != null) {
      _closeActiveClarifyCard();
    } else {
      _activeClarifyPrompt = null;
      _cancelledInteractiveRequestIds.remove(requestId);
      _drainClarifyPromptQueue();
    }
  }

  void _queueClarifyPrompt(
    Map<String, dynamic> eventData,
    int responseGeneration,
  ) {
    final requests = GatewayClarifyRequest.fromEventDataList(eventData);
    if (requests.isEmpty) return;
    for (final request in requests) {
      final duplicate =
          _activeClarifyPrompt?.request.identityKey == request.identityKey ||
          _inlineRequests.containsKey(
            InlineRequestEntry.clarifyKey(request.identityKey),
          ) ||
          _clarifyPromptQueue.any(
            (pending) => pending.request.identityKey == request.identityKey,
          );
      if (duplicate) continue;
      _clarifyPromptQueue.add(
        _PendingClarifyPrompt(request, responseGeneration),
      );
    }
    _drainClarifyPromptQueue();
  }

  void _drainClarifyPromptQueue() {
    if (!mounted ||
        _activeSensitivePrompt != null ||
        _activeClarifyPrompt != null ||
        _clarifyPromptQueue.isEmpty) {
      return;
    }
    final pending = _clarifyPromptQueue.removeAt(0);
    _activeClarifyPrompt = pending;
    _notifyInputRequest(
      eventId: pending.request.identityKey,
      body: pending.request.question,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted ||
          pending.responseGeneration != _responseGeneration ||
          _cancelledInteractiveRequestIds.remove(pending.request.requestId) ||
          _activeClarifyPrompt?.request.identityKey !=
              pending.request.identityKey) {
        _activeClarifyPrompt = null;
        _drainSensitivePromptQueue();
        _drainClarifyPromptQueue();
        return;
      }
      final desktopGateway = _desktopGateway;
      if (desktopGateway == null) {
        _activeClarifyPrompt = null;
        _drainSensitivePromptQueue();
        _drainClarifyPromptQueue();
        return;
      }

      final entry = InlineRequestEntry.clarify(
        pending.request,
        responseGeneration: pending.responseGeneration,
        createdAt: _connectionClock(),
        anchorMessageId: _noticeAnchor(),
      );
      final done = Completer<bool>();
      _activeClarifyCardKey = entry.key;
      _clarifyCardDone = done;
      _openInlineRequest(entry);
      // The card answers only from its own Continue or Skip; there is no
      // dismissal to map onto an answer. A gateway cancellation closes it
      // without one.
      await done.future;
      if (_clarifyCardDone == done) {
        _clarifyCardDone = null;
        _activeClarifyCardKey = null;
      }
      _selfAnsweredClarifyIdentities.remove(pending.request.identityKey);
      _cancelledInteractiveRequestIds.remove(pending.request.requestId);
      if (_activeClarifyPrompt?.request.identityKey ==
          pending.request.identityKey) {
        _activeClarifyPrompt = null;
      }
      if (!mounted) return;
      _drainSensitivePromptQueue();
      _drainClarifyPromptQueue();
    });
  }

  Future<void> _stopResponse() async {
    if (!_streaming) {
      if (_attachedTurnRunning) await _stopAttachedTurn();
      return;
    }

    final transport = _activeResponseTransport;
    final activeClientTurnId = _activeClientTurnId;
    _stopResponseInFlight = true;
    ++_responseGeneration;
    _scrollCoordinator.cancelStreaming();
    setState(() {
      _streaming = false;
      _sending = false;
      _gatewayTurnStatus = null;
      _awaitingVoiceReply = false;
      _compacting = false;
      _activeResponseTransport = _ResponseTransport.none;
      _activeClientTurnId = null;
      _settleRunningTools(failed: true, stopped: true);
      if (_messages.isNotEmpty &&
          _messages.last['role'] == 'assistant' &&
          (_messages.last['content']?.toString().isEmpty ?? true)) {
        _messages.removeLast();
      }
    });

    try {
      GatewayTurnRecoveryState? interruptedTurnState;
      bool interrupted;
      switch (transport) {
        case _ResponseTransport.rest:
          interrupted = await _gateway.cancelActiveMessage();
        case _ResponseTransport.desktop:
          if (_turnApplicationSession != null && activeClientTurnId != null) {
            // Keep the authoritative terminal state from the interrupt so
            // the partial assistant message gets the real final content
            // + terminal markers instead of whatever streamed before the
            // stop. Previously only .status was read for the snackbar and
            // the state was discarded: navigating away before the next
            // resume left truncated text displayed as if complete.
            final state = await _turnApplicationSession!.interrupt(
              localSessionId: widget.session.id,
              clientTurnId: activeClientTurnId,
            );
            interruptedTurnState = state;
            interrupted = state.status?.isTerminal == true;
          } else {
            interrupted =
                await _desktopGateway?.interruptPrompt(
                  sessionId: widget.session.id,
                ) ??
                false;
          }
        case _ResponseTransport.none:
          interrupted = false;
      }
      if (!mounted) return;
      if (interruptedTurnState != null) {
        // Route through the shared apply path (idempotent): the terminal
        // state updates the message content/markers and clears the
        // pending-response flag exactly as a live terminal event would.
        _applyGatewayTurnState(interruptedTurnState);
      } else if (interrupted) {
        setState(() {
          final assistant = _lastAssistantMessage();
          if (assistant != null) {
            assistant['_gateway_pending_response'] = false;
          }
        });
      }
      if (!mounted) return;
      appNotices.info(
        interrupted
            ? context.l10n.response_stopped
            : context
                  .l10n
                  .response_closed_locally_no_active_gateway_turn_was_found,
      );
    } catch (error) {
      if (!mounted) return;
      appNotices.error(
        context.l10n.response_closed_locally_gateway_stop_failed(error),
      );
    } finally {
      _stopResponseInFlight = false;
      unawaited(_refreshDeferredHistoryIfIdle());
    }
  }

  String get _composerDraftForPersistence {
    final pending = _pendingComposerPrompt;
    return pending != null && _composerRevision == _clearedComposerRevision
        ? pending
        : _textController.text;
  }

  /// Clear the visible draft immediately but retain the unsent prompt through
  /// cancellable setup. Leaving during an upload must not silently lose it.
  void _clearComposerForSend(String text) {
    _pendingComposerPrompt = text;
    _textController.clear();
    _clearedComposerRevision = _composerRevision;
    unawaited(
      ComposerDraftStore.save(
        connectionId: widget.connection.id,
        sessionId: widget.session.id,
        text: text,
      ),
    );
  }

  /// Preparation finished: hand off the prompt without touching newer typing.
  void _commitComposerForSend() {
    _pendingComposerPrompt = null;
    unawaited(
      ComposerDraftStore.save(
        connectionId: widget.connection.id,
        sessionId: widget.session.id,
        text: _textController.text,
      ),
    );
  }

  /// Restore only the send's untouched draft. A newer edit (including typing
  /// and then deleting) belongs to the user, not this failed submission.
  void _restoreComposerAfterRejectedSend(String sentText) {
    // A rejected send gives back the owner's words, never the referent
    // block or the raw quote, and keeps the draft's referent and quote.
    final sent = splitReplyQuote(stripReferentContext(sentText));
    final text = sent.body;
    _pendingComposerPrompt = null;
    if (text.trim().isEmpty && sent.quote == null) return;
    if (_composerRevision == _clearedComposerRevision) {
      final referent = _referentOf(sentText);
      _textController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      _visual.snapshot.restore(referent);
      // A quote chosen since the send belongs to the user; keep it.
      if (sent.quote != null && _replyQuote == null && mounted) {
        setState(() => _replyQuote = sent.quote);
      }
    }
    unawaited(
      ComposerDraftStore.save(
        connectionId: widget.connection.id,
        sessionId: widget.session.id,
        text: _textController.text,
      ),
    );
  }

  /// The referent a sent text carried, so a rejected send keeps it.
  ChatReferent? _referentOf(String sentText) {
    if (stripReferentContext(sentText) == sentText) return null;
    return _lastSentReferent;
  }

  ChatReferent? get _lastSentReferent => _visual.snapshot.lastTaken;

  /// Diagnostic trace of one legacy send (hmy-mf90): its id, phase and
  /// outcome only, never prompt or attachment content.
  void _logPromptSend(String clientSendId, String phase, {Object? error}) {
    final detail = switch (error) {
      null => '',
      PromptSubmitOutcomeUnknown(phase: final unobserved) =>
        ' unobserved=${unobserved.name} cause=${error.message}',
      JsonRpcError(:final code, :final reason) =>
        ' code=${code ?? '-'} reason=${reason ?? '-'}',
      _ => ' error=${error.runtimeType}',
    };
    debugPrint('[send] send_id=$clientSendId phase=$phase$detail');
  }

  /// A written send whose outcome is unknown (hmy-mf90). The gateway may
  /// have accepted, and even finished, the turn: keep the user's bubble and
  /// the pending reply, keep the composer cleared, and reconcile from server
  /// history without ever resending. Never reported as a failed send.
  void _holdUnconfirmedSend(PromptSendOutcome outcome) {
    final alreadyRecovering = _pendingReattachResync;
    setState(() {
      _sending = false;
      _streaming = false;
      _gatewayTurnStatus = null;
      _compacting = false;
      _activeResponseTransport = _ResponseTransport.none;
      _awaitingVoiceReply = false;
    });
    _markPendingReattachResync(
      awaitUserTurn: outcome == PromptSendOutcome.unconfirmed,
    );
    // A dropped connection already said the reply continues on the server.
    if (!alreadyRecovering) {
      appNotices.info(
        outcome == PromptSendOutcome.acceptedPending
            ? context.l10n.sent_hermes_is_still_working
            : context.l10n.sent_waiting_for_hermes_to_confirm,
      );
    }
    _requestImmediateReattachResync();
    unawaited(_resyncLegacyHistoryAfterResume());
  }

  void _handleSendError(Object e, {bool removePendingUserMessage = false}) {
    _scrollCoordinator.cancelStreaming();
    setState(() {
      _sending = false;
      _streaming = false;
      _gatewayTurnStatus = null;
      _compacting = false;
      _activeResponseTransport = _ResponseTransport.none;
      _awaitingVoiceReply = false;
      if (removePendingUserMessage &&
          _messages.isNotEmpty &&
          _messages.last['role'] == 'user') {
        _messages.removeLast();
      }
    });

    if (mounted) {
      appNotices.error(context.l10n.send_failed(e));
    }
  }

  void _upsertToolProgress(
    Map<String, dynamic> progress, {
    String eventType = 'tool.start',
  }) {
    final update = GatewayToolActivity.fromGatewayEvent(
      eventType,
      progress,
      observedAt: DateTime.now(),
    );
    if (update == null) return;
    // A display-only frame (late purpose/category for a known call) updates
    // that row in place and never starts, finishes or moves a call.
    final phaseChange = GatewayToolActivity.isPhaseEvent(eventType, progress);
    if (!phaseChange) {
      final id = update.toolId;
      final at = id == null
          ? -1
          : _toolActivities.indexWhere((activity) => activity.toolId == id);
      if (at < 0) return;
      setState(() {
        _toolActivities[at] = _toolActivities[at].merge(
          update,
          phaseChange: false,
        );
      });
      return;
    }
    setState(() {
      var idx = update.toolId == null
          ? -1
          : _toolActivities.indexWhere(
              (activity) => activity.toolId == update.toolId,
            );
      if (idx < 0) {
        // A different gateway tool id is a different call, even when two
        // concurrent calls share the same tool name. Only id-less updates can
        // fall back to the most recent active call by name.
        idx = _toolActivities.lastIndexWhere(
          (activity) =>
              !activity.isTerminal &&
              (update.toolId == null || activity.toolId == null) &&
              activity.name.toLowerCase() == update.name.toLowerCase(),
        );
      }
      // The row sits after whatever the chat shows when the call is first
      // seen (D2). The call starting is what closes a message that is still
      // streaming, and moves the row below text that arrived meanwhile.
      final starts =
          eventType == 'tool.start' &&
          update.phase == GatewayToolActivityPhase.running &&
          (idx < 0 ||
              _toolActivities[idx].phase ==
                  GatewayToolActivityPhase.generating);
      final anchor = _anchorForToolActivity(seal: starts);
      if (idx >= 0) {
        final previous = _toolActivities[idx];
        final merged = previous.merge(update);
        final earlier = merged.anchorMessageIndex;
        _toolActivities[idx] =
            starts && anchor != null && (earlier == null || anchor > earlier)
            ? merged.anchoredAt(anchor)
            : merged;
        if (previous.toolId == null && update.toolId != null) {
          _turnFoldPins.alias(previous.identity, 'tool:${update.toolId}');
        }
      } else {
        _toolActivities.add(update.anchoredAt(anchor));
      }
      _gatewayTurnStatus = GatewayTurnStatus(
        kind: 'tool',
        text: update.isTerminal
            ? '${update.displayTitle}: ${update.statusLabel.toLowerCase()}'
            : context.l10n.using(update.displayTitle),
      );
    });

    _scheduleStreamingFollow();
  }

  bool get _transcriptLoadBlocksComposer =>
      _loading &&
      _desktopGateway == null &&
      _turnApplicationSession == null &&
      widget.testRemotePromptSubmit == null;

  ChatConnectionStatus get _chatConnectionStatus {
    if (widget.testChatConnectionStatus case final status?) return status;
    if (_desktopGateway == null) {
      if (_loading) return ChatConnectionStatus.connecting;
      return _error == null
          ? ChatConnectionStatus.connected
          : ChatConnectionStatus.offline;
    }
    return switch (_desktopConnectionState) {
      DesktopConnectionState.connected => ChatConnectionStatus.connected,
      DesktopConnectionState.connecting => ChatConnectionStatus.connecting,
      DesktopConnectionState.reconnecting => ChatConnectionStatus.reconnecting,
      DesktopConnectionState.disconnected => ChatConnectionStatus.offline,
    };
  }

  void _toggleVoiceReply() {
    setState(() => _voiceReplyEnabled = !_voiceReplyEnabled);
    if (!_voiceReplyEnabled) {
      _flutterTts.stop();
    }
  }

  /// Material 3 Expressive chat app bar: the project's shape mark, the chat
  /// title, and the model as a tappable subtitle that opens the per-chat
  /// model picker (design D7).
  /// The chat's labels, with the connection's shared labeller: a title that
  /// arrives while the chat is open is sent to Hermes for its icon at once,
  /// instead of at the next list refresh.
  Widget _withChatIcons(BuildContext context, Widget child) {
    final prefs = context
        .findAncestorStateOfType<HermesAppState>()
        ?.widget
        .connManager
        .prefs;
    if (prefs == null) return child;
    final store = ChatIconStore.forConnection(prefs, widget.connection.id);
    // A new chat's "New chat" placeholder is not a topic; ask once Hermes
    // has titled it.
    final untitledDraft =
        widget.session.isLocalDraft && _sessionTitle == widget.session.title;
    return ChatIconScope(
      store: store,
      labeller: untitledDraft
          ? null
          : ChatIconLabeller.forStore(
              store,
              complete:
                  ({required sessionId, required system, required user}) =>
                      _client.completeOnce(
                        sessionId: sessionId,
                        system: system,
                        user: user,
                      ),
            ),
      child: child,
    );
  }

  Widget _buildAppBarTitle(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final project = _projectName;
    // While a turn runs, the session mark itself animates (morphing
    // background, still inner icon) instead of a spinner in the corner; the
    // live turn-status text rides a dedicated semantics container on the mark
    // so screen readers still announce it as its own node. A thread that is
    // running in this chat animates the mark too, even while the main chat
    // is idle (hmy-km0); line two of the title counts the threads by state,
    // so motion is not the only cue.
    final turnBusy = _streaming || _sending;
    final busy = turnBusy || _threads.anyThreadRunning;
    final connection = headerConnectionOf(_chatConnectionStatus);
    final markColors = connectionMarkColors(
      connection,
      theme.colorScheme,
      HermesTokens.of(context),
    );
    final markMotion = switch (connection) {
      HeaderConnection.disconnected => MarkMotion.none,
      HeaderConnection.reconnecting =>
        MediaQuery.disableAnimationsOf(context)
            ? MarkMotion.pulse
            : MarkMotion.morph,
      HeaderConnection.normal => null,
    };
    Widget mark = _withChatIcons(
      context,
      ChatMark(
        sessionId: widget.session.id,
        title: _sessionTitle,
        letterStyle: project == null || project.isEmpty
            ? MarkStyle.unassigned
            : MarkStyle.forKey(project),
        letterLabel: project ?? _sessionTitle,
        letterIcon: project == null || project.isEmpty
            ? HermesIcons.chatBubble
            : null,
        size: 40,
        busy: busy,
        colors: markColors,
        motion: markMotion,
      ),
    );
    if (turnBusy && !_compacting) {
      mark = Semantics(
        container: true,
        label: _gatewayTurnStatus?.text ?? l10n.responding,
        child: mark,
      );
    }
    return Row(
      children: [
        mark,
        const SizedBox(width: 12),
        Expanded(
          child: ListenableBuilder(
            listenable: _threads.threads,
            builder: (context, _) {
              // Threads live on the composer and in the overflow menu
              // (thread-composer-tray D10): the header names the chat and
              // its project only.
              // The project pill breathes while the chat binds to it
              // (chat-header-scope-pill).
              final binding =
                  _desktopGateway != null &&
                  widget.session.isLocalDraft &&
                  _acknowledgedScope == null &&
                  _storedSessionId == null &&
                  project != null &&
                  project.isNotEmpty;
              return ChatTitleBlock(
                chatName: _sessionTitle.trim().isEmpty
                    ? l10n.untitled_chat
                    : _sessionTitle,
                project: project,
                binding: binding,
                quickChat:
                    _acknowledgedScope?.isQuickChat ??
                    (widget.isQuickChat ||
                        _draftScopeIntent?.mode == 'quick_chat'),
                connection: connection,
                counts: null,
                expanded: false,
                onTap: null,
                onToolbarHeightChanged: (height) {
                  if (!mounted ||
                      (height - _chatTitleToolbarHeight).abs() < 0.5) {
                    return;
                  }
                  setState(() => _chatTitleToolbarHeight = height);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // The reply shown in full view and the in-place swap follow the
    // transcript; checked after each build, which every change triggers.
    if (_workspace.isOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncFullView();
        _syncCanvasDrawer();
      });
    }
    // Tells the app-wide approval notice (hmy-jd3k) this chat is in front,
    // so a request waiting on this chat's card raises no notice here.
    return VisibleChatReporter(
      chat: VisibleChat(
        connectionId: widget.connection.id,
        sessionIds: {widget.session.id, ?_storedSessionId},
        title: _sessionTitle,
        headerExtent: _chatTitleToolbarHeight,
      ),
      // View state (scroll anchor, expanded surface, its revision) for
      // restoration after process death; documents come from the gateway.
      child: ChatViewRestoration(
        restorationId: 'chat-view',
        workspace: _workspace,
        store: _surfaces.store,
        scrollController: _scrollController,
        openSurface: _surfaces.openWorkspace,
        child: SurfaceWorkspaceHost(
          controller: _workspace,
          fullScreenFooterBuilder: _buildFullViewFooter,
          chatDrawerBuilder: _buildCanvasDrawer,
          onChatDrawerBack: _onCanvasDrawerBack,
          // A closed canvas's page waits here for its 60 s grace (W3).
          parkedBuilder: _surfaces.t1Hosts.buildParked,
          // Thread marks in the transcript get icons the way the chat's does.
          child: _withChatIcons(context, _buildChat(context)),
        ),
      ),
    );
  }

  /// The Coordinator mode toggle of the chat menu. Disabled, with the
  /// reason, on a gateway that does not offer the mode. Before the gateway
  /// has said what it offers, nothing is claimed about it: "must be
  /// updated" would be a guess.
  M3EMenuNode _coordinatorMenuEntry(BuildContext context) {
    final l10n = context.l10n;
    final available = _threads.coordinatorAvailable;
    final checked = _threads.coordinatorActive;
    return M3EMenuToggleable(
      label: l10n.coordinator_mode,
      checked: checked,
      enabled: available,
      supportingText: available || _threads.support.known
          ? (available
                ? l10n.coordinator_mode_subtitle
                : l10n.coordinator_mode_unavailable)
          : null,
      leading: ExpressiveMenu.checkbox(
        checked: checked,
        key: const Key('chat-menu-coordinator'),
      ),
      onChanged: (_) => unawaited(_threads.onMenuSelected(context)),
    );
  }

  Widget _buildChat(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        key: _appBarKey,
        centerTitle: false,
        titleSpacing: 0,
        toolbarHeight: _chatTitleToolbarHeight,
        title: _buildAppBarTitle(context),
        actions: [
          ExpressiveMenuButton<String>(
            tooltip: context.l10n.chat_actions,
            onSelected: (action) {
              if (action == 'refresh' && !_pendingReattachResync) {
                _fetchMessages();
              }
              if (action == 'export') _exportConversation();
              if (action == 'rename') unawaited(_renameSession());
              if (action == 'new_canvas') unawaited(_newCanvas()); // canvas
              if (action == 'threads') {
                _threads.closeTray();
                unawaited(_threads.openThreadsSheet(context));
              }
            },
            entries: (_) => [
              // Spoken replies moved here from the composer (design D7).
              M3EMenuToggleable(
                label: context.l10n.spoken_replies,
                checked: _voiceReplyEnabled,
                leading: ExpressiveMenu.checkbox(checked: _voiceReplyEnabled),
                onChanged: (_) => _toggleVoiceReply(),
              ),
              if (_threads.showsThreads)
                M3EMenuEntry(
                  value: 'threads',
                  leading: const Icon(
                    HermesIcons.callSplit,
                    key: Key('chat-menu-threads'),
                  ),
                  label: context.l10n.threads_title,
                ),
              _coordinatorMenuEntry(context),
              // canvas: only when the setting is on and the gateway serves
              // `ui.canvas.create`.
              if (_offersNewCanvas)
                M3EMenuEntry(
                  value: 'new_canvas',
                  leading: const Icon(
                    HermesIcons.draw,
                    key: Key('chat-menu-new-canvas'),
                  ),
                  label: context.l10n.canvas_new,
                ),
              M3EMenuEntry(
                value: 'rename',
                enabled: _canRename,
                leading: const Icon(HermesIcons.edit),
                label: context.l10n.rename,
              ),
              M3EMenuEntry(
                value: 'refresh',
                enabled: !_pendingReattachResync,
                leading: const Icon(HermesIcons.refresh),
                label: context.l10n.refresh,
              ),
              M3EMenuEntry(
                value: 'export',
                leading: const Icon(HermesIcons.iosShare),
                label: context.l10n.export_share,
              ),
            ],
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: Responsive.isTablet(context) ? 800 : double.infinity,
          ),
          child: Column(
            children: [
              // Toasts and the approval notice, under the header (hmy-r4d6).
              const HeaderNoticeSlot(),
              for (final notification in _gatewayNotifications.values)
                _buildGatewayNotification(notification),
              if (_legacyTransportFallback)
                LegacyTransportNoticeRow(
                  key: const ValueKey('legacy-transport-notice'),
                  notice: _legacyTransportNotice,
                ),
              Expanded(
                child: LayoutBuilder(
                  // The composer floats over the transcript (design:
                  // floating composer): the card's tonal surface and shadow
                  // separate it from the list, which pads its end by the
                  // measured composer height so the last message clears it.
                  //
                  // Every layer is keyed. The end button comes and goes as
                  // the keyboard changes how far the list is from its end;
                  // without keys the composer would slide into the button's
                  // slot and be rebuilt, dropping the field's focus and the
                  // keyboard it just opened (hmy-j89).
                  builder: (context, viewport) => Stack(
                    children: [
                      Positioned.fill(
                        key: const ValueKey<String>('chat-transcript-layer'),
                        // A tap on the transcript folds the composer. Any
                        // control or selectable text in it wins the tap
                        // first. A drag scrolls and folds it too (see
                        // _handleScrollNotification).
                        child: GestureDetector(
                          key: const Key('chat-transcript-tap'),
                          onTap: () {
                            _composerFocus.unfocus();
                            _threads.closeTray();
                          },
                          // Screen readers move focus themselves; no unlabelled action.
                          excludeFromSemantics: true,
                          // A canvas drawer shows the transcript instead
                          // (design D3): it is built in one place only.
                          child: _canvasDrawerShown
                              ? const SizedBox.shrink()
                              : _buildBody(
                                  endButtonShown:
                                      _endAffordanceController.isVisible &&
                                      _endButtonFits(viewport.maxHeight),
                                ),
                        ),
                      ),
                      // The bottom navigation fade mirrored under the header
                      // (hmy-sjz.3): paint-only, below the app bar, and absent
                      // at the start of history.
                      ChatHeaderEdgeFade(
                        key: const ValueKey<String>('chat-header-fade-layer'),
                        controller: _scrollController,
                      ),
                      FloatingComposerLayer(
                        key: const ValueKey<String>('chat-composer-layer'),
                        // One solid band under the pill or tray and the
                        // composer (artboard 31).
                        band: true,
                        scrollController: _scrollController,
                        onSizeChanged: _onComposerOverlaySize,
                        child: Column(
                          key: const Key('chat-composer-overlay'),
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // canvas: what is selected in the open canvas.
                            CanvasSelectionChip(binding: _surfaces.canvas),
                            // Threads on the composer (thread-composer-tray).
                            ThreadComposerSlot(
                              child: _threads.buildComposerPill(
                                context,
                                roundStart: turnStartOf(_lastUserMessage()),
                              ),
                            ),
                            KeyedSubtree(
                              key: _chatComposerKey,
                              child: _buildInputBar(
                                availableHeight: viewport.maxHeight,
                                focusNode: _composerFocus,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Latest floats above the band and its fade, over
                      // them, and only while it clears the header too
                      // (artboard 31).
                      // It scales and fades in and out (M3 FAB motion,
                      // hmy-cf2g).
                      if (_endButtonFits(viewport.maxHeight))
                        Positioned(
                          key: const ValueKey<String>('chat-end-layer'),
                          right: 12,
                          bottom:
                              _composerOverlayHeight +
                              FloatingComposerLayer.bandFadeHeight / 2,
                          child: ChatEndAffordanceMotion(
                            visible: _endAffordanceController.isVisible,
                            child: ChatEndAffordance(
                              newMessageCount:
                                  _endAffordanceController.newMessageCount,
                              newActivity:
                                  _endAffordanceController.hasNewActivity,
                              onPressed: _goToEnd,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGatewayNotification(GatewayNotification notification) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (notification.level) {
      GatewayNotificationLevel.success => HermesTokens.of(context).success,
      GatewayNotificationLevel.warning => HermesTokens.of(context).warning,
      GatewayNotificationLevel.error => scheme.error,
      GatewayNotificationLevel.info => scheme.primary,
    };
    return MaterialBanner(
      backgroundColor: color.withValues(alpha: 0.12),
      leading: Icon(HermesIcons.notifications, color: color),
      content: SelectionArea(child: Text(notification.text)),
      actions: [
        TextButton(
          onPressed: () {
            _notificationTimers.remove(notification.key)?.cancel();
            setState(() => _gatewayNotifications.remove(notification.key));
          },
          child: Text(context.l10n.dismiss),
        ),
      ],
    );
  }

  Widget _buildInputBar({
    required double availableHeight,
    FocusNode? focusNode,
  }) {
    final modelBlocked =
        _sending ||
        _streaming ||
        _pendingReattachResync ||
        _loadingModelOptions ||
        _changingModel;
    final controlsBlocked =
        _transcriptLoadBlocksComposer ||
        _streaming ||
        _sending ||
        _pendingReattachResync;
    final sendBlocked =
        _transcriptLoadBlocksComposer ||
        // A send while streaming is a steer/queue (see _sendMessage); only the
        // pre-stream _sending phase blocks the send key.
        (_sending && !_streaming) ||
        _pendingReattachResync ||
        _voiceComposer.listening;
    return ChatComposer(
      focusNode: focusNode,
      availableHeight: availableHeight,
      textController: _textController,
      textEnabled: !_transcriptLoadBlocksComposer,
      attachments: _attachmentDrafts,
      attachmentsBusy: _sending,
      onMoveAttachment: _moveAttachment,
      onRetryAttachment: _retryAttachment,
      onRemoveAttachment: _removeAttachment,
      voiceComposer: _voiceComposer,
      onStartVoice: controlsBlocked ? null : _startVoiceInput,
      onAttach: controlsBlocked ? null : _showAttachmentPicker,
      streaming: _streaming || _attachedTurnRunning,
      onSend: sendBlocked ? null : _sendMessage,
      onStop: _stopResponse,
      modelLabel: _sessionModel ?? widget.session.model,
      effortLabel: _sessionReasoningEffort == null
          ? null
          : reasoningEffortShortLabel(context, _sessionReasoningEffort!),
      onModelTap: modelBlocked ? null : _showModelSelector,
      contextWindow: _contextSampleSource == null
          ? null
          : _contextWindowView.value,
      replyQuote: _replyQuote,
      onRemoveReplyQuote: _removeReplyQuote,
    );
  }

  /// How far above the composer overlay the end button's top edge sits:
  /// it floats half a band fade above the band (artboard 31).
  static const double _endButtonClearance =
      FloatingComposerLayer.bandFadeHeight / 2 + ChatEndAffordance.height;

  /// The end button is laid out only while it clears the header too.
  bool _endButtonFits(double viewportHeight) =>
      _composerOverlayHeight +
          FloatingComposerLayer.bandFadeHeight +
          ChatEndAffordance.height +
          FloatingComposerLayer.bandFadeHeight <=
      viewportHeight;

  /// [endButtonShown]: the end button floats over the transcript's end, so
  /// meanwhile the list's end makes room for it, and the newest line can be
  /// scrolled clear of the button before it hides (an M3 FAB never hides
  /// the last item of the list it floats over).
  Widget _buildBody({bool endButtonShown = false}) {
    if (_loading && _messages.isEmpty) {
      return const Center(child: ExpressiveLoadingIndicator());
    }

    if (_error != null && _messages.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: ErrorState(
            title: context.l10n.failed_to_load_messages,
            message: _error!,
            onRetry: _fetchMessages,
          ),
        ),
      );
    }

    final displayMessages = buildChatDisplayItems(
      messages: _messages,
      toolActivities: _toolActivities,
      // A gateway with thread support gets the roster and thread cards; any
      // other keeps the read-only task list.
      subagentActivities: _threads.showsThreads
          ? const []
          : _threads.threads.legacyActivities,
      threads: _threads.showsThreads
          ? _threads.threads.threadsInStartOrder
          : const [],
      liveThreadMessages: _threads.threads.liveMessages,
      surfaces: _surfaces.active,
      liveSurfaces: _surfaces.liveSurfaces,
      surfaceToolCalls: _surfaces.surfaceToolCalls,
      connectionCards: _connectionAnchors,
      approvalCards: _approvalAnchors,
      notices: _gatewayNotices,
      turnActive: _streaming,
      // An approval or question anchors under the call that asked; that
      // call stays a row while the owner answers.
      liveSteps: !_waitingOnOwner,
      olderHistoryPending: _historyWindow.hasOlder,
      foldChoice: (turnId) => _turnFoldPins[turnId],
    );

    // The stored user message is the turn's durable id once available. Carry
    // a choice made while the turn was only known by its first tool call
    // across that handoff.
    for (final fold in displayMessages.whereType<ChatTurnFold>()) {
      for (final alias in fold.aliases) {
        _turnFoldPins.alias(alias, fold.id);
      }
    }

    final historyOffset = _historyWindow.hasOlder ? 1 : 0;
    final transcriptEnd = historyOffset + displayMessages.length;
    _displayIndexOffset = historyOffset;
    _displayItemIds = [
      for (final item in displayMessages) _displayItemId(item),
    ];

    final footerReplies = _replyFooterMessages();
    // The transcript draws copies of the rows; the canvas drawer tracks the
    // rows themselves. A copy shares its row's content object (as the
    // reply footer relies on), which leads back to the row.
    final HashMap<Object?, Map<String, dynamic>>? replyRows;
    final dividerIndex = _canvasNewDividerIndex;
    final dividerRow = _canvasDrawerShown && dividerIndex != null
        ? _canvasReplies.replyAt(
            _messages,
            busy: _canvasReplyBusy,
            index: dividerIndex,
          )
        : null;
    if (_canvasDrawerShown) {
      replyRows = HashMap(equals: identical, hashCode: identityHashCode);
      for (final row in _messages) {
        if (row['role'] == 'assistant') replyRows[row['content']] = row;
      }
    } else {
      replyRows = null;
    }
    final modelProgressRow = _visibleModelProgress;
    // A running call shows as the step's live card (hmy-gz1l.1); the line
    // at the end only covers the gaps between steps, when nothing runs.
    // A folded card is only rows, so the pill shows under it between steps.
    final hasLiveStep = displayMessages.any(
      (i) => i is ChatLiveStepItem && !i.folded,
    );
    final nowStep = _nowStepGeneration == _responseGeneration ? _nowStep : null;
    final nowRow =
        (_streaming || _sending) &&
            !_compacting &&
            !_waitingOnOwner &&
            !hasLiveStep
        ? () {
            final base = NowLineState.of(
              displayMessages,
              startedAt: turnStartOf(_lastUserMessage()),
            );
            return NowLineState(
              startedAt: base.startedAt,
              toolCount: base.toolCount,
            );
          }()
        : null;
    final hasEndRow = _compacting || modelProgressRow != null || nowRow != null;
    final list = NotificationListener<ScrollMetricsNotification>(
      onNotification: _handleScrollMetricsNotification,
      child: NotificationListener<ScrollNotification>(
        onNotification: _handleScrollNotification,
        // The room opens and closes on the effects spring the button fades
        // on, which never overshoots, so the transcript never bounces. When
        // it closes at the end, the newest line eases back down to the
        // composer.
        child: SpringValueBuilder(
          value: endButtonShown ? _endButtonClearance : 0,
          spring: ChatEndAffordanceMotion.fadeSpring,
          builder: (context, endButtonRoom, _) => LayoutBuilder(
            builder: (context, constraints) {
              final side = constraints.maxWidth > kChatReadingWidth
                  ? (constraints.maxWidth - kChatReadingWidth) / 2
                  : 0.0;
              return ListView.builder(
                controller: _scrollController,
                padding: EdgeInsets.only(
                  // Reading width capped at 720dp on wide screens
                  // (app-shell-polish, "Unfolded layout").
                  left: side,
                  right: side,
                  // In the canvas drawer the composer is below the list, not
                  // floating over it.
                  bottom:
                      (_canvasDrawerShown ? 0 : _composerOverlayHeight) +
                      _chatDensity.listEndPadding +
                      endButtonRoom,
                ),
                itemCount: transcriptEnd + (hasEndRow ? 1 : 0),
                // A surface card keeps its element when items above it change.
                findChildIndexCallback: (key) =>
                    switch (ChatSurfacesBinding.indexOfItemKey(
                      key,
                      displayMessages,
                    )) {
                      final int index => index + historyOffset,
                      null => null,
                    },
                itemBuilder: (context, index) {
                  if (index == transcriptEnd) {
                    if (_compacting) return const CompactionStatusRow();
                    if (modelProgressRow == null) {
                      // The pill lines up with the live card that grows out of it.
                      return NowLine(
                        state: nowRow!,
                        inset: _chatDensity.bubbleMargin.left,
                      );
                    }
                    return ModelProgressLine(
                      progress: modelProgressRow,
                      historyTokens: _contextSampleSource?.value?.used,
                      inset:
                          (_chatDensity.bubbleMargin +
                                  _chatDensity.bubblePadding)
                              .left,
                    );
                  }
                  if (historyOffset != 0 && index == 0) {
                    return Center(
                      child: TextButton(
                        key: const Key('chat-load-older'),
                        onPressed: _loadingOlder || _sending || _streaming
                            ? null
                            : _loadOlderMessages,
                        child: _loadingOlder
                            ? const ExpressiveLoadingIndicator()
                            : Text(context.l10n.load_more),
                      ),
                    );
                  }
                  final item = displayMessages[index - historyOffset];

                  if (item is ChatTurnFold) {
                    return TurnFoldLine(
                      key: ValueKey<String>('turn-fold-${item.id}'),
                      duration: item.duration,
                      stepCount: item.stepCount,
                      failureCount: item.failureCount,
                      unfolded: item.unfolded,
                      onTap: () => setState(
                        () => _turnFoldPins.pin(item.id, !item.unfolded),
                      ),
                    );
                  }
                  if (item is ChatLiveStepItem) {
                    return LiveStepCard(
                      key: ValueKey<String>(item.id),
                      item: item,
                      fallbackText: nowStep,
                      margin: EdgeInsets.symmetric(
                        horizontal: _chatDensity.bubbleMargin.left,
                        vertical: 4,
                      ),
                      onOpenCall: (call) => showActivityDetailSheet(
                        context,
                        step: call,
                        messages: _messages,
                      ),
                    );
                  }
                  if (item is ChatActivityStep) {
                    void open() => showActivityDetailSheet(
                      context,
                      step: item,
                      messages: _messages,
                    );
                    final key = ValueKey<String>('activity-${item.id}');
                    return item.isReasoning
                        ? ActivityRow.reasoning(
                            key: key,
                            headline: item.reasoningHeadline,
                            running: item.isRunning,
                            onTap: open,
                          )
                        : ActivityRow.tool(
                            key: key,
                            activity: item.activity!,
                            onTap: open,
                          );
                  }
                  if (item is ChatActivityGroupItem) {
                    return ActivityRow.group(
                      key: ValueKey<String>('activity-${item.id}'),
                      first: item.steps.first.activity!,
                      count: item.steps.length,
                      onTap: () => showActivityDetailSheet(
                        context,
                        group: item,
                        messages: _messages,
                      ),
                    );
                  }
                  if (item is ChatConnectionCardItem) {
                    return _buildConnectionCard(item);
                  }
                  if (item is ChatApprovalCardItem) {
                    return _buildApprovalCard(item);
                  }
                  if (item is ChatProcessCompleteItem) {
                    return ProcessCompleteRow(
                      key: ValueKey<String>(item.id),
                      item: item,
                    );
                  }
                  if (item is ChatTextOnlyMarkItem) {
                    // Starts where the reply's prose does.
                    return TextOnlyTurnMark(
                      key: ValueKey<String>(item.id),
                      inset:
                          _chatDensity.bubbleMargin.left +
                          _chatDensity.bubblePadding.left,
                    );
                  }
                  final threadItem = _threads.buildItem(
                    context,
                    item,
                    busy: _sending || _streaming,
                  );
                  if (threadItem != null) return threadItem;
                  final surfaceItem = _surfaces.buildItem(context, item);
                  if (surfaceItem != null) return surfaceItem;
                  if (item is List<GatewaySubagentActivity>) {
                    return GatewaySubagentCard(activities: item);
                  }
                  if (item is GatewayNotice &&
                      item.kind == GatewayNoticeKind.review) {
                    final id = 'notice:${item.identity}';
                    return ImprovementBubble(
                      key: ValueKey<String>(id),
                      notice: item,
                      expanded: _expandedNotices.contains(id),
                      onToggle: () => setState(() {
                        if (!_expandedNotices.remove(id)) {
                          _expandedNotices.add(id);
                        }
                      }),
                    );
                  }
                  if (item is GatewayNotice) {
                    return ActivityRow.notice(
                      key: ValueKey<String>('notice:${item.identity}'),
                      notice: item,
                      onTap: () => showActivityDetailSheet(
                        context,
                        notice: item,
                        messages: _messages,
                      ),
                    );
                  }

                  final msg = chatBubbleMessage(item);
                  // An item kind this build does not draw is skipped, never thrown.
                  if (msg == null) return const SizedBox.shrink();
                  final role = (msg['role'] as String?) ?? 'assistant';
                  final isUser = role == 'user';
                  final rawContent =
                      (msg['_display_content'] as String?) ??
                      stripToolResultText(messageContentToText(msg['content']));
                  // The referent block is for the agent, not the bubble (D5). A
                  // reply's quote is drawn above the user's words, apart from them.
                  final userMessage = isUser
                      ? splitReplyQuote(stripReferentContext(rawContent))
                      : null;
                  final content = userMessage?.body ?? rawContent;
                  // Regenerate resends the user's prompt; a reply to a turn the
                  // gateway started (a finished process, a thread report) has
                  // none, so it offers no Regenerate.
                  final retryPrompt = isUser
                      ? ''
                      : (msg['_retry_prompt']?.toString() ?? '');

                  final bubble = MessageBubble(
                    content: content,
                    isUser: isUser,
                    verbose: _verboseMode,
                    density: _chatDensity,
                    metadata: msg,
                    mediaReferencesFinal:
                        msg['_gateway_pending_response'] != true,
                    // User prose still does not parse MEDIA: tags. The client is
                    // also how a structured image_url gateway path downloads.
                    mediaFilesClient: () =>
                        widget.testMediaFilesClient?.call(_storedSessionKey) ??
                        RemoteFilesClient.fromConnection(
                          widget.connection,
                          sessionId: _storedSessionKey,
                        ),
                    onReadAloud: isUser
                        ? null
                        : () => _readAssistantText(content, announce: true),
                    onEdit: isUser
                        ? () =>
                              _editAndResend(content, quote: userMessage?.quote)
                        : null,
                    onRetry: retryPrompt.trim().isEmpty
                        ? null
                        : () => _retryPrompt(retryPrompt),
                    showReplyFooter: !isUser && footerReplies.shows(msg),
                    replyTimestamp: replyTimestampOf(
                      msg['timestamp'] ?? msg['_turn_ended_at'],
                    ),
                    onBranch: () => unawaited(_branchFromReply(msg)),
                    onReply: isUser
                        ? null
                        : () => _selectReplyQuote(msg, content),
                    replySelected:
                        !isUser &&
                        (_replyQuote?.isFrom(content, storedReplyRowId(msg)) ??
                            false),
                    replyQuote: userMessage?.quote,
                    timings: isUser ? null : _timingsFor(msg, content),
                  );
                  if (isUser) return bubble;
                  final routeError = RouteErrorSurface.tryParse(
                    msg[RouteErrorSurface.messageField],
                  );
                  final Widget reply = routeError == null
                      ? bubble
                      : _routeErrorReply(
                          routeError,
                          bubble: routeError.coversReply(content)
                              ? null
                              : bubble,
                          retryPrompt: retryPrompt,
                        );
                  // Where the canvas drawer finds a reply on screen (design D7).
                  return _CanvasReplyProbe(
                    message: replyRows?[msg['content']] ?? msg,
                    probes: _canvasReplyProbes,
                    newDivider:
                        _canvasDrawerShown &&
                        dividerRow != null &&
                        identical(replyRows?[msg['content']], dividerRow),
                    child: reply,
                  );
                },
              );
            },
          ),
        ),
      ),
    );
    // Always the same shape: a list that moved in the tree when a re-read
    // started would be built anew, at the top of the transcript.
    return Column(
      children: [
        if (_loading) const LinearProgressIndicator(),
        if (_error != null)
          MaterialBanner(
            content: Text(context.l10n.failed_to_load_messages),
            actions: [
              TextButton(
                onPressed: () => unawaited(_fetchMessages()),
                child: Text(context.l10n.retry),
              ),
            ],
          ),
        Expanded(
          key: const ValueKey<String>('chat-transcript'),
          child: KeyedSubtree(
            key: _transcriptKey,
            child: ChatVisualScope(
              history: _visual.historyFor(_messages),
              registry: _visual.registry,
              openFullView: _openArtifactFullView,
              openRevision: _openArtifactRevision,
              previewBuilder: widget.testArtifactPreviewBuilder,
              child: list,
            ),
          ),
        ),
      ],
    );
  }

  /// The completed assistant replies that get the reply footer: the last
  /// assistant message with text in each finished turn. A reply still
  /// streaming, a pending response and tool status get none.
  _ReplyFooterRows _replyFooterMessages() {
    final result = _ReplyFooterRows();
    Map<String, dynamic>? candidate;
    for (final message in _messages) {
      final role = message['role'];
      if (role == 'user' && message['display_kind'] == null) {
        if (candidate != null) result.add(candidate);
        candidate = null;
      } else if (role == 'assistant' &&
          !isReviewSummaryRow(message) &&
          message['_gateway_pending_response'] != true &&
          stripToolResultText(messageContentToText(message['content']))
              .trim()
              .isNotEmpty) {
        candidate = message;
      }
    }
    if (candidate != null && !_streaming && !_sending) result.add(candidate);
    return result;
  }

  /// Branch in new chat from one reply, then open the new stored chat. The
  /// boundary is the reply's stored row id, and the gateway must advertise
  /// exact branching; otherwise nothing is created and the user is told,
  /// rather than branching the whole chat (spec: Branch from a specific
  /// reply).
  Future<void> _branchFromReply(Map<String, dynamic> reply) async {
    final l10n = context.l10n;
    final gateway = _desktopGateway;
    // A new chat that recovery v2 owns has no legacy session; the legacy
    // client would create one (a stray empty parent) to branch from, and
    // recovery v2 offers no exact branch. Nothing is sent.
    final legacyOwned = replyBranchUsesLegacySession(
      widget.session,
      hasRecoverySession: _turnApplicationSession != null,
      legacyTransportFallback: _legacyTransportFallback,
    );
    final request = !legacyOwned
        ? null
        : widget.testReplyBranchRequest ??
              (gateway == null
                  ? null
                  : ({
                      required int throughMessageId,
                      required String idempotencyKey,
                    }) => gateway.branchSessionThroughReply(
                      sessionId: widget.session.id,
                      throughMessageId: throughMessageId,
                      idempotencyKey: idempotencyKey,
                    ));
    final ReplyBranchResult? branch;
    try {
      branch = await _replyBranches.branch(
        reply,
        request,
        // Retry keys never cross to another gateway or parent chat.
        scope: '${widget.connection.id}\u0000${widget.session.id}',
      );
    } on ReplyBranchException catch (error) {
      if (!mounted) return;
      if (error.failure == ReplyBranchFailure.notSaved) {
        // A live reply gets its stored row id only from history: read it
        // once the chat is idle, so the next tap has the id.
        _deferHistoryRefresh();
      }
      final text = switch (error.failure) {
        ReplyBranchFailure.unsupported => l10n.reply_branch_unavailable,
        ReplyBranchFailure.notSaved => l10n.reply_branch_not_saved,
        ReplyBranchFailure.refused => l10n.reply_branch_refused,
        ReplyBranchFailure.uncertain => l10n.reply_branch_uncertain,
        ReplyBranchFailure.failed => l10n.could_not_branch_chat(
          error.cause ?? error,
        ),
      };
      appNotices.error(text);
      return;
    }
    if (branch == null || !mounted) return;
    await _openBranchedChat(branch);
  }

  /// Opens the stored child a branch created, above this chat, so Back
  /// returns here. A failed row read still opens the child by its stored id.
  Future<void> _openBranchedChat(ReplyBranchResult branch) async {
    final open = widget.testOpenBranchedChat;
    if (open != null) {
      open(context, branch);
      return;
    }
    Session? session;
    try {
      final read = Session.fromJson(
        await _client.getSession(branch.storedSessionId),
      );
      if (read.id == branch.storedSessionId) session = read;
    } catch (_) {
      // Fall back to the identity the gateway returned.
    }
    final now = DateTime.now().millisecondsSinceEpoch / 1000;
    session ??= Session(
      id: branch.storedSessionId,
      title: branch.title,
      model: widget.session.model,
      source: widget.session.source,
      messageCount: 0,
      isActive: false,
      preview: '',
      startedAt: now,
      lastActive: now,
    );
    if (!mounted) return;
    final child = session;
    unawaited(
      pushRestorableChat(
        Navigator.of(context),
        connection: widget.connection,
        session: child,
        turnApplicationController: widget.turnApplicationController,
      ),
    );
  }

  /// Follows this chat's remaining-context samples: the gateway tracker
  /// keyed by this chat's id (bound socket and runtime session only).
  void _watchContextWindow() {
    final next =
        widget.testContextWindow ??
        _desktopGateway?.contextWindowFor(widget.session.id);
    if (identical(next, _contextSampleSource)) return;
    _contextSampleSource?.removeListener(_onContextSample);
    _contextSampleSource = next;
    next?.addListener(_onContextSample);
    _syncContextWindowView();
  }

  void _onContextSample() {
    if (!mounted) return;
    setState(_syncContextWindowView);
  }

  /// While the conversation is summarized the ring shows that instead of an
  /// amount; the timeline's own row stays the place that says so.
  void _syncContextWindowView() {
    if (_contextWindowDisposed) return;
    _contextWindowView.value = ContextWindowView(
      sample: _contextSampleSource?.value,
      compacting: _compactingValue,
    );
  }

  Future<void> _applySessionModelOverride(
    DesktopGatewayClient desktopGateway,
  ) async {
    final provider = _sessionProvider;
    final model = _sessionModel;
    if (!_sessionModelOverride || provider == null || model == null) return;
    await desktopGateway.setSessionModel(
      sessionId: widget.session.id,
      provider: provider,
      model: model,
    );
    final effort = _sessionReasoningEffort;
    if (effort != null) {
      await desktopGateway.setSessionReasoning(
        sessionId: widget.session.id,
        effort: effort,
      );
    }
  }
}

/// The raw transcript rows that get a reply footer. The transcript draws a
/// copy of each row (`buildChatDisplayItems` adds display keys), so a bubble
/// is matched to its row by carrying every one of the row's values, never
/// by text equality alone.
class _ReplyFooterRows {
  final Map<Object?, List<Map<String, dynamic>>> _byContent = HashMap(
    equals: identical,
    hashCode: identityHashCode,
  );

  void add(Map<String, dynamic> row) =>
      (_byContent[row['content']] ??= []).add(row);

  bool shows(Map<String, dynamic> bubble) {
    final rows = _byContent[bubble['content']];
    if (rows == null) return false;
    return rows.any(
      (row) =>
          identical(row, bubble) ||
          row.entries.every(
            (entry) =>
                bubble.containsKey(entry.key) &&
                identical(bubble[entry.key], entry.value),
          ),
    );
  }
}

class MessageBubble extends StatelessWidget {
  final String content;
  final bool isUser;
  final bool verbose;
  final ChatDensity density;
  final Map<String, dynamic> metadata;
  final Future<void> Function()? onReadAloud;
  final VoidCallback? onEdit;
  final Future<void> Function()? onRetry;
  final bool mediaReferencesFinal;

  /// Shows Copy, Branch in new chat, Reply and [replyTimestamp] below a
  /// completed assistant reply.
  final bool showReplyFooter;
  final DateTime? replyTimestamp;
  final VoidCallback? onBranch;

  /// Quotes this reply into the composer; null hides Reply.
  final VoidCallback? onReply;

  /// This reply is the one quoted in the composer.
  final bool replySelected;

  /// The Hermes reply this user message answered, drawn above [content].
  final ReplyQuote? replyQuote;

  /// Gateway files client factory for `MEDIA:` artifact cards. Assistant
  /// bubbles without it render `MEDIA:` tags as prose (e.g. transcript views
  /// with no session to resolve paths against — a same-path local file on
  /// the phone would be worse than a dead link).
  final RemoteFilesDataSource Function()? mediaFilesClient;

  const MessageBubble({
    super.key,
    required this.content,
    required this.isUser,
    this.verbose = false,
    this.density = ChatDensity.comfortable,
    this.metadata = const {},
    this.onReadAloud,
    this.onEdit,
    this.onRetry,
    this.mediaFilesClient,
    this.mediaReferencesFinal = true,
    this.showReplyFooter = false,
    this.replyTimestamp,
    this.onBranch,
    this.onReply,
    this.replySelected = false,
    this.replyQuote,
    this.timings,
  });

  /// The local model's timing line under this reply (hmy-zl8d).
  final ModelTurnTimings? timings;

  /// Copies the message verbatim. The in-app "Message copied" notice is
  /// behind [kShowCopyConfirmationSnackBar] (off); Android shows its own.
  Future<void> _copyMessage(BuildContext context) =>
      copyMessageText(context, content);

  MarkdownStyleSheet _messageStyleSheet(
    ThemeData theme, {
    required bool isUser,
    required Color assistantTextColor,
  }) {
    // Message text is bodyLarge (16/22, +0.25 tracking), a step above
    // activity rows (bodyMedium, 14/18, +0.125); bold and italic follow
    // the paragraph (chat-header-redesign D12). Inline code pins its
    // previous size, height and tracking (0.85 × 14 px, 20/14, +0.25) so
    // it does not inherit the tighter bodyMedium spacing.
    final prose = theme.textTheme.bodyLarge;
    return MarkdownStyleSheet(
      p: (isUser
          ? prose?.copyWith(
              color: hermesUserMessageForeground(theme.colorScheme),
            )
          : prose?.copyWith(color: assistantTextColor)),
      code: TextStyle(
        backgroundColor: isUser
            ? hermesUserMessageForeground(theme.colorScheme)
                  .withValues(alpha: 0.12)
            : theme.colorScheme.surfaceContainerHighest,
        fontFamily: 'monospace',
        fontSize: 14 * 0.85,
        height: 20 / 14,
        letterSpacing: HermesTypography.monoLetterSpacing,
        color: isUser ? hermesUserMessageForeground(theme.colorScheme) : null,
      ),
      a: TextStyle(
        color: isUser
            ? hermesUserMessageForeground(theme.colorScheme)
            : theme.colorScheme.primary,
      ),
      h1: isUser
          ? theme.textTheme.headlineSmall?.copyWith(
              color: hermesUserMessageForeground(theme.colorScheme),
            )
          : theme.textTheme.headlineSmall,
      h2: isUser
          ? theme.textTheme.titleLarge?.copyWith(
              color: hermesUserMessageForeground(theme.colorScheme),
            )
          : theme.textTheme.titleLarge,
      h3: isUser
          ? theme.textTheme.titleMedium?.copyWith(
              color: hermesUserMessageForeground(theme.colorScheme),
            )
          : theme.textTheme.titleMedium,
      blockquote: TextStyle(
        color: isUser
            ? hermesUserMessageForeground(theme.colorScheme)
            : theme.colorScheme.onSurfaceVariant,
        fontStyle: FontStyle.italic,
      ),
      blockquoteDecoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color: isUser
                ? hermesUserMessageForeground(theme.colorScheme)
                      .withValues(alpha: 0.65)
                : theme.colorScheme.primary,
            width: 3,
          ),
        ),
      ),
      em: isUser
          ? prose?.copyWith(
              fontStyle: FontStyle.italic,
              color: hermesUserMessageForeground(theme.colorScheme),
            )
          : prose?.copyWith(fontStyle: FontStyle.italic),
      strong: isUser
          ? prose?.copyWith(
              fontWeight: FontWeight.bold,
              color: hermesUserMessageForeground(theme.colorScheme),
            )
          : prose?.copyWith(fontWeight: FontWeight.bold),
      // Wide tables scroll sideways in their own box instead of squeezing
      // their columns (artboard 31).
      tableHeadAlign: TextAlign.start,
      tableColumnWidth: MarkdownTables.columnWidth,
      tableBorder: MarkdownTables.border(theme.colorScheme),
      tableCellsPadding: MarkdownTables.cellPadding,
    );
  }

  /// Splits assistant text on `MEDIA:` refs (when a files client is
  /// available) and renders each piece: prose through the markdown/code-block
  /// pipeline, standalone-line refs as download cards. Code fences are split
  /// out FIRST and stay verbatim — a `MEDIA:` example inside a code block is
  /// documentation, not a delivery. Mid-line refs stay in the prose as
  /// markdown links so they never fragment a list item or table row.
  /// Structured `image_url` parts are drawn as pixels instead of the `[Image]`
  /// text extraction; user prose still does not parse `MEDIA:` tags.
  ///
  /// Each prose run is directly selectable in place (a long press selects
  /// the word under the finger); code blocks and media cards stay outside
  /// the selection region and keep their own gestures.
  List<Widget> _renderContent(
    BuildContext context,
    ThemeData theme,
    bool isUser,
    Color assistantTextColor, {
    VoidCallback? openCopyPill,
  }) {
    final styleSheet = _messageStyleSheet(
      theme,
      isUser: isUser,
      assistantTextColor: assistantTextColor,
    );
    // MEDIA: parsing stays assistant-only even when a user bubble has a
    // files client for a structured gateway image path.
    final filesClient = !isUser ? mediaFilesClient : null;
    final messageActionsLabel = context.l10n.message_actions;
    Widget prose(String text) => text.trim().isEmpty
        ? const SizedBox.shrink()
        : MessageSelectionArea(
            onMessageActions: () => unawaited(_showActions(context)),
            messageActionsLabel: messageActionsLabel,
            // Your own messages: a long press on the prose opens the Copy
            // pill instead of selecting a word.
            onLongPress: openCopyPill,
            child: MarkdownBody(
              data: text,
              selectable: false,
              styleSheet: styleSheet,
              onTapLink: filesClient == null
                  ? null
                  : (linkText, href, title) {
                      final path = href == null
                          ? null
                          : mediaPathFromArtifactHref(href);
                      if (path == null) return;
                      unawaited(
                        downloadAndShareMediaFile(
                          filesClient: filesClient,
                          ref: MediaTagRef(path: path),
                        ).catchError((Object e) {
                          debugPrint('media link download failed: $e');
                        }),
                      );
                    },
            ),
          );

    final parseMedia = filesClient != null;
    final mediaOccurrences = <String, int>{};

    List<Widget> renderProse(String text) {
      if (!parseMedia) return [prose(text)];
      final segments = splitMediaTags(text, isFinal: mediaReferencesFinal);
      if (!segments.any((s) => s.isMedia)) {
        return [
          prose(inlineMediaTagsAsLinks(text, isFinal: mediaReferencesFinal)),
        ];
      }
      final widgets = <Widget>[];
      for (final segment in segments) {
        if (segment.isMedia) {
          final path = segment.media!.path;
          final occurrence = mediaOccurrences.update(
            path,
            (value) => value + 1,
            ifAbsent: () => 0,
          );
          widgets.add(
            MediaArtifactCard(
              // The occurrence ordinal keeps repeated paths unique while
              // remaining stable as a streamed suffix grows.
              key: ValueKey((path, occurrence)),
              ref: segment.media!,
              filesClient: filesClient,
              // Inline HTML previews mount only once the message is final.
              allowPreview: mediaReferencesFinal,
            ),
          );
        } else if (segment.text.trim().isNotEmpty) {
          // Inline refs (mid-line) become markdown links in place.
          widgets.add(
            prose(
              inlineMediaTagsAsLinks(
                segment.text,
                isFinal: mediaReferencesFinal,
              ),
            ),
          );
        }
      }
      return widgets;
    }

    List<Widget> renderText(String text) {
      final blocks = splitMarkdownCodeBlocks(text);
      return [
        for (final block in blocks)
          if (block is MarkdownCodeBlock)
            block
          else
            ...renderProse(block as String),
      ];
    }

    final pieces = chatDisplayPieces(metadata['content']);
    if (isUser && pieces.any((piece) => piece is ChatImagePiece)) {
      // Sent photos: each run of contiguous images wraps left to right at
      // the bubble's width, in attachment order (design D9).
      var runIndex = 0;
      return [
        for (final segment in groupSentImageRuns(
          pieces,
          isBlank: (piece) => _pieceText(piece).trim().isEmpty,
        ))
          if (segment is SentTextSegment)
            ...renderText(_pieceText(segment.piece))
          else if (segment is SentImageRunSegment)
            SentImageWrap(
              key: ValueKey(('sent-image-run', runIndex++)),
              afterText: segment.afterText,
              children: [
                for (final image in segment.images)
                  ChatInlineImageView(
                    image: image,
                    filesClient: mediaFilesClient,
                    allowPreview: mediaReferencesFinal,
                    userAuthored: true,
                    inRun: true,
                    // A long press on a photo opens the Copy pill too.
                    onLongPress:
                        openCopyPill ?? () => unawaited(_showActions(context)),
                  ),
              ],
            ),
      ];
    }
    if (pieces.any((piece) => piece is ChatImagePiece)) {
      return [
        for (final piece in pieces)
          if (piece is ChatTextPiece && _pieceText(piece).trim().isNotEmpty)
            ...renderText(_pieceText(piece))
          else if (piece is ChatImagePiece)
            ChatInlineImageView(
              image: piece.image,
              filesClient: mediaFilesClient,
              allowPreview: mediaReferencesFinal,
              // Only photos the user attached become rounded-square thumbnails.
              userAuthored: isUser,
              // Caption prose owns the bubble's long press for selection, so
              // the drawn image carries the message actions itself (the
              // Copy pill on the user's own bubbles).
              onLongPress:
                  openCopyPill ?? () => unawaited(_showActions(context)),
            ),
      ];
    }

    return renderText(content);
  }

  /// A text part as drawn: a user's quote and referent block are not part
  /// of their words.
  String _pieceText(ChatTextPiece piece) => isUser && replyQuote != null
      ? splitReplyQuote(stripReferentContext(piece.text)).body
      : piece.text;

  Future<void> _showActions(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      // The sheet scrolls: at large text scales four 48 dp tiles plus the
      // header exceed the default sheet height, and an action a user cannot
      // reach is worse than one that scrolls.
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(
                  context.l10n.message_actions,
                  style: Theme.of(sheetContext).textTheme.titleSmall,
                ),
              ),
              _actionTile(
                sheetContext,
                label: context.l10n.copy_message,
                tooltip: context.l10n.copy_message,
                icon: HermesIcons.copy,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  unawaited(_copyMessage(context));
                },
              ),
              if (onReadAloud != null)
                _actionTile(
                  sheetContext,
                  label: context.l10n.read_aloud,
                  tooltip: context.l10n.read_aloud,
                  icon: HermesIcons.volumeUp,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    unawaited(onReadAloud!());
                  },
                ),
              if (onEdit != null)
                _actionTile(
                  sheetContext,
                  label: context.l10n.edit_and_resend,
                  tooltip: context.l10n.edit_and_resend,
                  icon: HermesIcons.edit,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    onEdit!();
                  },
                ),
              if (onRetry != null)
                _actionTile(
                  sheetContext,
                  label: context.l10n.regenerate_response,
                  tooltip: context.l10n.regenerate_response,
                  icon: HermesIcons.refresh,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    unawaited(onRetry!());
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionTile(
    BuildContext context, {
    required String label,
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Semantics(
      label: label,
      button: true,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: ListTile(
          leading: Icon(icon),
          title: Text(label),
          minTileHeight: 48,
          onTap: onTap,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Bubble colors
    final userBubbleColor = hermesUserMessageBubbleBackground(
      theme.colorScheme,
    );
    final assistantTextColor = theme.colorScheme.onSurface;

    // Collect extra metadata for verbose mode
    final List<String> metaLines = [];
    if (verbose) {
      final role = (metadata['role'] as String?) ?? 'unknown';
      metaLines.add('role: $role');
      // Show any extra fields that aren't role/content
      for (final entry in metadata.entries) {
        if (entry.key == 'role' || entry.key == 'content') continue;
        final value = entry.value?.toString() ?? 'null';
        if (value.length > 80) {
          metaLines.add('${entry.key}: ${value.substring(0, 80)}…');
        } else {
          metaLines.add('${entry.key}: $value');
        }
      }
    }

    // Your own messages: a long press anywhere on the bubble (padding,
    // label, prose and photos) opens the Copy pill (hmy-35tl), anchored to
    // the painted bubble, whose context the builder below records.
    BuildContext? bubbleSurface;
    final VoidCallback? openCopyPill = isUser
        ? () => unawaited(
            showMessageCopyPill(
              bubbleSurface ?? context,
              // Copies with no notice: copying is obvious (hmy-35tl).
              text: content,
            ),
          )
        : null;
    final body = _renderContent(
      context,
      theme,
      isUser,
      assistantTextColor,
      openCopyPill: openCopyPill,
    );
    final hasProse = body.any((widget) => widget is MessageSelectionArea);
    // A reply footer starts right under the reply's last line; it owns the
    // gap from there (see ReplyFooter.glyphTop), so the reply drops its own
    // trailing space instead of pushing the actions toward the next item.
    final attachFooter = showReplyFooter && !isUser;

    final bubblePadding = attachFooter
        ? density.bubblePadding.copyWith(bottom: 0)
        : density.bubblePadding;
    final bubbleMargin = attachFooter
        ? density.bubbleMargin.copyWith(bottom: 0)
        : density.bubbleMargin;
    final bubbleContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Role header keeps user and assistant prose clearly separated.
        // Compact density drops it: alignment and colour already identify
        // the speaker, and the label costs a line per message.
        if (density.showsSenderLabel)
          Padding(
            padding: EdgeInsets.only(bottom: density.senderLabelGap),
            child: Text(
              isUser ? 'You' : 'Hermes',
              style: theme.textTheme.labelSmall?.copyWith(
                color: isUser
                    ? hermesUserMessageForeground(theme.colorScheme)
                          .withValues(alpha: 0.75)
                    : theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ),
        // Verbose metadata header
        if (metaLines.isNotEmpty) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color:
                  (isUser
                          ? hermesUserMessageForeground(theme.colorScheme)
                          : theme.colorScheme.onSurface)
                      .withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: metaLines
                  .map(
                    (line) => Text(
                      line,
                      style: TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                        color: isUser
                            ? hermesUserMessageForeground(theme.colorScheme)
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
        // The Hermes reply this message answered, apart from the
        // user's own words and outside their selectable prose.
        if (isUser && replyQuote != null)
          Padding(
            padding: EdgeInsets.only(
              bottom: body.any((widget) => widget is! SizedBox) ? 6 : 0,
            ),
            child: ReplyQuoteView(
              key: ReplyQuoteView.sentKey,
              quote: replyQuote!,
              maxLines: 4,
              background: hermesUserMessageForeground(theme.colorScheme)
                  .withValues(alpha: 0.08),
              foreground: hermesUserMessageForeground(theme.colorScheme),
            ),
          ),
        // Assistant `MEDIA:` refs become file cards. Structured image
        // parts render as pixels. User prose never parses MEDIA: — quoted
        // tags in a prompt must stay verbatim.
        ...body,
        if (!attachFooter) SizedBox(height: density.bodyBottomGap),
      ],
    );

    final bubble = GestureDetector(
      key: const Key('message-bubble'),
      // Your own messages: a long press anywhere on the bubble (padding and
      // label included) opens the Copy pill; prose and photos forward their
      // long press to it as well. Hermes replies: prose owns the long press
      // (it selects text in place, and its toolbar carries the message
      // actions), so only a reply with no prose opens the actions here and
      // two long-press recognizers never compete for the same text.
      onLongPress:
          openCopyPill ?? (hasProse ? null : () => _showActions(context)),
      behavior: HitTestBehavior.opaque,
      // Material 3 Expressive chat (design D7): your messages are bubbles
      // with a tighter corner on the sender side; Hermes replies are
      // full-width prose with no bubble, which reads better for long
      // markdown and code.
      child: isUser
          ? Padding(
              padding: bubbleMargin,
              child: Builder(
                builder: (surface) {
                  bubbleSurface = surface;
                  return Container(
                    constraints: BoxConstraints(
                      maxWidth:
                          MediaQuery.of(context).size.width -
                          density.maxWidthInset,
                    ),
                    padding: bubblePadding,
                    decoration: BoxDecoration(
                      color: userBubbleColor,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(density.bubbleRadius + 6),
                        topRight: Radius.circular(density.bubbleRadius + 6),
                        bottomLeft: Radius.circular(density.bubbleRadius + 6),
                        bottomRight: const Radius.circular(6),
                      ),
                    ),
                    child: bubbleContent,
                  );
                },
              ),
            )
          : Container(
              margin: bubbleMargin,
              constraints: const BoxConstraints(maxWidth: double.infinity),
              padding: bubblePadding,
              child: bubbleContent,
            ),
    );

    // The local model's timing line, quiet under the reply (hmy-zl8d).
    final timingLine = isUser || timings == null
        ? null
        : ModelTimingLine(
            timings: timings!,
            inset: (density.bubbleMargin + density.bubblePadding).left,
          );

    // Screen readers reach every message action straight from the message
    // (TalkBack's actions menu), without selecting text first.
    final l10n = context.l10n;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Semantics(
        container: true,
        // Compact drops the visible label, but the speaker is still
        // information: keep it for screen readers instead of removing it.
        label: density.showsSenderLabel ? null : (isUser ? 'You' : 'Hermes'),
        customSemanticsActions: {
          // Copies straight away and says "Copied" (no visual notice); a
          // screen reader does not need the pill.
          CustomSemanticsAction(label: l10n.copy_message): () =>
              unawaited(copyMessageForAccessibility(context, content)),
          if (onReadAloud != null)
            CustomSemanticsAction(label: l10n.read_aloud): () =>
                unawaited(onReadAloud!()),
          CustomSemanticsAction(label: l10n.edit_and_resend): ?onEdit,
          if (onRetry != null)
            CustomSemanticsAction(label: l10n.regenerate_response): () =>
                unawaited(onRetry!()),
        },
        child: attachFooter || timingLine != null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  bubble,
                  ?timingLine,
                  if (attachFooter)
                    ReplyFooter(
                      contentInset:
                          (density.bubbleMargin + density.bubblePadding).left,
                      timestamp: replyTimestamp,
                      onCopy: () => unawaited(_copyMessage(context)),
                      onBranch: onBranch,
                      onReply: onReply,
                      replySelected: replySelected,
                    ),
                ],
              )
            : bubble,
      ),
    );
  }
}

/// Wraps an assistant reply in the transcript so the canvas drawer can
/// tell whether it is on screen, and draws the "New" line above the first
/// unread reply when the drawer opens (openspec android-canvas-chat-drawer,
/// D7).
class _CanvasReplyProbe extends StatelessWidget {
  const _CanvasReplyProbe({
    required this.message,
    required this.probes,
    required this.newDivider,
    required this.child,
  });

  final Map<String, dynamic> message;
  final Expando<BuildContext> probes;
  final bool newDivider;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    probes[message] = context;
    if (!newDivider) return child;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [const CanvasChatNewDivider(), child],
    );
  }
}

import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_3_expressive/material_3_expressive.dart'
    show M3EFab, M3EFabSize;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'core/widgets/hermes_components.dart';
import 'core/widgets/keyboard_inset_guard.dart';
import 'core/widgets/pending_approvals_inbox.dart';
import 'core/services/pending_approval_inbox.dart';
import 'core/services/app_notices.dart';
import 'core/services/approval_notice.dart';
import 'core/widgets/approval_notice.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'core/services/android_launch_intent_service.dart';
import 'core/services/android_share_intent_service.dart';
import 'core/services/appearance_preferences.dart';
import 'core/services/composer_draft_store.dart';
import 'core/services/config_backup.dart';
import 'core/services/config_backup_io.dart';
import 'core/services/config_backup_service.dart';
import 'core/services/connection_keepalive_service.dart';
import 'core/services/connection_manager.dart';
import 'core/services/gateway_turn_application_controller.dart';
import 'core/services/local_chat_pin_store.dart';
import 'core/services/notification_prefs.dart';
import 'core/services/text_size_preference.dart';
import 'core/services/turn_notification_service.dart';
import 'core/screens/restorable_routes.dart';
import 'core/screens/workspace_screen.dart';
import 'core/theme/hermes_theme.dart';
import 'core/theme/legacy_material.dart';
import 'core/utils/responsive.dart';
import 'core/widgets/config_backup_card.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:hermes_android/core/l10n/l10n.dart';

import 'core/expressive/expressive.dart';
import 'core/surfaces/surfaces_preference.dart';
import 'core/chat_icons/chat_icon_settings.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw under transparent system bars; hermesSystemUiStyle sets their icons.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const StartupApp());
}

/// Draws a Flutter frame before reading preferences or Android Keystore.
/// The connection store must still finish migration and credential hydration
/// before Home can access any saved connection.
class StartupApp extends StatefulWidget {
  const StartupApp({super.key, this.createConnectionManager});

  /// The production path uses [ConnectionManager.create]; tests can hold a
  /// real credential read pending without depending on the platform Keystore.
  final Future<ConnectionManager> Function(SharedPreferences)?
  createConnectionManager;

  @override
  State<StartupApp> createState() => _StartupAppState();
}

class _StartupAppState extends State<StartupApp> {
  final _shareIntents = AndroidShareIntentService();
  final _launchIntents = AndroidLaunchIntentService();
  SharedPreferences? _prefs;
  ConnectionManager? _connManager;
  Object? _startupError;

  Future<ConnectionManager> _createConnectionManager(SharedPreferences prefs) =>
      widget.createConnectionManager?.call(prefs) ??
      ConnectionManager.create(prefs);

  @override
  void initState() {
    super.initState();
    // A pending secure-store read must not keep the native splash on screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_initialize());
    });
  }

  Future<void> _initialize() async {
    late SharedPreferences prefs;
    ConnectionManager? connManager;
    Object? startupError;
    // Preferences/Keystore and the two Android intent channels are
    // independent. Start all three after the first frame, but do not mount
    // Home until both the credential load and initial intents have finished.
    await Future.wait<void>([
      () async {
        prefs = await SharedPreferences.getInstance();
        try {
          connManager = await _createConnectionManager(prefs);
        } catch (error) {
          // A corrupt connection entry or a Keystore fault must lead to the
          // existing reset/retry screen, never to Home with unhydrated secrets.
          startupError = error;
        }
      }(),
      _shareIntents.initialize(),
      _launchIntents.initialize(),
    ]);
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _connManager = connManager;
      _startupError = startupError;
    });
  }

  @override
  Widget build(BuildContext context) {
    final prefs = _prefs;
    if (prefs != null) {
      final connManager = _connManager;
      if (connManager != null) {
        return HermesApp(
          connManager: connManager,
          shareIntents: _shareIntents,
          launchIntents: _launchIntents,
        );
      }
      return _StartupRecoveryApp(
        prefs: prefs,
        error: _startupError,
        createConnectionManager: _createConnectionManager,
        onRecovered: (manager) {
          if (mounted) setState(() => _connManager = manager);
        },
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: hermesTheme(Brightness.light),
      darkTheme: hermesTheme(Brightness.dark),
      home: const Scaffold(body: Center(child: ExpressiveLoadingIndicator())),
    );
  }
}

/// Minimal recovery surface shown when the connection store could not be
/// loaded at launch. Offers to wipe the damaged saved-connections metadata
/// (and only that key) and retry, rather than dying silently.
class _StartupRecoveryApp extends StatelessWidget {
  static final GlobalKey _rootKey = GlobalKey();

  const _StartupRecoveryApp({
    required this.prefs,
    required this.error,
    required this.createConnectionManager,
    required this.onRecovered,
  });

  final SharedPreferences prefs;
  final Object? error;
  final Future<ConnectionManager> Function(SharedPreferences)
  createConnectionManager;
  final ValueChanged<ConnectionManager> onRecovered;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: preferredSupportedLocales(),
      localeListResolutionCallback: resolvePreferredLocale,
      home: Builder(
        key: _rootKey,
        builder: (context) => Scaffold(
          body: SafeArea(
            child: HeaderNoticeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(HermesIcons.storage, size: 48),
                      const SizedBox(height: 16),
                      Text(
                        context
                            .l10n
                            .hermes_could_not_load_your_saved_connections,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.l10n
                            .the_local_connection_store_looks_damaged_you_can_reset_the(
                              error.runtimeType,
                            ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: () async {
                          try {
                            await prefs.remove('saved_connections');
                            final retry = await createConnectionManager(prefs);
                            onRecovered(retry);
                          } catch (retryError) {
                            // Re-read the key after the await: the recovery
                            // screen may already have been replaced by the
                            // retried app.
                            final rootContext = _rootKey.currentContext;
                            if (rootContext != null) {
                              // The context is re-read from the root key after
                              // the await and null-checked immediately above.
                              appNotices.error(
                                // ignore: use_build_context_synchronously
                                rootContext.l10n
                                    .reset_failed_the_secure_storage_may_need_reinstall(
                                      retryError,
                                    ),
                              );
                            }
                          }
                        },
                        icon: const Icon(HermesIcons.restartAlt),
                        label: Text(context.l10n.reset_saved_connections),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HermesApp extends StatefulWidget {
  final ConnectionManager connManager;
  final AndroidShareIntentService? shareIntents;
  final AndroidLaunchIntentService? launchIntents;
  const HermesApp({
    required this.connManager,
    this.shareIntents,
    this.launchIntents,
    super.key,
  });

  @override
  State<HermesApp> createState() => HermesAppState();

  static ThemeMode getThemeMode(SharedPreferences prefs) {
    return AppearancePreferences.themeModeFromStorage(
      prefs.getString(AppearancePreferences.themeModeKey),
    );
  }

  static Future<void> setThemeMode(SharedPreferences prefs, ThemeMode mode) {
    return AppearancePreferences(prefs).setThemeMode(mode);
  }

  static TextSizePreference getTextSizePreference(SharedPreferences prefs) {
    return TextSizePreferenceStore(prefs).read();
  }
}

/// Tracks the root navigator's stack by route so notification-driven pushes
/// can tell whether their route is already on it. `ModalRoute.of` on the
/// navigator's overlay context is always null for the root navigator, and the
/// approval sheet is a route ABOVE the chat it belongs to, so neither "the
/// overlay context" nor "the top route's name" alone can answer that.
class RootRouteTracker extends NavigatorObserver {
  final List<Route<dynamic>> _stack = [];

  bool containsNamed(String name) =>
      _stack.any((route) => route.settings.name == name);

  bool get hasNotificationRoute => _stack.any(
    (route) => route.settings.name?.startsWith('notification-') == true,
  );

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.add(route);
    super.didPush(route, previousRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.remove(route);
    super.didPop(route, previousRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.remove(route);
    super.didRemove(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) _stack.remove(oldRoute);
    if (newRoute != null) _stack.add(newRoute);
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }
}

class HermesAppState extends State<HermesApp> with WidgetsBindingObserver {
  late final GatewayTurnApplicationController _turnApplicationController;

  /// Observes the root navigator so notification pushes can detect a route
  /// they already own (see [_openNotificationSession]).
  final RootRouteTracker _routeTracker = RootRouteTracker();

  /// Android foreground keep-alive: while the app is backgrounded with an
  /// unresolved chat turn, a foreground service holds the process so
  /// heartbeat timers keep firing and the WebSocket survives minimization.
  /// Bounded to active turns — an idle connection never earns a persistent
  /// notification.
  final ConnectionKeepAliveService _keepAlive = ConnectionKeepAliveService();

  Object? _keepAliveTurnActivityToken;

  /// Pushes from the app root (notification taps) need a navigator below the
  /// MaterialApp this state builds.
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  /// Lets the root surface pending approvals on any screen, not only on the
  /// owning chat (permission dialogs otherwise appear only after a back tap).

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppearancePreferences(widget.connManager.prefs).read();
    ChatIconPreferences(widget.connManager.prefs).read();
    SurfacesPreferenceStore(widget.connManager.prefs).read();
    SurfaceInspectorPreferenceStore(widget.connManager.prefs).read();
    _turnApplicationController = GatewayTurnApplicationController();
    _approvalNotice = ApprovalNoticeController();
    // The keep-alive follows the work: a turn settling (or starting) while
    // backgrounded must end (or earn) the foreground service immediately,
    // not wait for the next resume.
    _keepAliveTurnActivityToken = _turnApplicationController
        .addTurnActivityListener(
          () => _keepAlive.onTurnActivityChanged(
            _turnApplicationController.hasActiveTurn,
          ),
        );
    unawaited(NotificationPrefsStore.load());
    notificationResponseHandler = _handleNotificationResponse;
    // A notification that launched a terminated app carries its tap/action in
    // the platform's launch details; route it once the first frame is up.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final initial = await TurnNotificationService.shared
          .takeInitialNotificationResponse();
      if (initial != null && mounted) _handleNotificationResponse(initial);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _keepAlive.onAppLifecycleState(
      state,
      hasActiveTurn: _turnApplicationController.hasActiveTurn,
    );
  }

  /// The connection a notification response should act on: the last one the
  /// user opened, or the only configured one.
  SavedConnection? _notificationConnection() {
    final connections = widget.connManager.getConnections();
    final lastId = widget.connManager.prefs.getString(
      HomeScreenState._lastConnectionKey,
    );
    final preferred = connections
        .where((connection) => connection.id == lastId)
        .firstOrNull;
    return preferred ?? (connections.length == 1 ? connections.single : null);
  }

  String? _lastNotificationTapKey;
  DateTime? _lastNotificationTapAt;

  /// Routes a notification tap (or one of its action buttons) into the app.
  ///
  /// Approval actions answer through the turn controller when it owns the
  /// request; otherwise the action is left pending for the chat that does, and
  /// every response lands the user on the session the notification was about.
  void _handleNotificationResponse(NotificationResponse response) {
    // A cold-launch tap is delivered twice on some Android/plugin builds —
    // once via getNotificationAppLaunchDetails, once via
    // onDidReceiveNotificationResponse. Handling it twice pushes the session
    // route twice, and the second push covers the approval sheet the first
    // chat opened (the card "disappears" until back is pressed). Dedupe.
    final tapKey = '${response.id}|${response.actionId}|${response.payload}';
    final now = DateTime.now();
    if (tapKey == _lastNotificationTapKey &&
        _lastNotificationTapAt != null &&
        now.difference(_lastNotificationTapAt!) < const Duration(seconds: 5)) {
      return;
    }
    _lastNotificationTapKey = tapKey;
    _lastNotificationTapAt = now;
    final route = NotificationRoute.fromResponse(response);
    // An explicit connection id must resolve: falling back to another backend
    // could answer an approval against the wrong gateway. Only legacy
    // payloads without an id use the last-opened connection.
    final hasExplicitConnection =
        route.connectionId != null && route.connectionId!.isNotEmpty;
    final connection = hasExplicitConnection
        ? _connectionById(route.connectionId)
        : _notificationConnection();
    if (connection == null) return;

    // Card-only approvals are posted without actions; a choice arriving for
    // one anyway (stale or forged intent) is ignored and only opens the chat.
    final choice = route.cardOnly ? null : route.approvalChoice;
    final sessionId = route.sessionId;
    final requestId = route.requestId;
    if (sessionId != null && requestId != null) {
      // Bring the request's inline card into view in the chat that opens.
      // Revealing only scrolls; a body tap never answers anything.
      requestApprovalReveal(
        ApprovalRevealRequest(
          connectionId: connection.id,
          sessionId: sessionId,
          requestId: requestId,
          gatewayRequestId: route.gatewayRequestId,
        ),
      );
    }
    if (choice != null && sessionId != null && requestId != null) {
      final approval = PendingNotificationApproval(
        // Saved connection ids remain distinct even when two profiles point
        // at the same endpoint with different credentials or gateway profiles.
        connectionId: connection.id,
        sessionId: sessionId,
        requestId: requestId,
        choice: choice,
      );
      try {
        final session = _turnApplicationController.sessionFor(connection);
        unawaited(
          session
              .tryRespondToApproval(
                sessionId: sessionId,
                choice: choice,
                requestId: requestId,
              )
              .then((answered) {
                // The request belongs to an open chat's route-local gateway:
                // leave it pending so that screen answers it normally.
                if (!answered) {
                  addPendingNotificationApproval(approval);
                  return;
                }
                // Acknowledged: the chat's inline card shows the outcome.
                recordAnsweredNotificationApproval(approval);
              })
              .catchError((_) {
                // A throw is unresolved, not answered: keep the tap pending
                // so the owning chat can still answer it.
                addPendingNotificationApproval(approval);
              }),
        );
      } catch (_) {
        // A closed controller cannot answer; the owning chat still can.
        addPendingNotificationApproval(approval);
      }
    }

    unawaited(_openNotificationSession(connection, sessionId));
  }

  /// The connection a payload names, or null when it no longer exists.
  SavedConnection? _connectionById(String? id) {
    if (id == null || id.isEmpty) return null;
    return widget.connManager
        .getConnections()
        .where((connection) => connection.id == id)
        .firstOrNull;
  }

  /// The app-wide "Approval waiting" pill (hmy-jd3k). It replaces the
  /// floating snackbars: nothing is shown while the waiting card's chat is
  /// the screen in front, and elsewhere a pill under the page header points
  /// at that chat. Answering still happens only on the chat's card.
  late final ApprovalNoticeController _approvalNotice;

  /// Review on the notice: the chat at its card, or the list of what waits
  /// when more than one request waits elsewhere.
  void _reviewApprovalNotice(ApprovalNoticeState state) {
    final item = state.item;
    if (state.waitingElsewhere > 1 && state.onlyApprovals) {
      _showApprovalInbox();
      return;
    }
    final open = item.open;
    if (open != null) {
      // A question or secret card (hmy-v3iy): its chat is open underneath
      // whatever covers it. Bring it back and scroll to the card; nothing
      // is answered.
      requestApprovalReveal(
        ApprovalRevealRequest(
          connectionId: item.connectionId,
          sessionId: item.sessionId,
          requestId: item.requestId,
        ),
      );
      open();
      return;
    }
    final connection = _connectionById(item.connectionId);
    if (connection == null) return;
    // Reveal only scrolls to the card; it never answers.
    requestApprovalReveal(
      ApprovalRevealRequest(
        connectionId: item.connectionId,
        sessionId: item.sessionId,
        requestId: item.requestId,
        gatewayRequestId: item.gatewayRequestId,
      ),
    );
    unawaited(_openNotificationSession(connection, item.sessionId));
  }

  void _showApprovalInbox() {
    pendingApprovalInbox.pruneExpired(DateTime.now());
    final navigatorContext = _navigatorKey.currentContext;
    if (navigatorContext == null) return;
    showModalBottomSheet<void>(
      context: navigatorContext,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: PendingApprovalsInbox(
          inbox: pendingApprovalInbox,
          onOpen: (item) {
            Navigator.of(sheetContext).pop();
            final connection = _connectionById(item.connectionId);
            if (connection == null) return;
            // Reveal only scrolls to the card; it never answers.
            requestApprovalReveal(
              ApprovalRevealRequest(
                connectionId: item.connectionId,
                sessionId: item.sessionId,
                requestId: item.gatewayRequestId,
                gatewayRequestId: item.gatewayRequestId,
              ),
            );
            unawaited(_openNotificationSession(connection, item.sessionId));
          },
        ),
      ),
    );
  }

  /// Opens the chat a notification was about; falls back to the workspace when
  /// the session cannot be fetched (deleted, or outside the recent list).
  Future<void> _openNotificationSession(
    SavedConnection connection,
    String? sessionId,
  ) async {
    Session? session;
    if (sessionId != null && sessionId.isNotEmpty) {
      ApiClient? client;
      try {
        client = ApiClient(
          baseUrl: connection.baseUrl,
          apiKey: connection.apiKey,
          pathPrefix: connection.gatewayPrefix ?? '',
        );
        session = await client.getSessionById(sessionId);
      } catch (_) {
        session = null;
      } finally {
        client?.close();
      }
    }
    if (!mounted) return;
    widget.connManager.prefs.setString(
      HomeScreenState._lastConnectionKey,
      connection.id,
    );
    if (session == null) {
      // Named per connection+session so a repeated open of the same
      // notification (Review action, second tap) is recognised as the route
      // this call already pushed, never stacked on top of it.
      final workspaceRouteName =
          'notification-workspace:${connection.id}:${sessionId ?? ''}';
      if (_routeTracker.containsNamed(workspaceRouteName)) return;
      final navigator = _navigatorKey.currentState;
      if (navigator == null) return;
      unawaited(
        pushRestorableWorkspace(
          navigator,
          connection: connection,
          routeName: workspaceRouteName,
          builder: (_) => WorkspaceScreen(
            connection: connection,
            turnApplicationController: _turnApplicationController,
          ),
        ),
      );
      return;
    }
    // Never stack a second copy of the same chat: the top route showing this
    // session would cover the approval sheet the first copy opened. The sheet
    // itself is a route above the chat, so consult the whole stack.
    final chatRouteName = 'notification-chat:${connection.id}:${session.id}';
    if (_routeTracker.containsNamed(chatRouteName)) return;
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    unawaited(
      pushRestorableChat(
        navigator,
        connection: connection,
        session: session,
        turnApplicationController: _turnApplicationController,
        routeName: chatRouteName,
        overHome: true,
      ),
    );
  }

  Future<void> setTextSizePreference(TextSizePreference preference) async {
    await TextSizePreferenceStore(widget.connManager.prefs).save(preference);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // The wallpaper palette on Android 12+; null elsewhere, which falls back
    // to the seeded scheme inside hermesColorScheme. Appearance changes from
    // Settings or a config restore arrive through appearanceSelection.
    return ValueListenableBuilder<AppearanceSettings>(
      valueListenable: appearanceSelection,
      builder: (context, appearance, _) => DynamicColorBuilder(
        builder: (lightDynamic, darkDynamic) => _buildApp(
          appearance,
          lightDynamic: lightDynamic,
          darkDynamic: darkDynamic,
        ),
      ),
    );
  }

  Widget _buildApp(
    AppearanceSettings appearance, {
    ColorScheme? lightDynamic,
    ColorScheme? darkDynamic,
  }) {
    final seed = appearance.colorSource.seed;
    return MaterialApp(
      navigatorKey: _navigatorKey,
      navigatorObservers: [_routeTracker],
      // Restores the route stack after the system ends the process, so an
      // open chat comes back with its view state (restorable_routes.dart).
      restorationScopeId: 'hermes',
      onGenerateTitle: (context) => context.l10n.hermes_agent,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: preferredSupportedLocales(),
      localeListResolutionCallback: resolvePreferredLocale,
      themeMode: appearance.themeMode,
      theme: hermesTheme(
        Brightness.light,
        colorScheme: hermesColorScheme(
          Brightness.light,
          dynamicScheme: lightDynamic,
          seed: seed,
        ),
      ),
      darkTheme: hermesTheme(
        Brightness.dark,
        colorScheme: hermesColorScheme(
          Brightness.dark,
          dynamicScheme: darkDynamic,
          seed: seed,
          pureBlack: appearance.pureBlack,
        ),
      ),
      builder: (context, child) {
        final systemMediaQuery = MediaQuery.of(context);
        final preference = HermesApp.getTextSizePreference(
          widget.connManager.prefs,
        );
        final region = AnnotatedRegion<SystemUiOverlayStyle>(
          // A bottom inset means Flutter draws behind the navigation bar.
          value: hermesSystemUiStyle(
            Theme.of(context).colorScheme,
            edgeToEdge: systemMediaQuery.viewPadding.bottom > 0,
          ),
          child: KeyboardInsetGuard(
            // The guard owns the MediaQuery below the root: it applies the
            // text-size preference and clamps a stale keyboard inset (see
            // keyboard_inset_guard.dart).
            textScaler: preference.applyTo(systemMediaQuery.textScaler),
            child: ApprovalNoticeHost(
              controller: _approvalNotice,
              onReview: _reviewApprovalNotice,
              // Packages still on the bundled Material library read the
              // app's theme through this (legacy_material.dart).
              child: LegacyMaterialBridge(child: child!),
            ),
          ),
        );
        return RestorableRoutesScope(
          connections: widget.connManager.getConnections,
          turnApplicationController: _turnApplicationController,
          child: region,
        );
      },
      home: HomeScreen(
        connManager: widget.connManager,
        turnApplicationController: _turnApplicationController,
        shareIntents: widget.shareIntents,
        launchIntents: widget.launchIntents,
        notificationRouteTracker: _routeTracker,
      ),
    );
  }

  @override
  void dispose() {
    _approvalNotice.dispose();
    WidgetsBinding.instance.removeObserver(this);
    final token = _keepAliveTurnActivityToken;
    if (token != null) {
      _turnApplicationController.removeTurnActivityListener(token);
      _keepAliveTurnActivityToken = null;
    }
    // Belt for the detached case: if the widget tree tears down while the
    // service is up, the native side must not outlive its only controller.
    unawaited(_keepAlive.stop());
    unawaited(_turnApplicationController.close());
    super.dispose();
  }
}

/// Brand header used across screens.
class HermesHeader extends StatelessWidget {
  final String? subtitle;
  const HermesHeader({super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'HERMES',
            style: TextStyle(
              fontFamily: 'Cinzel',
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
              letterSpacing: 6,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                letterSpacing: 1,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final ConnectionManager connManager;
  final GatewayTurnApplicationController turnApplicationController;
  final AndroidShareIntentService? shareIntents;
  final AndroidLaunchIntentService? launchIntents;
  final RootRouteTracker? notificationRouteTracker;
  final Future<String?> Function()? pickBackupFile;
  final Future<ConfigImportResult> Function(
    String contents,
    String passphrase,
    ConfigImportMode mode,
  )?
  importBackup;

  const HomeScreen({
    required this.connManager,
    required this.turnApplicationController,
    this.shareIntents,
    this.launchIntents,
    this.notificationRouteTracker,
    this.pickBackupFile,
    this.importBackup,
    super.key,
  });

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  List<SavedConnection> _connections = [];
  bool _autoNavigated = false;
  static const String _lastConnectionKey = 'last_connection_id';

  void _refresh() {
    setState(() => _connections = widget.connManager.getConnections());
  }

  /// Public only so the import flow and its widget test can refresh Home after
  /// restoring connections without restarting the process.
  void refreshConnections() => _refresh();

  ConfigBackupIo get _backupIo =>
      ConfigBackupIo(connectionManager: widget.connManager);

  Future<void> _showRestoreConfig() async {
    String? contents;
    try {
      contents =
          await (widget.pickBackupFile?.call() ?? _backupIo.pickBackupFile());
    } catch (error) {
      if (!mounted) return;
      _showRestoreError(error);
      return;
    }
    if (contents == null || !mounted) return;

    final choice = await showModalBottomSheet<ImportChoice>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const ImportOptionsSheet(),
    );
    if (choice == null || !mounted) return;

    try {
      final importer = widget.importBackup ?? _backupIo.importEncrypted;
      final result = await importer(contents, choice.passphrase, choice.mode);
      if (!mounted) return;
      _refresh();
      appNotices.success(result.summary);
    } catch (error) {
      if (!mounted) return;
      _showRestoreError(error);
    }
  }

  void _showRestoreError(Object error) {
    final message = error is ConfigBackupException
        ? error.message
        : context.l10n.the_backup_could_not_be_restored;
    appNotices.error(message);
  }

  Future<void> _closeDialogAndRefresh(BuildContext dialogContext) async {
    // Let editable controls detach from the IME before removing their route.
    // Rebuilding HomeScreen while the dialog still owns focus can deactivate
    // inherited dependencies out of order on Android.
    FocusManager.instance.primaryFocus?.unfocus();
    await WidgetsBinding.instance.endOfFrame;
    if (!dialogContext.mounted) return;
    Navigator.of(dialogContext).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  @override
  void initState() {
    super.initState();
    _refresh();
    widget.shareIntents?.pendingShare.addListener(_onSharedText);
    widget.launchIntents?.pendingQuickChat.addListener(_onQuickChat);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onSharedText();
      _onQuickChat();
    });
  }

  SavedConnection? _connectionForExternalAction() {
    final lastId = widget.connManager.prefs.getString(_lastConnectionKey);
    final preferred = _connections
        .where((connection) => connection.id == lastId)
        .firstOrNull;
    return preferred ?? (_connections.length == 1 ? _connections.single : null);
  }

  void _onSharedText() {
    if (!mounted || widget.shareIntents?.pendingShare.value == null) return;
    // A notification tap that already navigated owns the stack; pushing a
    // workspace here would cover the approval sheet that chat opened.
    if (widget.notificationRouteTracker?.hasNotificationRoute == true) return;
    final connection = _connectionForExternalAction();
    if (connection == null) return;
    _autoNavigated = true;
    _navigateToWorkspace(connection);
  }

  void _onQuickChat() {
    if (!mounted || widget.launchIntents?.pendingQuickChat.value != true) {
      return;
    }
    // Same guard as the share path: never stack over a notification route.
    if (widget.notificationRouteTracker?.hasNotificationRoute == true) return;
    final connection = _connectionForExternalAction();
    if (connection == null) return;
    _autoNavigated = true;
    _navigateToWorkspace(connection);
  }

  @override
  void dispose() {
    widget.shareIntents?.pendingShare.removeListener(_onSharedText);
    widget.launchIntents?.pendingQuickChat.removeListener(_onQuickChat);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Auto-open the last workspace only at launch. Later dependency changes
    // (theme, color, locale, text size) must not push a second Workspace
    // after the user has added a connection and navigated themselves.
    if (!_autoNavigated) {
      _autoNavigated = true;
      if (_connections.isNotEmpty) _maybeAutoNavigate();
    }
  }

  void _maybeAutoNavigate() {
    // The share listener owns this route so the regular last-connection
    // auto-navigation cannot stack a second Workspace above the shared draft.
    if (widget.shareIntents?.pendingShare.value != null ||
        widget.launchIntents?.pendingQuickChat.value == true) {
      return;
    }
    // A notification tap may already have pushed the session (or its
    // workspace) onto the navigator; stacking the last-connection Workspace
    // on top would cover the approval sheet that chat opened.
    if (Navigator.of(context).canPop()) return;
    final lastId = widget.connManager.prefs.getString(_lastConnectionKey);
    if (lastId == null) return;
    final conn = _connections.where((c) => c.id == lastId).firstOrNull;
    if (conn == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _navigateToWorkspace(conn);
    });
  }

  void _navigateToWorkspace(SavedConnection conn) {
    widget.connManager.prefs.setString(_lastConnectionKey, conn.id);
    final sharedPayload = widget.shareIntents?.takePendingShare();
    final initialQuickChat =
        widget.launchIntents?.takePendingQuickChat() == true &&
        sharedPayload == null;
    unawaited(
      pushRestorableWorkspace(
        Navigator.of(context),
        connection: conn,
        builder: (_) => WorkspaceScreen(
          connection: conn,
          turnApplicationController: widget.turnApplicationController,
          initialSharedPayload: sharedPayload,
          initialQuickChat: initialQuickChat,
          sessionsRefreshInterval: const Duration(seconds: 10),
        ),
      ),
    );
  }

  void _showAddDialog() => _showConnectionDialog();

  void _showEditConnectionDialog(SavedConnection conn) {
    _showConnectionDialog(existing: conn);
  }

  void _showConnectionDialog({SavedConnection? existing}) {
    showDialog(
      context: context,
      builder: (_) => _AddDialog(
        initialConnection: existing,
        onSave:
            (
              label,
              host,
              port,
              apiKey, {
              gatewayPrefix,
              dashboardPrefix,
              dashboardProxied = false,
              desktopGatewayUrl,
              dashboardPort,
              dashboardUsername,
              dashboardPassword,
              gatewayProfile,
            }) async {
              if (existing == null) {
                await widget.connManager.saveConnection(
                  label,
                  host,
                  port,
                  apiKey,
                  gatewayPrefix: gatewayPrefix,
                  dashboardPrefix: dashboardPrefix,
                  dashboardProxied: dashboardProxied,
                  desktopGatewayUrl: desktopGatewayUrl,
                  dashboardPort: dashboardPort,
                  dashboardUsername: dashboardUsername,
                  dashboardPassword: dashboardPassword,
                  gatewayProfile: gatewayProfile,
                );
              } else {
                await widget.connManager.updateConnection(
                  existing.id,
                  label,
                  host,
                  port,
                  apiKey,
                  gatewayPrefix: gatewayPrefix,
                  dashboardPrefix: dashboardPrefix,
                  dashboardProxied: dashboardProxied,
                  desktopGatewayUrl: desktopGatewayUrl,
                  dashboardPort: dashboardPort,
                  dashboardUsername: dashboardUsername,
                  dashboardPassword: dashboardPassword,
                  gatewayProfile: gatewayProfile,
                );
              }
              _refresh();
            },
      ),
    );
  }

  void _showApiKeyDialog(SavedConnection conn) {
    final ctrl = TextEditingController(text: conn.apiKey);
    bool validating = false;
    String? error;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(context.l10n.update_api_key),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null) InlineErrorBanner(message: error!),
              TextField(
                controller: ctrl,
                decoration: InputDecoration(
                  labelText: context.l10n.api_key,
                  hintText: context.l10n.api_server_key_from_hermes_env,
                ),
                obscureText: true,
                enabled: !validating,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: validating ? null : () => Navigator.pop(ctx),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: validating
                  ? null
                  : () async {
                      final key = ctrl.text.trim();
                      if (key.isEmpty) return;

                      setDialogState(() {
                        validating = true;
                        error = null;
                      });

                      try {
                        final baseUrl = conn.baseUrl;
                        final client = ApiClient(
                          baseUrl: baseUrl,
                          apiKey: key,
                          pathPrefix: conn.gatewayPrefix ?? '',
                        );
                        final result = await client.checkHealth();
                        client.close();

                        if (!ctx.mounted) return;

                        if (result.isHealthy) {
                          await widget.connManager.updateApiKey(conn.id, key);
                          if (!ctx.mounted) return;
                          await _closeDialogAndRefresh(ctx);
                        } else {
                          setDialogState(() {
                            error = result.userMessage(apiKeyProvided: true);
                            validating = false;
                          });
                        }
                      } on CredentialStorageException {
                        if (!ctx.mounted) return;
                        setDialogState(() {
                          error = context
                              .l10n
                              .the_api_key_could_not_be_stored_securely;
                          validating = false;
                        });
                      } catch (_) {
                        if (!ctx.mounted) return;
                        setDialogState(() {
                          error = context.l10n.cannot_reach(
                            conn.host,
                            conn.port,
                          );
                          validating = false;
                        });
                      }
                    },
              child: validating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: ExpressiveLoadingIndicator(contained: false),
                    )
                  : Text(context.l10n.save),
            ),
          ],
        ),
      ),
    ).whenComplete(ctrl.dispose);
  }

  void _showDashboardAuthDialog(SavedConnection conn) {
    final gatewayPrefixCtrl = TextEditingController(
      text: conn.gatewayPrefix ?? '',
    );
    final dashboardPrefixCtrl = TextEditingController(
      text: conn.dashboardPrefix ?? '',
    );
    final portCtrl = TextEditingController(
      text: conn.dashboardPortOverride?.toString() ?? '',
    );
    final userCtrl = TextEditingController(text: conn.dashboardUsername ?? '');
    final passCtrl = TextEditingController(text: conn.dashboardPassword ?? '');
    var proxied = conn.dashboardProxied;
    bool validating = false;
    String? error;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(context.l10n.dashboard_proxy_settings),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    context
                        .l10n
                        .used_for_hosted_path_prefixes_and_for_the_settings_memory,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (error != null) InlineErrorBanner(message: error!),
                TextField(
                  controller: gatewayPrefixCtrl,
                  decoration: InputDecoration(
                    labelText: context.l10n.gateway_path_prefix,
                    hintText: context.l10n.e_g_profile_peter,
                  ),
                  autocorrect: false,
                  enabled: !validating,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: dashboardPrefixCtrl,
                  decoration: InputDecoration(
                    labelText: context.l10n.dashboard_path_prefix,
                    hintText: context.l10n.e_g_dashboard,
                  ),
                  autocorrect: false,
                  enabled: !validating,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  value: proxied,
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l10n.dashboard_behind_proxy),
                  subtitle: Text(
                    context.l10n.proxy_injects_auth_app_sends_clean_requests,
                  ),
                  onChanged: validating
                      ? null
                      : (v) => setDialogState(() => proxied = v),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: portCtrl,
                  decoration: InputDecoration(
                    labelText: context.l10n.dashboard_port,
                    hintText: context.l10n.leave_blank_for_default_9119,
                  ),
                  keyboardType: TextInputType.number,
                  enabled: !validating,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: userCtrl,
                  decoration: InputDecoration(
                    labelText: context.l10n.username_optional,
                  ),
                  autocorrect: false,
                  enabled: !validating,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  decoration: InputDecoration(
                    labelText: context.l10n.password_optional,
                  ),
                  obscureText: true,
                  enabled: !validating,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: validating ? null : () => Navigator.pop(ctx),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: validating
                  ? null
                  : () async {
                      final portText = portCtrl.text.trim();
                      final port = portText.isEmpty
                          ? null
                          : int.tryParse(portText);
                      if (portText.isNotEmpty && (port == null || port <= 0)) {
                        setDialogState(
                          () => error = context.l10n.invalid_port_number,
                        );
                        return;
                      }
                      final user = userCtrl.text.trim();
                      final pass = passCtrl.text.trim();
                      final gatewayPrefix = gatewayPrefixCtrl.text.trim();
                      final dashboardPrefix = dashboardPrefixCtrl.text.trim();

                      setDialogState(() {
                        validating = true;
                        error = null;
                      });

                      if (gatewayPrefix != (conn.gatewayPrefix ?? '')) {
                        final apiClient = ApiClient(
                          baseUrl: conn.baseUrl,
                          apiKey: conn.apiKey,
                          pathPrefix: gatewayPrefix,
                        );
                        final result = await apiClient.checkHealth();
                        apiClient.close();
                        if (!ctx.mounted) return;
                        if (!result.isHealthy) {
                          setDialogState(() {
                            error = result.userMessage(
                              apiKeyProvided: conn.apiKey.isNotEmpty,
                            );
                            validating = false;
                          });
                          return;
                        }
                      }

                      final client = DashboardClient(
                        host: conn.host,
                        port: port ?? conn.dashboardPort,
                        useHttps: conn.useHttps,
                        pathPrefix: dashboardPrefix,
                        proxied: proxied,
                        username: user.isEmpty ? null : user,
                        password: pass.isEmpty ? null : pass,
                      );
                      try {
                        await client.getModelInfo();
                        client.close();
                        if (!ctx.mounted) return;
                        await widget.connManager.updateDashboardAuth(
                          conn.id,
                          dashboardPort: port,
                          username: user,
                          password: pass,
                          gatewayPrefix: gatewayPrefix,
                          dashboardPrefix: dashboardPrefix,
                          dashboardProxied: proxied,
                        );
                        if (!ctx.mounted) return;
                        await _closeDialogAndRefresh(ctx);
                      } on CredentialStorageException {
                        client.close();
                        if (!ctx.mounted) return;
                        setDialogState(() {
                          error = context
                              .l10n
                              .the_dashboard_credentials_could_not_be_stored_securely;
                          validating = false;
                        });
                      } catch (_) {
                        client.close();
                        if (!ctx.mounted) return;
                        setDialogState(() {
                          error = context.l10n
                              .could_not_reach_authenticate_the_dashboard_at_check_the_port(
                                port ?? conn.dashboardPort,
                                conn.host,
                              );
                          validating = false;
                        });
                      }
                    },
              child: validating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: ExpressiveLoadingIndicator(contained: false),
                    )
                  : Text(context.l10n.save),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      gatewayPrefixCtrl.dispose();
      dashboardPrefixCtrl.dispose();
      portCtrl.dispose();
      userCtrl.dispose();
      passCtrl.dispose();
    });
  }

  Widget _buildConnectionCard(SavedConnection conn) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Icon(
          HermesIcons.router,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(conn.label),
        subtitle: Text(
          context.l10n.connection_address_key(
            '${conn.host}:${conn.port}${conn.gatewayPrefix != null && conn.gatewayPrefix!.isNotEmpty ? conn.gatewayPrefix! : ''}',
            conn.apiKey.isNotEmpty ? "\u2713" : "\u2717",
          ),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: ExpressiveMenuButton<String>(
          onSelected: (v) async {
            if (v == 'delete') {
              try {
                await widget.connManager.deleteConnection(conn.id);
                // Drop every draft stored for this connection: a deleted
                // connection must not leave orphaned drafts behind.
                await ComposerDraftStore.removeConnection(conn.id);
                await LocalChatPinStore.removeConnection(
                  await SharedPreferences.getInstance(),
                  conn.id,
                );
                if (mounted) _refresh();
              } on CredentialStorageException {
                if (!mounted) return;
                appNotices.error(
                  context.l10n.the_connection_could_not_be_deleted_safely,
                );
              }
            } else if (v == 'edit') {
              _showEditConnectionDialog(conn);
            } else if (v == 'apikey') {
              _showApiKeyDialog(conn);
            } else if (v == 'dashboard') {
              _showDashboardAuthDialog(conn);
            }
          },
          entries: (_) => [
            M3EMenuEntry(value: 'edit', label: context.l10n.edit_connection),
            M3EMenuEntry(value: 'apikey', label: context.l10n.update_api_key),
            M3EMenuEntry(
              value: 'dashboard',
              label: context.l10n.dashboard_proxy_settings,
            ),
            M3EMenuEntry(
              value: 'delete',
              label: context.l10n.delete,
              isDestructive: true,
            ),
          ],
        ),
        onTap: () => _navigateToWorkspace(conn),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Pixel-style app bar: plain, left-aligned app name. The Cinzel
        // wordmark is kept for HermesHeader only.
        title: const Text('Hermes'),
        actions: [
          if (_connections.isNotEmpty)
            IconButton(
              key: const Key('home_restore_config_menu'),
              tooltip: context.l10n.restore_configuration,
              onPressed: _showRestoreConfig,
              icon: const Icon(HermesIcons.settingsBackupRestore),
            ),
        ],
      ),
      body: _connections.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    HermesIcons.cloud,
                    size: 64,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n.no_connections,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context
                        .l10n
                        .tap_to_add_a_remote_hermes_gateway_api_server_port,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    key: const Key('home_restore_config_button'),
                    onPressed: _showRestoreConfig,
                    icon: const Icon(HermesIcons.settingsBackupRestore),
                    label: Text(context.l10n.restore_configuration),
                  ),
                ],
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                if (Responsive.isTablet(context)) {
                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: Responsive.gridColumns(context),
                      childAspectRatio: 2.5,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: _connections.length,
                    itemBuilder: (_, i) =>
                        _buildConnectionCard(_connections[i]),
                  );
                }
                return ListView.builder(
                  itemCount: _connections.length,
                  itemBuilder: (_, i) => _buildConnectionCard(_connections[i]),
                );
              },
            ),
      // One node for TalkBack: M3EFab's tooltip otherwise adds an
      // unlabelled long-press node around the labelled button.
      floatingActionButton: MergeSemantics(
        child: M3EFab(
          size: M3EFabSize.regular,
          tooltip: context.l10n.add_connection,
          onPressed: _showAddDialog,
          icon: const Icon(HermesIcons.add),
        ),
      ),
    );
  }
}

class _AddDialog extends StatefulWidget {
  final SavedConnection? initialConnection;
  final Future<void> Function(
    String label,
    String host,
    int? port,
    String apiKey, {
    String? gatewayPrefix,
    String? dashboardPrefix,
    bool dashboardProxied,
    String? desktopGatewayUrl,
    int? dashboardPort,
    String? dashboardUsername,
    String? dashboardPassword,
    String? gatewayProfile,
  })
  onSave;
  const _AddDialog({required this.onSave, this.initialConnection});

  @override
  State<_AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<_AddDialog> {
  late final TextEditingController _label;
  late final TextEditingController _host;
  late final TextEditingController _port;
  late final TextEditingController _apiKey;
  late final TextEditingController _gatewayPrefix;
  late final TextEditingController _dashboardPrefix;
  late final TextEditingController _dashPort;
  late final TextEditingController _dashUser;
  late final TextEditingController _dashPass;
  late final TextEditingController _desktopGatewayUrl;
  late final TextEditingController _gatewayProfile;
  late bool _showDashboard;
  late bool _dashboardProxied;
  bool _validating = false;
  String? _error;

  bool get _isEditing => widget.initialConnection != null;

  @override
  void initState() {
    super.initState();
    final conn = widget.initialConnection;
    _label = TextEditingController(text: conn?.label ?? 'Home');
    _host = TextEditingController(
      text: conn == null
          ? ''
          : conn.useHttps
          ? 'https://${conn.host}'
          : conn.host,
    );
    _port = TextEditingController(text: conn?.port.toString() ?? '');
    _apiKey = TextEditingController(text: conn?.apiKey ?? '');
    _gatewayPrefix = TextEditingController(text: conn?.gatewayPrefix ?? '');
    _dashboardPrefix = TextEditingController(text: conn?.dashboardPrefix ?? '');
    _dashPort = TextEditingController(
      text: conn?.dashboardPortOverride?.toString() ?? '',
    );
    _dashUser = TextEditingController(text: conn?.dashboardUsername ?? '');
    _dashPass = TextEditingController(text: conn?.dashboardPassword ?? '');
    // The Desktop Gateway URL is an advanced override, not a default: the
    // app derives the JSON-RPC/WebSocket origin from the dashboard details
    // when this field is blank. Pre-filling a hardcoded example here made
    // every new connection silently point at a dead host and wedge Project
    // loading. See docs/ANDROID_FINAL_UI_SPEC_DRAFT.md.
    _desktopGatewayUrl = TextEditingController(
      text: conn?.desktopGatewayUrl ?? '',
    );
    _gatewayProfile = TextEditingController(text: conn?.gatewayProfile ?? '');
    _dashboardProxied = conn?.dashboardProxied ?? false;
    _showDashboard =
        conn?.gatewayPrefix?.isNotEmpty == true ||
        conn?.gatewayProfile?.isNotEmpty == true ||
        conn?.dashboardPrefix?.isNotEmpty == true ||
        conn?.dashboardPortOverride != null ||
        conn?.dashboardUsername?.isNotEmpty == true ||
        conn?.dashboardPassword?.isNotEmpty == true ||
        _dashboardProxied ||
        conn?.desktopGatewayUrl?.isNotEmpty == true;
  }

  Future<void> _validateAndSave() async {
    final label = _label.text.trim();
    final host = _host.text.trim();
    final port = int.tryParse(_port.text.trim());
    final apiKey = _apiKey.text.trim();
    final gatewayPrefix = _gatewayPrefix.text.trim();
    final dashboardPrefix = _dashboardPrefix.text.trim();

    // A blank Port field means "not supplied": normalizeHostAndPort then infers
    // 8642 for HTTP and 443 for HTTPS.
    if (label.isEmpty || host.isEmpty || (port != null && port <= 0)) return;

    setState(() {
      _validating = true;
      _error = null;
    });

    try {
      final normalized = SavedConnection.normalizeHostAndPort(host, port);
      final baseUrl = SavedConnection(
        id: '',
        label: '',
        host: normalized.host,
        port: normalized.port,
        apiKey: '',
        useHttps: normalized.useHttps,
      ).baseUrl;
      final client = ApiClient(
        baseUrl: baseUrl,
        apiKey: apiKey,
        pathPrefix: gatewayPrefix,
      );
      final result = await client.checkHealth();
      client.close();

      if (!mounted) return;

      if (!result.isHealthy) {
        setState(() {
          _error = result.userMessage(apiKeyProvided: apiKey.isNotEmpty);
          _validating = false;
        });
        return;
      }

      final dashPortText = _dashPort.text.trim();
      final dashUser = _dashUser.text.trim();
      final dashPass = _dashPass.text.trim();
      final desktopGatewayUrl = _desktopGatewayUrl.text.trim();
      final gatewayProfile = _gatewayProfile.text.trim();
      if (gatewayProfile.contains('/') ||
          gatewayProfile.contains(RegExp(r'\s'))) {
        setState(() {
          _error =
              context.l10n.hermes_profile_must_be_a_plain_profile_name_such_as;
          _validating = false;
          _showDashboard = true;
        });
        return;
      }
      final dashPort = dashPortText.isEmpty ? null : int.tryParse(dashPortText);

      // If the user supplied any dashboard details, validate them before saving
      // (parity with the Dashboard Login dialog). The gateway is already known
      // good at this point.
      if (dashPortText.isNotEmpty ||
          dashUser.isNotEmpty ||
          dashPass.isNotEmpty ||
          dashboardPrefix.isNotEmpty ||
          _dashboardProxied) {
        final dashClient = DashboardClient(
          host: normalized.host,
          port: SavedConnection(
            id: '',
            label: '',
            host: normalized.host,
            port: normalized.port,
            apiKey: '',
            useHttps: normalized.useHttps,
            dashboardPortOverride: dashPort,
          ).dashboardPort,
          useHttps: normalized.useHttps,
          pathPrefix: dashboardPrefix,
          proxied: _dashboardProxied,
          username: dashUser.isEmpty ? null : dashUser,
          password: dashPass.isEmpty ? null : dashPass,
        );
        try {
          await dashClient.getModelInfo();
        } catch (_) {
          dashClient.close();
          if (!mounted) return;
          setState(() {
            _error = context
                .l10n
                .gateway_connected_but_the_dashboard_could_not_be_reached_or;
            _validating = false;
            _showDashboard = true;
          });
          return;
        }
        dashClient.close();
        if (!mounted) return;
      }

      await widget.onSave(
        label,
        host,
        port,
        apiKey,
        gatewayPrefix: gatewayPrefix,
        dashboardPrefix: dashboardPrefix,
        dashboardProxied: _dashboardProxied,
        desktopGatewayUrl: desktopGatewayUrl,
        dashboardPort: dashPort,
        dashboardUsername: dashUser.isEmpty ? null : dashUser,
        dashboardPassword: dashPass.isEmpty ? null : dashPass,
        gatewayProfile: gatewayProfile.isEmpty ? null : gatewayProfile,
      );
      if (mounted) Navigator.pop(context);
    } on CredentialStorageException {
      if (!mounted) return;
      setState(() {
        _error = context.l10n.the_connection_could_not_be_stored_securely;
        _validating = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = context.l10n.cannot_reach_check_the_host_and_port(
          host,
          port ?? '',
        );
        _validating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _isEditing
            ? context.l10n.edit_gateway_connection
            : context.l10n.add_gateway_connection,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null) ...[InlineErrorBanner(message: _error!)],
            TextField(
              controller: _label,
              decoration: InputDecoration(labelText: context.l10n.label),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _host,
              decoration: InputDecoration(
                labelText: context.l10n.host,
                hintText:
                    '192.168.1.50, 100.x.y.z, or hermes-machine.tailnet.ts.net',
              ),
              keyboardType: TextInputType.text,
              autocorrect: false,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _port,
              decoration: InputDecoration(
                labelText: context.l10n.port,
                hintText:
                    context.l10n.leave_blank_for_default_8642_443_with_https,
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _apiKey,
              decoration: InputDecoration(
                labelText: context.l10n.api_key,
                hintText: context.l10n.api_server_key_from_hermes_env,
              ),
              obscureText: true,
            ),
            const SizedBox(height: 4),
            InkWell(
              onTap: _validating
                  ? null
                  : () => setState(() => _showDashboard = !_showDashboard),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      _showDashboard
                          ? HermesIcons.expandLess
                          : HermesIcons.expandMore,
                      size: 20,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      context.l10n.custom_proxy_and_dashboard_details,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_showDashboard) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _gatewayPrefix,
                decoration: InputDecoration(
                  labelText: context.l10n.gateway_path_prefix,
                  hintText: context.l10n.example_profile_prefix_hint_full,
                ),
                autocorrect: false,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _dashboardPrefix,
                decoration: InputDecoration(
                  labelText: context.l10n.dashboard_path_prefix,
                  hintText: context.l10n.e_g_dashboard_proxy_path_before_api,
                ),
                autocorrect: false,
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                value: _dashboardProxied,
                contentPadding: EdgeInsets.zero,
                title: Text(context.l10n.dashboard_behind_proxy),
                subtitle: Text(
                  context.l10n.nginx_injects_auth_app_sends_clean_requests,
                ),
                onChanged: (v) => setState(() => _dashboardProxied = v),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  context
                      .l10n
                      .optional_for_the_memory_cron_skills_settings_tabs_leave_blank,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ),
              TextField(
                controller: _dashPort,
                decoration: InputDecoration(
                  labelText: context.l10n.dashboard_port,
                  hintText: context.l10n.leave_blank_for_default_9119,
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _dashUser,
                decoration: InputDecoration(
                  labelText: context.l10n.dashboard_username_optional,
                ),
                autocorrect: false,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _dashPass,
                decoration: InputDecoration(
                  labelText: context.l10n.dashboard_password_optional,
                ),
                obscureText: true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _desktopGatewayUrl,
                decoration: InputDecoration(
                  labelText: context.l10n.desktop_gateway_url_optional,
                  hintText: 'https://hermes-desktop.example.lan',
                  helperText: context
                      .l10n
                      .enables_file_attachments_through_the_desktop_remote_gateway,
                ),
                keyboardType: TextInputType.url,
                autocorrect: false,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _gatewayProfile,
                decoration: InputDecoration(
                  labelText: context.l10n.hermes_profile_optional,
                  hintText: context.l10n.e_g_sol,
                  helperText: context
                      .l10n
                      .profile_this_connection_chats_as_when_the_dashboard_serves_several,
                  helperMaxLines: 3,
                ),
                autocorrect: false,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _validating ? null : () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: _validating ? null : _validateAndSave,
          child: _validating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: ExpressiveLoadingIndicator(contained: false),
                )
              : Text(
                  _isEditing ? context.l10n.save_changes : context.l10n.connect,
                ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _label.dispose();
    _host.dispose();
    _port.dispose();
    _apiKey.dispose();
    _gatewayPrefix.dispose();
    _dashboardPrefix.dispose();
    _dashPort.dispose();
    _dashUser.dispose();
    _dashPass.dispose();
    _desktopGatewayUrl.dispose();
    _gatewayProfile.dispose();
    super.dispose();
  }
}

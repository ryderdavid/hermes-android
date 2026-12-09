import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../expressive/loading.dart';
import '../services/connection_manager.dart';
import '../services/gateway_turn_application_controller.dart';
import 'chat_screen.dart';
import 'cron_screen.dart';
import 'workspace_screen.dart';

/// Restorable routes for the screens a chat is opened from, so that after
/// the system ends the process the chat comes back with its view state
/// (openspec transcript-placement-and-streaming P8, task 8.3).
///
/// Restoration data holds ids only: the connection id, the session id and
/// the project labels. Never an API key, a document or a draft. A restored
/// route reads its connection from the saved connections and its session
/// from the gateway; when either is gone, it removes itself quietly and
/// the screen below (the chat list) shows.
///
/// A first open builds exactly the widget its caller gave, in this
/// process; only a restored route is rebuilt from ids.

/// Reads one session from the gateway; `null` when it no longer exists.
typedef RestoredSessionReader =
    Future<Session?> Function(SavedConnection connection, String sessionId);

/// What a restored chat is built from.
class RestoredChatTarget {
  const RestoredChatTarget({
    required this.connection,
    required this.session,
    this.projectId,
    this.projectName,
    this.projectWorkingDirectory,
    this.isQuickChat = false,
    this.turnApplicationController,
  });

  final SavedConnection connection;
  final Session session;
  final String? projectId;
  final String? projectName;
  final String? projectWorkingDirectory;
  final bool isQuickChat;
  final GatewayTurnApplicationController? turnApplicationController;
}

/// Gives restored routes what is not in their restoration data. Sits above
/// the app's navigator.
class RestorableRoutesScope extends InheritedWidget {
  const RestorableRoutesScope({
    required this.connections,
    this.turnApplicationController,
    this.sessionReader,
    this.chatBuilder,
    required super.child,
    super.key,
  });

  /// The saved connections, read when a route is restored.
  final List<SavedConnection> Function() connections;
  final GatewayTurnApplicationController? turnApplicationController;

  /// Overrides the gateway read of a restored session (tests).
  final RestoredSessionReader? sessionReader;

  /// Overrides the restored chat screen (tests).
  final Widget Function(RestoredChatTarget target)? chatBuilder;

  static RestorableRoutesScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<RestorableRoutesScope>();

  SavedConnection? connection(Object? id) =>
      connections().where((connection) => connection.id == id).firstOrNull;

  Future<Session?> readSession(SavedConnection connection, String id) =>
      (sessionReader ?? _readSession)(connection, id);

  @override
  bool updateShouldNotify(RestorableRoutesScope oldWidget) => false;
}

Future<Session?> _readSession(SavedConnection connection, String id) async {
  final client = ApiClient(
    baseUrl: connection.baseUrl,
    apiKey: connection.apiKey,
    pathPrefix: connection.gatewayPrefix ?? '',
  );
  try {
    final session = Session.fromJson(await client.getSession(id));
    return session.id == id ? session : null;
  } catch (_) {
    return null;
  } finally {
    client.close();
  }
}

/// Opens a chat on a restorable route. [builder] overrides the screen of
/// this first open (test seams, a shared draft); by default it is the
/// plain [ChatScreen]. Completes when the route is popped.
///
/// [overHome] marks a chat pushed straight over Home (a notification): if
/// its session is gone on restore, the connection's workspace takes its
/// place, as [routeName]'s notification path does when it opens.
Future<void> pushRestorableChat(
  NavigatorState navigator, {
  required SavedConnection connection,
  required Session session,
  String? projectId,
  String? projectName,
  String? projectWorkingDirectory,
  bool isQuickChat = false,
  GatewayTurnApplicationController? turnApplicationController,
  String? routeName,
  bool overHome = false,
  WidgetBuilder? builder,
}) => _push(
  navigator,
  _chatRoute,
  {
    'connection': connection.id,
    'session': session.id,
    'projectId': projectId,
    'projectName': projectName,
    'projectDir': projectWorkingDirectory,
    'quick': isQuickChat,
    'name': routeName,
    'overHome': overHome,
  },
  builder ??
      (_) => ChatScreen(
        connection: connection,
        session: session,
        projectId: projectId,
        projectName: projectName,
        projectWorkingDirectory: projectWorkingDirectory,
        isQuickChat: isQuickChat,
        turnApplicationController: turnApplicationController,
      ),
);

/// Opens a connection's workspace on a restorable route.
Future<void> pushRestorableWorkspace(
  NavigatorState navigator, {
  required SavedConnection connection,
  required WidgetBuilder builder,
  String? routeName,
}) => _push(navigator, _workspaceRoute, {
  'connection': connection.id,
  'name': routeName,
}, builder);

/// Opens a connection's cron jobs on a restorable route, so a run opened
/// from it is restored too.
Future<void> pushRestorableCron(
  NavigatorState navigator, {
  required SavedConnection connection,
  GatewayTurnApplicationController? turnApplicationController,
}) => _push(
  navigator,
  _cronRoute,
  {'connection': connection.id},
  (_) => CronScreen(
    connection: connection,
    turnApplicationController: turnApplicationController,
  ),
);

/// First opens waiting for their route builder, by launch token. Taken out
/// as the route is created, so a restored route never finds one.
final Map<String, _Launch> _launches = {};
int _launchCount = 0;

class _Launch {
  _Launch(this.builder);

  final WidgetBuilder builder;
  final Completer<void> popped = Completer<void>();
}

Future<void> _push(
  NavigatorState navigator,
  RestorableRouteBuilder<void> routeBuilder,
  Map<String, Object?> arguments,
  WidgetBuilder builder,
) {
  final token = '${DateTime.now().microsecondsSinceEpoch}-${_launchCount++}';
  final launch = _launches[token] = _Launch(builder);
  navigator.restorablePush<void>(
    routeBuilder,
    arguments: {...arguments, 'launch': token},
  );
  return launch.popped.future;
}

Route<void> _route(
  BuildContext navigatorContext,
  Object? arguments,
  Widget Function(Map<String, Object?> args, RestorableRoutesScope? scope)
  restore,
) {
  final args = Map<String, Object?>.from(arguments! as Map);
  final launch = _launches.remove(args['launch']);
  final scope = RestorableRoutesScope.maybeOf(navigatorContext);
  final route = MaterialPageRoute<void>(
    settings: RouteSettings(name: args['name'] as String?),
    builder: launch?.builder ?? (_) => restore(args, scope),
  );
  launch?.popped.complete(route.popped);
  return route;
}

@pragma('vm:entry-point')
Route<void> _chatRoute(BuildContext context, Object? arguments) => _route(
  context,
  arguments,
  (args, scope) => _RestoredChat(args: args, scope: scope),
);

@pragma('vm:entry-point')
Route<void> _workspaceRoute(BuildContext context, Object? arguments) =>
    _route(context, arguments, (args, scope) {
      final connection = scope?.connection(args['connection']);
      if (connection == null) return const _LeaveRoute();
      return WorkspaceScreen(
        connection: connection,
        turnApplicationController: scope!.turnApplicationController,
        sessionsRefreshInterval: const Duration(seconds: 10),
      );
    });

@pragma('vm:entry-point')
Route<void> _cronRoute(BuildContext context, Object? arguments) =>
    _route(context, arguments, (args, scope) {
      final connection = scope?.connection(args['connection']);
      if (connection == null) return const _LeaveRoute();
      return CronScreen(
        connection: connection,
        turnApplicationController: scope!.turnApplicationController,
      );
    });

/// A restored chat: reads its session again, then shows the chat. Its view
/// state waits in the route's restoration bucket until the chat claims it.
class _RestoredChat extends StatefulWidget {
  const _RestoredChat({required this.args, required this.scope});

  final Map<String, Object?> args;
  final RestorableRoutesScope? scope;

  @override
  State<_RestoredChat> createState() => _RestoredChatState();
}

class _RestoredChatState extends State<_RestoredChat> {
  RestoredChatTarget? _target;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    unawaited(_resolve());
  }

  Future<void> _resolve() async {
    final scope = widget.scope;
    final connection = scope?.connection(widget.args['connection']);
    final sessionId = widget.args['session'];
    final session = connection == null || sessionId is! String
        ? null
        : await scope!.readSession(connection, sessionId);
    if (!mounted) return;
    if (connection == null || session == null) {
      setState(() => _gone = true);
      return;
    }
    setState(() {
      _target = RestoredChatTarget(
        connection: connection,
        session: session,
        projectId: widget.args['projectId'] as String?,
        projectName: widget.args['projectName'] as String?,
        projectWorkingDirectory: widget.args['projectDir'] as String?,
        isQuickChat: widget.args['quick'] == true,
        turnApplicationController: scope!.turnApplicationController,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    if (target != null) {
      return widget.scope!.chatBuilder?.call(target) ??
          ChatScreen(
            connection: target.connection,
            session: target.session,
            projectId: target.projectId,
            projectName: target.projectName,
            projectWorkingDirectory: target.projectWorkingDirectory,
            isQuickChat: target.isQuickChat,
            turnApplicationController: target.turnApplicationController,
          );
    }
    if (_gone) {
      // Its connection is still here: a chat opened straight over Home
      // lands on that connection's chats.
      final connection = widget.args['overHome'] == true
          ? widget.scope?.connection(widget.args['connection'])
          : null;
      return _LeaveRoute(workspaceFor: connection);
    }
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: ExpressiveLoadingIndicator()),
    );
  }
}

/// Removes a restored route that can no longer be shown, without a word,
/// or puts [workspaceFor]'s workspace in its place.
class _LeaveRoute extends StatefulWidget {
  const _LeaveRoute({this.workspaceFor});

  final SavedConnection? workspaceFor;

  @override
  State<_LeaveRoute> createState() => _LeaveRouteState();
}

class _LeaveRouteState extends State<_LeaveRoute> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      final navigator = Navigator.maybeOf(context);
      if (route == null || navigator == null || !route.isActive) return;
      final connection = widget.workspaceFor;
      if (connection == null) {
        navigator.removeRoute(route);
      } else {
        navigator.restorableReplace<void>(
          oldRoute: route,
          newRouteBuilder: _workspaceRoute,
          arguments: {'connection': connection.id},
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import '../../trusted_host/webview_reclaim.dart';
import '../../widgets/surface_card.dart' show surfaceCardMaxWidth;
import '../surface_wire.dart';
import 'mcp_app_binding.dart';
import 'mcp_app_preference.dart';
import 'mcp_app_relay.dart';
import 'mcp_app_view_backend.dart';
import 'mcp_app_wire.dart';

/// The live view of one `mcp_app` surface in the workspace (openspec
/// `mcp-apps-host`, task 3.3): a fresh WebView of its own (never shared,
/// T3 profile), only while the owner has opted in for its server.
///
/// It reads the document with `ui.mcp.resource`; anything but `ok` shows the
/// stored text with the gateway's note, and so does a server the owner has
/// not opted in (or turns off while the view is open). At most one view is
/// live in the app: opening another releases this one.
class McpAppWorkspaceView extends StatefulWidget {
  const McpAppWorkspaceView({
    required this.envelope,
    required this.record,
    this.newBackend,
    this.openLink,
    super.key,
  });

  final SurfaceEnvelope envelope;
  final McpAppRecord record;

  /// Makes the native view; tests pass a fake.
  final McpAppViewBackend Function()? newBackend;

  /// Opens a link the mediator allowed; tests pass a fake.
  final Future<void> Function(Uri url)? openLink;

  static const fallbackKey = Key('mcp-app-workspace-fallback');
  static const viewKey = Key('mcp-app-workspace-view');

  /// How many views hold a native view right now (at most one).
  @visibleForTesting
  static int get debugLiveCount =>
      _McpAppWorkspaceViewState._live == null ? 0 : 1;

  @override
  State<McpAppWorkspaceView> createState() => _McpAppWorkspaceViewState();
}

class _McpAppWorkspaceViewState extends State<McpAppWorkspaceView> {
  /// The one view that holds a native view, if any.
  static _McpAppWorkspaceViewState? _live;

  ChatMcpAppBinding? _binding;
  McpAppViewBackend? _backend;
  McpAppRelay? _relay;
  StreamSubscription<McpFrameMessage>? _messages;
  StreamSubscription<void>? _goneSub;
  late final StreamSubscription<WebViewReclaimReason> _reclaimSub;
  late final StreamSubscription<void> _resumeSub;

  /// What is shown instead of the view, with its note; `null` while the
  /// view is live or loading.
  String? _note;
  bool _loading = true;
  int _generation = 0;
  bool _started = false;
  Brightness? _brightness;
  Size _size = Size.zero;

  bool get _optedIn => mcpAppOptedIn(widget.record.server);

  @override
  void initState() {
    super.initState();
    mcpAppServers.addListener(_onOptInChanged);
    final reclaim = WebViewReclaim.instance;
    _reclaimSub = reclaim.reclaims.listen((_) => _release());
    _resumeSub = reclaim.resumes.listen((_) {
      if (_backend == null && mounted && _note == null) unawaited(_start());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final binding = McpAppScope.maybeOf(context);
    if (!identical(binding, _binding)) {
      _binding?.noteHidden(widget.envelope.surfaceId);
      _binding = binding;
      binding?.noteDisplayed(widget.envelope.surfaceId);
    }
    final brightness = Theme.of(context).brightness;
    final changed = _brightness != null && _brightness != brightness;
    _brightness = brightness;
    if (!_started) {
      _started = true;
      // Not during build: starting sets state.
      scheduleMicrotask(() {
        if (mounted) unawaited(_start());
      });
    } else if (changed) {
      // The view is told the new theme (spec "Theme change").
      unawaited(
        _post({
          'jsonrpc': '2.0',
          'method': 'ui/notifications/host-context-changed',
          'params': {'theme': _themeName},
        }),
      );
    }
  }

  String get _themeName => _brightness == Brightness.dark ? 'dark' : 'light';

  void _onOptInChanged() {
    if (!_optedIn && _backend != null) {
      // Revoked: the view goes at once and the text is shown.
      _release();
      if (mounted) setState(() => _note = _offNote());
    } else if (_optedIn && _note != null && _backend == null && mounted) {
      unawaited(_start());
    }
  }

  String _offNote() => context.l10n.mcp_app_view_off(widget.record.server);

  Future<void> _start() async {
    final generation = ++_generation;
    if (!_optedIn) {
      setState(() {
        _loading = false;
        _note = _offNote();
      });
      return;
    }
    final gateway = _binding?.gateway;
    if (gateway == null) {
      setState(() {
        _loading = false;
        _note = context.l10n.mcp_app_view_failed;
      });
      return;
    }
    setState(() {
      _loading = true;
      _note = null;
    });
    McpResourceResult? resource;
    try {
      resource = await gateway.resource(widget.envelope.surfaceId);
    } catch (_) {
      resource = null;
    }
    if (!mounted || generation != _generation) return;
    if (resource == null || !resource.hostable) {
      // Server unavailable, app updated since, unsupported: the stored
      // text with a short note, no dialog (spec "Apps that cannot be hosted
      // degrade to text").
      setState(() {
        _loading = false;
        _note = resource?.note ?? context.l10n.mcp_app_view_failed;
      });
      return;
    }
    if (!_optedIn) {
      setState(() {
        _loading = false;
        _note = _offNote();
      });
      return;
    }
    _goLive(gateway, resource);
  }

  void _goLive(McpAppsGateway gateway, McpResourceResult resource) {
    final previous = _live;
    if (previous != null && previous != this) {
      previous._release();
      if (previous.mounted) {
        previous.setState(
          () => previous._note = previous.context.l10n.mcp_app_view_replaced,
        );
      }
    }
    _live = this;
    final backend = (widget.newBackend ?? PlatformMcpAppViewBackend.new)();
    _backend = backend;
    final relay = McpAppRelay(
      gateway: gateway,
      surfaceId: widget.envelope.surfaceId,
      post: _post,
      hostContext: _hostContext,
      openLink:
          widget.openLink ??
          (url) async {
            await launchUrl(url, mode: LaunchMode.externalApplication);
          },
    );
    _relay = relay;
    _messages = backend.messages.listen((m) => unawaited(relay.handle(m)));
    _goneSub = backend.gone.listen((_) {
      _release();
      if (mounted) setState(() => _note = context.l10n.mcp_app_view_failed);
    });
    setState(() => _loading = false);
    final generation = _generation;
    unawaited(
      backend
          .load(
            html: resource.html!,
            csp: resource.csp,
            channelId: newMcpAppChannelId(),
          )
          .then(
            (ok) {
              if (!ok && mounted && generation == _generation) {
                _release();
                setState(() => _note = context.l10n.mcp_app_view_failed);
              }
            },
            onError: (Object _) {
              if (mounted && generation == _generation) {
                _release();
                setState(() => _note = context.l10n.mcp_app_view_failed);
              }
            },
          ),
    );
  }

  Future<bool> _post(Map<String, dynamic> message) async {
    final backend = _backend;
    if (backend == null) return false;
    try {
      return await backend.post(jsonEncode(message));
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic> _hostContext() {
    final locale = Localizations.maybeLocaleOf(context);
    return {
      'theme': _themeName,
      'displayMode': widget.record.displayMode,
      'availableDisplayModes': const ['inline', 'fullscreen'],
      'containerDimensions': {'width': _size.width, 'height': _size.height},
      if (locale != null) 'locale': locale.toLanguageTag(),
      'timeZone': DateTime.now().timeZoneName,
      'platform': 'mobile',
    };
  }

  /// Destroys the native view now; a fresh one is made for the next start.
  void _release() {
    _relay?.close();
    _relay = null;
    unawaited(_messages?.cancel());
    unawaited(_goneSub?.cancel());
    _messages = null;
    _goneSub = null;
    final backend = _backend;
    _backend = null;
    if (_live == this) _live = null;
    if (backend != null) unawaited(backend.dispose().catchError((_) {}));
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _generation++;
    mcpAppServers.removeListener(_onOptInChanged);
    unawaited(_reclaimSub.cancel());
    unawaited(_resumeSub.cancel());
    _binding?.noteHidden(widget.envelope.surfaceId);
    _relay?.close();
    unawaited(_messages?.cancel());
    unawaited(_goneSub?.cancel());
    final backend = _backend;
    _backend = null;
    if (_live == this) _live = null;
    if (backend != null) unawaited(backend.dispose().catchError((_) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backend = _backend;
    final note = _note;
    if (note != null || (backend == null && !_loading)) {
      return _Fallback(
        key: McpAppWorkspaceView.fallbackKey,
        text: widget.envelope.fallbackText,
        note: note ?? context.l10n.mcp_app_view_failed,
      );
    }
    if (backend == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _size = constraints.biggest;
          return KeyedSubtree(
            key: McpAppWorkspaceView.viewKey,
            child: backend.buildView(context),
          );
        },
      ),
    );
  }
}

/// The stored text result with the note saying why no view is shown.
class _Fallback extends StatelessWidget {
  const _Fallback({required this.text, required this.note, super.key});

  final String text;
  final String note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(HermesSpacing.lg),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: surfaceCardMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: theme.textTheme.bodyLarge),
              const SizedBox(height: HermesSpacing.md),
              Text(
                note,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

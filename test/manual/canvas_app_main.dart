// A manual check, not part of the app: the canvas chain end to end on a
// device, with no gateway. The real ChatSurfacesBinding, surface store,
// workspace host, CanvasSurfaceRenderer, TrustedHostView and bundled page
// run against an in-memory stand-in for the gateway calls
// (test/support/fake_canvas.dart). Used for the device check of tasks 8.5
// to 8.7:
//
//   flutter build apk --debug -t test/manual/canvas_app_main.dart
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_binding.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_chrome.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/surfaces/workspace/surface_workspace.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import '../support/fake_canvas.dart';
import 'canvas_sample_init.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  surfacesEnabled.value = true;
  runApp(const CanvasAppCheck());
}

class CanvasAppCheck extends StatefulWidget {
  const CanvasAppCheck({super.key});

  @override
  State<CanvasAppCheck> createState() => _CanvasAppCheckState();
}

class _CanvasAppCheckState extends State<CanvasAppCheck> {
  late final FakeCanvasGateway _gateway;
  late final ChatSurfacesBinding _binding;
  final SurfaceWorkspaceController _workspace = SurfaceWorkspaceController();
  final GlobalKey<NavigatorState> _navigator = GlobalKey();
  bool _dark = false;
  bool _online = true;
  int _agentEdits = 0;

  @override
  void initState() {
    super.initState();
    final init = jsonDecode(canvasSampleInit) as Map<String, dynamic>;
    _gateway = FakeCanvasGateway(
      document: init['document'] as Map<String, dynamic>,
      facts: Map<String, dynamic>.from(init['facts'] as Map),
    )..canCreateCanvas = true;
    _binding = ChatSurfacesBinding(gateway: _gateway)..workspace = _workspace;
    _binding.canvas
      ..gateway = _gateway
      // What the "Add live card" picker offers.
      ..refOptions = (() => const [
        CanvasRefOption(
          kind: 'thread',
          id: 'thr_8f2a',
          title: 'Fix the model picker',
        ),
        CanvasRefOption(
          kind: 'thread',
          id: 'thr_77aa',
          title: 'Write 120 numbered eight-line poems about mountains',
        ),
        CanvasRefOption(kind: 'session', id: 'sess_check', title: 'This chat'),
      ])
      ..openers = CanvasRefOpeners(
        openThread: (context, id) async {
          _navigator.currentState?.push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                appBar: AppBar(title: Text('Thread $id')),
                body: const Center(child: Text('The thread screen')),
              ),
            ),
          );
          return true;
        },
      );
    _gateway
      ..onEvent = ((type, payload) {
        _binding.applyEvent(type, payload);
        if (mounted) setState(() {});
      })
      ..addListener(() {
        if (mounted) setState(() {});
      });
    _binding.canvas.selection.addListener(() {
      if (mounted) setState(() {});
    });
    // The log shows the open canvas's state; follow it.
    _binding.store.addListener(() {
      _binding.canvas.session(_gateway.surfaceId)
        ?..removeListener(_refresh)
        ..addListener(_refresh);
    });
    _binding.applyEvent(SurfaceEventType.snapshot, {
      'surface': _gateway.envelopeJson(),
    });
  }

  @override
  void dispose() {
    _binding.dispose();
    _workspace.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _agentEdit() {
    final n = ++_agentEdits;
    _gateway.remoteEdit([
      {
        'op': 'create',
        'element': {
          'id': 'n_agent_$n',
          'kind': 'node',
          'label': 'Agent $n',
          'x': 600,
          'y': 380.0 + 80 * n,
          'w': 150,
          'h': 56,
          'tone': 'info',
        },
      },
      {
        'op': 'connect',
        'id': 'e_agent_$n',
        'source': 'n_ship',
        'target': 'n_agent_$n',
      },
    ]);
  }

  /// The chat menu's "New canvas", through the real title dialog.
  Future<void> _newCanvas() async {
    final context = _navigator.currentContext;
    if (context == null) return;
    final title = await askCanvasTitle(context);
    if (title == null || !mounted) return;
    await _binding.createCanvas(title);
    if (mounted) setState(() {});
  }

  void _facts() => _gateway.pushFacts({
    'c_thread': {
      'title': 'Fix the model picker',
      'status': 'done',
      'detail': 'All green',
      'read_at': '2026-11-28T09:20:41Z',
      'stale': false,
    },
    'c_bead': {
      'title': 'Canvas page',
      'status': 'waiting',
      'detail': 'blocked, task, P1',
      'read_at': '2026-11-28T09:20:41Z',
      'stale': false,
    },
  });

  void _toggleOnline() {
    setState(() => _online = !_online);
    _gateway.offline = !_online;
    if (_online) {
      _binding.onSessionBound();
    } else {
      _binding.canvas.setConnected(false);
    }
  }

  void _remove() {
    _gateway.status = 'removed';
    _binding.applyEvent(SurfaceEventType.removed, {
      'surface_id': _gateway.surfaceId,
      'revision': ++_gateway.revision,
    });
    setState(() {});
  }

  String get _log {
    final counts = <String, int>{};
    for (final call in _gateway.calls) {
      final name = call.replaceFirst('ui.', '');
      counts[name] = (counts[name] ?? 0) + 1;
    }
    var last = '';
    final applies = _gateway.paramsOf('ui.canvas.apply').toList();
    if (applies.isNotEmpty) {
      final p = applies.last;
      final ops = (p['ops'] as List)
          .map(
            (op) => '${(op as Map)['op']}(${op['id'] ?? op['element']?['id']})',
          )
          .join(',');
      last = ' | last apply base=${p['base_revision']} $ops';
    }
    final session = _binding.canvas.session(_gateway.surfaceId);
    final viewport = session?.viewport;
    return 'rev ${_gateway.revision} ${_online ? 'online' : 'OFFLINE'} '
        'calls $counts$last\n'
        'sel ${session?.selectionIds ?? []} '
        'view ${viewport == null ? '-' : '${viewport.x.round()},${viewport.y.round()} z${viewport.zoom.toStringAsFixed(2)}'} '
        'queued ${session?.queuedBatches ?? 0} '
        'ready ${session?.pageReady ?? false}\n'
        'log ${_binding.store.diagnostics.reversed.take(4).join('; ')}';
  }

  @override
  Widget build(BuildContext context) {
    final brightness = _dark ? Brightness.dark : Brightness.light;
    return MaterialApp(
      navigatorKey: _navigator,
      debugShowCheckedModeBanner: false,
      theme: hermesTheme(
        brightness,
        colorScheme: hermesColorScheme(brightness),
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: SurfaceWorkspaceHost(
        controller: _workspace,
        child: Scaffold(
          appBar: AppBar(title: const Text('Canvas check')),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListenableBuilder(
                    listenable: _binding,
                    builder: (context, _) => ListView(
                      children: [
                        ?_binding.buildItem(
                          context,
                          ChatSurfaceItem(surfaceId: _gateway.surfaceId),
                        ),
                        for (final live in _binding.liveSurfaces)
                          if (live.surfaceId != _gateway.surfaceId)
                            ?_binding.buildItem(
                              context,
                              ChatSurfaceItem(surfaceId: live.surfaceId),
                            ),
                      ],
                    ),
                  ),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    OutlinedButton(
                      key: const Key('check-new-canvas'),
                      onPressed: _newCanvas,
                      child: const Text('New canvas'),
                    ),
                    OutlinedButton(
                      onPressed: _agentEdit,
                      child: const Text('Agent edit'),
                    ),
                    OutlinedButton(
                      onPressed: _facts,
                      child: const Text('Facts'),
                    ),
                    OutlinedButton(
                      onPressed: _toggleOnline,
                      child: Text(_online ? 'Go offline' : 'Reconnect'),
                    ),
                    OutlinedButton(
                      onPressed: _remove,
                      child: const Text('Remove'),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(() => _dark = !_dark),
                      child: const Text('Theme'),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: ListenableBuilder(
                    listenable: _binding.canvas,
                    builder: (context, _) => Text(
                      _log,
                      key: const Key('gateway-log'),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                ),
                CanvasSelectionChip(binding: _binding.canvas),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

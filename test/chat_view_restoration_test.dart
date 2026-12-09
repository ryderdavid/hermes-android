// Task 8.3 (P8): the chat's view state comes back after the process ends;
// the surface document is read from the gateway again.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/chat_view_restoration.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/surfaces/workspace/surface_workspace.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_payloads.dart';
import 'support/fake_surfaces.dart';

Map<String, dynamic> _wire(SurfaceEnvelope surface) => {
  'schema': 1,
  'surface_id': surface.surfaceId,
  'name': surface.name,
  'renderer': surface.renderer,
  'renderer_version': surface.rendererVersion,
  'catalog_id': surface.catalogId,
  'revision': surface.revision,
  'title': surface.title,
  'fallback_text': surface.fallbackText,
  'status': surface.status.wire,
  'actions': surface.actions,
  'payload': surface.payload,
};

/// One run of the app: everything below is created anew after a restart.
class _Chat extends StatefulWidget {
  const _Chat();

  @override
  State<_Chat> createState() => _ChatState();
}

class _ChatState extends State<_Chat> {
  static _ChatState? current;
  final workspace = SurfaceWorkspaceController();
  final scroll = ScrollController();
  final restoration = GlobalKey<ChatViewRestorationState>();
  final opened = <String>[];
  late final ChatSurfacesBinding binding = ChatSurfacesBinding(
    gateway: FakeSurfacesGateway(),
    localState: SurfaceLocalStateStore(
      scope: 'restoration-test',
      preferences: SharedPreferences.getInstance(),
    ),
  );

  @override
  void initState() {
    super.initState();
    current = this;
  }

  @override
  void dispose() {
    binding.dispose();
    workspace.dispose();
    scroll.dispose();
    super.dispose();
  }

  void open(String id) {
    opened.add(id);
    workspace.open(
      SurfaceWorkspace(
        id: id,
        title: 'Briefing',
        builder: (_) => const Text('expanded'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ChatViewRestoration(
    key: restoration,
    restorationId: 'chat-view',
    workspace: workspace,
    store: binding.store,
    scrollController: scroll,
    openSurface: open,
    child: SurfaceWorkspaceHost(
      controller: workspace,
      child: Scaffold(
        body: ListView.builder(
          controller: scroll,
          itemCount: 60,
          itemBuilder: (_, i) => SizedBox(height: 100, child: Text('Row $i')),
        ),
      ),
    ),
  );
}

void _snapshot(int revision) {
  _ChatState.current!.binding.applyEvent(SurfaceEventType.snapshot, {
    'surface': _wire(a2uiEnvelope(a2uiCalculator(), revision: revision)),
  });
}

Future<void> _pump(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(412, 892);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const RootRestorationScope(
      restorationId: 'root',
      child: MaterialApp(
        restorationScopeId: 'app',
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: _Chat(),
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets('scrolled up with a surface expanded: the same surface opens '
      'once the gateway returns it, at the same revision and place', (
    tester,
  ) async {
    await _pump(tester);
    _snapshot(2);
    await tester.pumpAndSettle();
    final first = _ChatState.current!;
    final max = first.scroll.position.maxScrollExtent;
    first.scroll.jumpTo(max - 1500);
    first.open(a2uiSurfaceId);
    await tester.pumpAndSettle();
    expect(first.restoration.currentState!.expandedSurface, a2uiSurfaceId);
    expect(first.restoration.currentState!.displayedRevision, 2);

    await tester.restartAndRestore();
    // The transcript's end is laid out first, then the anchor is applied.
    await tester.pumpAndSettle();
    final second = _ChatState.current!;
    expect(identical(first, second), isFalse);
    // No document was kept: nothing opens until the gateway returns it.
    expect(second.workspace.isOpen, isFalse);
    expect(second.restoration.currentState!.restoredSurface, a2uiSurfaceId);
    expect(second.restoration.currentState!.displayedRevision, 2);
    expect(
      second.scroll.position.maxScrollExtent - second.scroll.position.pixels,
      1500,
    );

    _snapshot(2);
    await tester.pumpAndSettle();
    expect(second.opened, [a2uiSurfaceId]);
    expect(second.workspace.current?.id, a2uiSurfaceId);
    expect(find.text('expanded'), findsOneWidget);
    expect(second.restoration.currentState!.displayedRevision, 2);
  });

  testWidgets('nothing expanded and at the bottom: nothing is reopened', (
    tester,
  ) async {
    await _pump(tester);
    _snapshot(1);
    await tester.pumpAndSettle();
    final first = _ChatState.current!;
    first.scroll.jumpTo(first.scroll.position.maxScrollExtent);
    first.open(a2uiSurfaceId);
    await tester.pumpAndSettle();
    first.workspace.close();
    await tester.pumpAndSettle();

    await tester.restartAndRestore();
    final second = _ChatState.current!;
    _snapshot(1);
    await tester.pumpAndSettle();
    expect(second.opened, isEmpty);
    expect(second.restoration.currentState!.expandedSurface, isNull);
  });

  testWidgets('an artifact full view is not a surface and is not restored', (
    tester,
  ) async {
    await _pump(tester);
    final first = _ChatState.current!;
    first.open('html:/tmp/page.html');
    await tester.pumpAndSettle();
    expect(first.restoration.currentState!.expandedSurface, isNull);
  });
}

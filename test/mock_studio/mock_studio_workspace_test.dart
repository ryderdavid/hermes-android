import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/mock/mock_binding.dart';
import 'package:hermes_android/core/surfaces/mock/mock_studio_protocol.dart';
import 'package:hermes_android/core/surfaces/mock/mock_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/workspace/surface_workspace.dart';
import 'package:hermes_android/core/trusted_host/t1_host_pool.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n_test_utils.dart';
import 'fake_mock_gateway.dart';
import 'fake_studio_page.dart';

void main() {
  late List<FakeStudioPage> pages;
  late List<TrustedHostController> controllers;
  late ChatMockBinding binding;
  late T1HostPool pool;
  late SurfaceWorkspaceController workspace;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    pages = [];
    controllers = [];
    TrustedHostController make() {
      final page = FakeStudioPage();
      pages.add(page);
      final c = TrustedHostController(
        backend: page,
        protocol: const MockStudioPageProtocol(),
      );
      controllers.add(c);
      return c;
    }

    pool = T1HostPool(create: make);
    binding = ChatMockBinding(
      store: SurfaceStore(),
      comments: testCommentStore(),
      newController: make,
    )..hostPool = pool;
    workspace = SurfaceWorkspaceController();
  });

  tearDown(() {
    binding.dispose();
    pool.dispose();
  });

  final envelope = mockEnvelope();

  void openStudio() {
    workspace.open(
      SurfaceWorkspace(
        id: 's_m0c4d1e5f6a7',
        title: 'Coordinator threads',
        builder: (context) => MockScope(
          binding: binding,
          child: Builder(
            builder: (c) => MockSurfaceRenderer().buildWorkspace(
              c,
              SurfaceRenderRequest(envelope: envelope, onFailure: (_) {}),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> pumpHost(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testAppWithL10n(
        Scaffold(
          body: SurfaceWorkspaceHost(
            controller: workspace,
            parkedBuilder: pool.buildParked,
            child: const Center(child: Text('chat')),
          ),
        ),
      ),
    );
  }

  testWidgets('below 840dp the Studio covers the chat', (tester) async {
    await pumpHost(tester, const Size(412, 892));
    openStudio();
    await tester.pump();
    expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
    expect(find.byKey(const Key('fake-studio-page')), findsOneWidget);
    expect(pages.single.assetPath, 'assets/mock_studio/index.html');
  });

  testWidgets('at 840dp and wider the Studio sits beside the chat', (
    tester,
  ) async {
    await pumpHost(tester, const Size(1200, 800));
    openStudio();
    await tester.pump();
    expect(find.byKey(const Key('workspace-split')), findsOneWidget);
    expect(find.text('chat'), findsOneWidget);
    expect(find.byKey(const Key('fake-studio-page')), findsOneWidget);
  });

  testWidgets('unfolding keeps the Studio and its page', (tester) async {
    await pumpHost(tester, const Size(412, 892));
    openStudio();
    await tester.pump();
    pages.single.ready();
    await tester.pump();
    final state = tester.state<MockStudioViewState>(
      find.byType(MockStudioView),
    );
    final renders = pages.single.of('render').length;

    tester.view.physicalSize = const Size(1200, 800);
    await tester.pump();
    expect(find.byKey(const Key('workspace-split')), findsOneWidget);
    expect(
      tester.state<MockStudioViewState>(find.byType(MockStudioView)),
      same(state),
    );
    expect(controllers, hasLength(1));
    expect(controllers.single.isDisposed, isFalse);
    // Not loaded again; unfolded, the same page shows the artboard
    // (design MS8b), its frames compact.
    expect(pages.single.of('render'), hasLength(renders));
    expect(pages.single.of('artboard').last['on'], isTrue);
    // In single view the wider pane is a new width class.
    await tester.tap(find.byKey(const Key('mock-artboard-toggle')));
    await tester.pump();
    expect(pages.single.of('artboard').last['on'], isFalse);
    expect(pages.single.of('view').last['width_class'], isNot('compact'));
  });

  testWidgets('a reopened Studio reuses the kept page within the grace', (
    tester,
  ) async {
    await pumpHost(tester, const Size(412, 892));
    openStudio();
    await tester.pump();
    pages.single.ready();
    await tester.pump();
    workspace.close();
    await tester.pump();
    expect(pool.keeping, isTrue);
    openStudio();
    await tester.pump();
    expect(controllers, hasLength(1));
    // The kept page said ready before: it gets the mock at once.
    expect(pages.single.of('render'), hasLength(2));
    workspace.close();
    await tester.pump();
    await tester.pump(T1HostPool.defaultGrace);
    expect(controllers.single.isDisposed, isTrue);
  });
}

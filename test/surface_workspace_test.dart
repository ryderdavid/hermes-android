import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/workspace/surface_workspace.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/fake_surfaces.dart';
import 'support/workspace_demo.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

/// A chat stand-in with state of its own.
class _Chat extends StatefulWidget {
  const _Chat({required this.onExpand});

  final VoidCallback onExpand;

  @override
  State<_Chat> createState() => _ChatState();
}

class _ChatState extends State<_Chat> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chat')),
    body: Column(
      children: [
        TextButton(
          key: const Key('chat-tap'),
          onPressed: () => setState(() => taps++),
          child: Text('Chat taps $taps'),
        ),
        TextButton(
          key: const Key('chat-expand'),
          onPressed: widget.onExpand,
          child: const Text('Open'),
        ),
      ],
    ),
  );
}

const _workspace = SurfaceWorkspace(
  id: 's1',
  title: 'Release plan',
  builder: _body,
);

Widget _body(BuildContext context) => const DemoWorkspaceBody();

Future<void> _setWidth(WidgetTester tester, double width) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = Size(width, 800);
  await tester.pumpAndSettle();
}

Future<SurfaceWorkspaceController> _pump(
  WidgetTester tester, {
  required double width,
  bool pushed = false,
}) async {
  final controller = SurfaceWorkspaceController();
  addTearDown(controller.dispose);
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = Size(width, 800);
  addTearDown(tester.view.reset);
  Widget host(BuildContext _) => SurfaceWorkspaceHost(
    controller: controller,
    child: _Chat(onExpand: () => controller.open(_workspace)),
  );
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: pushed
          ? Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  key: const Key('open-chat'),
                  onPressed: () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: host)),
                  child: const Text('Sessions'),
                ),
              ),
            )
          : Builder(builder: host),
    ),
  );
  if (pushed) {
    await tester.tap(find.byKey(const Key('open-chat')));
    await tester.pumpAndSettle();
  }
  return controller;
}

double _chatPaneWidth(WidgetTester tester) =>
    tester.getSize(find.byKey(const Key('workspace-chat-pane'))).width;

void main() {
  group('Expand on the surface card', () {
    Widget card({
      required SurfaceRenderer renderer,
      VoidCallback? onExpand,
      SurfaceStatus status = SurfaceStatus.ready,
      ThemeData? theme,
    }) => MaterialApp(
      theme: theme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SurfaceCard(
          surfaceId: fakeSurfaceId,
          title: 'Release plan',
          fallbackText: 'A plan with four steps.',
          status: status,
          registry: fakeRegistry([renderer]),
          envelope: fakeEnvelope(status: status),
          onExpand: onExpand,
        ),
      ),
    );
    final expand = find.byKey(const Key('surface-card-expand'));

    testWidgets('shown when the renderer has a workspace', (tester) async {
      var opened = 0;
      await tester.pumpWidget(
        card(renderer: DemoWorkspaceRenderer(), onExpand: () => opened++),
      );
      expect(expand, findsOneWidget);
      expect(find.text('Expand'), findsOneWidget);
      await tester.tap(expand);
      expect(opened, 1);
    });

    testWidgets('its icon takes the M3 text button icon size, 18dp', (
      tester,
    ) async {
      // hmy-b9hc.1.4: the size comes from the button (TextButtonTokens
      // IconSize), not from the call site, under the app theme.
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          card(
            renderer: DemoWorkspaceRenderer(),
            onExpand: () {},
            theme: hermesTheme(brightness),
          ),
        );
        final icon = find.descendant(
          of: expand,
          matching: find.byIcon(HermesIcons.openInFull),
        );
        expect(tester.getSize(icon), const Size.square(18));
      }
    });

    testWidgets('not shown for a renderer without one', (tester) async {
      await tester.pumpWidget(
        card(renderer: FakeSurfaceRenderer(), onExpand: () {}),
      );
      expect(find.text('drawn'), findsOneWidget);
      expect(expand, findsNothing);
    });

    testWidgets('not shown without somewhere to open it', (tester) async {
      await tester.pumpWidget(card(renderer: DemoWorkspaceRenderer()));
      expect(expand, findsNothing);
    });

    testWidgets('not shown while the card shows its fallback', (tester) async {
      await tester.pumpWidget(
        card(
          renderer: DemoWorkspaceRenderer(),
          onExpand: () {},
          status: SurfaceStatus.removed,
        ),
      );
      expect(expand, findsNothing);
    });
  });

  group('below 840dp', () {
    testWidgets('opens full screen over the chat, close returns', (
      tester,
    ) async {
      final controller = await _pump(tester, width: 700);
      expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
      await tester.tap(find.byKey(const Key('chat-expand')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
      expect(find.byKey(const Key('workspace-split')), findsNothing);
      expect(
        tester.getSize(find.byKey(const Key('workspace-fullscreen'))),
        const Size(700, 800),
      );
      expect(find.text('Release plan'), findsOneWidget);
      expect(find.text('Workspace count 0'), findsOneWidget);
      // The chat is kept, but not on screen.
      expect(find.text('Chat'), findsNothing);
      expect(find.text('Chat', skipOffstage: false), findsOneWidget);

      expect(find.byTooltip('Close workspace'), findsOneWidget);
      await tester.tap(find.byKey(const Key('workspace-close')));
      await tester.pumpAndSettle();
      expect(controller.isOpen, isFalse);
      expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
      expect(find.text('Chat'), findsOneWidget);
    });

    testWidgets('system Back closes the workspace, not the chat', (
      tester,
    ) async {
      final controller = await _pump(tester, width: 700, pushed: true);
      await tester.tap(find.byKey(const Key('chat-expand')));
      await tester.pumpAndSettle();
      expect(controller.isOpen, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(controller.isOpen, isFalse);
      expect(find.text('Chat'), findsOneWidget);

      // With nothing open, Back leaves the chat as before.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Chat'), findsNothing);
      expect(find.text('Sessions'), findsOneWidget);
    });
  });

  group('at 840dp and above', () {
    testWidgets('chat and workspace side by side, close returns', (
      tester,
    ) async {
      final controller = await _pump(tester, width: 1000);
      await tester.tap(find.byKey(const Key('chat-expand')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('workspace-split')), findsOneWidget);
      expect(find.byKey(const Key('workspace-fullscreen')), findsNothing);
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('Workspace count 0'), findsOneWidget);
      expect(_chatPaneWidth(tester), 450);
      final pane = tester.getRect(find.byKey(const Key('workspace-pane')));
      expect(pane.left, 450 + SurfaceWorkspaceHost.gutter);
      expect(pane.right, 1000);

      await tester.tap(find.byKey(const Key('workspace-close')));
      await tester.pumpAndSettle();
      expect(controller.isOpen, isFalse);
      expect(find.byKey(const Key('workspace-split')), findsNothing);
      expect(tester.getSize(find.byType(_Chat)).width, 1000);
    });

    testWidgets('the gap between the panes is drawn in the theme\'s surface '
        'and outline colours', (tester) async {
      await _pump(tester, width: 1000);
      await tester.tap(find.byKey(const Key('chat-expand')));
      await tester.pumpAndSettle();
      final gutter = find.byKey(const Key('workspace-gutter'));
      final scheme = Theme.of(tester.element(gutter)).colorScheme;
      expect(
        tester
            .widget<ColoredBox>(
              find.descendant(of: gutter, matching: find.byType(ColoredBox)),
            )
            .color,
        scheme.surface,
      );
      expect(
        tester
            .widget<VerticalDivider>(
              find.descendant(
                of: gutter,
                matching: find.byType(VerticalDivider),
              ),
            )
            .color,
        scheme.outlineVariant,
      );
      expect(tester.getSize(gutter).width, SurfaceWorkspaceHost.gutter);
    });

    testWidgets('exactly 840 splits, 839 does not', (tester) async {
      await _pump(tester, width: 840);
      await tester.tap(find.byKey(const Key('chat-expand')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workspace-split')), findsOneWidget);
      await _setWidth(tester, 839);
      expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
    });

    testWidgets('the divider is a labelled 48dp handle', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, width: 1000);
      await tester.tap(find.byKey(const Key('chat-expand')));
      await tester.pumpAndSettle();

      final divider = find.byKey(const Key('workspace-divider'));
      expect(tester.getSize(divider).width, SurfaceWorkspaceHost.handleExtent);
      expect(tester.getCenter(divider).dx, 450 + 8);
      final node = tester.getSemantics(divider);
      expect(node.label, 'Resize panes');
      expect(node.value, '45%');
      final data = node.getSemanticsData();
      expect(data.hasAction(SemanticsAction.increase), isTrue);
      expect(data.hasAction(SemanticsAction.decrease), isTrue);

      tester.semantics.performAction(
        find.semantics.byLabel('Resize panes'),
        SemanticsAction.increase,
      );
      await tester.pumpAndSettle();
      expect(_chatPaneWidth(tester), 498);
      handle.dispose();
    });

    testWidgets('dragging the divider stays inside the pane minimums', (
      tester,
    ) async {
      final controller = await _pump(tester, width: 1000);
      await tester.tap(find.byKey(const Key('chat-expand')));
      await tester.pumpAndSettle();
      final divider = find.byKey(const Key('workspace-divider'));

      await tester.drag(divider, const Offset(60, 0));
      await tester.pumpAndSettle();
      expect(_chatPaneWidth(tester), closeTo(510, 20));

      await tester.drag(divider, const Offset(-900, 0));
      await tester.pumpAndSettle();
      expect(_chatPaneWidth(tester), SurfaceWorkspaceHost.minChatWidth);

      await tester.drag(divider, const Offset(900, 0));
      await tester.pumpAndSettle();
      const maxChat =
          1000 -
          SurfaceWorkspaceHost.minWorkspaceWidth -
          SurfaceWorkspaceHost.gutter;
      expect(_chatPaneWidth(tester), maxChat);
      expect(
        tester.getSize(find.byKey(const Key('workspace-pane'))).width,
        SurfaceWorkspaceHost.minWorkspaceWidth,
      );

      // The position is remembered for the session: closing and opening
      // again, and going narrow and back, both return to it.
      controller.close();
      await tester.pumpAndSettle();
      controller.open(_workspace);
      await tester.pumpAndSettle();
      expect(_chatPaneWidth(tester), maxChat);
      await _setWidth(tester, 700);
      await _setWidth(tester, 1000);
      expect(_chatPaneWidth(tester), maxChat);
    });
  });

  testWidgets('crossing 840dp keeps the same workspace and chat state', (
    tester,
  ) async {
    final controller = await _pump(tester, width: 700);
    await tester.tap(find.byKey(const Key('chat-tap')));
    await tester.tap(find.byKey(const Key('chat-expand')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('demo-workspace-increment')));
    await tester.tap(find.byKey(const Key('demo-workspace-increment')));
    await tester.pumpAndSettle();
    expect(find.text('Workspace count 2'), findsOneWidget);

    DemoWorkspaceBodyState workspaceState() =>
        tester.state(find.byType(DemoWorkspaceBody));
    State chatState() => tester.state(find.byType(_Chat, skipOffstage: false));
    final workspaceBefore = workspaceState();
    final chatBefore = chatState();
    final current = controller.current;

    // Unfold.
    await _setWidth(tester, 1000);
    expect(find.byKey(const Key('workspace-split')), findsOneWidget);
    expect(identical(workspaceState(), workspaceBefore), isTrue);
    expect(identical(chatState(), chatBefore), isTrue);
    expect(find.text('Workspace count 2'), findsOneWidget);
    expect(find.text('Chat taps 1'), findsOneWidget);
    await tester.tap(find.byKey(const Key('demo-workspace-increment')));
    await tester.pumpAndSettle();

    // Fold again.
    await _setWidth(tester, 700);
    expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
    expect(identical(workspaceState(), workspaceBefore), isTrue);
    expect(identical(chatState(), chatBefore), isTrue);
    expect(workspaceState().count, 3);
    expect(find.text('Workspace count 3'), findsOneWidget);
    expect(identical(controller.current, current), isTrue);

    // Rotation: the height changes too.
    tester.view.physicalSize = const Size(900, 600);
    await tester.pumpAndSettle();
    expect(identical(workspaceState(), workspaceBefore), isTrue);
    expect(find.text('Workspace count 3'), findsOneWidget);

    // Opening another surface is a new workspace.
    controller.open(
      const SurfaceWorkspace(id: 's2', title: 'Other', builder: _body),
    );
    await tester.pumpAndSettle();
    expect(identical(workspaceState(), workspaceBefore), isFalse);
    expect(find.text('Workspace count 0'), findsOneWidget);
  });
}

// The chat drawer's layout on its own (openspec android-canvas-chat-drawer,
// D1, D2, D4, D5): geometry per posture, the hinge, the peek fallback, tap
// and drag, the host routing, and a canvas that keeps its size.
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/workspace/surface_workspace.dart';
import 'package:hermes_android/core/surfaces/workspace/workspace_chat_drawer.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

final _canvasKey = GlobalKey(debugLabel: 'canvas');

class _Canvas extends StatefulWidget {
  const _Canvas({super.key});
  @override
  State<_Canvas> createState() => _CanvasState();
}

class _CanvasState extends State<_Canvas> {
  int builds = 0;
  @override
  Widget build(BuildContext context) {
    builds++;
    return const SizedBox.expand(key: Key('canvas-body'));
  }
}

Future<(WorkspaceChatDrawerController, SurfaceWorkspaceController)> _pump(
  WidgetTester tester, {
  Size size = const Size(412, 892),
  List<DisplayFeature> features = const [],
  int transcriptItems = 30,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  tester.view.displayFeatures = features;
  addTearDown(tester.view.reset);
  final drawer = WorkspaceChatDrawerController();
  final workspace = SurfaceWorkspaceController();
  addTearDown(drawer.dispose);
  addTearDown(workspace.dispose);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: SurfaceWorkspaceHost(
        controller: workspace,
        chatDrawerBuilder: (context, canvas) => WorkspaceChatDrawer(
          controller: drawer,
          canvas: canvas,
          preview: 'Last reply',
          transcript: ListView(
            key: const Key('transcript'),
            children: [
              for (var i = 0; i < transcriptItems; i++)
                SizedBox(height: 48, child: Text('Message $i')),
            ],
          ),
          composer: const SizedBox(
            key: Key('composer'),
            height: 72,
            child: TextField(),
          ),
        ),
        onChatDrawerBack: () {
          if (drawer.isOpen) {
            drawer.collapse();
            return true;
          }
          return false;
        },
        child: const Scaffold(body: Text('chat')),
      ),
    ),
  );
  workspace.open(
    SurfaceWorkspace(
      id: 'canvas-1',
      title: 'Release plan',
      chatDrawer: true,
      builder: (context) => _Canvas(key: _canvasKey),
    ),
  );
  await tester.pumpAndSettle();
  return (drawer, workspace);
}

double _transcript(WidgetTester tester) =>
    tester.getSize(find.byKey(const Key('transcript'))).height;

void main() {
  group('geometry', () {
    test('trailing from about 600dp, splitting at a separating hinge', () {
      expect(
        ChatDrawerGeometry.trailing(
          size: const Size(412, 800),
          features: const [],
          direction: TextDirection.ltr,
        ),
        isNull,
      );
      final flat = ChatDrawerGeometry.trailing(
        size: const Size(744, 800),
        features: const [],
        direction: TextDirection.ltr,
      )!;
      expect(flat.width, closeTo(744 * 0.44, 0.01));
      expect(flat.left + flat.width, 744);
      expect(flat.hinge, isFalse);
      // A flat fold does not separate.
      final flatFold = ChatDrawerGeometry.trailing(
        size: const Size(884, 800),
        features: [
          DisplayFeature(
            bounds: const Rect.fromLTWH(442, 0, 0, 800),
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureFlat,
          ),
        ],
        direction: TextDirection.ltr,
      )!;
      expect(flatFold.hinge, isFalse);
      final hinge = ChatDrawerGeometry.trailing(
        size: const Size(884, 800),
        features: [
          DisplayFeature(
            bounds: const Rect.fromLTWH(440, 0, 4, 800),
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ],
        direction: TextDirection.ltr,
      )!;
      expect(hinge.left, 444);
      expect(hinge.width, 440);
      expect(hinge.hinge, isTrue);
      // Right to left: the trailing region is before the hinge.
      final rtl = ChatDrawerGeometry.trailing(
        size: const Size(884, 800),
        features: [
          DisplayFeature(
            bounds: const Rect.fromLTWH(440, 0, 4, 800),
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ],
        direction: TextDirection.rtl,
      )!;
      expect(rtl.left, 0);
      expect(rtl.width, 440);
      // A hinge that leaves too narrow a region: the bottom drawer.
      expect(
        ChatDrawerGeometry.trailing(
          size: const Size(700, 800),
          features: [
            DisplayFeature(
              bounds: const Rect.fromLTWH(500, 0, 4, 800),
              type: DisplayFeatureType.hinge,
              state: DisplayFeatureState.postureHalfOpened,
            ),
          ],
          direction: TextDirection.ltr,
        ),
        isNull,
      );
    });

    test('peek is a third of the body, skipped when it would be too small', () {
      expect(
        ChatDrawerGeometry.peek(height: 700, available: 500),
        closeTo(238, 0.001),
      );
      expect(ChatDrawerGeometry.peek(height: 700, available: 100), isNull);
      expect(
        ChatDrawerGeometry.peek(height: 700, available: 500, textScale: 2),
        isNull,
      );
    });
  });

  testWidgets('cover: tap opens to peek, the chevron expands, a drag snaps; '
      'the canvas never changes size or state', (tester) async {
    final (drawer, _) = await _pump(tester);
    final canvasSize = tester.getSize(find.byKey(const Key('canvas-body')));
    final canvasState = _canvasKey.currentState;
    expect(_transcript(tester), 0);
    expect(find.text('Last reply'), findsOneWidget);

    await tester.tap(find.byKey(const Key('canvas-chat-handle')));
    await tester.pumpAndSettle();
    expect(drawer.bottom, ChatDrawerState.peek);
    final peek = _transcript(tester);
    expect(peek, greaterThan(120));

    await tester.tap(find.byKey(const Key('canvas-chat-expand')));
    await tester.pumpAndSettle();
    expect(drawer.bottom, ChatDrawerState.expanded);
    expect(_transcript(tester), greaterThan(peek));

    // A drag down past peek, released: collapsed.
    await tester.drag(
      find.byKey(const Key('canvas-chat-handle')),
      const Offset(0, 900),
    );
    await tester.pumpAndSettle();
    expect(drawer.bottom, ChatDrawerState.collapsed);
    expect(_transcript(tester), 0);

    // A slow drag up to near peek settles at peek.
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('canvas-chat-handle'))),
    );
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(Offset(0, -peek / 20));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(drawer.bottom, ChatDrawerState.peek);

    expect(tester.getSize(find.byKey(const Key('canvas-body'))), canvasSize);
    expect(_canvasKey.currentState, same(canvasState));
  });

  testWidgets('the keyboard moves the drawer, not the canvas', (tester) async {
    await _pump(tester);
    final canvasSize = tester.getSize(find.byKey(const Key('canvas-body')));
    final composerTop = tester.getTopLeft(find.byKey(const Key('composer'))).dy;
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const Key('canvas-body'))), canvasSize);
    expect(
      tester.getTopLeft(find.byKey(const Key('composer'))).dy,
      closeTo(composerTop - 320, 1),
    );
  });

  testWidgets('unfolded with a half-open hinge: the trailing drawer fills '
      'the region after the hinge; hiding it leaves a card', (tester) async {
    final (drawer, _) = await _pump(
      tester,
      size: const Size(884, 1000),
      features: [
        DisplayFeature(
          bounds: const Rect.fromLTWH(440, 0, 4, 1000),
          type: DisplayFeatureType.hinge,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ],
    );
    final canvasSize = tester.getSize(find.byKey(const Key('canvas-body')));
    expect(drawer.trailing, isTrue);
    expect(drawer.isOpen, isTrue);
    final surface = find.byKey(const Key('canvas-chat-drawer-surface'));
    expect(tester.getTopLeft(surface).dx, 444);
    expect(tester.getSize(surface).width, 440);
    expect(_transcript(tester), greaterThan(400));

    await tester.tap(find.byKey(const Key('canvas-chat-expand')));
    await tester.pumpAndSettle();
    expect(drawer.isOpen, isFalse);
    expect(_transcript(tester), 0);
    // The card stays in the trailing region, clear of the hinge.
    expect(tester.getTopLeft(surface).dx, greaterThanOrEqualTo(444));
    expect(tester.getSize(find.byKey(const Key('canvas-body'))), canvasSize);
  });

  testWidgets('Back collapses the drawer before closing the workspace', (
    tester,
  ) async {
    final (drawer, workspace) = await _pump(tester);
    drawer.open();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(drawer.isOpen, isFalse);
    expect(workspace.isOpen, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(workspace.isOpen, isFalse);
  });

  testWidgets('every drawer control has a 48dp target and a name', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);
    final handle = find.byKey(const Key('canvas-chat-handle'));
    expect(tester.getSize(handle).height, greaterThanOrEqualTo(48));
    expect(tester.getSemantics(handle).label, contains('No unread replies'));
    expect(tester.getSemantics(handle).label, contains('Open'));
    final expand = find.byKey(const Key('canvas-chat-expand'));
    expect(tester.getSize(expand).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(expand).height, greaterThanOrEqualTo(48));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('a reply cue plays once and leaves a dot and a count', (
    tester,
  ) async {
    final (drawer, _) = await _pump(tester);
    drawer
      ..setStatus(pending: false, unread: 2)
      ..cueArrival();
    await tester.pump();
    expect(find.byKey(const Key('canvas-chat-arrival-pulse')), findsOneWidget);
    // Settles: no repeating animation.
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('canvas-chat-arrival-pulse')), findsNothing);
    expect(find.byKey(const Key('canvas-chat-unread-dot')), findsOneWidget);
    expect(find.text('2 new replies'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('a workspace without chatDrawer keeps the existing layouts', (
    tester,
  ) async {
    final (_, workspace) = await _pump(tester, size: const Size(1200, 800));
    workspace.open(
      SurfaceWorkspace(
        id: 'artifact-1',
        title: 'Report',
        builder: (context) => const SizedBox.expand(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('canvas-chat-drawer')), findsNothing);
    expect(find.byKey(const Key('workspace-split')), findsOneWidget);
  });
}

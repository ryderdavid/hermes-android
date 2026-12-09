import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';
import 'package:hermes_android/core/widgets/transcript_edge_fade.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

// The chat header's transcript boundary (hmy-sjz.3): the bottom navigation
// fade from hmy-qwu, mirrored under the header. Transcript content scrolling
// under the header blends into the header's effective background over the
// same 24dp linear ramp; the header itself, its controls and the transcript
// gestures are untouched, and the start of history is never faded.

const _boundaryKey = Key('fade-boundary');
const _transcriptKey = Key('fade-transcript');
const _actionKey = Key('fade-header-action');
const _cardKey = Key('fade-card');

ThemeData _theme(String name) => switch (name) {
  'light' => hermesTheme(Brightness.light),
  'dark' => hermesTheme(Brightness.dark),
  'pure black' => hermesTheme(
    Brightness.dark,
    colorScheme: hermesColorScheme(Brightness.dark, pureBlack: true),
  ),
  // A stock Material 3 theme: the bar lifts to a tinted surfaceContainer
  // when content scrolls under it, so the fade must follow that color.
  _ => ThemeData(useMaterial3: true),
};

class _Harness extends StatefulWidget {
  const _Harness({
    required this.theme,
    required this.rows,
    required this.onTranscriptTap,
    required this.onAction,
  });

  final ThemeData theme;
  final int rows;
  final VoidCallback onTranscriptTap;
  final VoidCallback onAction;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  final scroll = ScrollController();
  double _composer = 0;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = widget.theme.colorScheme.onSurface;
    return MaterialApp(
      theme: widget.theme,
      home: RepaintBoundary(
        key: _boundaryKey,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Fixture chat'),
            actions: [
              IconButton(
                key: _actionKey,
                tooltip: 'Chat actions',
                onPressed: widget.onAction,
                icon: const Icon(HermesIcons.moreVert),
              ),
            ],
          ),
          body: Stack(
            children: [
              Positioned.fill(
                key: const ValueKey('transcript-layer'),
                child: GestureDetector(
                  onTap: widget.onTranscriptTap,
                  child: ListView.builder(
                    key: _transcriptKey,
                    controller: scroll,
                    padding: EdgeInsets.only(bottom: _composer),
                    itemCount: widget.rows,
                    // Solid contrasting rows: wherever the transcript shows
                    // through, the pixel reads as ink, not the surface.
                    itemBuilder: (context, index) =>
                        Container(height: 40, color: ink),
                  ),
                ),
              ),
              ChatHeaderEdgeFade(
                key: const ValueKey('header-fade-layer'),
                controller: scroll,
              ),
              FloatingComposerLayer(
                key: const ValueKey('composer-layer'),
                onSizeChanged: (size) {
                  if (size.height != _composer) {
                    setState(() => _composer = size.height);
                  }
                },
                child: const FloatingComposerCard(
                  cardKey: _cardKey,
                  child: SizedBox(height: 48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<_HarnessState> _pump(
  WidgetTester tester, {
  String theme = 'light',
  int rows = 60,
  List<String>? log,
}) async {
  await tester.pumpWidget(
    _Harness(
      theme: _theme(theme),
      rows: rows,
      onTranscriptTap: () => log?.add('transcript'),
      onAction: () => log?.add('action'),
    ),
  );
  await tester.pumpAndSettle();
  return tester.state<_HarnessState>(find.byType(_Harness));
}

void _setView(
  WidgetTester tester, {
  Size size = const Size(372, 914),
  double bar = 48,
  double keyboard = 0,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.viewPadding = FakeViewPadding(bottom: bar);
  tester.view.padding = FakeViewPadding(
    bottom: (bar - keyboard).clamp(0.0, bar),
  );
  tester.view.systemGestureInsets = FakeViewPadding(bottom: bar);
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
}

class _Shot {
  _Shot(this.width, this.bytes);
  final int width;
  final ByteData bytes;

  Color at(double x, double y) {
    final i = (y.floor() * width + x.floor()) * 4;
    return Color.fromARGB(
      bytes.getUint8(i + 3),
      bytes.getUint8(i),
      bytes.getUint8(i + 1),
      bytes.getUint8(i + 2),
    );
  }
}

Future<_Shot> _capture(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundaryKey),
  );
  final image = (await tester.runAsync(() => boundary.toImage()))!;
  final bytes = (await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  final shot = _Shot(image.width, bytes);
  image.dispose();
  return shot;
}

int _channelDistance(Color a, Color b) {
  int c(double v) => (v * 255).round();
  return [
    (c(a.r) - c(b.r)).abs(),
    (c(a.g) - c(b.g)).abs(),
    (c(a.b) - c(b.b)).abs(),
  ].reduce((x, y) => x > y ? x : y);
}

double _headerBottom(WidgetTester tester) =>
    tester.getRect(find.byType(AppBar)).bottom;

Future<void> _scrollTo(
  WidgetTester tester,
  _HarnessState state,
  double pixels,
) async {
  state.scroll.jumpTo(pixels);
  await tester.pumpAndSettle();
}

void main() {
  test('the fade reaches full strength over the shared ramp depth', () {
    expect(ChatHeaderEdgeFade.strengthFor(0, 0), 0);
    expect(ChatHeaderEdgeFade.strengthFor(-20, 0), 0);
    expect(ChatHeaderEdgeFade.strengthFor(12, 0), 0.5);
    expect(ChatHeaderEdgeFade.strengthFor(24, 0), 1);
    expect(ChatHeaderEdgeFade.strengthFor(900, 0), 1);
    expect(
      TranscriptEdgeFade.defaultFadeExtent,
      FloatingComposerLayer.navigationFadeHeight,
    );
  });

  for (final theme in ['light', 'dark', 'pure black', 'stock M3']) {
    testWidgets('$theme: content scrolled under the header blends into the '
        "header's painted background with no seam", (tester) async {
      addTearDown(tester.view.reset);
      _setView(tester);
      final state = await _pump(tester, theme: theme);
      await _scrollTo(tester, state, 400);

      final top = _headerBottom(tester);
      final fade = tester.getRect(find.byKey(ChatHeaderEdgeFade.fadeKey));
      expect(fade.top, top, reason: 'starts at the header edge, not over it');
      expect(fade.left, 0);
      expect(fade.width, 372);
      expect(fade.height, TranscriptEdgeFade.defaultFadeExtent);

      final context = tester.element(find.byType(Scaffold));
      final ink = Theme.of(context).colorScheme.onSurface.withAlpha(255);
      final shot = await _capture(tester);
      // An empty spot of the header, right of the title and left of the
      // action, as painted while the transcript is scrolled under it.
      final header = shot.at(260, top - 2);
      expect(
        _channelDistance(
          header,
          effectiveAppBarBackground(context, scrolledUnder: true),
        ),
        lessThanOrEqualTo(1),
        reason: 'the fade color is the effective header background',
      );
      // Across the boundary the first transcript pixel row is (almost)
      // the header color, instead of the contrasting ink row under it.
      final firstRow = shot.at(260, top);
      expect(_channelDistance(firstRow, header), lessThanOrEqualTo(8));
      expect(_channelDistance(ink, header), greaterThan(60));
      // Then it ramps monotonically to the plain transcript.
      var previous = 0;
      for (var d = 0.0; d < 24; d += 4) {
        final distance = _channelDistance(shot.at(260, top + d), header);
        expect(distance, greaterThanOrEqualTo(previous), reason: 'd=$d');
        previous = distance;
      }
      expect(shot.at(260, top + 25), ink);
    });
  }

  testWidgets('the top ramp mirrors the bottom navigation ramp pixel for '
      'pixel', (tester) async {
    addTearDown(tester.view.reset);
    _setView(tester);
    final state = await _pump(tester);
    await _scrollTo(tester, state, 400);

    final top = _headerBottom(tester);
    // The bottom backdrop: opaque over the 48dp navigation inset, ramping
    // over 24dp above it. Sample beside the card, where only the
    // transcript and the backdrop paint.
    final rampTop = 914 - 48 - FloatingComposerLayer.navigationFadeHeight;
    final shot = await _capture(tester);
    for (var d = 0.0; d < 24; d += 1) {
      final fromHeader = shot.at(4, top + d);
      final fromNavigation = shot.at(4, rampTop + 23 - d);
      expect(
        _channelDistance(fromHeader, fromNavigation),
        lessThanOrEqualTo(1),
        reason: 'd=$d',
      );
    }
  });

  testWidgets('at the start of history and in short chats nothing is faded', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    _setView(tester);
    final state = await _pump(tester);

    expect(state.scroll.position.pixels, 0);
    expect(find.byKey(ChatHeaderEdgeFade.fadeKey), findsNothing);
    final top = _headerBottom(tester);
    final ink = Theme.of(tester.element(find.byType(Scaffold)))
        .colorScheme
        .onSurface
        .withAlpha(255);
    var shot = await _capture(tester);
    expect(shot.at(260, top), ink, reason: 'first row fully readable');

    // Partway into the ramp the fade comes in gradually, not as a switch.
    await _scrollTo(tester, state, 12);
    final partial = tester.widget<TranscriptEdgeFade>(
      find.byKey(ChatHeaderEdgeFade.fadeKey),
    );
    expect(partial.opacity, closeTo(0.5, 1e-9));

    // Back at the start it is gone again.
    await _scrollTo(tester, state, 0);
    expect(find.byKey(ChatHeaderEdgeFade.fadeKey), findsNothing);

    // A chat too short to scroll is never cropped.
    await _pump(tester, rows: 3);
    expect(find.byKey(ChatHeaderEdgeFade.fadeKey), findsNothing);
    shot = await _capture(tester);
    expect(shot.at(260, top), ink);
  });

  testWidgets('the header keeps its size, controls and semantics; touches in '
      'the fade reach the transcript', (tester) async {
    addTearDown(tester.view.reset);
    _setView(tester);
    final log = <String>[];
    final state = await _pump(tester, log: log);
    final headerBefore = tester.getRect(find.byType(AppBar));
    final actionBefore = tester.getRect(find.byKey(_actionKey));

    await _scrollTo(tester, state, 400);
    expect(find.byKey(ChatHeaderEdgeFade.fadeKey), findsOneWidget);
    expect(tester.getRect(find.byType(AppBar)), headerBefore);
    expect(tester.getRect(find.byKey(_actionKey)), actionBefore);
    // The fade is wholly below the header's controls.
    final fade = tester.getRect(find.byKey(ChatHeaderEdgeFade.fadeKey));
    expect(fade.top, greaterThanOrEqualTo(actionBefore.bottom));

    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Fixture chat'), findsOneWidget);
    expect(find.byTooltip('Chat actions'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(ChatHeaderEdgeFade.fadeKey),
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );
    semantics.dispose();

    await tester.tap(find.byKey(_actionKey));
    await tester.pump(const Duration(milliseconds: 400));
    expect(log, ['action']);

    await tester.tapAt(Offset(186, fade.top + 6));
    await tester.pump(const Duration(milliseconds: 400));
    expect(log, ['action', 'transcript']);

    // A drag that starts inside the fade still scrolls the transcript.
    await tester.dragFrom(Offset(186, fade.top + 10), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(state.scroll.position.pixels, lessThan(400));
  });

  for (final (name, size, keyboard) in [
    ('folded, keyboard open', const Size(372, 914), 320.0),
    ('unfolded, keyboard open', const Size(884, 1032), 360.0),
    ('short landscape, keyboard open', const Size(914, 372), 200.0),
  ]) {
    testWidgets('$name: the fade stays under the unchanged header and the '
        'bottom backdrop stays off over the keyboard', (tester) async {
      addTearDown(tester.view.reset);
      _setView(tester, size: size);
      final state = await _pump(tester);
      final headerBefore = tester.getRect(find.byType(AppBar));

      _setView(tester, size: size, keyboard: keyboard);
      await tester.pumpAndSettle();
      await _scrollTo(tester, state, 400);

      expect(tester.getRect(find.byType(AppBar)), headerBefore);
      final fade = tester.getRect(find.byKey(ChatHeaderEdgeFade.fadeKey));
      expect(fade.top, headerBefore.bottom);
      expect(fade.width, size.width);
      expect(fade.height, TranscriptEdgeFade.defaultFadeExtent);
      expect(
        find.byKey(FloatingComposerLayer.navigationBackdropKey),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  }
}

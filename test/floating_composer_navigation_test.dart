import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';
import 'package:hermes_android/core/widgets/keyboard_inset_guard.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

// The floating composer over the Android system navigation (hmy-qwu,
// hmy-f7t): the card and its controls clear the real navigation inset
// (3-button bar, gesture handle, large-screen taskbar) exactly once, and the
// transcript scrolling past the card fades into an opaque app surface behind
// the navigation instead of staying readable there.

const _transcriptKey = Key('nav-transcript');
const _cardKey = Key('nav-card');
const _fieldKey = Key('nav-field');
const _sendKey = Key('nav-send');
const _boundaryKey = Key('nav-boundary');
const _lastRowKey = Key('nav-last-row');

/// A device posture: logical size and its bottom navigation insets.
typedef _Posture = ({String name, Size size, double bar, double gesture});

const _folded3Button = (
  name: 'folded, 3-button bar',
  size: Size(372, 914),
  bar: 48.0,
  gesture: 48.0,
);
const _foldedGesture = (
  name: 'folded, gesture handle',
  size: Size(372, 914),
  bar: 24.0,
  gesture: 32.0,
);
const _unfoldedTaskbar = (
  name: 'unfolded, taskbar',
  size: Size(884, 1032),
  bar: 56.0,
  gesture: 56.0,
);
const _unfoldedTaskbarGestureOnly = (
  name: 'unfolded, taskbar reported as gesture area',
  size: Size(884, 1032),
  bar: 16.0,
  gesture: 56.0,
);

void _setPosture(
  WidgetTester tester,
  _Posture posture, {
  double keyboard = 0,
  bool engineSubtractsKeyboard = true,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = posture.size;
  tester.view.viewPadding = FakeViewPadding(bottom: posture.bar);
  // The engine reports padding as max(0, viewPadding - viewInsets).
  final padding = engineSubtractsKeyboard
      ? (posture.bar - keyboard).clamp(0.0, posture.bar)
      : posture.bar;
  tester.view.padding = FakeViewPadding(bottom: padding);
  tester.view.systemGestureInsets = FakeViewPadding(bottom: posture.gesture);
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
}

ThemeData _theme(String name) => switch (name) {
  'light' => hermesTheme(Brightness.light),
  'dark' => hermesTheme(Brightness.dark),
  _ => hermesTheme(
    Brightness.dark,
    colorScheme: hermesColorScheme(Brightness.dark, pureBlack: true),
  ),
};

class _Harness extends StatefulWidget {
  const _Harness({required this.theme, required this.onTranscriptTap});

  final ThemeData theme;
  final VoidCallback onTranscriptTap;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  double _composer = 0;
  final scroll = ScrollController();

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
      builder: (context, child) => KeyboardInsetGuard(child: child!),
      home: RepaintBoundary(
        key: _boundaryKey,
        child: Scaffold(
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
                    itemCount: 40,
                    // Solid contrasting rows: wherever the transcript shows
                    // through, the pixel reads as ink, not the surface.
                    itemBuilder: (context, index) => Container(
                      key: index == 39 ? _lastRowKey : null,
                      height: 40,
                      color: ink,
                    ),
                  ),
                ),
              ),
              FloatingComposerLayer(
                key: const ValueKey('composer-layer'),
                onSizeChanged: (size) {
                  if (size.height != _composer) {
                    setState(() => _composer = size.height);
                  }
                },
                child: FloatingComposerCard(
                  cardKey: _cardKey,
                  child: Row(
                    children: [
                      const Expanded(child: TextField(key: _fieldKey)),
                      IconButton(
                        key: _sendKey,
                        onPressed: () {},
                        icon: const Icon(HermesIcons.sendFill),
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
}

Future<int> _pump(
  WidgetTester tester, {
  String theme = 'light',
  List<int>? taps,
}) async {
  await tester.pumpWidget(
    _Harness(theme: _theme(theme), onTranscriptTap: () => taps?.add(1)),
  );
  await tester.pumpAndSettle();
  return 0;
}

Future<ui.Image> _capture(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundaryKey),
  );
  return (await tester.runAsync(() => boundary.toImage()))!;
}

Future<Color> _pixel(ui.Image image, WidgetTester tester, Offset at) async {
  final bytes = (await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  final i = (at.dy.floor() * image.width + at.dx.floor()) * 4;
  return Color.fromARGB(
    bytes.getUint8(i + 3),
    bytes.getUint8(i),
    bytes.getUint8(i + 1),
    bytes.getUint8(i + 2),
  );
}

double _expectedInset(_Posture posture) =>
    posture.gesture > posture.bar ? posture.gesture : posture.bar;

void main() {
  group('navigationInset', () {
    MediaQueryData media({
      double padding = 0,
      double viewPadding = 0,
      double gesture = 0,
    }) => MediaQueryData(
      padding: EdgeInsets.only(bottom: padding),
      viewPadding: EdgeInsets.only(bottom: viewPadding),
      systemGestureInsets: EdgeInsets.only(bottom: gesture),
    );

    test('reserves the bar, or a taller gesture area, once', () {
      expect(
        FloatingComposerCard.navigationInset(
          media(padding: 48, viewPadding: 48, gesture: 48),
        ),
        48,
      );
      expect(
        FloatingComposerCard.navigationInset(
          media(padding: 24, viewPadding: 24, gesture: 32),
        ),
        32,
      );
      expect(
        FloatingComposerCard.navigationInset(
          media(padding: 56, viewPadding: 56, gesture: 20),
        ),
        56,
      );
    });

    test('is zero without navigation or with the keyboard open', () {
      expect(FloatingComposerCard.navigationInset(media()), 0);
      expect(
        FloatingComposerCard.navigationInset(
          media(viewPadding: 48, gesture: 48),
        ),
        0,
      );
    });

    test('ignores a gesture area no taller than the window bar mid-IME', () {
      // A Scaffold body sees viewPadding already reduced by the keyboard.
      expect(
        FloatingComposerCard.navigationInset(
          media(padding: 24, viewPadding: 24, gesture: 48),
          systemBar: 48,
        ),
        24,
      );
    });

    test('shrinks continuously as the keyboard consumes the padding', () {
      var previous = double.infinity;
      for (var padding = 24.0; padding >= 0; padding -= 4) {
        final inset = FloatingComposerCard.navigationInset(
          media(padding: padding, viewPadding: 24, gesture: 40),
        );
        expect(inset, lessThanOrEqualTo(previous));
        expect(inset, lessThanOrEqualTo(40 * padding / 24 + 1e-9));
        previous = inset;
      }
      expect(previous, 0);
    });
  });

  for (final posture in [
    _folded3Button,
    _foldedGesture,
    _unfoldedTaskbar,
    _unfoldedTaskbarGestureOnly,
  ]) {
    testWidgets('${posture.name}: controls clear the navigation and the '
        'transcript behind it is painted over', (tester) async {
      addTearDown(tester.view.reset);
      _setPosture(tester, posture);
      final taps = <int>[];
      await _pump(tester, taps: taps);

      final height = posture.size.height;
      final inset = _expectedInset(posture);
      final card = tester.getRect(find.byKey(_cardKey));
      final send = tester.getRect(find.byKey(_sendKey));
      expect(card.bottom, moreOrLessEquals(height - inset - 12));
      expect(send.bottom, lessThanOrEqualTo(height - inset));

      // The backdrop covers the inset plus the short ramp, and stays below
      // the card's top so it never reaches the transcript above the card.
      final backdrop = tester.getRect(
        find.byKey(FloatingComposerLayer.navigationBackdropKey),
      );
      expect(backdrop.bottom, height);
      expect(backdrop.left, 0);
      expect(backdrop.width, posture.size.width);
      expect(
        backdrop.top,
        moreOrLessEquals(
          height - inset - FloatingComposerLayer.navigationFadeHeight,
        ),
      );
      expect(backdrop.top, greaterThan(card.top));
      expect(
        find.ancestor(
          of: find.byKey(FloatingComposerLayer.navigationBackdropKey),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );

      // Paint: under the navigation the contrasting transcript is fully
      // replaced by the opaque surface; above the ramp, beside the card,
      // it still shows.
      final surface = Theme.of(tester.element(find.byKey(_cardKey)))
          .scaffoldBackgroundColor;
      final ink = Theme.of(tester.element(find.byKey(_cardKey)))
          .colorScheme
          .onSurface;
      final image = await _capture(tester);
      for (final y in [height - 1, height - inset / 2, height - inset + 1]) {
        expect(
          await _pixel(image, tester, Offset(posture.size.width / 2, y)),
          surface.withAlpha(255),
          reason: 'nav pixel at y=$y',
        );
        expect(
          await _pixel(image, tester, Offset(4, y)),
          surface.withAlpha(255),
        );
      }
      expect(
        await _pixel(image, tester, Offset(4, card.center.dy - 30)),
        ink.withAlpha(255),
      );
      image.dispose();

      // No hit-testing interception: a tap in the navigation backdrop area
      // beside the card reaches the transcript.
      await tester.tapAt(Offset(4, height - inset - 4));
      await tester.pump(const Duration(milliseconds: 400));
      expect(taps, hasLength(1));
    });
  }

  for (final theme in ['light', 'dark', 'pure black']) {
    testWidgets('$theme: the navigation surface is the opaque app surface', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      _setPosture(tester, _folded3Button);
      await _pump(tester, theme: theme);
      final expected = _theme(theme).scaffoldBackgroundColor.withAlpha(255);
      if (theme == 'pure black') expect(expected, const Color(0xFF000000));
      final image = await _capture(tester);
      expect(
        await _pixel(
          image,
          tester,
          Offset(186, _folded3Button.size.height - 10),
        ),
        expected,
      );
      image.dispose();
    });
  }

  testWidgets('scrolled to the end, the last row sits above the card and '
      'is not masked by the fade', (tester) async {
    addTearDown(tester.view.reset);
    _setPosture(tester, _unfoldedTaskbar);
    await _pump(tester);
    final state = tester.state<_HarnessState>(find.byType(_Harness));
    state.scroll.jumpTo(state.scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();

    final last = tester.getRect(find.byKey(_lastRowKey));
    final card = tester.getRect(find.byKey(_cardKey));
    final backdrop = tester.getRect(
      find.byKey(FloatingComposerLayer.navigationBackdropKey),
    );
    expect(last.bottom, lessThanOrEqualTo(card.top));
    expect(last.bottom, lessThan(backdrop.top));
    final ink = Theme.of(tester.element(find.byKey(_cardKey)))
        .colorScheme
        .onSurface;
    final image = await _capture(tester);
    expect(
      await _pixel(image, tester, Offset(4, last.bottom - 1)),
      ink.withAlpha(255),
    );
    image.dispose();
  });

  testWidgets('the keyboard replaces the navigation inset without double '
      'spacing, painting nothing over it, and keeps the field', (tester) async {
    addTearDown(tester.view.reset);
    _setPosture(tester, _folded3Button);
    await _pump(tester);
    await tester.tap(find.byKey(_fieldKey));
    await tester.pump();
    final editable = tester.state<EditableTextState>(find.byType(EditableText));
    const height = 914.0;

    // Half-way through the IME animation the card rides the keyboard.
    _setPosture(tester, _folded3Button, keyboard: 24);
    await tester.pump();
    expect(
      tester.getRect(find.byKey(_cardKey)).bottom,
      moreOrLessEquals(height - 24 - 24 - 12),
    );

    _setPosture(tester, _folded3Button, keyboard: 320);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(_cardKey)).bottom,
      moreOrLessEquals(height - 320 - 12),
    );
    expect(
      find.byKey(FloatingComposerLayer.navigationBackdropKey),
      findsNothing,
    );
    expect(
      tester.state<EditableTextState>(find.byType(EditableText)),
      same(editable),
    );
    expect(editable.widget.focusNode.hasFocus, isTrue);

    _setPosture(tester, _folded3Button);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(_cardKey)).bottom,
      moreOrLessEquals(height - 48 - 12),
    );
    expect(
      find.byKey(FloatingComposerLayer.navigationBackdropKey),
      findsOneWidget,
    );
    expect(
      tester.state<EditableTextState>(find.byType(EditableText)),
      same(editable),
    );
  });

  testWidgets('a gesture-area fallback also rides the keyboard without '
      'double spacing', (tester) async {
    addTearDown(tester.view.reset);
    _setPosture(tester, _foldedGesture);
    await _pump(tester);
    await tester.tap(find.byKey(_fieldKey));
    await tester.pump();
    expect(
      tester.getRect(find.byKey(_cardKey)).bottom,
      moreOrLessEquals(914 - 32 - 12),
    );
    // 12 of the 24dp bar consumed: half the 8dp gesture excess remains.
    _setPosture(tester, _foldedGesture, keyboard: 12);
    await tester.pump();
    expect(
      tester.getRect(find.byKey(_cardKey)).bottom,
      moreOrLessEquals(914 - 12 - 16 - 12),
    );
    _setPosture(tester, _foldedGesture, keyboard: 300);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(_cardKey)).bottom,
      moreOrLessEquals(914 - 300 - 12),
    );
  });

  testWidgets('a stale keyboard inset no longer drops the composer onto the '
      'taskbar (hmy-f7t)', (tester) async {
    addTearDown(tester.view.reset);
    // One UI leaves the IME inset behind after the keyboard is gone; the
    // engine then reports zero padding although the taskbar is still there.
    _setPosture(tester, _unfoldedTaskbar, keyboard: 300);
    await _pump(tester);
    expect(
      FocusManager.instance.primaryFocus?.context?.widget,
      isNot(isA<EditableText>()),
    );
    final card = tester.getRect(find.byKey(_cardKey));
    expect(card.bottom, moreOrLessEquals(1032 - 56 - 12));
    expect(
      tester.getRect(find.byKey(_sendKey)).bottom,
      lessThanOrEqualTo(1032 - 56),
    );
    expect(
      tester
          .getRect(find.byKey(FloatingComposerLayer.navigationBackdropKey))
          .top,
      moreOrLessEquals(1032 - 56 - 24),
    );
  });

  testWidgets('folding and unfolding with the field focused re-reserves the '
      'new inset and keeps the editor', (tester) async {
    addTearDown(tester.view.reset);
    _setPosture(tester, _folded3Button);
    await _pump(tester);
    await tester.tap(find.byKey(_fieldKey));
    await tester.pump();
    final editable = tester.state<EditableTextState>(find.byType(EditableText));

    _setPosture(tester, _unfoldedTaskbar);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(_cardKey)).bottom,
      moreOrLessEquals(1032 - 56 - 12),
    );
    _setPosture(tester, _foldedGesture);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(_cardKey)).bottom,
      moreOrLessEquals(914 - 32 - 12),
    );
    expect(
      tester.state<EditableTextState>(find.byType(EditableText)),
      same(editable),
    );
    expect(editable.widget.focusNode.hasFocus, isTrue);
  });
}

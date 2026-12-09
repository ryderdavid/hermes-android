// Text contrast of the MockStudio chrome and comment card (hmy-b9hc.4.4,
// mock-studio task 6.1): the Material Expressive floors under hermesTheme,
// 4.5:1 for text and 3:1 for icons, in light, dark and pure black, blue
// seed and Hermes gold (the golden matrix). Every text and icon in the
// chrome, the tray, the comment box and done detail (card and sheet), the
// Review sheet, the inspector and the waive dialog is measured as rendered,
// against the nearest fill painted under it. Disabled buttons are exempt
// (WCAG 1.4.3 inactive components). Values are recorded in mock-studio
// design.md, "Material Expressive conformance".
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/mock/mock_binding.dart';
import 'package:hermes_android/core/surfaces/mock/mock_poster_card.dart';
import 'package:hermes_android/core/surfaces/mock/mock_refusal_card.dart';
import 'package:hermes_android/core/surfaces/mock/mock_studio_chrome.dart';
import 'package:hermes_android/core/surfaces/mock/mock_studio_sheets.dart';
import 'package:hermes_android/core/surfaces/mock/mock_wire.dart';
import 'package:hermes_android/core/surfaces/surface_renderers.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../goldens/golden_harness.dart' show GoldenVariant, goldenMatrix;
import 'fake_mock_gateway.dart';
import 'fake_studio_page.dart';
import 'studio_harness.dart';

/// The lowest ratio seen per (part, light|dark) across the matrix, printed
/// at the end for design.md.
final Map<String, double> _lowest = {};

final _counter = RegExp(r'^\d+/\d+$');

/// The colour painted under [element]: the first opaque fill above it,
/// with any translucent fills between composited over it. `null` when the
/// element sits in a disabled button (exempt).
Color? _backdrop(Element element, String text, ThemeData theme) {
  final layers = <Color>[];
  var exempt = false;
  Color? opaque;
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    if (widget is ButtonStyleButton && !widget.enabled) {
      exempt = true;
      return false;
    }
    Color? fill;
    if (widget is Material && widget.type != MaterialType.transparency) {
      fill = widget.color;
    } else if (widget is Ink) {
      fill = _decorationColor(widget.decoration);
    } else if (widget is DecoratedBox) {
      fill = _decorationColor(widget.decoration);
    } else if (widget is ColoredBox) {
      fill = widget.color;
    } else if (widget is InputDecorator &&
        widget.decoration.filled == true &&
        !_counter.hasMatch(text)) {
      // The hint sits on the field's fill; the counter sits below it.
      fill = widget.decoration.fillColor;
    }
    if (fill == null || fill.a == 0) return true;
    if (fill.a >= 1) {
      opaque = fill;
      return false;
    }
    layers.add(fill);
    return true;
  });
  if (exempt) return null;
  var color = opaque ?? theme.colorScheme.surface;
  for (final layer in layers.reversed) {
    color = Color.alphaBlend(layer, color);
  }
  return color;
}

Color? _decorationColor(Decoration? decoration) => switch (decoration) {
  BoxDecoration(:final color) => color,
  ShapeDecoration(:final color) => color,
  _ => null,
};

/// Checks every text and icon under [root] and records the ratios.
void _measure(
  WidgetTester tester,
  GoldenVariant variant,
  String part,
  Finder root,
) {
  expect(root, findsWidgets, reason: '$part ${variant.name}');
  final theme = Theme.of(tester.element(root.first));
  final texts = find.descendant(of: root, matching: find.byType(RichText));
  var measured = 0;
  for (final element in texts.evaluate()) {
    final rich = element.widget as RichText;
    final text = rich.text.toPlainText();
    if (text.trim().isEmpty) continue;
    final style = rich.text.style;
    final fg = style?.color;
    if (fg == null) continue;
    final bg = _backdrop(element, text, theme);
    if (bg == null) continue;
    final icon = style?.fontFamily == 'MaterialIcons';
    final ratio = contrastRatio(Color.alphaBlend(fg, bg), bg);
    final floor = icon ? 3.0 : 4.5;
    expect(
      ratio,
      greaterThanOrEqualTo(floor),
      reason: '${variant.name} $part "${icon ? 'icon' : text}"',
    );
    final mode =
        '${variant.brightness == Brightness.light ? 'light' : 'dark'} '
        '${variant.name.split('_').last}';
    final key = '$part · ${icon ? 'icons' : 'text'} · $mode';
    final seen = _lowest[key];
    if (seen == null || ratio < seen) _lowest[key] = ratio;
    measured++;
  }
  expect(measured, greaterThan(0), reason: '$part ${variant.name}');
}

Future<StudioHarness> _studio(
  WidgetTester tester,
  GoldenVariant variant, {
  Size size = const Size(412, 892),
  List<String> targets = const ['android-m3e', 'ios-26'],
}) async {
  final h = StudioHarness();
  h.envelope = mockEnvelope(
    revision: 4,
    payload: {
      ...threadsPayload(),
      'targets': targets,
      'ops': [
        {'op': 'replace_text', 'mid': 'row_2', 'value': 'Rotate the key'},
      ],
      'comments': [
        {
          'n': 1,
          'element_id': 'row_1',
          'label': 'Fix the flaky test',
          'status': 'done',
          'reply': 'Shortened to two words.',
        },
        {
          'n': 2,
          'element_id': 'row_3',
          'label': 'Ship the build',
          'status': 'open',
        },
      ],
      'next_comment': 3,
      'waivers': [
        {'rule': 'SLOP-01', 'reason': 'the emoji is the brand', 'at': ''},
      ],
    },
  );
  await h.pump(tester, size: size, theme: variant.theme);
  await h.ready(tester);
  await tester.pumpAndSettle();
  return h;
}

void _refuse(StudioHarness h) => h.binding.applyEvent('ui.mock.refused', {
  'surface_id': h.envelope.surfaceId,
  'failures': [
    {
      'rule': 'SLOP-03',
      'text': 'No placeholder or famous-fake data',
      'mids': ['row_4'],
    },
  ],
});

final _chrome = find.byType(MockStudioChrome);
final _tray = find.byType(MockCommentTray);
final _sheet = find.byType(BottomSheet);
final _card = find.byKey(const Key('mock-anchored-card'));

void main() {
  tearDownAll(() {
    final keys = _lowest.keys.toList()..sort();
    for (final key in keys) {
      debugPrint('contrast $key: ${_lowest[key]!.toStringAsFixed(2)}');
    }
  });

  test('pin numbers: on-primary on primary, and swapped when open', () {
    // The page draws pins in the two colours the app passes it
    // (studio.css .mock-pin); an open pin swaps them.
    for (final variant in goldenMatrix) {
      final scheme = variant.theme.colorScheme;
      final ratio = contrastRatio(scheme.onPrimary, scheme.primary);
      expect(ratio, greaterThanOrEqualTo(4.5), reason: variant.name);
      final mode = variant.brightness == Brightness.light ? 'light' : 'dark';
      final key = 'pins · text · $mode ${variant.name.split('_').last}';
      final seen = _lowest[key];
      if (seen == null || ratio < seen) _lowest[key] = ratio;
    }
  });

  for (final variant in goldenMatrix) {
    group(variant.name, () {
      testWidgets('chrome and tray, Comment on, an added platform', (
        tester,
      ) async {
        final h = await _studio(tester, variant);
        _refuse(h);
        final comments = h.binding.commentsFor(h.envelope.surfaceId);
        comments.add(mid: 'row_2', label: 'Rotate the key', text: 'move up');
        await h.commentMode(tester);
        await tester.tap(find.byKey(const Key('mock-more-platforms')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('mock-add-platform-web-saas')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('mock-keep-platforms')), findsOneWidget);
        _measure(tester, variant, 'chrome', _chrome);
        _measure(tester, variant, 'tray', _tray);
      });

      testWidgets('chrome with Comment off, tray status and limit note', (
        tester,
      ) async {
        final h = await _studio(tester, variant);
        _measure(tester, variant, 'chrome', _chrome);
        _measure(tester, variant, 'tray', _tray);
        final comments = h.binding.commentsFor(h.envelope.surfaceId);
        for (var i = 0; i < 21; i++) {
          comments.add(mid: 'row_2', label: 'Rotate the key', text: 'c$i');
        }
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('mock-tray-note')), findsOneWidget);
        _measure(tester, variant, 'tray', _tray);
      });

      testWidgets('single-target chip', (tester) async {
        await _studio(tester, variant, targets: const ['android-m3e']);
        expect(find.byKey(const Key('mock-platform-chip')), findsOneWidget);
        _measure(tester, variant, 'chrome', _chrome);
      });

      testWidgets('comment card and done detail beside the part', (
        tester,
      ) async {
        final h = await _studio(tester, variant, size: const Size(1200, 800));
        await h.commentMode(tester);
        await h.pick(tester, 'row_2');
        _measure(tester, variant, 'comment card', _card);
        await tester.enterText(
          find.byKey(const Key('mock-comment-field')),
          'Move this up',
        );
        // Past the button's colour change from disabled.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        _measure(tester, variant, 'comment card', _card);
        await tester.tap(find.byKey(const Key('mock-comment-cancel')));
        await tester.pumpAndSettle();
        await h.pick(tester, 'row_1');
        expect(find.byType(MockDoneDetail), findsOneWidget);
        _measure(tester, variant, 'comment card', _card);
      });

      testWidgets('comment sheet and done detail below 840dp', (tester) async {
        final h = await _studio(tester, variant);
        await h.commentMode(tester);
        await h.pick(tester, 'row_2');
        await tester.enterText(
          find.byKey(const Key('mock-comment-field')),
          'Move this up',
        );
        // Past the button's colour change from disabled.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        _measure(tester, variant, 'comment sheet', _sheet);
        await tester.tap(find.byKey(const Key('mock-comment-cancel')));
        await tester.pumpAndSettle();
        await h.pick(tester, 'row_1');
        expect(find.byType(MockDoneDetail), findsOneWidget);
        _measure(tester, variant, 'comment sheet', _sheet);
      });

      testWidgets('Review sheet', (tester) async {
        final h = await _studio(tester, variant);
        h.binding
            .commentsFor(h.envelope.surfaceId)
            .add(mid: 'row_2', label: 'Rotate the key', text: 'move this up');
        await tester.pump();
        await tester.tap(find.byKey(const Key('mock-tray-review')));
        await tester.pumpAndSettle();
        _measure(tester, variant, 'review', _sheet);
      });

      testWidgets('poster card, its text fallback and the refusal card', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final binding = ChatMockBinding(
          store: SurfaceStore(),
          comments: testCommentStore(),
          openWorkspace: (_) {},
        )..gateway = FakeMockGateway();
        final refusal = binding.noteRefusedRender(
          toolCallId: 'call_r1',
          name: 'coordinator-threads',
          title: 'Coordinator threads',
          failures: const [MockFinding('SLOP-01', 'No emoji as icons', [])],
        );
        Widget card(Map<String, dynamic> payload) {
          final envelope = mockEnvelope(payload: payload);
          return SurfaceCard(
            surfaceId: envelope.surfaceId,
            title: envelope.title,
            fallbackText: envelope.fallbackText,
            status: envelope.status,
            envelope: envelope,
            registry: defaultSurfaceRenderers(),
            onExpand: () {},
          );
        }

        tester.view.physicalSize = const Size(412, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: variant.theme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MockScope(
                binding: binding,
                child: ListView(
                  children: [
                    MockRefusalCard(binding: binding, refusalKey: refusal),
                    card({
                      ...threadsPayload(),
                      'posters': posterRefs(),
                      'poster_status': 'ready',
                    }),
                    card({...threadsPayload(), 'poster_status': 'unavailable'}),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        _measure(tester, variant, 'poster card', find.byType(MockPosterCard));
        _measure(tester, variant, 'refusal card', find.byType(MockRefusalCard));
      });

      testWidgets('inspector and waive dialog', (tester) async {
        final h = await _studio(tester, variant);
        _refuse(h);
        await tester.pump();
        await tester.tap(find.byKey(const Key('mock-findings')));
        await tester.pumpAndSettle();
        _measure(tester, variant, 'inspector', _sheet);
        await tester.tap(find.byKey(const Key('mock-waive-SLOP-03')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('mock-waive-reason')),
          'a demo of the empty state',
        );
        // Past the button's colour change from disabled.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        _measure(tester, variant, 'waive dialog', find.byType(AlertDialog));
      });
    });
  }
}

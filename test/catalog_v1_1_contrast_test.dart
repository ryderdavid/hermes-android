// Text and graphics contrast of what catalog v1.1 added (hmy-b9hc.3.7,
// hermes-catalog-v1-1 task 9.1): the Material Expressive floors under
// hermesTheme, 4.5:1 for text and 3:1 for icons and needed graphics, in
// light, dark and pure black, blue seed and Hermes gold (the golden
// matrix). The source chip (on a chart, a Metric tile and a Sparkline),
// the legend's estimate suffix, the Table a chart falls back to, the
// walkthrough stepper and its numbered list, a Sequence, and the Diagram
// poster are measured as rendered: each text against what is painted under
// it, composited through every fill and every Opacity between it and the
// screen. Disabled buttons are exempt (WCAG 1.4.3 inactive components).
// Parts a walkthrough frame dims (38% opacity) are recorded, not held to
// the floor: a deviation in catalog v1.1 design.md. Painted strokes
// (dashed estimates, bands and their edges, arrows, lifelines, highlight
// outlines) are measured from their colour roles against the card; a
// band's edges also as the chart draws them (hmy-b9hc.3.9). Values are recorded
// in hermes-catalog-v1-1 design.md, "Material Expressive conformance".
import 'dart:convert';
import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_support.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_walkthrough.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_binding.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'goldens/golden_harness.dart' show GoldenVariant, goldenMatrix;
import 'support/a2ui_harness.dart';
import 'support/catalog_payloads.dart';
import 'support/chart_table_payloads.dart';
import 'support/fake_canvas.dart';
import 'support/sequence_payloads.dart';

/// The lowest ratio seen per (part, kind, mode), printed at the end for
/// design.md.
final Map<String, double> _lowest = {};

void _record(String key, double ratio) {
  final seen = _lowest[key];
  if (seen == null || ratio < seen) _lowest[key] = ratio;
}

String _mode(GoldenVariant variant) =>
    '${variant.brightness == Brightness.light ? 'light' : 'dark'} '
    '${variant.name.split('_').last}';

Color? _decorationColor(Decoration? decoration) => switch (decoration) {
  BoxDecoration(:final color) => color,
  ShapeDecoration(:final color) => color,
  _ => null,
};

/// A fill or an Opacity between a text and the screen, root first.
sealed class _Layer {}

class _Fill extends _Layer {
  _Fill(this.color);
  final Color color;
}

class _Group extends _Layer {
  _Group(this.opacity);
  final double opacity;
}

/// The colour of a pixel under [chain] (root first), with [ink] painted on
/// top when given. An Opacity composites its whole subtree as one layer,
/// as the engine does.
Color _composite(List<_Layer> chain, Color base, [Color? ink]) {
  final stack = <(Color, double)>[(base, 1)];
  void paint(Color color) {
    final (under, opacity) = stack.removeLast();
    stack.add((Color.alphaBlend(color, under), opacity));
  }

  for (final layer in chain) {
    switch (layer) {
      case _Fill(:final color):
        paint(color);
      case _Group(:final opacity):
        stack.add((Colors.transparent, opacity));
    }
  }
  if (ink != null) paint(ink);
  while (stack.length > 1) {
    final (color, opacity) = stack.removeLast();
    paint(color.withValues(alpha: color.a * opacity));
  }
  return stack.single.$1;
}

/// The fills and Opacity layers above [element], root first; `null` when
/// it sits in a disabled button (exempt).
List<_Layer>? _chain(Element element) {
  final layers = <_Layer>[];
  var exempt = false;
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
    } else if (widget is DecoratedBox &&
        widget.position == DecorationPosition.background) {
      fill = _decorationColor(widget.decoration);
    } else if (widget is ColoredBox) {
      fill = widget.color;
    } else if (widget is Opacity && widget.opacity < 1) {
      layers.add(_Group(widget.opacity));
    }
    if (fill != null && fill.a > 0) layers.add(_Fill(fill));
    return true;
  });
  return exempt ? null : layers.reversed.toList();
}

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
    final ink = rich.text.style?.color;
    if (ink == null) continue;
    final chain = _chain(element);
    if (chain == null) continue;
    final dimmed = chain.any((layer) => layer is _Group);
    final base = theme.colorScheme.surface;
    final ratio = contrastRatio(
      _composite(chain, base, ink),
      _composite(chain, base),
    );
    final icon = rich.text.style?.fontFamily == 'MaterialIcons';
    final kind = icon ? 'icons' : 'text';
    if (dimmed) {
      _record('$part · $kind dimmed · ${_mode(variant)}', ratio);
    } else {
      expect(
        ratio,
        greaterThanOrEqualTo(icon ? 3.0 : 4.5),
        reason: '${variant.name} $part "${icon ? 'icon' : text}"',
      );
      _record('$part · $kind · ${_mode(variant)}', ratio);
    }
    measured++;
  }
  expect(measured, greaterThan(0), reason: '$part ${variant.name}');
}

Future<void> _pump(
  WidgetTester tester,
  GoldenVariant variant,
  List<Widget> cards, {
  Size size = const Size(412, 1600),
  bool reducedMotion = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: variant.theme,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
        child: child!,
      ),
      home: Scaffold(body: ListView(children: cards)),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
}

SurfaceEnvelope _fixture(String name) => SurfaceEnvelope.parse(
  (jsonDecode(
        File(
          'test/fixtures/ui_surfaces/gateway/render/$name.json',
        ).readAsStringSync(),
      )
      as Map<String, dynamic>)['envelope'],
)!;

/// The 200-node fixture with 400 edges: the poster says some are left out.
SurfaceEnvelope _fourHundredEdges() {
  final envelope =
      (jsonDecode(
                File(
                  'test/fixtures/ui_surfaces/gateway/render/valid_diagram_200_nodes_v1_1.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>)['envelope']
          as Map<String, dynamic>;
  final messages = (envelope['payload'] as Map)['messages'] as List;
  final components =
      ((messages.first as Map)['createSurface'] as Map)['components'] as List;
  final diagram =
      components.firstWhere((c) => (c as Map)['component'] == 'Diagram') as Map;
  final edges = diagram['edges'] as List;
  for (var i = 0; edges.length < 400; i++) {
    edges.add({'from': 'n$i', 'to': 'n${i + 3}'});
  }
  return SurfaceEnvelope.parse(envelope)!;
}

final _chip = find.byKey(const Key('surface-source-chip'));

void main() {
  tearDownAll(() {
    final keys = _lowest.keys.toList()..sort();
    for (final key in keys) {
      debugPrint('contrast $key: ${_lowest[key]!.toStringAsFixed(2)}');
    }
  });

  test('painted strokes against the card', () {
    for (final variant in goldenMatrix) {
      final theme = variant.theme;
      final scheme = theme.colorScheme;
      final card = theme.cardTheme.color!;
      final mode = _mode(variant);
      // An estimate is drawn in its series colour: dashed line, ring, bar
      // outline. Read through hermesSeriesColors' roles.
      final tokens = theme.extension<HermesTokens>()!;
      final series = [
        scheme.primary,
        scheme.tertiary,
        tokens.success,
        tokens.warning,
        scheme.secondary,
        tokens.danger,
      ];
      for (final (index, color) in series.indexed) {
        final ratio = contrastRatio(color, card);
        _record('series $index stroke · graphic · $mode', ratio);
        // A band, and an estimated bar's fill, at 20% over the card.
        final band = Color.alphaBlend(color.withValues(alpha: 0.2), card);
        _record(
          'series $index band · graphic · $mode',
          contrastRatio(band, card),
        );
        // The band's low and high edges are stroked in the series colour,
        // which carries its extent at the 3:1 floor (hmy-b9hc.3.9).
        expect(
          ratio,
          greaterThanOrEqualTo(3),
          reason: '${variant.name} series $index band edge',
        );
        _record('series $index band edge · graphic · $mode', ratio);
      }
      // Two series, the commonest case, must stay apart from the card.
      for (final color in series.take(2)) {
        expect(
          contrastRatio(color, card),
          greaterThanOrEqualTo(3),
          reason: '${variant.name} series stroke',
        );
      }
      // Sequence arrows and a highlighted arrow or outline.
      for (final (name, color) in [
        ('sequence arrow', scheme.onSurfaceVariant),
        ('highlight outline', scheme.primary),
      ]) {
        final ratio = contrastRatio(color, card);
        expect(ratio, greaterThanOrEqualTo(3), reason: '${variant.name} $name');
        _record('$name · graphic · $mode', ratio);
      }
      // A lifeline is structure, in outlineVariant (M3: decorative).
      _record(
        'sequence lifeline · graphic · $mode',
        contrastRatio(scheme.outlineVariant, card),
      );
      // A dimmed arrow: 38% of onSurfaceVariant over the card.
      _record(
        'sequence arrow dimmed · graphic · $mode',
        contrastRatio(
          Color.alphaBlend(
            scheme.onSurfaceVariant.withValues(alpha: HermesFrameLimits.dimmed),
            card,
          ),
          card,
        ),
      );
      // The poster's filled card against the surface card it sits in.
      _record(
        'poster card edge · graphic · $mode',
        contrastRatio(scheme.surfaceContainerHighest, card),
      );
    }
    expect(hermesSeriesColors, isNotNull);
  });

  for (final variant in goldenMatrix) {
    group(variant.name, () {
      testWidgets('source chip, legend suffix and v1 chip', (tester) async {
        await _pump(tester, variant, [
          a2uiSurfaceCard(forecastChartSurface()),
          a2uiSurfaceCard(illustrativeBarSurface()),
          a2uiSurfaceCard(pieChartSurface()),
          a2uiSurfaceCard(honestMetricsSurface()),
        ]);
        expect(_chip, findsNWidgets(5));
        _measure(tester, variant, 'source chip', _chip);
        _measure(
          tester,
          variant,
          'chart text (axes, legend, suffix)',
          find.byKey(const Key('surface-chart-line')),
        );
        _measure(
          tester,
          variant,
          'chart text (axes, legend, suffix)',
          find.byKey(const Key('surface-chart-bar')),
        );
      });

      testWidgets('interval band edges as drawn (hmy-b9hc.3.9)', (
        tester,
      ) async {
        await _pump(tester, variant, [a2uiSurfaceCard(forecastChartSurface())]);
        final data = tester.widget<LineChart>(find.byType(LineChart)).data;
        final card = variant.theme.cardTheme.color!;
        expect(data.betweenBarsData, hasLength(1));
        for (final band in data.betweenBarsData) {
          for (final edge in [
            data.lineBarsData[band.fromIndex],
            data.lineBarsData[band.toIndex],
          ]) {
            expect(edge.show, isTrue, reason: variant.name);
            expect(edge.barWidth, greaterThan(0), reason: variant.name);
            final ratio = contrastRatio(edge.color!, card);
            expect(
              ratio,
              greaterThanOrEqualTo(3),
              reason: '${variant.name} band edge',
            );
            _record('interval band edge · graphic · ${_mode(variant)}', ratio);
          }
        }
      });

      testWidgets('table fallback', (tester) async {
        await _pump(tester, variant, [
          a2uiSurfaceCard(twentySlicePieSurface()),
          a2uiSurfaceCard(mixedXLineSurface()),
        ]);
        _measure(
          tester,
          variant,
          'table fallback',
          find.byKey(const Key('surface-chart-table')),
        );
      });

      testWidgets('walkthrough on its second frame', (tester) async {
        await _pump(tester, variant, [
          a2uiSurfaceCard(framesDiagramSurface()),
          a2uiSurfaceCard(handshakeSequenceSurface()),
        ]);
        for (final next
            in find
                .byKey(const Key('surface-frames-next'))
                .evaluate()
                .toList()) {
          await tester.tap(find.byWidget(next.widget));
        }
        await tester.pumpAndSettle();
        _measure(
          tester,
          variant,
          'stepper',
          find.byKey(const Key('surface-frames-position')),
        );
        _measure(
          tester,
          variant,
          'stepper',
          find.byKey(const Key('surface-frames-note')),
        );
        _measure(
          tester,
          variant,
          'stepper',
          find.byKey(const Key('surface-frames-next')),
        );
        _measure(
          tester,
          variant,
          'stepper',
          find.byKey(const Key('surface-frames-previous')),
        );
        _measure(
          tester,
          variant,
          'walkthrough diagram',
          find.byKey(const Key('surface-diagram-node-gateway')),
        );
        _measure(
          tester,
          variant,
          'walkthrough diagram',
          find.byKey(const Key('surface-diagram-node-phone')),
        );
        _measure(
          tester,
          variant,
          'walkthrough sequence',
          find.byKey(const Key('surface-sequence-grid')),
        );
      });

      testWidgets('walkthrough under reduced motion: the numbered list', (
        tester,
      ) async {
        await _pump(tester, variant, [
          a2uiSurfaceCard(framesDiagramSurface()),
        ], reducedMotion: true);
        _measure(
          tester,
          variant,
          'frames list',
          find.byKey(const Key('surface-frames-list')),
        );
      });

      testWidgets('sequence, hidden actors and expand', (tester) async {
        await _pump(tester, variant, [a2uiSurfaceCard(wideSequenceSurface())]);
        _measure(
          tester,
          variant,
          'sequence',
          find.byKey(const Key('surface-sequence-grid')),
        );
        _measure(
          tester,
          variant,
          'sequence',
          find.byKey(const Key('surface-sequence-more')),
        );
        _measure(
          tester,
          variant,
          'sequence',
          find.byKey(const Key('surface-sequence-expand')),
        );
      });

      testWidgets('diagram poster: open, unavailable, edges left out', (
        tester,
      ) async {
        final binding = ChatCanvasBinding(
          store: SurfaceStore(),
          gateway: FakeCanvasGateway(document: pageSampleDocument())
            ..canCreateCanvas = true,
        );
        addTearDown(binding.dispose);
        await _pump(tester, variant, [
          CanvasScope(
            binding: binding,
            child: a2uiSurfaceCard(_fixture('valid_diagram_41_nodes_v1_1')),
          ),
          a2uiSurfaceCard(_fixture('valid_diagram_41_nodes_v1_1')),
          CanvasScope(
            binding: binding,
            child: a2uiSurfaceCard(_fourHundredEdges()),
          ),
        ]);
        expect(find.byKey(const Key('diagram-poster')), findsNWidgets(3));
        // The poster is the M3 filled card, set apart from the surface card
        // it sits in (the theme's card colour would make the two one).
        final theme = variant.theme;
        for (final card in tester.widgetList<Card>(
          find.byKey(const Key('diagram-poster')),
        )) {
          expect(card.color, theme.colorScheme.surfaceContainerHighest);
          expect(card.color, isNot(theme.cardTheme.color));
        }
        _measure(
          tester,
          variant,
          'diagram poster',
          find.byKey(const Key('diagram-poster')),
        );
      });
    });
  }
}

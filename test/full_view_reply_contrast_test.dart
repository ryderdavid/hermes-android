// Text contrast of the full-view reply (hmy-b9hc.1.4, hmy-b9hc.17): the
// Material Expressive 4.5:1 text floor under hermesTheme, light and dark,
// blue seed and Hermes gold, with and without pure black. Values are
// recorded in surface-guardrails-and-baseline design.md.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/artifact_full_view.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'goldens/golden_harness.dart' show goldenMatrix;
import 'support/either_material.dart';

const _reply =
    '# Plan\n\nThe `deploy` step is [next](https://example.com).\n\n'
    '> Quoted note.';

/// The colour [needle] is painted in, as rendered: the span styles from the
/// root of the [RichText] down to the span holding it, merged.
Color? _renderedColor(WidgetTester tester, String needle) {
  final rich = tester.widget<RichText>(
    find.byWidgetPredicate(
      (w) => w is RichText && w.text.toPlainText().contains(needle),
    ),
  );
  Color? found;
  void visit(InlineSpan span, TextStyle? inherited) {
    final style = inherited?.merge(span.style) ?? span.style;
    if (span is TextSpan) {
      if (span.text?.contains(needle) ?? false) found ??= style?.color;
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, style);
      }
    }
  }

  visit(rich.text, null);
  return found;
}

/// What [needle] sits on: the nearest filled box above its text inside the
/// reply, else the reply's own surface.
Color _backdropOf(WidgetTester tester, String needle, Color surface) {
  final text = find.byWidgetPredicate(
    (w) => w is RichText && w.text.toPlainText().contains(needle),
  );
  for (final box in tester.widgetList<DecoratedBox>(
    find.ancestor(of: text, matching: find.byType(DecoratedBox)),
  )) {
    final fill = switch (box.decoration) {
      BoxDecoration(:final color?) => color,
      _ => null,
    };
    if (fill != null) return fill;
  }
  return surface;
}

void main() {
  testWidgets('prose, headings, code, links and quotes meet 4.5:1', (
    tester,
  ) async {
    for (final variant in goldenMatrix) {
      await tester.pumpWidget(
        MaterialApp(
          // A new app per variant: no theme animation between them.
          key: ValueKey(variant.name),
          theme: variant.theme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: FullViewReply(reply: ValueNotifier(_reply))),
        ),
      );
      final onSurface = Theme.of(tester.element(find.byType(MarkdownBody)))
          .colorScheme
          .onSurface;
      final sheet = tester
          .widget<MarkdownBody>(find.byType(MarkdownBody))
          .styleSheet!;
      final background = tester
          .widget<Material>(
            find
                .descendant(
                  of: find.byType(FullViewReply),
                  matching: anyMaterial,
                )
                .first,
          )
          .color!;
      for (final (name, style) in [
        ('p', sheet.p),
        ('h1', sheet.h1),
        ('code', sheet.code),
      ]) {
        expect(
          contrastRatio(
            style?.color ?? onSurface,
            style?.backgroundColor ?? background,
          ),
          greaterThanOrEqualTo(4.5),
          reason: '${variant.name} $name',
        );
      }
      // Links and quotes as rendered: flutter_markdown merges a quote's
      // paragraph style over the sheet's blockquote style, and fills the
      // quote with blockquoteDecoration.
      for (final (name, needle) in [('a', 'next'), ('blockquote', 'Quoted')]) {
        expect(
          contrastRatio(
            _renderedColor(tester, needle) ?? onSurface,
            _backdropOf(tester, needle, background),
          ),
          greaterThanOrEqualTo(4.5),
          reason: '${variant.name} $name',
        );
      }
    }
  });
}

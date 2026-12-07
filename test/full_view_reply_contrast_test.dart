// Text contrast of the full-view reply (hmy-b9hc.1.4): the Material
// Expressive 4.5:1 text floor under hermesTheme, light and dark, blue seed
// and Hermes gold, with and without pure black. Values are recorded in
// surface-guardrails-and-baseline design.md.
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/artifact_full_view.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'goldens/golden_harness.dart' show goldenMatrix;

void main() {
  testWidgets('prose, headings and inline code meet 4.5:1 on the reply', (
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
          home: Scaffold(
            body: FullViewReply(
              reply: ValueNotifier('# Plan\n\nThe `deploy` step is next.'),
            ),
          ),
        ),
      );
      final onSurface = Theme.of(
        tester.element(find.byType(MarkdownBody)),
      ).colorScheme.onSurface;
      final sheet = tester
          .widget<MarkdownBody>(find.byType(MarkdownBody))
          .styleSheet!;
      final background = tester
          .widget<Material>(
            find
                .descendant(
                  of: find.byType(FullViewReply),
                  matching: find.byType(Material),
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
      // Not asserted, recorded as found: links (flutter_markdown's
      // Colors.blue) measure 2.83:1 in light, and block quotes (onSurface on
      // Colors.blue.shade100) 1.08:1 in dark. See design.md.
    }
  });
}

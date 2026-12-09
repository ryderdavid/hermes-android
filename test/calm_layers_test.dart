import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';
import 'package:hermes_android/core/widgets/thread_markdown.dart';
import 'package:hermes_android/core/widgets/transcript_edge_fade.dart';

/// Canvas artboard 31: one solid band under the composer overlay, and wide
/// tables that scroll sideways in their own box.
void main() {
  Future<void> pump(WidgetTester tester, Widget body) => tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.dark),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(body: body),
    ),
  );

  testWidgets('the band covers the whole overlay to the bottom edge; its '
      'fade clears at the transcript end', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await pump(
      tester,
      Stack(
        children: [
          Positioned.fill(
            child: ListView(
              controller: scroll,
              children: [
                for (var i = 0; i < 60; i++)
                  SizedBox(height: 40, child: Text('Row $i')),
              ],
            ),
          ),
          FloatingComposerLayer(
            band: true,
            scrollController: scroll,
            onSizeChanged: (_) {},
            child: const SizedBox(height: 180, width: double.infinity),
          ),
        ],
      ),
    );
    await tester.pump();
    final screen = tester.getSize(find.byType(Scaffold));
    final band = tester.getRect(find.byKey(FloatingComposerLayer.bandKey));
    expect(band.bottom, screen.height);
    expect(band.height, 180);
    expect(band.width, screen.width);
    double fade() => tester
        .widget<TranscriptEdgeFade>(
          find.byKey(FloatingComposerLayer.bandFadeKey),
        )
        .opacity;
    expect(fade(), 1);
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    expect(fade(), 0);
  });

  testWidgets('a wide table scrolls sideways in its own box', (tester) async {
    const table =
        '| Provider | Models | CLI |\n'
        '|---|---|---|\n'
        '| Google | Gemini 4 Carbon, Neon, Hydrogen (Medium) and more models '
        'on a long line | agy |\n'
        '| Anthropic | Claude Opus 5.5, Sonnet 5.5 | claude |\n';
    await pump(
      tester,
      const SizedBox(width: 300, child: ThreadMarkdown(data: table)),
    );
    final scroller = find.descendant(
      of: find.byType(ThreadMarkdown),
      matching: find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      ),
    );
    expect(scroller, findsOneWidget);
    expect(find.byType(Table), findsOneWidget);
    // Columns keep their width and the table runs past the box.
    expect(
      tester.getSize(find.byType(Table)).width,
      greaterThan(tester.getSize(scroller).width),
    );
    expect(tester.takeException(), isNull);
  });
}

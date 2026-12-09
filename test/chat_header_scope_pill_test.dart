// The chat header's scope pill (openspec chat-header-scope-pill, hmy-ofex):
// "Quick chat" for a quick chat, the project as a tonal pill, the project
// breathing while the chat binds to it (still under reduced motion), and
// its text contrast in every shipped theme.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/chat_header.dart';
import 'package:hermes_android/core/widgets/chat_scope_pill.dart';
import 'package:hermes_android/core/widgets/chat_title_block.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'goldens/golden_harness.dart' show goldenMatrix;
import 'support/thread_chat_harness.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

Future<void> _pump(
  WidgetTester tester, {
  String? project,
  bool binding = false,
  bool quickChat = false,
  bool reduceMotion = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 360,
            child: ChatTitleBlock(
              chatName: 'Release planning',
              project: project,
              binding: binding,
              quickChat: quickChat,
              connection: HeaderConnection.normal,
              counts: null,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

String _label(WidgetTester tester) => tester
    .getSemantics(find.byKey(const Key('chat-title-block')))
    .getSemanticsData()
    .label;

double _fillOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find.ancestor(
        of: find.byKey(ChatScopePill.fillKey),
        matching: find.byType(Opacity),
      ),
    )
    .opacity;

void main() {
  testWidgets('a quick chat shows a calm "Quick chat" pill, not a folder and '
      'Unassigned', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, quickChat: true);

    expect(find.byKey(ChatScopePill.pillKey), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('chat-title-quick-chat'))).data,
      'Quick chat',
    );
    expect(find.text('Unassigned'), findsNothing);
    expect(find.byIcon(HermesIcons.folder), findsNothing);
    expect(
      tester.widget<ChatScopePill>(find.byKey(ChatScopePill.pillKey)).kind,
      ChatScopePillKind.quickChat,
    );
    expect(_label(tester), 'Release planning, Quick chat');
    semantics.dispose();
  });

  testWidgets('a bound chat shows its project as a tonal pill', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, project: 'Hermes Android');

    final scheme = Theme.of(tester.element(find.byType(ChatTitleBlock)))
        .colorScheme;
    final label = tester.widget<Text>(
      find.byKey(const Key('chat-title-project')),
    );
    expect(label.data, 'Hermes Android');
    expect(label.style?.color, scheme.onSecondaryContainer);
    final fill = tester.widget<DecoratedBox>(find.byKey(ChatScopePill.fillKey));
    expect((fill.decoration as BoxDecoration).color, scheme.secondaryContainer);
    // At rest: nothing breathes.
    await tester.pump(const Duration(milliseconds: 700));
    expect(_fillOpacity(tester), 1);
    expect(_label(tester), 'Release planning, Project Hermes Android');
    semantics.dispose();
  });

  testWidgets('binding: the project pill breathes and is read as "Binding to '
      '<project>", with no "· binding" text', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, project: 'Hermes Android', binding: true);

    expect(find.textContaining('binding'), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const Key('chat-title-binding'))).data,
      'Hermes Android',
    );
    expect(_label(tester), 'Release planning, Binding to Hermes Android');

    // The container fades and draws in over a breath, then comes back.
    final opacities = <double>[];
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 250));
      opacities.add(_fillOpacity(tester));
    }
    final low = opacities.reduce((a, b) => a < b ? a : b);
    expect(low, lessThan(0.7));
    expect(opacities.last, greaterThan(low));
    // The label never fades with it.
    expect(
      find.ancestor(
        of: find.byKey(const Key('chat-title-binding')),
        matching: find.byType(Opacity),
      ),
      findsNothing,
    );

    // Bound: the breath settles back to a full fill.
    await _pump(tester, project: 'Hermes Android');
    await tester.pumpAndSettle();
    expect(_fillOpacity(tester), 1);
    semantics.dispose();
  });

  testWidgets('binding under reduced motion holds still and still announces', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      project: 'Hermes Android',
      binding: true,
      reduceMotion: true,
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
      expect(_fillOpacity(tester), 1);
    }
    // No endless ticker: the frame settles.
    await tester.pumpAndSettle();
    expect(_label(tester), 'Release planning, Binding to Hermes Android');
    semantics.dispose();
  });

  testWidgets('the chat screen header of a quick chat shows the Quick chat '
      'pill; a projectless chat that is not one says Unassigned', (
    tester,
  ) async {
    await pumpThreadChat(tester, isQuickChat: true);
    expect(find.byKey(const Key('chat-title-quick-chat')), findsOneWidget);
    expect(find.text('Unassigned'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await threadFrames(tester);
    await pumpThreadChat(tester);
    expect(find.byKey(const Key('chat-title-unassigned')), findsOneWidget);
    expect(find.text('Quick chat'), findsNothing);
  });

  test('pill text meets 4.5:1 in every shipped theme, at rest and at the '
      'bottom of a breath', () {
    for (final variant in goldenMatrix) {
      final theme = variant.theme;
      final scheme = theme.colorScheme;
      for (final kind in ChatScopePillKind.values) {
        final (fill, ink) = ChatScopePill.colors(scheme, kind);
        expect(
          contrastRatio(ink, fill),
          greaterThanOrEqualTo(4.5),
          reason: '${variant.name} ${kind.name} on its fill',
        );
        // The app bar under the pill: surface, or surfaceContainer once
        // the chat scrolls under it.
        for (final (name, bar) in [
          ('surface', scheme.surface),
          ('surfaceContainer', scheme.surfaceContainer),
        ]) {
          final faded = Color.alphaBlend(
            fill.withValues(alpha: ChatScopePill.breathFillOpacity),
            bar,
          );
          expect(
            contrastRatio(ink, faded),
            greaterThanOrEqualTo(4.5),
            reason: '${variant.name} ${kind.name} breathing over $name',
          );
          expect(
            contrastRatio(ink, bar),
            greaterThanOrEqualTo(4.5),
            reason: '${variant.name} ${kind.name} edge over $name',
          );
        }
      }
    }
  });
}

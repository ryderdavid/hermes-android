import 'package:material_ui/material_ui.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dart:io';

import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/hermes_shell.dart';

import 'support/l10n_test_utils.dart';

import 'package:hermes_android/l10n/app_localizations.dart';

/// The test environment's default font is Ahem (1em squares), which makes
/// label measurements meaningless. Load the bundled Google Sans Flex and its
/// Roboto fallback so widths match devices; CJK stays on fallback boxes,
/// which the short labels still pass.
Future<void> _loadFont(String family, String path) async {
  final file = File(path);
  if (!file.existsSync()) return;
  final bytes = file.readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(
      Future.value(
        ByteData.view(bytes.buffer, bytes.offsetInBytes, bytes.lengthInBytes),
      ),
    );
  await loader.load();
}

Future<void> _loadRealFonts() async {
  await _loadFont(
    HermesTypography.uiFamily,
    'assets/fonts/GoogleSansFlex-Variable.ttf',
  );
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  await _loadFont(
    'Roboto',
    '$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
  );
}

/// The app's own theme: its text is Google Sans Flex, loaded above.
ThemeData _testTheme(Brightness brightness) => hermesTheme(brightness);

Future<void> _pumpShell(
  WidgetTester tester, {
  HermesDestination initial = HermesDestination.home,
  ValueChanged<HermesDestination>? onDestinationChanged,
  Map<HermesDestination, int> badges = const {},
  Widget? floatingActionButton,
  Size size = const Size(360, 720),
  double textScale = 1.0,
  Brightness brightness = Brightness.dark,
  Locale? locale,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      theme: _testTheme(brightness),
      home: Builder(
        builder: (context) => MediaQuery(
          // Keep the real view metrics; only override the text scale, so the
          // shell still sees the width the test configured.
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: HermesShell(
            initialDestination: initial,
            badges: badges,
            onDestinationChanged: onDestinationChanged,
            floatingActionButton: floatingActionButton,
            builder: (context, destination) =>
                Center(child: Text('pane:${destination.name}')),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await loadTestL10n();
    await _loadRealFonts();
  });
  group('HermesDestination', () {
    test('declares the five validated top-level destinations in order', () {
      expect(HermesDestination.values, [
        HermesDestination.home,
        HermesDestination.chats,
        HermesDestination.projects,
        HermesDestination.activity,
        HermesDestination.more,
      ]);
    });

    test('each destination carries a label and distinct icons', () {
      final labels = <String>{};
      final icons = <IconData>{};
      for (final destination in HermesDestination.values) {
        expect(destination.label(l10n), isNotEmpty);
        labels.add(destination.label(l10n));
        icons.add(destination.icon);
        expect(destination.selectedIcon, isNotNull);
      }
      expect(labels, hasLength(HermesDestination.values.length));
      expect(icons, hasLength(HermesDestination.values.length));
    });
  });

  group('HermesShell', () {
    testWidgets('shows the initial destination pane', (tester) async {
      await _pumpShell(tester);

      expect(find.text('pane:home'), findsOneWidget);
      expect(find.text('pane:projects'), findsNothing);
    });

    testWidgets('builds destination panes lazily', (tester) async {
      final built = <HermesDestination>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: hermesTheme(Brightness.dark),
          home: HermesShell(
            builder: (context, destination) {
              built.add(destination);
              return Text('pane:${destination.name}');
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(built.toSet(), {HermesDestination.home});

      await tester.tap(find.text(HermesDestination.chats.label(l10n)));
      await tester.pumpAndSettle();

      expect(built.toSet(), {HermesDestination.home, HermesDestination.chats});
      expect(built, isNot(contains(HermesDestination.projects)));
    });

    testWidgets('opens on any requested destination', (tester) async {
      await _pumpShell(tester, initial: HermesDestination.activity);

      expect(find.text('pane:activity'), findsOneWidget);
    });

    testWidgets('switches panes when a destination is tapped', (tester) async {
      await _pumpShell(tester);

      await tester.tap(find.text('Projects'));
      await tester.pumpAndSettle();

      expect(find.text('pane:projects'), findsOneWidget);
      expect(find.text('pane:home'), findsNothing);
    });

    // nav-accent-selection: no pill; the selected icon and label are
    // primary, the label semibold. Read from what is drawn, not from a theme
    // object, so the check holds whichever component draws it.
    void expectAccent(
      WidgetTester tester,
      Finder nav,
      HermesDestination selected,
    ) {
      final scheme = _testTheme(Brightness.dark).colorScheme;
      for (final destination in HermesDestination.values) {
        final isSelected = destination == selected;
        final icon = find.descendant(
          of: nav,
          matching: find.byIcon(
            isSelected ? destination.selectedIcon : destination.icon,
          ),
        );
        expect(
          IconTheme.of(tester.element(icon)).color,
          isSelected ? scheme.primary : scheme.onSurfaceVariant,
          reason: destination.name,
        );
        final label = tester.widget<Text>(
          find.descendant(
            of: nav,
            matching: find.text(destination.label(l10n)),
          ),
        );
        expect(
          label.style!.color,
          isSelected ? scheme.primary : scheme.onSurfaceVariant,
          reason: destination.name,
        );
        if (isSelected) expect(label.style!.fontWeight, FontWeight.w600);
      }
    }

    testWidgets('marks the selected destination with primary, no pill', (
      tester,
    ) async {
      await _pumpShell(tester);
      final bar = find.byType(M3ENavigationBar);
      expect(
        tester.widget<M3ENavigationBar>(bar).indicatorStyle,
        M3ENavBarIndicatorStyle.none,
      );
      expectAccent(tester, bar, HermesDestination.home);
    });

    testWidgets('the rail marks the selection the same way', (tester) async {
      await _pumpShell(
        tester,
        size: const Size(900, 700),
        initial: HermesDestination.projects,
      );
      final rail = find.byType(M3ENavigationRail);
      final railTheme = M3ETheme.of(
        tester.element(
          find.descendant(of: rail, matching: find.byType(Icon)).first,
        ),
      ).navigationRailTheme;
      expect(railTheme.activeIndicatorColor!.a, 0);
      expectAccent(tester, rail, HermesDestination.projects);
    });

    /// The scale of the M3E selection pop on [destination]'s selected icon:
    /// the nearest Transform above it.
    double popScale(WidgetTester tester, HermesDestination destination) =>
        tester
            .widget<Transform>(
              find
                  .ancestor(
                    of: find.byIcon(destination.selectedIcon),
                    matching: find.byType(Transform),
                  )
                  .first,
            )
            .transform
            .storage[0];

    testWidgets('the selected icon springs only after a tap', (tester) async {
      await _pumpShell(tester);
      expect(popScale(tester, HermesDestination.home), 1.0);

      await tester.tap(find.text('Projects'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(popScale(tester, HermesDestination.projects), lessThan(1.0));
      await tester.pumpAndSettle();
      expect(popScale(tester, HermesDestination.projects), closeTo(1.0, 0.001));
    });

    testWidgets('no spring when animations are disabled', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pumpShell(tester);
      await tester.tap(find.text('Chats'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(popScale(tester, HermesDestination.chats), closeTo(1.0, 0.001));
    });

    testWidgets('tabs slide on a shared X axis and finish within 300ms', (
      tester,
    ) async {
      await _pumpShell(tester);
      await tester.tap(find.text('Projects'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Mid-way both panes are painted: the outgoing one leaving to the
      // left, the incoming one arriving from the right.
      expect(find.text('pane:home'), findsOneWidget);
      expect(find.text('pane:projects'), findsOneWidget);
      final incoming = tester.getCenter(find.text('pane:projects')).dx;
      final outgoing = tester.getCenter(find.text('pane:home')).dx;
      expect(incoming, greaterThan(outgoing));

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('pane:home'), findsNothing);
      expect(find.text('pane:projects'), findsOneWidget);
    });

    testWidgets('going back to an earlier tab slides the other way', (
      tester,
    ) async {
      await _pumpShell(tester, initial: HermesDestination.activity);
      await tester.tap(find.text('Chats'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final incoming = tester.getCenter(find.text('pane:chats')).dx;
      final outgoing = tester.getCenter(find.text('pane:activity')).dx;
      expect(incoming, lessThan(outgoing));
      await tester.pumpAndSettle();
    });

    testWidgets('no slide when animations are disabled', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pumpShell(tester);
      await tester.tap(find.text('Projects'));
      await tester.pump();

      expect(find.text('pane:home'), findsNothing);
      expect(find.text('pane:projects'), findsOneWidget);
    });

    testWidgets('reports every destination change exactly once', (
      tester,
    ) async {
      final changes = <HermesDestination>[];
      await _pumpShell(tester, onDestinationChanged: changes.add);

      await tester.tap(find.text('Activity'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();

      expect(changes, [HermesDestination.activity, HermesDestination.more]);
    });

    testWidgets('re-tapping the current destination does not re-notify', (
      tester,
    ) async {
      final changes = <HermesDestination>[];
      await _pumpShell(tester, onDestinationChanged: changes.add);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      expect(changes, isEmpty);
      expect(find.text('pane:home'), findsOneWidget);
    });

    testWidgets('shows an attention badge and hides zero counts', (
      tester,
    ) async {
      await _pumpShell(
        tester,
        badges: const {
          HermesDestination.activity: 3,
          HermesDestination.projects: 0,
        },
      );

      expect(find.text('3'), findsOneWidget);
      expect(find.text('0'), findsNothing);
    });

    testWidgets('caps an oversized badge instead of breaking the layout', (
      tester,
    ) async {
      await _pumpShell(tester, badges: const {HermesDestination.activity: 250});

      expect(find.text('99+'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('every destination is reachable and renders its pane', (
      tester,
    ) async {
      await _pumpShell(tester);

      for (final destination in HermesDestination.values) {
        await tester.tap(find.text(destination.label(l10n)));
        await tester.pumpAndSettle();
        expect(find.text('pane:${destination.name}'), findsOneWidget);
      }
    });

    testWidgets('uses a bottom bar on a phone width', (tester) async {
      await _pumpShell(tester, size: const Size(360, 720));

      expect(find.byType(M3ENavigationBar), findsOneWidget);
      expect(find.byType(M3ENavigationRail), findsNothing);
    });

    testWidgets('uses a side rail on a tablet width', (tester) async {
      await _pumpShell(tester, size: const Size(900, 700));

      expect(find.byType(M3ENavigationRail), findsOneWidget);
      expect(find.byType(M3ENavigationBar), findsNothing);
    });

    testWidgets('the rail keeps navigation working', (tester) async {
      await _pumpShell(tester, size: const Size(900, 700));

      await tester.tap(find.text('Activity'));
      await tester.pumpAndSettle();

      expect(find.text('pane:activity'), findsOneWidget);
    });

    testWidgets('survives a large text scale on a narrow phone', (
      tester,
    ) async {
      await _pumpShell(tester, size: const Size(320, 640), textScale: 1.8);

      expect(tester.takeException(), isNull);
      expect(find.text('pane:home'), findsOneWidget);
    });

    testWidgets(
      'every locale keeps bar labels on one line at both breakpoints',
      (tester) async {
        // The app's largest text-size preference (1.30x) at the narrowest
        // supported widths: every shipped label must render one line and fit
        // inside its destination, measured in the real Google Sans Flex.
        final narrowed = <String>{};
        for (final locale in AppLocalizations.supportedLocales) {
          for (final width in const [320.0, 360.0]) {
            await _pumpShell(
              tester,
              size: Size(width, 720),
              textScale: 1.3,
              locale: locale,
            );
            final l10n = await AppLocalizations.delegate.load(locale);
            for (final destination in HermesDestination.values) {
              final label = destination.label(l10n);
              // Measure the rendered paragraph, not the reserved label slot:
              // count distinct line tops of the selection boxes (a wrapped
              // label yields one top per line).
              final para = tester.renderObject<RenderParagraph>(
                find
                    .descendant(
                      of: find.byType(M3ENavigationBar),
                      matching: find.text(label),
                    )
                    .first,
              );
              final variations = para.text.style!.fontVariations;
              if (variations != null) {
                narrowed.add('$locale@$width');
                // Only the width axis: the label's FontWeight keeps driving
                // the wght axis (selected labels stay semibold).
                expect(variations.map((v) => v.axis), ['wdth']);
                expect(variations.single.value, lessThan(100));
              }
              if (locale.languageCode == 'en') {
                // English already fits: no narrowing.
                expect(variations, isNull, reason: '$locale "$label"');
              }
              final boxes = para.getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: label.length),
              );
              final lineTops = boxes.map((b) => b.top.round()).toSet();
              expect(
                lineTops.length,
                1,
                reason: '$locale @${width}dp: "$label" must render one line',
              );
              final textWidth = boxes.last.right - boxes.first.left;
              expect(
                textWidth,
                lessThanOrEqualTo(width / 5),
                reason:
                    '$locale @${width}dp: "$label" must fit its destination',
              );
            }
          }
        }
        // French "Discussions" only fits by narrowing the width axis.
        expect(narrowed, containsAll(['fr@320.0', 'fr@360.0']));
      },
    );

    testWidgets(
      'bar labels honour the app text-size preference within the built-in clamp',
      (tester) async {
        await _pumpShell(
          tester,
          size: const Size(360, 720),
          textScale: 1.0,
          locale: const Locale('ja'),
        );
        final at1x = tester.getSize(find.text('チャット')).height;

        await _pumpShell(
          tester,
          size: const Size(360, 720),
          textScale: 1.3,
          locale: const Locale('ja'),
        );
        final at13x = tester.getSize(find.text('チャット')).height;

        // The preference must actually scale the label (not be ignored)…
        expect(at13x, greaterThan(at1x));
        // …while the label stays a single line at the clamp.
        expect(at13x, lessThan(20));

        // Beyond the clamp the label must not grow further (still one line).
        await _pumpShell(
          tester,
          size: const Size(360, 720),
          textScale: 1.8,
          locale: const Locale('ja'),
        );
        expect(tester.getSize(find.text('チャット')).height, lessThan(20));
      },
    );

    testWidgets('renders in the light theme', (tester) async {
      await _pumpShell(tester, brightness: Brightness.light);

      expect(tester.takeException(), isNull);
      expect(find.byType(M3ENavigationBar), findsOneWidget);
    });

    testWidgets('destination labels are exposed to screen readers', (
      tester,
    ) async {
      await _pumpShell(tester);

      for (final destination in HermesDestination.values) {
        expect(
          find.bySemanticsLabel(RegExp(destination.label(l10n))),
          findsWidgets,
          reason:
              '${destination.label(l10n)} must be reachable by screen reader',
        );
      }
    });

    // Owner decision (openspec phosphor-icons): Phosphor glyphs, regular
    // when unselected, fill on the selected destination; Chats is the round
    // chat-circle. Asserted against the Phosphor code points themselves
    // (phosphor_flutter 2.1.0), not the HermesIcons names, so a mapping slip
    // fails here.
    const regular = <HermesDestination, IconData>{
      HermesDestination.home: IconData(0xe2c2, fontFamily: 'PhosphorRegular'),
      HermesDestination.chats: IconData(0xe168, fontFamily: 'PhosphorRegular'),
      HermesDestination.projects: IconData(
        0xe24a,
        fontFamily: 'PhosphorRegular',
      ),
      HermesDestination.activity: IconData(
        0xe2de,
        fontFamily: 'PhosphorRegular',
      ),
      HermesDestination.more: IconData(0xe1fe, fontFamily: 'PhosphorRegular'),
    };
    // house, chat-circle, folder, lightning, dots-three.
    const fill = <HermesDestination, IconData>{
      HermesDestination.home: IconData(0xe2c2, fontFamily: 'PhosphorFill'),
      HermesDestination.chats: IconData(0xe168, fontFamily: 'PhosphorFill'),
      HermesDestination.projects: IconData(0xe24a, fontFamily: 'PhosphorFill'),
      HermesDestination.activity: IconData(0xe2de, fontFamily: 'PhosphorFill'),
      HermesDestination.more: IconData(0xe1fe, fontFamily: 'PhosphorFill'),
    };

    void expectNavGlyphs(
      WidgetTester tester,
      Finder bar,
      HermesDestination selected,
    ) {
      final shown = tester
          .widgetList<Icon>(
            find.descendant(of: bar, matching: find.byType(Icon)),
          )
          .map((icon) => icon.icon)
          .toSet();
      for (final destination in HermesDestination.values) {
        final expected = destination == selected
            ? fill[destination]!
            : regular[destination]!;
        final other = destination == selected
            ? regular[destination]!
            : fill[destination]!;
        expect(shown, contains(expected), reason: destination.name);
        expect(shown, isNot(contains(other)), reason: destination.name);
      }
    }

    testWidgets('nav glyphs are Phosphor, fill on the selected destination', (
      tester,
    ) async {
      await _pumpShell(tester);
      final bar = find.byType(M3ENavigationBar);
      expectNavGlyphs(tester, bar, HermesDestination.home);

      await tester.tap(find.text(HermesDestination.chats.label(l10n)));
      await tester.pumpAndSettle();
      expectNavGlyphs(tester, bar, HermesDestination.chats);
    });

    testWidgets('the rail shows the same glyphs and weights', (tester) async {
      await _pumpShell(
        tester,
        size: const Size(900, 720),
        initial: HermesDestination.projects,
      );
      expectNavGlyphs(
        tester,
        find.byType(M3ENavigationRail),
        HermesDestination.projects,
      );
    });

    testWidgets('TalkBack labels are the destination names, unchanged', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpShell(tester, locale: const Locale('en'));
      for (final label in ['Home', 'Chats', 'Projects', 'Activity', 'More']) {
        expect(find.bySemanticsLabel(RegExp('^$label')), findsOneWidget);
      }
      handle.dispose();
    });

    testWidgets('a floating action button never covers the navigation bar', (
      tester,
    ) async {
      // The shell owns the bottom bar, so it must own the FAB too: one placed
      // by an outer Scaffold sits over the last destination and swallows its
      // taps.
      await _pumpShell(
        tester,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {},
          label: const Text('New'),
        ),
      );

      await tester.tap(find.text(HermesDestination.more.label(l10n)));
      await tester.pumpAndSettle();

      expect(find.text('pane:more'), findsOneWidget);
    });

    testWidgets('a floating action button is drawn when supplied', (
      tester,
    ) async {
      await _pumpShell(
        tester,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {},
          label: const Text('New'),
        ),
      );

      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWidgets('no floating action button is drawn by default', (
      tester,
    ) async {
      await _pumpShell(tester);

      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('the rail also accepts a floating action button', (
      tester,
    ) async {
      await _pumpShell(
        tester,
        size: const Size(900, 700),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {},
          label: const Text('New'),
        ),
      );

      expect(find.byType(FloatingActionButton), findsOneWidget);
      await tester.tap(find.text(HermesDestination.more.label(l10n)));
      await tester.pumpAndSettle();
      expect(find.text('pane:more'), findsOneWidget);
    });
  });
}

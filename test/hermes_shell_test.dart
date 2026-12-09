import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:io';

import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/hermes_navigation.dart';
import 'package:hermes_android/core/widgets/hermes_shell.dart';
import 'package:hermes_android/core/widgets/nav_rail_preference.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

const Key _newChatKey = Key('new-chat');

Finder _dest(HermesDestination destination) =>
    find.byKey(HermesShell.destinationKey(destination));

/// The app's own theme: its text is Google Sans Flex, loaded above.
ThemeData _testTheme(Brightness brightness) => hermesTheme(brightness);

Future<void> _pumpShell(
  WidgetTester tester, {
  HermesDestination initial = HermesDestination.home,
  ValueChanged<HermesDestination>? onDestinationChanged,
  Map<HermesDestination, int> badges = const {},
  VoidCallback? onNewChat,
  Size size = const Size(412, 892),
  double textScale = 1.0,
  Brightness brightness = Brightness.dark,
  Locale? locale,
  bool disableAnimations = false,
  HermesPaneBuilder? builder,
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
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: disableAnimations,
          ),
          child: HermesShell(
            initialDestination: initial,
            badges: badges,
            onDestinationChanged: onDestinationChanged,
            onNewChat: onNewChat,
            newChatKey: onNewChat == null ? null : _newChatKey,
            builder:
                builder ??
                (context, destination) =>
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
  setUp(() {
    navRailExpanded.value = true;
    SharedPreferences.setMockInitialValues({});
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

    testWidgets('uses the floating bar on a cover width', (tester) async {
      await _pumpShell(tester, size: const Size(412, 892));

      expect(find.byKey(kHermesNavBarKey), findsOneWidget);
      expect(find.byKey(kHermesNavRailKey), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('uses the expressive rail on an unfolded width', (
      tester,
    ) async {
      await _pumpShell(tester, size: const Size(884, 1000));

      expect(find.byKey(kHermesNavRailKey), findsOneWidget);
      expect(find.byKey(kHermesNavBarKey), findsNothing);
      expect(find.byType(NavigationRail), findsNothing);
    });

    testWidgets('the rail keeps navigation working', (tester) async {
      await _pumpShell(tester, size: const Size(900, 700));

      await tester.tap(_dest(HermesDestination.activity));
      await tester.pumpAndSettle();

      expect(find.text('pane:activity'), findsOneWidget);
    });

    testWidgets('the cover bar floats, labelled, 16dp above the inset', (
      tester,
    ) async {
      await _pumpShell(tester, onNewChat: () {});
      final bar = tester.getRect(find.byKey(kHermesNavBarKey));

      expect(bar.height, 72);
      expect(bar.bottom, 892 - 16);
      for (final destination in HermesDestination.values) {
        expect(
          find.descendant(
            of: find.byKey(kHermesNavBarKey),
            matching: find.text(destination.label(l10n)),
          ),
          findsOneWidget,
        );
      }
      // Bar and button stay inside the 12dp margins.
      final button = tester.getRect(find.byKey(_newChatKey));
      expect(bar.left, greaterThanOrEqualTo(12));
      expect(button.right, lessThanOrEqualTo(412 - 12));
      expect(button.size, const Size(56, 56));
      expect(button.left - bar.right, 12);
    });

    testWidgets('the dock sits above a 3-button navigation inset', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(bottom: 48);
      tester.view.viewPadding = const FakeViewPadding(bottom: 48);
      await _pumpShell(tester);

      expect(
        tester.getRect(find.byKey(kHermesNavBarKey)).bottom,
        892 - 48 - 16,
      );
    });

    testWidgets('the selected pill is the tonal secondary container', (
      tester,
    ) async {
      await _pumpShell(tester, initial: HermesDestination.projects);
      final scheme = Theme.of(
        tester.element(find.byKey(kHermesNavBarKey)),
      ).colorScheme;

      Iterable<Color?> fills(HermesDestination destination) => tester
          .widgetList<Container>(
            find.descendant(
              of: _dest(destination),
              matching: find.byType(Container),
            ),
          )
          .map((c) => (c.decoration as BoxDecoration?)?.color);

      expect(
        fills(HermesDestination.projects),
        contains(scheme.secondaryContainer),
      );
      expect(
        fills(HermesDestination.home),
        isNot(contains(scheme.secondaryContainer)),
      );
    });

    testWidgets('a narrow window compacts the bar to icons with tooltips', (
      tester,
    ) async {
      await _pumpShell(tester, size: const Size(360, 720), onNewChat: () {});
      final bar = tester.getRect(find.byKey(kHermesNavBarKey));

      expect(bar.height, 64);
      expect(
        find.descendant(
          of: find.byKey(kHermesNavBarKey),
          matching: find.text('Projects'),
        ),
        findsNothing,
      );
      expect(find.byTooltip('Projects'), findsOneWidget);

      await tester.tap(_dest(HermesDestination.projects));
      await tester.pumpAndSettle();
      expect(find.text('pane:projects'), findsOneWidget);
    });

    for (final width in const [320.0, 360.0]) {
      testWidgets('no overflow at ${width}dp with 200% text', (tester) async {
        await _pumpShell(
          tester,
          size: Size(width, 720),
          textScale: 2.0,
          onNewChat: () {},
          badges: const {
            HermesDestination.home: 3,
            HermesDestination.activity: 250,
          },
        );

        expect(tester.takeException(), isNull);
        final bar = tester.getRect(find.byKey(kHermesNavBarKey));
        final button = tester.getRect(find.byKey(_newChatKey));
        expect(bar.left, greaterThanOrEqualTo(12));
        expect(button.right, lessThanOrEqualTo(width - 12));
      });
    }

    testWidgets('every locale fits the cover bar without overflow', (
      tester,
    ) async {
      // The app's largest text-size preference (1.30x) on the cover screen:
      // every locale either fits its labels on one line inside its item
      // (narrowing on the wdth axis if needed) or falls back to icons.
      for (final locale in AppLocalizations.supportedLocales) {
        await _pumpShell(
          tester,
          textScale: 1.3,
          locale: locale,
          onNewChat: () {},
        );
        expect(tester.takeException(), isNull, reason: '$locale');
        final l10n = await AppLocalizations.delegate.load(locale);
        for (final destination in HermesDestination.values) {
          final label = destination.label(l10n);
          final text = find.descendant(
            of: find.byKey(kHermesNavBarKey),
            matching: find.text(label),
          );
          if (text.evaluate().isEmpty) continue;
          final para = tester.renderObject<RenderParagraph>(text);
          expect(para.didExceedMaxLines, isFalse, reason: '$locale "$label"');
          expect(
            tester.getSize(text).width,
            lessThanOrEqualTo(tester.getSize(_dest(destination)).width),
            reason: '$locale "$label" must fit its destination',
          );
          if (locale.languageCode == 'en') {
            expect(para.text.style!.fontVariations, isNull);
          }
        }
      }
    });

    testWidgets(
      'bar labels honour the app text-size preference within the clamp',
      (tester) async {
        await _pumpShell(tester, textScale: 1.0, locale: const Locale('ja'));
        final at1x = tester.getSize(find.text('チャット')).height;

        await _pumpShell(tester, textScale: 1.3, locale: const Locale('ja'));
        final at13x = tester.getSize(find.text('チャット')).height;
        expect(at13x, greaterThan(at1x));

        await _pumpShell(tester, textScale: 1.8, locale: const Locale('ja'));
        expect(tester.getSize(find.text('チャット')).height, at13x);
      },
    );

    testWidgets('renders in the light theme', (tester) async {
      await _pumpShell(tester, brightness: Brightness.light);

      expect(tester.takeException(), isNull);
      expect(find.byKey(kHermesNavBarKey), findsOneWidget);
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

    for (final (form, size) in [
      ('bar', const Size(412, 892)),
      ('compact bar', const Size(360, 720)),
      ('rail', const Size(884, 1000)),
    ]) {
      testWidgets('$form: each destination reads name, badge, tab n of 5', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _pumpShell(
          tester,
          size: size,
          initial: HermesDestination.chats,
          badges: const {HermesDestination.activity: 1},
        );

        expect(
          tester.getSemantics(_dest(HermesDestination.activity)),
          isSemantics(
            label: 'Activity\n1\nTab 4 of 5',
            isButton: true,
            isSelected: false,
            hasSelectedState: true,
            hasTapAction: true,
          ),
        );
        expect(
          tester.getSemantics(_dest(HermesDestination.chats)),
          isSemantics(
            label: 'Chats\nTab 2 of 5',
            isSelected: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      });
    }

    testWidgets('badges show in the rail too', (tester) async {
      await _pumpShell(
        tester,
        size: const Size(884, 1000),
        badges: const {
          HermesDestination.home: 3,
          HermesDestination.activity: 250,
        },
      );

      expect(find.text('3'), findsOneWidget);
      expect(find.text('99+'), findsOneWidget);
    });

    testWidgets('the bar hides while the keyboard is open', (tester) async {
      await _pumpShell(tester, onNewChat: () {});
      expect(find.byKey(kHermesNavBarKey), findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(find.byKey(kHermesNavBarKey), findsNothing);
      expect(find.byKey(_newChatKey), findsNothing);

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.byKey(kHermesNavBarKey), findsOneWidget);
    });

    testWidgets('panes see the dock in their bottom padding', (tester) async {
      final padding = <double>[];
      await _pumpShell(
        tester,
        onNewChat: () {},
        builder: (_, destination) => Builder(
          builder: (context) {
            padding.add(MediaQuery.paddingOf(context).bottom);
            return const SizedBox.expand();
          },
        ),
      );

      // 72dp bar + 16dp gap, so a list's end clears the bar.
      expect(padding.last, 72 + 16);
      // Content runs under the bar (extendBody).
      expect(tester.getRect(find.byType(IndexedStack)).bottom, 892);
    });

    testWidgets('the new-chat button is on every destination', (tester) async {
      var started = 0;
      await _pumpShell(tester, onNewChat: () => started++);

      for (final destination in HermesDestination.values) {
        await tester.tap(_dest(destination));
        await tester.pumpAndSettle();
        expect(
          find.byKey(_newChatKey),
          findsOneWidget,
          reason: destination.name,
        );
        await tester.tap(find.byKey(_newChatKey));
        await tester.pump();
      }
      expect(started, HermesDestination.values.length);
      expect(find.byTooltip('New chat'), findsOneWidget);
      final fab = tester.widget<FloatingActionButton>(find.byKey(_newChatKey));
      final scheme = Theme.of(
        tester.element(find.byKey(_newChatKey)),
      ).colorScheme;
      expect(fab.backgroundColor, scheme.tertiaryContainer);
    });

    testWidgets('the docked button never covers a destination', (tester) async {
      await _pumpShell(tester, onNewChat: () {});

      await tester.tap(_dest(HermesDestination.more));
      await tester.pumpAndSettle();

      expect(find.text('pane:more'), findsOneWidget);
    });

    testWidgets('no new-chat button is drawn by default', (tester) async {
      await _pumpShell(tester);
      expect(find.byType(FloatingActionButton), findsNothing);

      await _pumpShell(tester, size: const Size(884, 1000));
      expect(find.text('New chat'), findsNothing);
    });

    testWidgets('the rail starts expanded with New chat at the top', (
      tester,
    ) async {
      var started = 0;
      await _pumpShell(
        tester,
        size: const Size(884, 1000),
        onNewChat: () => started++,
      );

      expect(tester.getSize(find.byKey(kHermesNavRailKey)).width, 220);
      expect(find.byTooltip('Collapse navigation'), findsOneWidget);
      final button = tester.getRect(find.byKey(_newChatKey));
      expect(button.height, 56);
      expect(
        button.bottom,
        lessThan(tester.getRect(_dest(HermesDestination.home)).top),
      );
      await tester.tap(find.byKey(_newChatKey));
      expect(started, 1);
    });

    testWidgets('collapsing the rail is remembered on the device', (
      tester,
    ) async {
      await _pumpShell(tester, size: const Size(884, 1000));

      await tester.tap(find.byKey(kHermesNavRailMenuKey));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byKey(kHermesNavRailKey)).width, 96);
      expect(find.byTooltip('Expand navigation'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool(NavRailPreferences.expandedKey), isFalse);

      // A new start reads the stored choice.
      navRailExpanded.value = true;
      expect(NavRailPreferences(preferences).read(), isFalse);
      await _pumpShell(tester, size: const Size(884, 1000));
      expect(tester.getSize(find.byKey(kHermesNavRailKey)).width, 96);

      await tester.tap(_dest(HermesDestination.projects));
      await tester.pumpAndSettle();
      expect(find.text('pane:projects'), findsOneWidget);
    });

    testWidgets('reduced motion collapses the rail on the next frame', (
      tester,
    ) async {
      await _pumpShell(
        tester,
        size: const Size(884, 1000),
        disableAnimations: true,
      );

      await tester.tap(find.byKey(kHermesNavRailMenuKey));
      await tester.pump();

      expect(tester.getSize(find.byKey(kHermesNavRailKey)).width, 96);
    });

    testWidgets('the rail survives a short window and large text', (
      tester,
    ) async {
      await _pumpShell(
        tester,
        size: const Size(760, 420),
        textScale: 2.0,
        onNewChat: () {},
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(kHermesNavRailMenuKey));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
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
      final bar = find.byKey(kHermesNavBarKey);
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
        find.byKey(kHermesNavRailKey),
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
  });
}

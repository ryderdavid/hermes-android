// Preview-only entry for the Kanban execution board. Not reachable from the
// app's navigation: the phone has no verified whole-board read yet, so the
// board runs here on synthetic fixture data only.
//
//   flutter run -t lib/preview/kanban_board_preview.dart
//
// The scenario menu sits in the preview's own frame, outside the board
// screen, and only swaps the fixture; nothing reads or changes a live job.
import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';

import '../core/expressive/menu.dart';
import '../core/screens/kanban_board_screen.dart';
import '../core/services/kanban_board_source.dart';
import '../core/theme/hermes_theme.dart';
import '../l10n/app_localizations.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

void main() => runApp(const KanbanBoardPreviewApp());

class KanbanBoardPreviewApp extends StatefulWidget {
  const KanbanBoardPreviewApp({super.key});

  @override
  State<KanbanBoardPreviewApp> createState() => _KanbanBoardPreviewAppState();
}

class _KanbanBoardPreviewAppState extends State<KanbanBoardPreviewApp> {
  KanbanPreviewScenario _scenario = KanbanPreviewScenario.populated;

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) => MaterialApp(
        title: 'Kanban board preview',
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: hermesTheme(
          Brightness.light,
          colorScheme: hermesColorScheme(
            Brightness.light,
            dynamicScheme: lightDynamic,
          ),
        ),
        darkTheme: hermesTheme(
          Brightness.dark,
          colorScheme: hermesColorScheme(
            Brightness.dark,
            dynamicScheme: darkDynamic,
          ),
        ),
        home: Banner(
          message: 'PREVIEW',
          location: BannerLocation.topEnd,
          child: Stack(
            children: [
              KanbanBoardScreen(
                key: ValueKey(_scenario),
                source: SyntheticKanbanBoardSource(scenario: _scenario),
              ),
              Positioned(
                left: 16,
                bottom: 16,
                child: SafeArea(
                  child: ExpressiveMenuAnchor<KanbanPreviewScenario>(
                    position: M3EMenuAnchorPosition.topStart,
                    selectedValue: _scenario,
                    onSelected: (value) => setState(() => _scenario = value),
                    entries: (_) => [
                      for (final value in KanbanPreviewScenario.values)
                        M3EMenuSelectable(
                          value: value,
                          label: value.name,
                          leading: ExpressiveMenu.check(
                            selected: value == _scenario,
                          ),
                        ),
                    ],
                    builder: (context, open, _) => ActionChip(
                      tooltip: 'Preview scenario',
                      avatar: const Icon(HermesIcons.science, size: 18),
                      label: Text('Scenario: ${_scenario.name}'),
                      onPressed: open,
                    ),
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

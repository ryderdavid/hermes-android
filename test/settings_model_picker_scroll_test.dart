import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/settings_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/main.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_dashboard.dart';

void main() {
  testWidgets('long profile model list scrolls to and selects the last model', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 800);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final models = [
      'gpt-oss-20b',
      for (var i = 1; i < 40; i++)
        'openrouter/provider-with-a-long-name/model-${i.toString().padLeft(3, '0')}-with-a-long-variant-name',
    ];

    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          HermesApp(connManager: ConnectionManager(prefs)),
        );
        await tester.pumpAndSettle();
        unawaited(
          Navigator.of(tester.element(find.byType(HomeScreen))).push(
            MaterialPageRoute<void>(
              builder: (_) => SettingsScreen(
                connection: SavedConnection(
                  id: 'model-picker',
                  label: 'Model picker',
                  host: 'miniserver.ts.net',
                  port: 8642,
                  apiKey: 'test-key',
                ),
              ),
            ),
          ),
        );
        // The TTS voice list never answers in tests, so its spinner never
        // settles; advance far enough for the dashboard settings to load.
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }

        // The TTS voice spinner keeps the frame scheduler busy, so pumpAndSettle
        // never returns on this screen; pump long enough for menu and scroll
        // animations instead.
        Future<void> settle() async {
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        final modelLabel = find.text('Model');
        await tester.scrollUntilVisible(
          modelLabel,
          300,
          scrollable: find
              .descendant(
                of: find.byType(SettingsScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        final modelPicker = find.descendant(
          of: find
              .ancestor(of: modelLabel, matching: find.byType(Column))
              .first,
          matching: find.byType(DropdownButtonFormField<String>),
        );
        await tester.ensureVisible(modelPicker);
        await settle();
        await tester.tap(modelPicker);
        await settle();

        final menu = find.byType(ListView).last;
        final menuScrollable = find.descendant(
          of: menu,
          matching: find.byType(Scrollable),
        );
        final position = tester.state<ScrollableState>(menuScrollable).position;
        expect(position.pixels, 0);

        await tester.drag(menu, const Offset(0, -400));
        await settle();
        expect(position.pixels, greaterThan(0));

        final lastModel = find.text(models.last);
        for (var attempt = 0; attempt < 10; attempt++) {
          if (lastModel.hitTestable().evaluate().isNotEmpty) break;
          await tester.drag(menu, const Offset(0, -400));
          await settle();
        }
        expect(lastModel.hitTestable(), findsOneWidget);
        await tester.tap(lastModel);
        await settle();

        expect(
          find.widgetWithText(DropdownButtonFormField<String>, models.last),
          findsOneWidget,
        );
      },
      () => fakeDashboardClient(
        extra: {
          '/api/model/options': {
            'providers': [
              {'slug': 'local', 'models': models},
            ],
          },
        },
      ),
    );
  });
}

// Contrast of the text MCP Apps on the phone added (openspec mcp-apps-host,
// task 3.4; material-expressive-design "Accessibility floors"): the card's
// text and "Open on the Mac", the opt-in page and its dialog, and the
// workspace note, in light, dark and pure black for both golden seeds.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/mcp_apps_settings_screen.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_binding.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_preference.dart';
import 'package:hermes_android/core/surfaces/surface_renderers.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../goldens/golden_harness.dart' show goldenMatrix;
import '../support/fake_mcp_apps.dart';

double _ratio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

class _Names implements McpServerNamesSource {
  @override
  Future<List<String>> serverNames() async => ['maps', 'weather'];
}

void main() {
  tearDown(() => mcpAppServers.value = const {});

  for (final variant in goldenMatrix) {
    final theme = variant.theme;
    final scheme = theme.colorScheme;

    test('role pairs of the new text meet 4.5:1 (${variant.name})', () {
      final card = theme.cardTheme.color ?? scheme.surface;
      // Card text and the text button's label on the card.
      expect(_ratio(scheme.onSurface, card), greaterThanOrEqualTo(4.5));
      expect(_ratio(scheme.primary, card), greaterThanOrEqualTo(4.5));
      // The risk text and the workspace note (onSurfaceVariant on the
      // page), and the load failure (error on the page).
      expect(
        _ratio(scheme.onSurfaceVariant, scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(_ratio(scheme.error, scheme.surface), greaterThanOrEqualTo(4.5));
      // A server's name on its settings tile.
      expect(
        _ratio(scheme.onSurface, scheme.surfaceContainerLow),
        greaterThanOrEqualTo(4.5),
      );
      // Dialog text and actions on the dialog container.
      final dialog =
          theme.dialogTheme.backgroundColor ?? scheme.surfaceContainerHigh;
      expect(
        _ratio(scheme.onSurfaceVariant, dialog),
        greaterThanOrEqualTo(4.5),
      );
      expect(_ratio(scheme.primary, dialog), greaterThanOrEqualTo(4.5));
    });

    Widget app(Widget home) => MaterialApp(
      theme: theme,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );

    testWidgets(
      'the card meets the text contrast guideline (${variant.name})',
      (tester) async {
        final binding = ChatMcpAppBinding()
          ..gateway = FakeMcpAppsGateway(attached: true);
        addTearDown(binding.dispose);
        await binding.refreshDesktop(force: true);
        final envelope = mcpAppEnvelope();
        await tester.pumpWidget(
          app(
            Scaffold(
              body: McpAppScope(
                binding: binding,
                child: ListView(
                  children: [
                    SurfaceCard(
                      surfaceId: envelope.surfaceId,
                      title: envelope.title,
                      fallbackText: envelope.fallbackText,
                      status: envelope.status,
                      registry: defaultSurfaceRenderers(),
                      envelope: envelope,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      },
    );

    testWidgets('the opt-in page and dialog meet it (${variant.name})', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        McpAppOptInStore.preferenceKey: ['weather'],
      });
      await tester.pumpWidget(app(McpAppsSettingsScreen(source: _Names())));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

      await tester.tap(find.byKey(McpAppsSettingsScreen.switchKey('maps')));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}

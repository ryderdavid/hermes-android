// MCP Apps on the phone (openspec mcp-apps-host, task 3.4): the app
// surface card with "Open on the Mac", the per-server opt-in page and its
// risk dialog, across the golden matrix (light, dark, pure black).
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/mcp_apps_settings_screen.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_binding.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_preference.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderers.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_mcp_apps.dart';
import 'golden_harness.dart';

class _Names implements McpServerNamesSource {
  @override
  Future<List<String>> serverNames() async => ['maps', 'weather'];
}

void main() {
  tearDown(() => mcpAppServers.value = const {});

  for (final variant in goldenMatrix) {
    testWidgets('mcp app card ${variant.name}', (tester) async {
      final binding = ChatMcpAppBinding()
        ..gateway = FakeMcpAppsGateway(attached: true);
      addTearDown(binding.dispose);
      await binding.refreshDesktop(force: true);
      final envelope = mcpAppEnvelope();
      await pumpGolden(
        tester,
        Scaffold(
          appBar: AppBar(title: const Text('Weather')),
          body: McpAppScope(
            binding: binding,
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                SurfaceCard(
                  surfaceId: envelope.surfaceId,
                  title: envelope.title,
                  fallbackText: envelope.fallbackText,
                  status: envelope.status,
                  registry: defaultSurfaceRenderers(),
                  envelope: envelope,
                  onExpand: () {},
                ),
              ],
            ),
          ),
        ),
        variant: variant,
      );
      expect(find.byKey(McpAppCard.openOnMacKey), findsOneWidget);
      await matchGolden(tester, 'surfaces/mcp_app_card_${variant.name}.png');
    });

    testWidgets('mcp apps settings ${variant.name}', (tester) async {
      SharedPreferences.setMockInitialValues({
        McpAppOptInStore.preferenceKey: ['weather'],
      });
      await pumpGolden(
        tester,
        McpAppsSettingsScreen(source: _Names()),
        variant: variant,
      );
      await matchGolden(
        tester,
        'screens/mcp_apps_settings_${variant.name}.png',
      );
    });

    testWidgets('mcp apps opt-in dialog ${variant.name}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await pumpGolden(
        tester,
        McpAppsSettingsScreen(source: _Names()),
        variant: variant,
      );
      await tester.tap(find.byKey(McpAppsSettingsScreen.switchKey('maps')));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await matchGolden(
        tester,
        'screens/mcp_apps_opt_in_dialog_${variant.name}.png',
      );
    });
  }
}

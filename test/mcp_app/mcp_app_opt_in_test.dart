// The phone's per-server MCP Apps opt-in (openspec mcp-apps-host, task 3.2):
// off by default, the advertisement follows it, and turning a server on
// states the open-channel risk first.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/mcp_apps_settings_screen.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_preference.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n_test_utils.dart';

class _Names implements McpServerNamesSource {
  _Names(this.names, {this.fail = false});

  final List<String> names;
  final bool fail;

  @override
  Future<List<String>> serverNames() async {
    if (fail) throw Exception('dashboard down');
    return names;
  }
}

const _risk =
    "An MCP App runs a server's own code on this phone. This phone's WebView "
    'cannot block WebRTC from a blank frame or preconnect, so an app could '
    'send what it shows to any host, whatever network policy it declares.';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mcpAppServers.value = const {};
    surfacesEnabled.value = true;
  });
  tearDown(() {
    mcpAppServers.value = const {};
    surfacesEnabled.value = false;
  });

  group('the advertisement', () {
    test('lists no mcp_app renderer while no server is opted in', () async {
      final store = await McpAppOptInStore.open();
      expect(store.read(), isEmpty);
      final renderers = currentSurfaceCapabilities()!['renderers'] as Map;
      expect(renderers.containsKey('mcp_app'), isFalse);
    });

    test('turning a server on and off changes it', () async {
      final store = await McpAppOptInStore.open();
      await store.setEnabled('weather', true);
      var renderers = currentSurfaceCapabilities()!['renderers'] as Map;
      expect(renderers['mcp_app'], {
        'versions': ['1'],
        'servers': ['weather'],
      });

      await store.setEnabled('maps', true);
      renderers = currentSurfaceCapabilities()!['renderers'] as Map;
      expect((renderers['mcp_app'] as Map)['servers'], ['maps', 'weather']);

      await store.setEnabled('weather', false);
      await store.setEnabled('maps', false);
      renderers = currentSurfaceCapabilities()!['renderers'] as Map;
      expect(renderers.containsKey('mcp_app'), isFalse);
    });

    test('the opt-in is stored and read back', () async {
      final prefs = await SharedPreferences.getInstance();
      await McpAppOptInStore(prefs).setEnabled('weather', true);
      mcpAppServers.value = const {};
      expect(McpAppOptInStore(prefs).read(), {'weather'});
      expect(mcpAppOptedIn('weather'), isTrue);
      expect(mcpAppOptedIn('maps'), isFalse);
    });

    test('the default advertisement has no MCP App host', () {
      final renderers =
          SurfaceClientCapabilities.advertisement()['renderers'] as Map;
      expect(renderers.containsKey('mcp_app'), isFalse);
    });
  });

  group('Settings → MCP Apps on this phone', () {
    Future<void> pumpPage(WidgetTester tester, McpServerNamesSource source) =>
        tester
            .pumpWidget(testAppWithL10n(McpAppsSettingsScreen(source: source)))
            .then((_) => tester.pumpAndSettle());

    SwitchListTile switchOf(WidgetTester tester, String server) =>
        tester.widget<SwitchListTile>(
          find.byKey(McpAppsSettingsScreen.switchKey(server)),
        );

    testWidgets('every server is off by default and the risk is stated', (
      tester,
    ) async {
      await pumpPage(tester, _Names(['weather', 'maps']));
      expect(find.text(_risk), findsOneWidget);
      expect(switchOf(tester, 'weather').value, isFalse);
      expect(switchOf(tester, 'maps').value, isFalse);
    });

    testWidgets('turning one on asks first, with the risk', (tester) async {
      await pumpPage(tester, _Names(['weather', 'maps']));
      await tester.tap(find.byKey(McpAppsSettingsScreen.switchKey('weather')));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Turn on MCP Apps for weather?'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(_risk),
        ),
        findsOneWidget,
      );
      // Cancel leaves it off.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(mcpAppServers.value, isEmpty);
      expect(switchOf(tester, 'weather').value, isFalse);

      // Confirm turns that server on only.
      await tester.tap(find.byKey(McpAppsSettingsScreen.switchKey('weather')));
      await tester.pumpAndSettle();
      final confirm = tester.widget<TextButton>(
        find.byKey(McpAppsSettingsScreen.confirmKey),
      );
      // Not a filled button: it lowers a safety default.
      expect(confirm, isA<TextButton>());
      await tester.tap(find.byKey(McpAppsSettingsScreen.confirmKey));
      await tester.pumpAndSettle();
      expect(mcpAppServers.value, {'weather'});
      expect(switchOf(tester, 'weather').value, isTrue);
      expect(switchOf(tester, 'maps').value, isFalse);
    });

    testWidgets('turning one off takes effect at once', (tester) async {
      SharedPreferences.setMockInitialValues({
        McpAppOptInStore.preferenceKey: ['weather'],
      });
      await pumpPage(tester, _Names(['weather']));
      expect(switchOf(tester, 'weather').value, isTrue);
      await tester.tap(find.byKey(McpAppsSettingsScreen.switchKey('weather')));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(mcpAppServers.value, isEmpty);
    });

    testWidgets('a server turned on stays listed when the list fails', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        McpAppOptInStore.preferenceKey: ['weather'],
      });
      await pumpPage(tester, _Names(const [], fail: true));
      expect(
        find.text(
          "Couldn't read the gateway's MCP servers. "
          'Servers you turned on are still listed.',
        ),
        findsOneWidget,
      );
      expect(switchOf(tester, 'weather').value, isTrue);
    });

    testWidgets('the Settings row counts the servers turned on', (
      tester,
    ) async {
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(body: McpAppsSettingTile(source: () => _Names(const []))),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Off for every server'), findsOneWidget);
      mcpAppServers.value = const {'weather', 'maps'};
      await tester.pump();
      expect(find.text('On for 2 servers'), findsOneWidget);
    });
  });
}

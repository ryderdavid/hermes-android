// Settings › Keys (openspec keys-settings 3.1, 3.2): parsing of keys.list /
// keys.get, grouping, row wording, and the detail page actions.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/key_slot.dart';
import 'package:hermes_android/core/screens/key_detail_screen.dart';
import 'package:hermes_android/core/screens/keys_settings_screen.dart';
import 'package:hermes_android/core/services/keys_client.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/fake_keys_source.dart';

/// A tall phone, so every row and button is on screen.
void _tallView(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(412, 1400);
  addTearDown(tester.view.reset);
}

Widget _app(Widget home) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('en'),
  home: home,
);

void main() {
  group('KeySlot parsing', () {
    test('reads the design D2/D3 field names', () {
      final list = KeySlot.listFromJson(keysListFixture());
      expect(list.vault, 'HomeAgentic');
      expect(list.slots, hasLength(6));
      final ynab = list.slots.firstWhere((s) => s.id == 'YNAB_API_KEY');
      expect(ynab.status, KeyStatus.failing);
      expect(ynab.source, KeySource.onePassword);
      expect(ynab.kind, KeyKind.key);
      expect(ynab.errorCode, '401');
      expect(ynab.lastChecked, DateTime(2026, 12, 8, 13, 1));
      final linear = list.slots.firstWhere((s) => s.id == 'linear');
      expect(linear.kind, KeyKind.signIn);
      expect(linear.status, KeyStatus.needsSignIn);
      final gemini = list.slots.firstWhere((s) => s.id == 'GEMINI_API_KEY');
      expect(gemini.ownerKind, KeyOwnerKind.provider);
      expect(gemini.status, KeyStatus.setUntested);
    });

    test('keeps no more than four characters of a key', () {
      final slot = KeySlot.fromJson({
        'id': 'X',
        'last4': 'sk-live-0123456789',
        'value': 'sk-live-0123456789',
      })!;
      expect(slot.last4, isNull);
      expect(KeySlot.fromJson({'id': 'X', 'last4': 'ab12'})!.last4, 'ab12');
    });

    test('reads keys.get bare or under slot; unknown status is unknown', () {
      expect(
        KeySlot.singleFromJson({'id': 'A', 'status': 'odd'})!.status,
        KeyStatus.unknown,
      );
      expect(
        KeySlot.singleFromJson(
          keysGetFixture('MCP_FASTMAIL_API_KEY'),
        )!.itemTitle,
        'Fastmail MCP',
      );
    });
  });

  group('GatewayKeysClient', () {
    test('calls keys.list, keys.get, keys.test and keys.remove', () async {
      final calls = <String>[];
      final client = GatewayKeysClient((method, params) async {
        calls.add('$method ${params['id'] ?? ''}'.trim());
        return {
          'result': method == 'keys.list'
              ? keysListFixture()
              : keysGetFixture('MCP_FASTMAIL_API_KEY'),
        };
      });
      expect((await client.list()).slots, hasLength(6));
      expect((await client.get('MCP_FASTMAIL_API_KEY')).toolCount, 33);
      await client.test('MCP_FASTMAIL_API_KEY');
      await client.remove('MCP_FASTMAIL_API_KEY');
      expect(calls, [
        'keys.list',
        'keys.get MCP_FASTMAIL_API_KEY',
        'keys.test MCP_FASTMAIL_API_KEY',
        'keys.remove MCP_FASTMAIL_API_KEY',
      ]);
    });

    test('an unknown method is KeysUnsupported', () async {
      final client = GatewayKeysClient(
        (_, _) async => {
          'error': {'code': -32601, 'message': 'unknown method'},
        },
      );
      expect(client.list(), throwsA(isA<KeysUnsupported>()));
    });
  });

  group('Keys page', () {
    testWidgets('groups slots with Needs attention first', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(
        _app(
          KeysSettingsScreen(
            source: FakeKeysSource(),
            now: () => keysFixtureNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final attention = tester.getTopLeft(find.text('Needs attention')).dy;
      final plugins = tester
          .getTopLeft(find.text('Plugins and MCP servers'))
          .dy;
      final providers = tester
          .getTopLeft(find.text('Model and voice providers'))
          .dy;
      expect(attention, lessThan(plugins));
      expect(plugins, lessThan(providers));
      expect(tester.getTopLeft(find.text('YNAB')).dy, lessThan(plugins));

      expect(find.text('Key rejected (401) · 9m ago'), findsOneWidget);
      expect(find.text('Working · ends in 4f2a'), findsOneWidget);
      expect(find.text('Signed in · renews on its own'), findsOneWidget);
      expect(find.text('Needs a sign-in'), findsOneWidget);
      expect(find.text('Set · not used yet'), findsOneWidget);
      expect(find.text('No key'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(
        find.text('Stored in 1Password · HomeAgentic vault'),
        findsOneWidget,
      );
    });

    testWidgets('a key value sent by mistake is never shown', (tester) async {
      _tallView(tester);
      final json = keysListFixture();
      (json['slots'] as List).first['value'] = 'sk-secret-value-4f2a';
      await tester.pumpWidget(
        _app(
          KeysSettingsScreen(
            source: FakeKeysSource(listJson: json),
            now: () => keysFixtureNow,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('sk-secret'), findsNothing);
    });

    testWidgets('a .env key says so', (tester) async {
      _tallView(tester);
      final json = keysListFixture();
      (json['slots'] as List).first['source'] = 'dotenv';
      await tester.pumpWidget(
        _app(
          KeysSettingsScreen(
            source: FakeKeysSource(listJson: json),
            now: () => keysFixtureNow,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Set in .env · ends in 4f2a'), findsOneWidget);
    });

    testWidgets('an older gateway gets a calm notice', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(
        _app(KeysSettingsScreen(source: FakeKeysSource(unsupported: true))),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining("doesn't list keys yet"), findsOneWidget);
    });

    testWidgets('tapping a row opens its detail page', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(
        _app(
          KeysSettingsScreen(
            source: FakeKeysSource(),
            now: () => keysFixtureNow,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fastmail'));
      await tester.pumpAndSettle();
      expect(find.byType(KeyDetailScreen), findsOneWidget);
      expect(find.text('•••• •••• •••• 4f2a'), findsOneWidget);
      expect(find.text('MCP server · 33 tools'), findsOneWidget);
      expect(find.text('1Password item “Fastmail MCP”'), findsOneWidget);
    });
  });

  group('Key detail page', () {
    KeySlot fastmail() => KeySlot.listFromJson(keysListFixture()).slots.first;

    testWidgets('Remove asks first and only then removes', (tester) async {
      _tallView(tester);
      final source = FakeKeysSource();
      await tester.pumpWidget(
        _app(
          KeyDetailScreen(
            source: source,
            slot: fastmail(),
            now: () => keysFixtureNow,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(KeyDetailScreen.removeKey));
      await tester.pumpAndSettle();
      expect(find.text('Remove the Fastmail key?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(source.removed, isEmpty);

      await tester.tap(find.byKey(KeyDetailScreen.removeKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(KeyDetailScreen.removeConfirmKey));
      await tester.pumpAndSettle();
      expect(source.removed, ['MCP_FASTMAIL_API_KEY']);
    });

    testWidgets('Test now asks the gateway and shows the result', (
      tester,
    ) async {
      final source = FakeKeysSource();
      final ynab = KeySlot.listFromJson(
        keysListFixture(),
      ).slots.firstWhere((s) => s.id == 'YNAB_API_KEY');
      await tester.pumpWidget(
        _app(
          KeyDetailScreen(
            source: source,
            slot: ynab,
            now: () => keysFixtureNow,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Key rejected (401)'), findsOneWidget);
      await tester.tap(find.byKey(KeyDetailScreen.testKey));
      await tester.pumpAndSettle();
      expect(source.tested, ['YNAB_API_KEY']);
      expect(find.text('Working'), findsOneWidget);
    });

    testWidgets('Replace key goes to the replace action', (tester) async {
      _tallView(tester);
      KeySlot? replaced;
      await tester.pumpWidget(
        _app(
          KeyDetailScreen(
            source: FakeKeysSource(),
            slot: fastmail(),
            onReplace: (_, slot) async => replaced = slot,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replace key'));
      expect(replaced?.id, 'MCP_FASTMAIL_API_KEY');
    });
  });
}

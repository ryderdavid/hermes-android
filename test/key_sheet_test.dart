// Keys writes (openspec keys-settings 3.3-3.5): the keys-write call
// contract, the add/replace sheet's states, Sign in, and Move to 1Password.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/key_slot.dart';
import 'package:hermes_android/core/screens/key_detail_screen.dart';
import 'package:hermes_android/core/screens/keys_settings_screen.dart';
import 'package:hermes_android/core/services/app_notices.dart';
import 'package:hermes_android/core/services/key_confirmation.dart';
import 'package:hermes_android/core/services/key_restore_window.dart';
import 'package:hermes_android/core/services/keys_client.dart';
import 'package:hermes_android/core/widgets/key_sheet.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/fake_keys_source.dart';

const _pasted = 'fmu1-0000000000000000-9c1e';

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

KeySlot _slot(String id) => KeySlot.singleFromJson(keysGetFixture(id))!;

/// The sheet on its own page, as the bottom sheet hosts it.
Widget _sheet(
  FakeKeysSource source,
  FakeKeyConfirmer confirmer, {
  String id = 'MCP_FASTMAIL_API_KEY',
  Duration restoreWindow = const Duration(minutes: 10),
  KeyRestoreWindows? windows,
}) => _app(
  Scaffold(
    body: KeySheet(
      source: source,
      slot: _slot(id),
      confirmer: confirmer,
      restoreWindow: restoreWindow,
      restoreWindows: windows ?? KeyRestoreWindows(),
    ),
  ),
);

void _mockClipboard(WidgetTester tester, String text) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => call.method == 'Clipboard.getData' ? {'text': text} : null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}

/// A clipboard that holds [text] and records what the app writes to it.
class _Clipboard {
  _Clipboard(WidgetTester tester, this.text) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      switch (call.method) {
        case 'Clipboard.getData':
          return {'text': text};
        case 'Clipboard.setData':
          text = (call.arguments as Map)['text'] as String?;
          writes.add(text);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
  }

  String? text;
  final List<String?> writes = [];
}

Future<void> _pasteAndSave(WidgetTester tester) async {
  await tester.enterText(find.byKey(KeySheet.fieldKey), _pasted);
  await tester.pump();
  await tester.tap(find.byKey(KeySheet.saveKey));
}

String _fieldText(WidgetTester tester) =>
    tester.widget<TextField>(find.byKey(KeySheet.fieldKey)).controller!.text;

void main() {
  group('keys-write contract', () {
    test('sends each write method with exactly its contract params', () async {
      final calls = <String, Map<String, dynamic>>{};
      final client = GatewayKeysClient((method, params) async {
        calls[method] = params;
        return {
          'result': switch (method) {
            'keys.challenge' => {'nonce': 'n1', 'expires_at': 1.0},
            'keys.move_to_1password' => {
              'outcome': 'undone',
              'message': 'check failed',
              'slot': {'id': 'A', 'source': 'dotenv'},
            },
            'keys.sign_in' => {'url': 'https://auth.example/start'},
            _ => {
              'outcome': 'failing',
              'slot': {'id': 'A', 'last4': '9c1e', 'status': 'failing'},
            },
          },
        };
      });
      expect(await client.challenge('A'), 'n1');
      final set = await client.set('A', 'secret-9c1e', 'n1');
      expect(set.outcome, KeyWriteOutcome.failing);
      expect(set.slot?.last4, '9c1e');
      expect(
        (await client.restorePrevious('A', 'n2')).outcome,
        KeyWriteOutcome.failing,
      );
      final move = await client.moveTo1Password('A', 'n3');
      expect(move.outcome, KeyWriteOutcome.undone);
      expect(move.message, 'check failed');
      expect(
        (await client.signIn('A')).url,
        Uri.parse('https://auth.example/start'),
      );
      expect(calls, {
        'keys.challenge': {'id': 'A'},
        'keys.set': {'id': 'A', 'value': 'secret-9c1e', 'nonce': 'n1'},
        'keys.restore_previous': {'id': 'A', 'nonce': 'n2'},
        'keys.move_to_1password': {'id': 'A', 'nonce': 'n3'},
        'keys.sign_in': {'id': 'A'},
      });
    });

    test('reads data.reason of a refusal; -32601 is unsupported', () async {
      final client = GatewayKeysClient(
        (method, params) async => {
          'error': method == 'keys.sign_in'
              ? {'code': -32601, 'message': 'Method not found'}
              : {
                  'code': 4003,
                  'message': 'refused',
                  'data': {'reason': 'nonce_expired'},
                },
        },
      );
      await expectLater(
        client.set('A', 'v', 'n'),
        throwsA(
          isA<KeysError>().having((e) => e.reason, 'reason', 'nonce_expired'),
        ),
      );
      await expectLater(client.signIn('A'), throwsA(isA<KeysUnsupported>()));
    });

    test('sign-in ignores a page that is not http(s)', () {
      expect(KeySignIn.fromJson({'url': 'javascript:alert(1)'}).url, isNull);
    });
  });

  group('KeySheet', () {
    testWidgets('entry: obscured field, Paste, Save only with a key', (
      tester,
    ) async {
      _tallView(tester);
      _mockClipboard(tester, '  $_pasted\n');
      await tester.pumpWidget(_sheet(FakeKeysSource(), FakeKeyConfirmer()));
      expect(find.text('Replace Fastmail key'), findsOneWidget);
      expect(find.text('Nothing pasted yet'), findsOneWidget);
      final field = tester.widget<TextField>(find.byKey(KeySheet.fieldKey));
      expect(field.obscureText, isTrue);
      expect(field.enableSuggestions, isFalse);
      expect(field.autocorrect, isFalse);
      expect(
        tester.widget<FilledButton>(find.byKey(KeySheet.saveKey)).onPressed,
        isNull,
      );
      await tester.tap(find.byKey(KeySheet.pasteKey));
      await tester.pump();
      expect(_fieldText(tester), _pasted);
      expect(find.text('Pasted · ends in 9c1e'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byKey(KeySheet.saveKey)).onPressed,
        isNotNull,
      );
    });

    testWidgets('confirm: the prompt comes before any nonce', (tester) async {
      _tallView(tester);
      final source = FakeKeysSource();
      final confirmer = FakeKeyConfirmer()..gate = Completer<void>();
      await tester.pumpWidget(_sheet(source, confirmer));
      await _pasteAndSave(tester);
      await tester.pump();
      expect(find.text("Confirm it's you"), findsOneWidget);
      expect(find.text('Touch the sensor'), findsOneWidget);
      expect(confirmer.prompts, 1);
      expect(source.nonces, isEmpty);
      confirmer.gate!.complete();
      await tester.pumpAndSettle();
      expect(source.nonces, ['nonce-1']);
    });

    testWidgets('saving, then saved with the new last four', (tester) async {
      _tallView(tester);
      final source = FakeKeysSource()..setGate = Completer<void>();
      await tester.pumpWidget(_sheet(source, FakeKeyConfirmer()));
      await _pasteAndSave(tester);
      await tester.pump();
      await tester.pump();
      expect(
        find.text('Saving to 1Password and testing with Fastmail…'),
        findsOneWidget,
      );
      source.setGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Key saved'), findsOneWidget);
      expect(
        find.text(
          'Fastmail accepted it. Now ends in 9c1e. The old key is gone '
          'from Hermes; revoke it in Fastmail too.',
        ),
        findsOneWidget,
      );
      // The value went in one keys.set, bound to the nonce from the prompt.
      expect(source.setValues, [_pasted]);
      expect(source.writes, ['keys.set MCP_FASTMAIL_API_KEY nonce-1']);
      expect(find.byKey(KeySheet.restoreKey), findsNothing);
    });

    testWidgets('a cancelled prompt writes nothing', (tester) async {
      _tallView(tester);
      final source = FakeKeysSource();
      await tester.pumpWidget(
        _sheet(source, FakeKeyConfirmer(KeyConfirmation.cancelled)),
      );
      await _pasteAndSave(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(KeySheet.fieldKey), findsOneWidget);
      expect(source.nonces, isEmpty);
      expect(source.writes, isEmpty);
    });

    testWidgets('no strong biometric: says so, writes nothing', (tester) async {
      _tallView(tester);
      final source = FakeKeysSource();
      await tester.pumpWidget(
        _sheet(source, FakeKeyConfirmer(KeyConfirmation.unavailable)),
      );
      await _pasteAndSave(tester);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Set up a fingerprint or face unlock on this phone to change keys.',
        ),
        findsOneWidget,
      );
      expect(source.nonces, isEmpty);
    });

    testWidgets('a refused nonce: back to entry, field cleared', (
      tester,
    ) async {
      _tallView(tester);
      final source = FakeKeysSource(
        setError: const KeysError(
          'keys.set',
          4003,
          'refused',
          reason: 'nonce_expired',
        ),
      );
      await tester.pumpWidget(_sheet(source, FakeKeyConfirmer()));
      await _pasteAndSave(tester);
      await tester.pumpAndSettle();
      expect(
        find.text('The confirmation expired. Save again.'),
        findsOneWidget,
      );
      expect(_fieldText(tester), isEmpty);
    });

    testWidgets('a failed test offers Restore previous key; restore works', (
      tester,
    ) async {
      _tallView(tester);
      final source = FakeKeysSource(setOutcome: 'failing');
      final confirmer = FakeKeyConfirmer();
      await tester.pumpWidget(_sheet(source, confirmer));
      await _pasteAndSave(tester);
      await tester.pumpAndSettle();
      expect(find.text('Fastmail rejected the new key'), findsOneWidget);
      expect(find.byKey(KeySheet.restoreKey), findsOneWidget);
      await tester.tap(find.byKey(KeySheet.restoreKey));
      await tester.pumpAndSettle();
      // A fresh biometric and a fresh nonce for the restore.
      expect(confirmer.prompts, 2);
      expect(source.writes, [
        'keys.set MCP_FASTMAIL_API_KEY nonce-1',
        'keys.restore_previous MCP_FASTMAIL_API_KEY nonce-2',
      ]);
      expect(find.text('Previous key restored'), findsOneWidget);
      expect(find.text('It ends in 4f2a again.'), findsOneWidget);
    });

    testWidgets('Restore previous key goes after the window', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(
        _sheet(
          FakeKeysSource(setOutcome: 'failing'),
          FakeKeyConfirmer(),
          restoreWindow: const Duration(minutes: 10),
        ),
      );
      await _pasteAndSave(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(KeySheet.restoreKey), findsOneWidget);
      await tester.pump(const Duration(minutes: 10));
      expect(find.byKey(KeySheet.restoreKey), findsNothing);
      expect(find.byKey(KeySheet.retryKey), findsOneWidget);
    });

    testWidgets('adding a key: no old key to revoke or restore', (
      tester,
    ) async {
      _tallView(tester);
      await tester.pumpWidget(
        _sheet(
          FakeKeysSource(setOutcome: 'failing'),
          FakeKeyConfirmer(),
          id: 'ELEVENLABS_API_KEY',
        ),
      );
      expect(find.text('Add ElevenLabs key'), findsOneWidget);
      await _pasteAndSave(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(KeySheet.restoreKey), findsNothing);
      expect(
        find.text(
          "It's saved and ends in 9c1e, but it doesn't work. "
          'Try another key.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the list opens the sheet for a slot with no key', (
      tester,
    ) async {
      _tallView(tester);
      await tester.pumpWidget(
        _app(
          KeysSettingsScreen(
            source: FakeKeysSource(),
            confirmer: FakeKeyConfirmer(),
            now: () => keysFixtureNow,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(KeysSettingsScreen.rowKey('ELEVENLABS_API_KEY')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Add ElevenLabs key'), findsOneWidget);
    });
  });

  group('Sign in', () {
    testWidgets('a gateway without keys.sign_in gets a calm notice', (
      tester,
    ) async {
      _tallView(tester);
      final source = FakeKeysSource(signInUnsupported: true);
      await tester.pumpWidget(
        _app(KeysSettingsScreen(source: source, now: () => keysFixtureNow)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(source.signedIn, ['linear']);
      expect(
        appNotices.toast?.message,
        "Sign-in isn't available on this gateway yet.",
      );
      expect(appNotices.toast?.kind, AppToastKind.info);
    });

    testWidgets('opens the page keys.sign_in returns', (tester) async {
      final opened = <Uri>[];
      final source = FakeKeysSource(
        signInJson: {'url': 'https://auth.example/start'},
      );
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => signInKeySlot(
                context,
                source,
                _slot('linear'),
                openUrl: (url) async {
                  opened.add(url);
                  return true;
                },
              ),
              child: const Text('go'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse('https://auth.example/start')]);
      expect(appNotices.toast?.message, 'Finish signing in in your browser.');
    });
  });

  group('Move to 1Password', () {
    KeySlot dotenv() => KeySlot.fromJson(keysDotenvSlotJson())!;

    testWidgets('only a .env key offers it', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(
        _app(
          KeyDetailScreen(
            source: FakeKeysSource(),
            slot: _slot('MCP_FASTMAIL_API_KEY'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(KeyDetailScreen.moveKey), findsNothing);
    });

    testWidgets('biometric, nonce, then moved', (tester) async {
      _tallView(tester);
      final source = FakeKeysSource();
      final confirmer = FakeKeyConfirmer();
      await tester.pumpWidget(
        _app(
          KeyDetailScreen(source: source, slot: dotenv(), confirmer: confirmer),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(KeyDetailScreen.moveKey));
      await tester.pumpAndSettle();
      expect(confirmer.prompts, 1);
      expect(source.writes, [
        'keys.move_to_1password OPENWEATHER_API_KEY nonce-1',
      ]);
      expect(appNotices.toast?.message, 'Moved to 1Password');
      expect(find.byKey(KeyDetailScreen.moveUndoneKey), findsNothing);
    });

    testWidgets('a failed check shows the undone state', (tester) async {
      _tallView(tester);
      final source = FakeKeysSource(moveOutcome: 'undone');
      await tester.pumpWidget(
        _app(
          KeyDetailScreen(
            source: source,
            slot: dotenv(),
            confirmer: FakeKeyConfirmer(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(KeyDetailScreen.moveKey));
      await tester.pumpAndSettle();
      expect(find.byKey(KeyDetailScreen.moveUndoneKey), findsOneWidget);
      expect(find.text('Move undone'), findsOneWidget);
      expect(
        find.text(
          'OpenWeather failed its check, so the key stays in .env. '
          'YNAB answered 401.',
        ),
        findsOneWidget,
      );
      // Still in .env, so the row is still offered.
      expect(find.byKey(KeyDetailScreen.moveKey), findsOneWidget);
    });

    testWidgets('a write_failed refusal says the key is still in .env', (
      tester,
    ) async {
      _tallView(tester);
      final source = FakeKeysSource(
        moveError: const KeysError(
          'keys.move_to_1password',
          5421,
          'Could not move the key; .env is unchanged',
          reason: 'write_failed',
        ),
      );
      await tester.pumpWidget(
        _app(
          KeyDetailScreen(
            source: source,
            slot: dotenv(),
            confirmer: FakeKeyConfirmer(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(KeyDetailScreen.moveKey));
      await tester.pumpAndSettle();
      expect(
        appNotices.toast?.message,
        "Couldn't store the key in 1Password. Nothing changed; it's still in .env.",
      );
      expect(find.byKey(KeyDetailScreen.moveKey), findsOneWidget);
    });

    testWidgets('an unreachable gateway still says so', (tester) async {
      _tallView(tester);
      final source = FakeKeysSource(moveError: StateError('socket closed'));
      await tester.pumpWidget(
        _app(
          KeyDetailScreen(
            source: source,
            slot: dotenv(),
            confirmer: FakeKeyConfirmer(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(KeyDetailScreen.moveKey));
      await tester.pumpAndSettle();
      expect(
        appNotices.toast?.message,
        "Couldn't reach the gateway. Try again.",
      );
    });

    testWidgets('a cancelled prompt moves nothing', (tester) async {
      _tallView(tester);
      final source = FakeKeysSource();
      await tester.pumpWidget(
        _app(
          KeyDetailScreen(
            source: source,
            slot: dotenv(),
            confirmer: FakeKeyConfirmer(KeyConfirmation.cancelled),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(KeyDetailScreen.moveKey));
      await tester.pumpAndSettle();
      expect(source.nonces, isEmpty);
      expect(source.writes, isEmpty);
    });
  });

  group('Restore on the detail page (3.6)', () {
    late DateTime clock;
    late KeyRestoreWindows windows;

    setUp(() {
      clock = keysFixtureNow;
      windows = KeyRestoreWindows(clock: () => clock);
    });

    Widget detail(FakeKeysSource source, FakeKeyConfirmer confirmer) => _app(
      KeyDetailScreen(
        source: source,
        slot: _slot('MCP_FASTMAIL_API_KEY'),
        confirmer: confirmer,
        restoreWindows: windows,
        now: () => keysFixtureNow,
      ),
    );

    testWidgets('not offered without a failed replacement', (tester) async {
      _tallView(tester);
      await tester.pumpWidget(detail(FakeKeysSource(), FakeKeyConfirmer()));
      await tester.pumpAndSettle();
      expect(find.byKey(KeyDetailScreen.restoreKey), findsNothing);
    });

    testWidgets('a failed replace still offers it after the sheet closes, '
        'for 10 minutes', (tester) async {
      _tallView(tester);
      final source = FakeKeysSource(setOutcome: 'failing');
      await tester.pumpWidget(detail(source, FakeKeyConfirmer()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replace key'));
      await tester.pumpAndSettle();
      await _pasteAndSave(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(KeySheet.restoreKey), findsOneWidget);
      // Close the sheet without restoring.
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
      expect(find.byKey(KeySheet.restoreKey), findsNothing);
      expect(find.byKey(KeyDetailScreen.restoreKey), findsOneWidget);
      expect(find.text('Restore previous key'), findsOneWidget);
      clock = clock.add(const Duration(minutes: 10));
      await tester.pump(const Duration(minutes: 10));
      expect(find.byKey(KeyDetailScreen.restoreKey), findsNothing);
    });

    testWidgets('restores with a fresh biometric and nonce', (tester) async {
      _tallView(tester);
      windows.open('MCP_FASTMAIL_API_KEY');
      final source = FakeKeysSource();
      final confirmer = FakeKeyConfirmer();
      await tester.pumpWidget(detail(source, confirmer));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(KeyDetailScreen.restoreKey));
      await tester.pumpAndSettle();
      expect(confirmer.prompts, 1);
      expect(source.writes, [
        'keys.restore_previous MCP_FASTMAIL_API_KEY nonce-1',
      ]);
      expect(appNotices.toast?.message, 'Previous key restored');
      expect(find.byKey(KeyDetailScreen.restoreKey), findsNothing);
      expect(windows.remaining('MCP_FASTMAIL_API_KEY'), isNull);
    });

    testWidgets('a cancelled prompt restores nothing', (tester) async {
      _tallView(tester);
      windows.open('MCP_FASTMAIL_API_KEY');
      final source = FakeKeysSource();
      await tester.pumpWidget(
        detail(source, FakeKeyConfirmer(KeyConfirmation.cancelled)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(KeyDetailScreen.restoreKey));
      await tester.pumpAndSettle();
      expect(source.nonces, isEmpty);
      expect(source.writes, isEmpty);
      expect(find.byKey(KeyDetailScreen.restoreKey), findsOneWidget);
    });

    testWidgets('nothing to restore: says so and stops offering', (
      tester,
    ) async {
      _tallView(tester);
      windows.open('MCP_FASTMAIL_API_KEY');
      final source = FakeKeysSource(
        restoreError: const KeysError(
          'keys.restore_previous',
          4003,
          'refused',
          reason: 'nothing_to_restore',
        ),
      );
      await tester.pumpWidget(detail(source, FakeKeyConfirmer()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(KeyDetailScreen.restoreKey));
      await tester.pumpAndSettle();
      expect(
        appNotices.toast?.message,
        "There's no previous key to restore any more.",
      );
      expect(find.byKey(KeyDetailScreen.restoreKey), findsNothing);
    });

    testWidgets('a write_failed refusal names 1Password, not the gateway', (
      tester,
    ) async {
      _tallView(tester);
      windows.open('MCP_FASTMAIL_API_KEY');
      final source = FakeKeysSource(
        restoreError: const KeysError(
          'keys.restore_previous',
          5421,
          'refused',
          reason: 'write_failed',
        ),
      );
      await tester.pumpWidget(detail(source, FakeKeyConfirmer()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(KeyDetailScreen.restoreKey));
      await tester.pumpAndSettle();
      expect(
        appNotices.toast?.message,
        "Couldn't save to 1Password. Nothing changed.",
      );
    });

    testWidgets('a later key that works closes the window', (tester) async {
      _tallView(tester);
      windows.open('MCP_FASTMAIL_API_KEY');
      await tester.pumpWidget(
        _sheet(FakeKeysSource(), FakeKeyConfirmer(), windows: windows),
      );
      await _pasteAndSave(tester);
      await tester.pumpAndSettle();
      expect(windows.remaining('MCP_FASTMAIL_API_KEY'), isNull);
    });
  });

  group('Clipboard (D5)', () {
    Future<void> pasteAndSave(WidgetTester tester) async {
      await tester.tap(find.byKey(KeySheet.pasteKey));
      await tester.pump();
      await tester.tap(find.byKey(KeySheet.saveKey));
      await tester.pumpAndSettle();
    }

    testWidgets('a pasted key is cleared from the clipboard once saved', (
      tester,
    ) async {
      _tallView(tester);
      final clipboard = _Clipboard(tester, '  $_pasted\n');
      await tester.pumpWidget(_sheet(FakeKeysSource(), FakeKeyConfirmer()));
      await pasteAndSave(tester);
      expect(find.text('Key saved'), findsOneWidget);
      expect(clipboard.writes, ['']);
      expect(clipboard.text, '');
    });

    testWidgets('something else copied since is left alone', (tester) async {
      _tallView(tester);
      final clipboard = _Clipboard(tester, _pasted);
      await tester.pumpWidget(_sheet(FakeKeysSource(), FakeKeyConfirmer()));
      await tester.tap(find.byKey(KeySheet.pasteKey));
      await tester.pump();
      clipboard.text = 'a shopping list';
      await tester.tap(find.byKey(KeySheet.saveKey));
      await tester.pumpAndSettle();
      expect(clipboard.writes, isEmpty);
      expect(clipboard.text, 'a shopping list');
    });

    testWidgets('closing the sheet after pasting clears it too', (
      tester,
    ) async {
      _tallView(tester);
      final clipboard = _Clipboard(tester, _pasted);
      await tester.pumpWidget(_sheet(FakeKeysSource(), FakeKeyConfirmer()));
      await tester.tap(find.byKey(KeySheet.pasteKey));
      await tester.pump();
      await tester.pumpWidget(_app(const SizedBox()));
      await tester.pumpAndSettle();
      expect(clipboard.writes, ['']);
    });

    testWidgets('a typed key never touches the clipboard', (tester) async {
      _tallView(tester);
      final clipboard = _Clipboard(tester, _pasted);
      await tester.pumpWidget(_sheet(FakeKeysSource(), FakeKeyConfirmer()));
      await _pasteAndSave(tester);
      await tester.pumpAndSettle();
      await tester.pumpWidget(_app(const SizedBox()));
      await tester.pumpAndSettle();
      expect(clipboard.writes, isEmpty);
    });
  });
}

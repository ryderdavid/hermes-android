import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/agent_credential_service.dart';
import 'package:hermes_android/core/services/biometric_gate.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/widgets/agent_credential_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/app_notice_host.dart';

class _MemStore implements CredentialStore {
  final Map<String, String> values = <String, String>{};

  @override
  String? readCached(String key) => values[key];

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

class _FakeAuth implements DeviceAuthenticator {
  _FakeAuth({required this.supported, required this.result, this.throwCode});

  final bool supported;
  final bool result;
  final String? throwCode;

  @override
  Future<bool> isDeviceSupported() async => supported;

  @override
  Future<bool> authenticate({required String localizedReason}) async {
    if (throwCode != null) throw PlatformException(code: throwCode!);
    return result;
  }
}

final _conn = SavedConnection(
  id: 'c1',
  label: 'Mac Studio',
  host: '100.110.97.44',
  port: 8642,
  apiKey: 'k',
);

String get _identity =>
    '${_conn.baseUrl}|${_conn.gatewayPrefix ?? ''}|${_conn.desktopGatewayUrl ?? ''}';

Future<AgentCredentialService> _service() async => AgentCredentialService(
  store: _MemStore(),
  preferences: await SharedPreferences.getInstance(),
);

Widget _wrap(AgentCredentialService service, DeviceAuthenticator auth) {
  return MaterialApp(
    builder: withAppNoticeHost,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    // Settings scrolls; the inline forms make the card taller.
    home: Scaffold(
      body: SingleChildScrollView(
        child: AgentCredentialCard(
          connection: _conn,
          serviceFactory: () async => service,
          gateFactory: () => BiometricGate(authenticator: auth),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('both toggles persist on and survive a reopen', (tester) async {
    final service = await _service();
    await service.saveSudoPassword(_identity, 'pw');
    final auth = _FakeAuth(supported: true, result: true);

    await tester.pumpWidget(_wrap(service, auth));
    await tester.pumpAndSettle();

    final switches = find.byType(Switch);
    expect(switches, findsNWidgets(2));
    expect(tester.widget<Switch>(switches.at(0)).value, isFalse);
    expect(tester.widget<Switch>(switches.at(1)).value, isFalse);

    // Flip auto-answer on.
    await tester.tap(switches.at(0));
    await tester.pumpAndSettle();
    expect(
      service.isAutoAnswerEnabled(_identity),
      isTrue,
      reason: 'auto-answer pref must be written when the gate confirms',
    );
    expect(tester.widget<Switch>(switches.at(0)).value, isTrue);

    // Flip fetch on.
    await tester.tap(switches.at(1));
    await tester.pumpAndSettle();
    expect(
      service.isFetchEnabled(_identity),
      isTrue,
      reason: 'fetch pref must be written when the gate confirms',
    );
    expect(tester.widget<Switch>(switches.at(1)).value, isTrue);

    // Reopen: a brand-new card instance over the same prefs must read on.
    await tester.pumpWidget(_wrap(service, auth));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Switch>(switches.at(0)).value,
      isTrue,
      reason: 'auto-answer must still be on after reopen',
    );
    expect(
      tester.widget<Switch>(switches.at(1)).value,
      isTrue,
      reason: 'fetch must still be on after reopen',
    );

    // Flip both off; they must persist off too.
    await tester.tap(switches.at(0));
    await tester.pumpAndSettle();
    await tester.tap(switches.at(1));
    await tester.pumpAndSettle();
    expect(service.isAutoAnswerEnabled(_identity), isFalse);
    expect(service.isFetchEnabled(_identity), isFalse);
  });

  testWidgets(
    'a biometric platform error names the code and offers the password fallback',
    (tester) async {
      final service = await _service();
      await service.saveSudoPassword(_identity, 'pw');
      final auth = _FakeAuth(
        supported: true,
        result: false,
        throwCode: 'LockedOut',
      );

      await tester.pumpWidget(_wrap(service, auth));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch).at(0));
      await tester.pumpAndSettle();

      expect(service.isAutoAnswerEnabled(_identity), isFalse);
      expect(
        find.textContaining('Biometric check failed (LockedOut)'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.byKey(const Key('agent-sudo-password')),
        findsOneWidget,
        reason: 'on a biometric error the inline save form is the fallback',
      );
    },
  );

  testWidgets('toggles do not turn on when the gate refuses', (tester) async {
    final service = await _service();
    await service.saveSudoPassword(_identity, 'pw');
    final auth = _FakeAuth(supported: true, result: false);

    await tester.pumpWidget(_wrap(service, auth));
    await tester.pumpAndSettle();

    final switches = find.byType(Switch);
    await tester.tap(switches.at(0));
    await tester.pumpAndSettle();
    expect(service.isAutoAnswerEnabled(_identity), isFalse);
    expect(tester.widget<Switch>(switches.at(0)).value, isFalse);
    expect(
      find.text('Enable cancelled — the toggle stays off.'),
      findsOneWidget,
      reason: 'a refused gate must say why the toggle did not stick',
    );

    await tester.tap(switches.at(1));
    await tester.pumpAndSettle();
    expect(service.isFetchEnabled(_identity), isFalse);
    expect(tester.widget<Switch>(switches.at(1)).value, isFalse);
  });

  group('inline save and clear (hmy-v3iy)', () {
    testWidgets('Save SUDO password opens the fields in the card; a '
        'mismatch is refused, a match saves and never shows the password', (
      tester,
    ) async {
      const password = 'synthetic-sudo-pw-41';
      final service = await _service();
      await tester.pumpWidget(
        _wrap(service, _FakeAuth(supported: true, result: true)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save SUDO password'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byKey(const Key('agent-sudo-password')), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('agent-sudo-password')))
            .obscureText,
        isTrue,
      );
      expect(find.text('Not now'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('agent-sudo-password')),
        password,
      );
      await tester.enterText(
        find.byKey(const Key('agent-sudo-password-confirm')),
        'different',
      );
      await tester.tap(find.byKey(const Key('agent-sudo-save')));
      await tester.pumpAndSettle();
      expect(await service.hasSudoPassword(_identity), isFalse);
      expect(find.byKey(const Key('agent-sudo-password')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('agent-sudo-password-confirm')),
        password,
      );
      await tester.tap(find.byKey(const Key('agent-sudo-save')));
      await tester.pumpAndSettle();

      expect(await service.readSudoPassword(_identity), password);
      expect(find.byKey(const Key('agent-sudo-password')), findsNothing);
      expect(find.textContaining(password), findsNothing);
      for (final editable in tester.widgetList<EditableText>(
        find.byType(EditableText),
      )) {
        expect(editable.controller.text, isNot(contains(password)));
      }
    });

    testWidgets('Not now closes the form and saves nothing', (tester) async {
      final service = await _service();
      await tester.pumpWidget(
        _wrap(service, _FakeAuth(supported: true, result: true)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save SUDO password'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('agent-sudo-password')),
        'typed',
      );
      await tester.tap(find.byKey(const Key('agent-sudo-not-now')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('agent-sudo-password')), findsNothing);
      expect(await service.hasSudoPassword(_identity), isFalse);
    });

    testWidgets('turning on auto-answer without a password waits on the '
        'inline form, then gates', (tester) async {
      final service = await _service();
      await tester.pumpWidget(
        _wrap(service, _FakeAuth(supported: true, result: true)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).at(0));
      await tester.pumpAndSettle();
      expect(service.isAutoAnswerEnabled(_identity), isFalse);
      await tester.enterText(
        find.byKey(const Key('agent-sudo-password')),
        'pw',
      );
      await tester.enterText(
        find.byKey(const Key('agent-sudo-password-confirm')),
        'pw',
      );
      await tester.tap(find.byKey(const Key('agent-sudo-save')));
      await tester.pumpAndSettle();
      expect(service.isAutoAnswerEnabled(_identity), isTrue);
    });

    testWidgets('Clear asks in the card, and clears only on confirm', (
      tester,
    ) async {
      final service = await _service();
      await service.saveSudoPassword(_identity, 'pw');
      await tester.pumpWidget(
        _wrap(service, _FakeAuth(supported: true, result: true)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Clear saved password'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byKey(const Key('agent-sudo-clear-confirm')), findsOneWidget);
      await tester.tap(find.byKey(const Key('agent-sudo-clear-cancel')));
      await tester.pumpAndSettle();
      expect(await service.hasSudoPassword(_identity), isTrue);

      await tester.tap(find.text('Clear saved password'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('agent-sudo-clear-confirm')));
      await tester.pumpAndSettle();
      expect(await service.hasSudoPassword(_identity), isFalse);
      expect(find.byKey(const Key('agent-sudo-clear-confirm')), findsNothing);
    });
  });
}

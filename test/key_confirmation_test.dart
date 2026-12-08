// The key-change confirmation (openspec keys-settings D6): a strong
// biometric with no PIN, pattern or password fallback; fails closed.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/key_confirmation.dart';
import 'package:local_auth/local_auth.dart';

class _FakeAuth implements LocalAuthentication {
  _FakeAuth(this.types, {this.result = true, this.error});

  final List<BiometricType> types;
  final bool result;
  final LocalAuthException? error;
  final List<bool> biometricOnly = [];

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => types;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<dynamic> authMessages = const [],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    this.biometricOnly.add(biometricOnly);
    if (error != null) throw error!;
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('asks for a biometric only, never a device credential', () async {
    final auth = _FakeAuth([BiometricType.strong]);
    expect(
      await StrongBiometricConfirmer(auth: auth).confirm(reason: 'r'),
      KeyConfirmation.confirmed,
    );
    expect(auth.biometricOnly, [true]);
  });

  test('a weak-only device cannot confirm and is never prompted', () async {
    final auth = _FakeAuth([BiometricType.weak]);
    expect(
      await StrongBiometricConfirmer(auth: auth).confirm(reason: 'r'),
      KeyConfirmation.unavailable,
    );
    expect(auth.biometricOnly, isEmpty);
  });

  test('a failed or cancelled prompt is a cancel', () async {
    expect(
      await StrongBiometricConfirmer(
        auth: _FakeAuth([BiometricType.strong], result: false),
      ).confirm(reason: 'r'),
      KeyConfirmation.cancelled,
    );
    expect(
      await StrongBiometricConfirmer(
        auth: _FakeAuth(
          [BiometricType.strong],
          error: const LocalAuthException(
            code: LocalAuthExceptionCode.userCanceled,
          ),
        ),
      ).confirm(reason: 'r'),
      KeyConfirmation.cancelled,
    );
  });

  test('lockout or no enrolment is unavailable', () async {
    expect(
      await StrongBiometricConfirmer(
        auth: _FakeAuth(
          [BiometricType.strong],
          error: const LocalAuthException(
            code: LocalAuthExceptionCode.biometricLockout,
          ),
        ),
      ).confirm(reason: 'r'),
      KeyConfirmation.unavailable,
    );
  });

  group('Android strong-class channel', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = AndroidStrongBiometricConfirmer.defaultChannel;
    final calls = <MethodCall>[];

    void answer(Object? Function(MethodCall call) reply) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return reply(call);
          });
    }

    setUp(calls.clear);
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    Future<KeyConfirmation> confirm() =>
        AndroidStrongBiometricConfirmer().confirm(reason: 'Confirm it');

    test('asks "authenticate" with the reason; "confirmed" passes', () async {
      answer((_) => 'confirmed');
      expect(await confirm(), KeyConfirmation.confirmed);
      expect(calls.single.method, 'authenticate');
      expect(calls.single.arguments, {'reason': 'Confirm it'});
    });

    test(
      '"unavailable" (no strong biometric, lockout) is unavailable',
      () async {
        answer((_) => 'unavailable');
        expect(await confirm(), KeyConfirmation.unavailable);
      },
    );

    test('cancel, unknown answers and errors fail closed', () async {
      for (final reply in <Object? Function(MethodCall)>[
        (_) => 'cancelled',
        (_) => null,
        (_) => 'CONFIRMED',
        (_) => true,
        (_) => throw PlatformException(code: 'boom'),
      ]) {
        answer(reply);
        expect(await confirm(), KeyConfirmation.cancelled);
      }
    });

    test(
      'no native handler (older build) is unavailable, not a pass',
      () async {
        expect(await confirm(), KeyConfirmation.unavailable);
      },
    );

    test('Android uses the native prompt, not local_auth', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(platformKeyConfirmer(), isA<AndroidStrongBiometricConfirmer>());
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(platformKeyConfirmer(), isA<StrongBiometricConfirmer>());
      debugDefaultTargetPlatformOverride = null;
    });
  });
}

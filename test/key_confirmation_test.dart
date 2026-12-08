// The key-change confirmation (openspec keys-settings D6): a strong
// biometric with no PIN, pattern or password fallback; fails closed.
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
}

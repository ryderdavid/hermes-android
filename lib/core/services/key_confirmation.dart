import 'package:local_auth/local_auth.dart';

/// How a key-change confirmation ended (openspec keys-settings D6).
enum KeyConfirmation {
  confirmed,
  cancelled,

  /// No strong biometric is enrolled (or the sensor is locked out): the
  /// change cannot be confirmed on this device.
  unavailable,
}

/// The fresh confirmation before `keys.challenge`. Injectable so the sheet
/// and the detail page can be tested with a fake.
abstract interface class KeyConfirmer {
  Future<KeyConfirmation> confirm({required String reason});
}

/// A strong biometric with no PIN, pattern or password fallback (D6). Fails
/// closed: any platform error is a cancel or "unavailable", never a pass.
class StrongBiometricConfirmer implements KeyConfirmer {
  StrongBiometricConfirmer({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  static const _unavailable = {
    LocalAuthExceptionCode.noBiometricHardware,
    LocalAuthExceptionCode.noBiometricsEnrolled,
    LocalAuthExceptionCode.noCredentialsSet,
    LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable,
    LocalAuthExceptionCode.temporaryLockout,
    LocalAuthExceptionCode.biometricLockout,
  };

  @override
  Future<KeyConfirmation> confirm({required String reason}) async {
    try {
      // Android reports classes (strong/weak); Apple platforms report Face ID
      // or Touch ID, which are strong. A weak-only device is refused.
      final types = await _auth.getAvailableBiometrics();
      final strong =
          types.contains(BiometricType.strong) ||
          types.contains(BiometricType.face) ||
          types.contains(BiometricType.fingerprint) ||
          types.contains(BiometricType.iris);
      if (!strong) return KeyConfirmation.unavailable;
      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );
      return ok ? KeyConfirmation.confirmed : KeyConfirmation.cancelled;
    } on LocalAuthException catch (e) {
      return _unavailable.contains(e.code)
          ? KeyConfirmation.unavailable
          : KeyConfirmation.cancelled;
    } catch (_) {
      return KeyConfirmation.cancelled;
    }
  }
}

package com.hermesagent.hermes_android.keys

import android.app.Activity
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey

/**
 * The Keys confirmation (openspec keys-settings D6): a strong-class biometric
 * only, with no PIN, pattern or password fallback and no weak face unlock.
 *
 * local_auth asks for weak or strong, so this uses the platform prompt
 * directly. Strength is enforced twice: on Android 11+ the prompt allows
 * only BIOMETRIC_STRONG, and on every version the prompt must unlock a
 * Keystore key that needs per-use biometric authentication, which only a
 * strong (Class 3) biometric can do.
 *
 * Answers "authenticate" {reason} with "confirmed", "cancelled" or
 * "unavailable". Anything that goes wrong is a cancel or "unavailable",
 * never "confirmed".
 */
class StrongBiometric(private val activity: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "com.hermesagent.hermes_android/strong_biometric"
        private const val KEY_ALIAS = "hermes_keys_confirmation"
        private const val CONFIRMED = "confirmed"
        private const val CANCELLED = "cancelled"
        private const val UNAVAILABLE = "unavailable"

        /** Errors that mean this device cannot confirm right now. */
        private val unavailableErrors = setOf(
            BiometricPrompt.BIOMETRIC_ERROR_HW_UNAVAILABLE,
            BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT,
            BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT_PERMANENT,
            BiometricPrompt.BIOMETRIC_ERROR_NO_BIOMETRICS,
            BiometricPrompt.BIOMETRIC_ERROR_HW_NOT_PRESENT,
            15, // BIOMETRIC_ERROR_SECURITY_UPDATE_REQUIRED (API 31)
        )
    }

    private var pending: CancellationSignal? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "authenticate" -> authenticate(call.argument<String>("reason").orEmpty(), result)
            else -> result.notImplemented()
        }
    }

    private fun authenticate(reason: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
            result.success(UNAVAILABLE)
            return
        }
        if (pending != null) {
            result.success(CANCELLED)
            return
        }
        if (!strongEnrolled()) {
            result.success(UNAVAILABLE)
            return
        }
        val cipher = try {
            unlockableCipher()
        } catch (_: Exception) {
            null
        }
        if (cipher == null) {
            result.success(UNAVAILABLE)
            return
        }
        val builder = BiometricPrompt.Builder(activity)
            .setTitle(reason.ifEmpty { " " })
            .setNegativeButton(
                activity.getString(android.R.string.cancel),
                activity.mainExecutor,
            ) { _, _ -> }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            builder.setConfirmationRequired(true)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            builder.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
        }
        val signal = CancellationSignal()
        pending = signal
        var answered = false
        fun answer(value: String) {
            if (answered) return
            answered = true
            pending = null
            result.success(value)
        }
        try {
            builder.build().authenticate(
                BiometricPrompt.CryptoObject(cipher),
                signal,
                activity.mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(
                        auth: BiometricPrompt.AuthenticationResult,
                    ) {
                        answer(if (provesStrong(auth)) CONFIRMED else CANCELLED)
                    }

                    override fun onAuthenticationError(code: Int, message: CharSequence?) {
                        answer(if (code in unavailableErrors) UNAVAILABLE else CANCELLED)
                    }

                    // A single non-match keeps the prompt open; nothing to answer.
                    override fun onAuthenticationFailed() {}
                },
            )
        } catch (_: Exception) {
            answer(CANCELLED)
        }
    }

    /** Whether a strong biometric is enrolled; Android 9 learns from the prompt. */
    @Suppress("DEPRECATION")
    private fun strongEnrolled(): Boolean = when {
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.R ->
            activity.getSystemService(BiometricManager::class.java)
                ?.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_STRONG) ==
                BiometricManager.BIOMETRIC_SUCCESS
        Build.VERSION.SDK_INT == Build.VERSION_CODES.Q ->
            activity.getSystemService(BiometricManager::class.java)
                ?.canAuthenticate() == BiometricManager.BIOMETRIC_SUCCESS
        else -> true
    }

    /** The success came from a biometric and the Keystore key it unlocked works. */
    private fun provesStrong(auth: BiometricPrompt.AuthenticationResult): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
            auth.authenticationType != BiometricPrompt.AUTHENTICATION_RESULT_TYPE_BIOMETRIC
        ) {
            return false
        }
        return try {
            auth.cryptoObject?.cipher?.doFinal(byteArrayOf(0)) != null
        } catch (_: Exception) {
            false
        }
    }

    /** A cipher over a key that only a fresh strong biometric can unlock. */
    private fun unlockableCipher(): Cipher {
        return try {
            initCipher(key())
        } catch (_: KeyPermanentlyInvalidatedException) {
            // A biometric was added or removed since the key was made.
            keyStore().deleteEntry(KEY_ALIAS)
            initCipher(key())
        }
    }

    private fun initCipher(key: SecretKey): Cipher =
        Cipher.getInstance("AES/GCM/NoPadding").apply { init(Cipher.ENCRYPT_MODE, key) }

    private fun keyStore(): KeyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }

    @Suppress("DEPRECATION")
    private fun key(): SecretKey {
        (keyStore().getKey(KEY_ALIAS, null) as? SecretKey)?.let { return it }
        val spec = KeyGenParameterSpec.Builder(
            KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setUserAuthenticationRequired(true)
            .setInvalidatedByBiometricEnrollment(true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            // Every use, strong biometric only (no device credential).
            spec.setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG)
        }
        // Below Android 11 the default validity (-1) already means every use
        // needs a biometric through a CryptoObject; credentials cannot unlock it.
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
            .apply { init(spec.build()) }
            .generateKey()
    }
}

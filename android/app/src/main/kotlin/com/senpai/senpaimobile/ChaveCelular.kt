package com.senpai.senpaimobile

import android.app.Activity
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricManager.Authenticators.BIOMETRIC_STRONG
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import android.security.keystore.StrongBoxUnavailableException
import android.util.Base64
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.PrivateKey
import java.security.Signature
import java.security.spec.ECGenParameterSpec
import kotlin.concurrent.thread

/**
 * Chave do celular confiável (proposta A6): EC P-256 no Android Keystore, que não sai do aparelho e só assina com uma
 * biometria forte a cada uso. Cadastrar outra digital a invalida. Antes do Android 11, o app fica com o código do MFA.
 */
class ChaveCelular(private val activity: Activity, messenger: BinaryMessenger) {
    init {
        MethodChannel(messenger, "com.senpai.senpaimobile/celular").setMethodCallHandler { call, result ->
            when {
                call.method == "disponivel" -> result.success(disponivel())
                Build.VERSION.SDK_INT < Build.VERSION_CODES.R -> result.error("falhou", null, null)
                call.method == "criar" -> criar(result)
                call.method == "assinar" -> assinar(call.argument("texto")!!, call.argument("titulo")!!, result)
                call.method == "apagar" -> {
                    runCatching { cofre().deleteEntry(NOME) }
                        .onSuccess { result.success(null) }
                        .onFailure { result.error("falhou", it.javaClass.simpleName, null) }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun cofre() = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }

    private fun disponivel() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
        activity.getSystemService(BiometricManager::class.java)?.canAuthenticate(BIOMETRIC_STRONG) ==
        BiometricManager.BIOMETRIC_SUCCESS

    // O chip de segurança pode levar segundos para criar a chave.
    @RequiresApi(Build.VERSION_CODES.R)
    private fun criar(result: MethodChannel.Result) {
        thread {
            val chave = runCatching {
                try {
                    gerar(noChip = true)
                } catch (_: StrongBoxUnavailableException) {
                    gerar(noChip = false)
                }
            }
            activity.runOnUiThread {
                chave.onSuccess { result.success(it) }
                    .onFailure { result.error("falhou", it.javaClass.simpleName, null) }
            }
        }
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun gerar(noChip: Boolean): String {
        val regras = KeyGenParameterSpec.Builder(NOME, KeyProperties.PURPOSE_SIGN)
            .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
            .setDigests(KeyProperties.DIGEST_SHA256)
            .setUserAuthenticationRequired(true)
            .setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG)
            .setInvalidatedByBiometricEnrollment(true)
            .setIsStrongBoxBacked(noChip)
            .build()
        val gerador = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, "AndroidKeyStore")
        gerador.initialize(regras)
        return Base64.encodeToString(gerador.generateKeyPair().public.encoded, Base64.NO_WRAP)
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun assinar(texto: String, titulo: String, result: MethodChannel.Result) {
        val assinatura = try {
            val chave = cofre().getKey(NOME, null) as? PrivateKey ?: return result.error("invalida", null, null)
            Signature.getInstance("SHA256withECDSA").apply { initSign(chave) }
        } catch (_: KeyPermanentlyInvalidatedException) {
            return result.error("invalida", null, null)
        } catch (e: Exception) {
            return result.error("falhou", e.javaClass.simpleName, null)
        }
        BiometricPrompt.Builder(activity)
            .setTitle(titulo)
            .setAllowedAuthenticators(BIOMETRIC_STRONG)
            .setConfirmationRequired(false)
            .setNegativeButton("Cancelar", activity.mainExecutor) { _, _ -> result.error("cancelada", null, null) }
            .build()
            .authenticate(
                BiometricPrompt.CryptoObject(assinatura),
                CancellationSignal(),
                activity.mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult) {
                        runCatching {
                            val s = r.cryptoObject!!.signature!!
                            s.update(texto.toByteArray())
                            Base64.encodeToString(s.sign(), Base64.NO_WRAP)
                        }.onSuccess { result.success(it) }
                            .onFailure { result.error("falhou", it.javaClass.simpleName, null) }
                    }

                    override fun onAuthenticationError(codigo: Int, mensagem: CharSequence?) = result.error(
                        when (codigo) {
                            BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT,
                            BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT_PERMANENT -> "bloqueada"
                            BiometricPrompt.BIOMETRIC_ERROR_CANCELED,
                            BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED,
                            BiometricPrompt.BIOMETRIC_ERROR_TIMEOUT -> "cancelada"
                            else -> "falhou"
                        },
                        null,
                        null,
                    )
                },
            )
    }

    private companion object {
        const val NOME = "celular_confiavel"
    }
}

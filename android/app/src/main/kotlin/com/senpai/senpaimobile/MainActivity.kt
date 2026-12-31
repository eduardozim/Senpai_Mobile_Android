package com.senpai.senpaimobile

import android.content.Intent
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity: o Health Connect pede as permissões por
// registerForActivityResult, que precisa de uma ComponentActivity.
class MainActivity : FlutterFragmentActivity() {
    private val CHANNEL = "com.senpai.senpaimobile/rtsp"
    private val SOUND_CHANNEL = "com.senpai.senpaimobile/sound"

    private var toneGenerator: ToneGenerator? = null
    private var onCameraChanged: ((String, String, Int) -> Unit)? = null

    // Aberto pelo instalador do APK, o app ganha outra MainActivity ao voltar pelo ícone, por cima da câmera. Fechá-la
    // devolve a tela que já estava aberta. O mesmo vale para um aviso de treino tocado com a câmera ligada.
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val launcher = intent.action == Intent.ACTION_MAIN && intent.hasCategory(Intent.CATEGORY_LAUNCHER)
        if (!isTaskRoot && (launcher || intent.action == "SELECT_NOTIFICATION")) finish()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val cameraChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        cameraChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "openRtspCamera" -> {
                    // Quem abre a câmera a anuncia: pode haver outra MainActivity (Health Connect).
                    CameraBridge.onCameraChanged = onCameraChanged
                    startActivity(Intent(this, RtspCameraActivity::class.java))
                    result.success(true)
                }
                "idDaCamera" -> result.success(CameraBridge.cameraId(this))
                "modeloDoAparelho" -> result.success(Build.MODEL)
                "situacaoNaConta" -> {
                    CameraBridge.accountStatus = call.arguments as? String ?: ""
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        onCameraChanged = { state, ip, port ->
            cameraChannel.invokeMethod("cameraMudou", mapOf("estado" to state, "ip" to ip, "porta" to port))
        }

        ChaveCelular(this, flutterEngine.dartExecutor.binaryMessenger)

        // Bipes do timer Tabata
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SOUND_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "beep") {
                val durationMs = call.argument<Int>("durationMs") ?: 150
                try {
                    val tg = toneGenerator ?: ToneGenerator(AudioManager.STREAM_MUSIC, ToneGenerator.MAX_VOLUME)
                        .also { toneGenerator = it }
                    tg.startTone(ToneGenerator.TONE_DTMF_9, durationMs)
                    result.success(true)
                } catch (e: RuntimeException) {
                    result.error("TONE_ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    // Aberta pelo Health Connect (link de privacidade): vai direto para a tela
    // que explica o uso dos dados de saúde.
    override fun getInitialRoute(): String? = when (intent?.action) {
        "androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE",
        "android.intent.action.VIEW_PERMISSION_USAGE" -> "/privacidade-saude"
        else -> super.getInitialRoute()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        if (CameraBridge.onCameraChanged === onCameraChanged) CameraBridge.onCameraChanged = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        toneGenerator?.release()
        toneGenerator = null
        super.onDestroy()
    }
}

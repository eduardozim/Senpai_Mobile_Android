package com.senpai.senpaimobile

import android.content.Intent
import android.media.AudioManager
import android.media.ToneGenerator
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity: o Health Connect pede as permissões por
// registerForActivityResult, que precisa de uma ComponentActivity.
class MainActivity : FlutterFragmentActivity() {
    private val CHANNEL = "com.senpai.senpaimobile/rtsp"
    private val SOUND_CHANNEL = "com.senpai.senpaimobile/sound"

    private var toneGenerator: ToneGenerator? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "openRtspCamera") {
                val intent = Intent(this, RtspCameraActivity::class.java)
                startActivity(intent)
                result.success(true)
            } else {
                result.notImplemented()
            }
        }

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

    override fun onDestroy() {
        toneGenerator?.release()
        toneGenerator = null
        super.onDestroy()
    }
}

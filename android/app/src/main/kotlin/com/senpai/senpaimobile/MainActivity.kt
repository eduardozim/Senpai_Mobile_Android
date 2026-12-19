package com.senpai.senpaimobile

import android.content.Intent
import android.media.AudioManager
import android.media.ToneGenerator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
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

    override fun onDestroy() {
        toneGenerator?.release()
        toneGenerator = null
        super.onDestroy()
    }
}

package com.senpai.senpaimobile

import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.pm.ActivityInfo
import android.graphics.Color
import android.media.MediaCodecInfo
import android.net.wifi.WifiManager
import android.os.Bundle
import android.os.PersistableBundle
import android.text.format.Formatter
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.*
import com.pedro.common.ConnectChecker
import com.pedro.library.rtsp.RtspCamera2
import com.pedro.library.view.OpenGlView
import java.io.IOException
import java.net.NetworkInterface
import java.util.Collections

class RtspCameraActivity : Activity(), ConnectChecker {

    private lateinit var openGlView: OpenGlView
    private lateinit var rtspCamera2: RtspCamera2
    private var isStreaming = false
    private var isVertical = true
    private var isLanternOn = false

    private lateinit var statusText: TextView
    private lateinit var playButton: ImageView
    private lateinit var urlCard: LinearLayout
    private lateinit var urlText: TextView

    private var rtspServer: RtspServer? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        // Request Runtime Permissions if not granted
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M) {
            if (checkSelfPermission(android.Manifest.permission.CAMERA) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf<String>(android.Manifest.permission.CAMERA), 101)
            }
        }

        // Root FrameLayout (Modo Escuro SenpAI #101827)
        val rootLayout = FrameLayout(this)
        rootLayout.setBackgroundColor(Color.parseColor("#101827"))

        // 1. OpenGL View (Camera Preview)
        openGlView = OpenGlView(this)
        val previewParams = FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.MATCH_PARENT
        )
        rootLayout.addView(openGlView, previewParams)

        // Initialize RTSP Camera
        rtspCamera2 = RtspCamera2(openGlView, this)

        // 2. Overlay UI
        val overlayLayout = LinearLayout(this)
        overlayLayout.orientation = LinearLayout.VERTICAL
        val overlayParams = FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.MATCH_PARENT
        )
        rootLayout.addView(overlayLayout, overlayParams)

        // Top Header (Menu Escuro SenpAI #131F34)
        val topBar = LinearLayout(this)
        topBar.orientation = LinearLayout.HORIZONTAL
        topBar.setBackgroundColor(Color.parseColor("#E0131F34"))
        topBar.setPadding(30, 30, 30, 30)
        topBar.gravity = Gravity.CENTER_VERTICAL

        val washiColor = Color.parseColor("#F4F0E8")
        val bambuColor = Color.parseColor("#C8A97E")
        val secondaryDark = Color.parseColor("#B6C2D5")

        val closeBtn = ImageView(this)
        closeBtn.setImageResource(android.R.drawable.ic_menu_close_clear_cancel)
        closeBtn.setColorFilter(washiColor)
        closeBtn.setOnClickListener { finish() }
        topBar.addView(closeBtn, LinearLayout.LayoutParams(110, 110))

        val statusLayout = LinearLayout(this)
        statusLayout.orientation = LinearLayout.VERTICAL
        statusLayout.gravity = Gravity.CENTER
        val statusParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)

        val statusLabel = TextView(this)
        statusLabel.text = "SENPAI CAMERA"
        statusLabel.setTextColor(bambuColor)
        statusLabel.textSize = 11f
        statusLabel.gravity = Gravity.CENTER

        statusText = TextView(this)
        statusText.text = "OFFLINE"
        statusText.setTextColor(washiColor)
        statusText.textSize = 16f
        statusText.gravity = Gravity.CENTER

        statusLayout.addView(statusLabel)
        statusLayout.addView(statusText)
        topBar.addView(statusLayout, statusParams)

        val switchCamBtn = ImageView(this)
        switchCamBtn.setImageResource(android.R.drawable.ic_menu_camera)
        switchCamBtn.setColorFilter(washiColor)
        switchCamBtn.setOnClickListener {
            try {
                rtspCamera2.switchCamera()
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
        topBar.addView(switchCamBtn, LinearLayout.LayoutParams(110, 110))

        overlayLayout.addView(topBar)

        // Spacer
        val spacer = View(this)
        overlayLayout.addView(spacer, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))

        // RTSP Link Card (Cartão Índigo Aizome #1B2A4A)
        urlCard = LinearLayout(this)
        urlCard.orientation = LinearLayout.VERTICAL
        urlCard.setBackgroundColor(Color.parseColor("#EB1B2A4A"))
        urlCard.setPadding(36, 24, 36, 24)
        urlCard.gravity = Gravity.CENTER
        urlCard.visibility = View.GONE

        val urlTitle = TextView(this)
        urlTitle.text = "LINK RTSP PARA CONEXÃO (VLC / NVR)"
        urlTitle.setTextColor(bambuColor)
        urlTitle.textSize = 11f

        urlText = TextView(this)
        urlText.setTextColor(washiColor)
        urlText.textSize = 18f
        urlText.setPadding(0, 10, 0, 10)
        urlText.setOnClickListener { copyUrl() }

        val urlTip = TextView(this)
        urlTip.text = "* Toque para copiar o link. A senha muda a cada transmissão."
        urlTip.setTextColor(secondaryDark)
        urlTip.textSize = 11f

        urlCard.addView(urlTitle)
        urlCard.addView(urlText)
        urlCard.addView(urlTip)

        val cardMargin = LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.WRAP_CONTENT
        )
        cardMargin.setMargins(50, 0, 50, 20)
        overlayLayout.addView(urlCard, cardMargin)

        // Bottom Bar Controls (Menu Escuro SenpAI #131F34)
        val bottomBar = LinearLayout(this)
        bottomBar.orientation = LinearLayout.HORIZONTAL
        bottomBar.setBackgroundColor(Color.parseColor("#E0131F34"))
        bottomBar.setPadding(40, 40, 40, 40)
        bottomBar.gravity = Gravity.CENTER

        // Rotate Button
        val rotateBtn = ImageView(this)
        rotateBtn.setImageResource(android.R.drawable.ic_menu_always_landscape_portrait)
        rotateBtn.setColorFilter(washiColor)
        rotateBtn.setOnClickListener {
            isVertical = !isVertical
            requestedOrientation = if (isVertical) {
                ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
            } else {
                ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
            }
        }
        val btnParams = LinearLayout.LayoutParams(140, 140)
        btnParams.setMargins(40, 0, 40, 0)
        bottomBar.addView(rotateBtn, btnParams)

        // Play/Stop Button
        playButton = ImageView(this)
        playButton.setImageResource(android.R.drawable.ic_media_play)
        playButton.setColorFilter(bambuColor)
        playButton.setOnClickListener {
            toggleStreaming()
        }
        val playParams = LinearLayout.LayoutParams(200, 200)
        playParams.setMargins(50, 0, 50, 0)
        bottomBar.addView(playButton, playParams)

        // Flash Button
        val flashBtn = ImageView(this)
        flashBtn.setImageResource(android.R.drawable.ic_menu_compass)
        flashBtn.setColorFilter(washiColor)
        flashBtn.setOnClickListener {
            try {
                if (isLanternOn) {
                    rtspCamera2.disableLantern()
                    isLanternOn = false
                } else {
                    rtspCamera2.enableLantern()
                    isLanternOn = true
                }
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
        bottomBar.addView(flashBtn, btnParams)

        overlayLayout.addView(bottomBar)

        setContentView(rootLayout)
    }

    private fun toggleStreaming() {
        if (isStreaming) stopStreaming() else startStreaming()
    }

    private fun startStreaming() {
        // Usuário e senha novos a cada transmissão.
        val server = RtspServer(onViewerConnected = {
            runOnUiThread { Toast.makeText(this, "Cliente conectado!", Toast.LENGTH_SHORT).show() }
        })
        try {
            server.start(RTSP_PORT)
        } catch (e: IOException) {
            e.printStackTrace()
            Toast.makeText(this, "Não foi possível abrir a porta $RTSP_PORT", Toast.LENGTH_SHORT).show()
            return
        }
        if (!prepareBaselineVideo()) {
            server.stop()
            Toast.makeText(this, "Erro ao preparar codificador de vídeo", Toast.LENGTH_SHORT).show()
            return
        }

        rtspServer = server
        rtspCamera2.streamClient.setOnlyVideo(true)
        rtspCamera2.streamClient.setAuthorization(server.user, server.password)
        rtspCamera2.startStream("rtsp://127.0.0.1:$RTSP_PORT/live")
        isStreaming = true
        // O IP muda com a rede: lido de novo a cada início.
        urlText.text = server.url(getLocalIpAddress())
        statusText.text = "SERVIDOR RTSP ATIVO"
        statusText.setTextColor(Color.GREEN)
        playButton.setImageResource(android.R.drawable.ic_media_pause)
        urlCard.visibility = View.VISIBLE
    }

    private fun stopStreaming() {
        if (!isStreaming) return
        isStreaming = false
        rtspCamera2.stopStream()
        rtspServer?.stop()
        rtspServer = null
        urlText.text = ""
        statusText.text = "OFFLINE"
        statusText.setTextColor(Color.WHITE)
        playButton.setImageResource(android.R.drawable.ic_media_play)
        urlCard.visibility = View.GONE
    }

    /** H.264 Baseline, que não tem quadros B: o WebRTC do navegador não os aceita (F08-08, M4). */
    private fun prepareBaselineVideo(): Boolean {
        val profile = MediaCodecInfo.CodecProfileLevel.AVCProfileBaseline
        // 3.1 é o nível de 1280x720 a 30 fps. Se o aparelho o recusar, ele escolhe o nível, mas não o perfil.
        return listOf(MediaCodecInfo.CodecProfileLevel.AVCLevel31, -1).any { level ->
            rtspCamera2.prepareVideo(1280, 720, 30, 1200 * 1024, 2, 0, profile, level)
        }
    }

    private fun copyUrl() {
        val clip = ClipData.newPlainText("RTSP Link", urlText.text)
        // A senha vai junto: o Android 13+ esconde a prévia do texto. Nos anteriores, a marca é ignorada.
        clip.description.extras = PersistableBundle().apply {
            putBoolean("android.content.extra.IS_SENSITIVE", true)
        }
        (getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager).setPrimaryClip(clip)
        Toast.makeText(this, "Link RTSP copiado!", Toast.LENGTH_SHORT).show()
    }

    private fun getLocalIpAddress(): String {
        try {
            val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            val ipAddress = wifiManager?.connectionInfo?.ipAddress ?: 0
            if (ipAddress != 0) {
                return Formatter.formatIpAddress(ipAddress)
            }
            val netInterfaces = NetworkInterface.getNetworkInterfaces()
            if (netInterfaces != null) {
                for (networkInterface in Collections.list(netInterfaces)) {
                    for (address in Collections.list(networkInterface.inetAddresses)) {
                        val host = address.hostAddress
                        if (!address.isLoopbackAddress && !host.isNullOrEmpty() && !host.contains(':')) {
                            return host
                        }
                    }
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return "0.0.0.0"
    }

    override fun onDestroy() {
        super.onDestroy()
        stopStreaming()
    }

    // ConnectChecker callbacks
    override fun onConnectionStarted(url: String) {
        runOnUiThread {
            Toast.makeText(this, "Conexão de fluxo RTSP iniciada", Toast.LENGTH_SHORT).show()
        }
    }

    override fun onConnectionSuccess() {
        runOnUiThread {
            Toast.makeText(this, "Servidor RTSP transmitindo!", Toast.LENGTH_SHORT).show()
        }
    }

    override fun onConnectionFailed(reason: String) {
        runOnUiThread {
            if (isStreaming) {
                stopStreaming()
                Toast.makeText(this, "Erro no RTSP: $reason", Toast.LENGTH_SHORT).show()
            }
        }
    }

    override fun onDisconnect() {
        runOnUiThread {
            Toast.makeText(this, "Transmissão encerrada", Toast.LENGTH_SHORT).show()
        }
    }

    override fun onAuthError() {
        onConnectionFailed("autenticação recusada")
    }

    override fun onAuthSuccess() {}
    override fun onNewBitrate(bitrate: Long) {}

    private companion object {
        const val RTSP_PORT = 8554
    }
}

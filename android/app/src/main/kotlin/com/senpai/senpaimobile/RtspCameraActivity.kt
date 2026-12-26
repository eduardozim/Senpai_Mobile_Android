package com.senpai.senpaimobile

import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.pm.ActivityInfo
import android.graphics.Color
import android.media.MediaCodecInfo
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.wifi.WifiManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.text.format.Formatter
import android.view.Gravity
import android.view.OrientationEventListener
import android.view.SurfaceHolder
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.*
import com.pedro.common.ConnectChecker
import com.pedro.encoder.input.video.CameraCallbacks
import com.pedro.encoder.input.video.CameraHelper
import com.pedro.library.rtsp.RtspCamera2
import com.pedro.library.view.OpenGlView
import java.io.IOException
import java.net.NetworkInterface
import java.util.Collections

class RtspCameraActivity : Activity(), ConnectChecker, CameraCallbacks, SurfaceHolder.Callback {

    /** PAUSED: a tela saiu da frente. O servidor segue na porta, sem câmera, até a volta. */
    private enum class State { OFFLINE, LIVE, PAUSED }

    private lateinit var openGlView: OpenGlView
    private lateinit var rtspCamera2: RtspCamera2
    private var state = State.OFFLINE
    private var isVisible = false
    private var isSurfaceReady = false
    private val handler = Handler(Looper.getMainLooper())

    // Posição do celular quando a transmissão começou: vale até parar, inclusive depois das pausas.
    private var streamRotation = 0

    /** Posição física, na mesma escala de [streamRotation]; null com o celular na horizontal, sobre uma mesa. */
    private var physicalRotation: Int? = null
    private val orientationListener by lazy {
        object : OrientationEventListener(this) {
            override fun onOrientationChanged(degrees: Int) {
                physicalRotation = if (degrees == ORIENTATION_UNKNOWN) null else ((degrees + 45) / 90 * 90 + 90) % 360
            }
        }
    }

    private lateinit var statusText: TextView
    private lateinit var playButton: ImageView
    private lateinit var flashBtn: ImageView
    private lateinit var urlCard: LinearLayout
    private lateinit var urlText: TextView
    private lateinit var accountText: TextView
    private lateinit var overlayLayout: LinearLayout

    private var localIp = NO_IP
    private val refreshAddress = Runnable { updateAddress() }

    // Só Wi-Fi, mesmo sem internet: é por ele que o vídeo sai.
    private val networkCallback = object : ConnectivityManager.NetworkCallback() {
        override fun onLinkPropertiesChanged(network: Network, properties: LinkProperties) = networkChanged()
        override fun onLost(network: Network) = networkChanged()
    }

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
        rtspCamera2.setCameraCallbacks(this)
        openGlView.holder.addCallback(this)

        // 2. Overlay UI
        overlayLayout = LinearLayout(this)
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

        val washiColor = WASHI
        val bambuColor = BAMBOO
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
        urlTip.text = "* Sem senha: qualquer pessoa neste Wi-Fi pode ver a câmera. Toque para copiar."
        urlTip.setTextColor(secondaryDark)
        urlTip.textSize = 11f

        accountText = TextView(this)
        accountText.setTextColor(washiColor)
        accountText.textSize = 16f
        accountText.gravity = Gravity.CENTER
        accountText.setPadding(0, 0, 0, 16)

        urlCard.addView(accountText)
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
            rotateScreen()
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
        flashBtn = ImageView(this)
        flashBtn.setImageResource(android.R.drawable.ic_menu_compass)
        flashBtn.setColorFilter(washiColor)
        flashBtn.setOnClickListener {
            try {
                if (rtspCamera2.isLanternEnabled) rtspCamera2.disableLantern() else rtspCamera2.enableLantern()
                updateLantern()
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
        bottomBar.addView(flashBtn, btnParams)

        overlayLayout.addView(bottomBar)

        setContentView(rootLayout)
        requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_FULL_SENSOR
        updateControls()
    }

    private fun toggleStreaming() {
        if (state == State.OFFLINE) startStreaming() else stopStreaming()
    }

    private fun startStreaming() {
        val server = RtspServer(onViewerConnected = {
            runOnUiThread {
                requestKeyFrame()
                Toast.makeText(this, "Cliente conectado!", Toast.LENGTH_SHORT).show()
            }
        })
        try {
            server.start(RTSP_PORT)
        } catch (e: IOException) {
            e.printStackTrace()
            Toast.makeText(this, "Não foi possível abrir a porta $RTSP_PORT", Toast.LENGTH_SHORT).show()
            return
        }
        rtspServer = server
        // Travada enquanto transmite: virar o celular sem querer não pode cortar nem tombar a imagem.
        streamRotation = CameraHelper.getCameraOrientation(this)
        requestedOrientation = orientationOf(streamRotation)
        goLive(server)
    }

    /** Liga a câmera e o codificador no servidor dado: no início e na volta da pausa. */
    private fun goLive(server: RtspServer) {
        if (checkSelfPermission(android.Manifest.permission.CAMERA) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
            return fail("Sem permissão para usar a câmera")
        }
        if (!prepareBaselineVideo()) return fail("Erro ao preparar codificador de vídeo")

        state = State.LIVE
        rtspCamera2.streamClient.setOnlyVideo(true)
        try {
            rtspCamera2.startStream("rtsp://127.0.0.1:$RTSP_PORT/live")
        } catch (e: RuntimeException) {
            e.printStackTrace()
            return fail("Erro ao abrir a câmera")
        }
        // O IP muda com a rede: lido de novo a cada início e a cada volta.
        localIp = getLocalIpAddress()
        showAddress(server)
        updateControls()
        failUnlessPublishing("Erro ao transmitir: a câmera não enviou vídeo", START_TIMEOUT_MS)
    }

    /**
     * Botão de girar: adota a posição em que o celular está. Girar só a tela, com ele parado, tombaria a imagem.
     * Transmitindo, o vídeo recomeça na posição nova, e quem assiste precisa reconectar.
     */
    private fun rotateScreen() {
        val next = physicalRotation ?: if (CameraHelper.isPortrait(this)) 0 else 90
        if (next == CameraHelper.getCameraOrientation(this)) {
            Toast.makeText(this, "Vire o celular e toque aqui de novo", Toast.LENGTH_SHORT).show()
            return
        }
        if (state == State.LIVE) {
            streamRotation = next
            pauseStreaming()
            // Normalmente quem retoma é o surfaceChanged, com a tela já girada.
            handler.postDelayed({ resumeStreaming() }, ROTATE_TIMEOUT_MS)
        }
        requestedOrientation = orientationOf(next)
    }

    private fun orientationOf(rotation: Int) = when (rotation) {
        90 -> ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        270 -> ActivityInfo.SCREEN_ORIENTATION_REVERSE_PORTRAIT
        180 -> ActivityInfo.SCREEN_ORIENTATION_REVERSE_LANDSCAPE
        else -> ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
    }

    /** Sair da tela: solta a câmera e o codificador, e o servidor continua na porta, sem vídeo. */
    private fun pauseStreaming() {
        if (state == State.LIVE) {
            state = State.PAUSED
            handler.removeCallbacksAndMessages(null)
            rtspCamera2.stopStream()
            rtspServer?.disconnectAll()
            announce("pausada")
        }
        closeCamera()
        updateControls()
    }

    /** Só volta com a tela visível e a superfície da prévia pronta, em qualquer ordem que cheguem. */
    private fun resumeStreaming() {
        val server = rtspServer ?: return
        if (state == State.PAUSED && isVisible && isSurfaceReady) goLive(server)
    }

    private fun stopStreaming() {
        if (state == State.OFFLINE && rtspServer == null) return
        state = State.OFFLINE
        handler.removeCallbacksAndMessages(null)
        if (rtspCamera2.isStreaming) rtspCamera2.stopStream()
        rtspServer?.stop()
        rtspServer = null
        closeCamera()
        requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_FULL_SENSOR
        announce("desligada")
        updateControls()
    }

    /** O lado Flutter leva o estado à conta SenpAI. O vídeo não depende disso. */
    private fun announce(cameraState: String) {
        CameraBridge.onCameraChanged?.invoke(cameraState, localIp, RTSP_PORT)
    }

    private fun announceReady() {
        if (state == State.LIVE && rtspServer?.isPublishing == true) announce("pronta")
    }

    // Chega em outra thread, e às vezes antes de o WifiManager ter o IP novo.
    private fun networkChanged() {
        handler.removeCallbacks(refreshAddress)
        handler.postDelayed(refreshAddress, NETWORK_SETTLE_MS)
    }

    /** O Wi-Fi mudou com a câmera ligada: o endereço na tela e o anúncio seguem o IP novo. */
    private fun updateAddress() {
        val server = rtspServer ?: return
        val ip = getLocalIpAddress()
        if (state != State.LIVE || ip == localIp) return
        localIp = ip
        showAddress(server)
        announceReady()
    }

    private fun showAddress(server: RtspServer) {
        urlText.text = if (localIp == NO_IP) "Sem Wi-Fi" else server.url(localIp)
    }

    private fun showAccountStatus(text: String) {
        accountText.text = text
        accountText.visibility = if (text.isEmpty()) View.GONE else View.VISIBLE
    }

    /** O stopStream da RootEncoder deixa a prévia, e com ela a câmera, aberta. */
    private fun closeCamera() {
        if (rtspCamera2.isOnPreview && !rtspCamera2.isStreaming) rtspCamera2.stopPreview()
    }

    private fun fail(message: String) {
        stopStreaming()
        closeCamera()
        updateControls()
        Toast.makeText(this, message, Toast.LENGTH_LONG).show()
    }

    /**
     * Encerra tudo se, passado o prazo, o servidor não estiver recebendo vídeo. Os avisos da RootEncoder não dizem de
     * que conexão vieram: um erro atrasado da conexão encerrada na pausa não pode derrubar a transmissão que voltou.
     */
    private fun failUnlessPublishing(message: String, delayMs: Long) {
        handler.postDelayed({
            if (state == State.LIVE && rtspServer?.isPublishing != true) fail(message)
        }, delayMs)
    }

    /** A imagem só abre num quadro-chave, e eles saem a cada 2 s: pedir um evita essa espera. */
    private fun requestKeyFrame() {
        if (state == State.LIVE) rtspCamera2.requestKeyFrame()
    }

    private fun updateControls() {
        when (state) {
            State.OFFLINE -> {
                statusText.text = "OFFLINE"
                statusText.setTextColor(Color.WHITE)
                urlText.text = ""
            }
            State.LIVE -> {
                statusText.text = "SERVIDOR RTSP ATIVO"
                statusText.setTextColor(Color.GREEN)
            }
            State.PAUSED -> {
                statusText.text = "PAUSADA: VOLTE AO APP"
                statusText.setTextColor(BAMBOO)
            }
        }
        val icon = if (state == State.OFFLINE) android.R.drawable.ic_media_play else android.R.drawable.ic_media_pause
        playButton.setImageResource(icon)
        urlCard.visibility = if (state == State.OFFLINE) View.GONE else View.VISIBLE
        // Desligada, a prévia fica com o último quadro parado: o fundo o cobre.
        overlayLayout.setBackgroundColor(if (state == State.OFFLINE) BACKGROUND else Color.TRANSPARENT)
        updateLantern()
    }

    /** A lanterna apaga quando a câmera fecha: a cor do botão segue o estado real, não o último toque. */
    private fun updateLantern() {
        flashBtn.setColorFilter(if (rtspCamera2.isLanternEnabled) BAMBOO else WASHI)
    }

    override fun onStart() {
        super.onStart()
        isVisible = true
        orientationListener.enable()
        CameraBridge.onAccountStatus = ::showAccountStatus
        showAccountStatus(CameraBridge.accountStatus)
        val wifi = NetworkRequest.Builder().addTransportType(NetworkCapabilities.TRANSPORT_WIFI).build()
        getSystemService(ConnectivityManager::class.java).registerNetworkCallback(wifi, networkCallback)
        resumeStreaming()
    }

    override fun onPause() {
        super.onPause()
        // Fechar a tela encerra o servidor já, sem esperar o onDestroy, que pode demorar.
        if (isFinishing) stopStreaming()
    }

    // onStop, e não onPause: um aviso ou a barra de notificações por cima não corta a imagem.
    override fun onStop() {
        super.onStop()
        isVisible = false
        orientationListener.disable()
        CameraBridge.onAccountStatus = null
        getSystemService(ConnectivityManager::class.java).unregisterNetworkCallback(networkCallback)
        pauseStreaming()
    }

    // Registrado depois do callback da própria OpenGlView, que já parou o OpenGL quando a superfície acaba.
    override fun surfaceCreated(holder: SurfaceHolder) {}

    override fun surfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {
        isSurfaceReady = true
        resumeStreaming()
    }

    override fun surfaceDestroyed(holder: SurfaceHolder) {
        isSurfaceReady = false
        pauseStreaming()
    }

    // CameraCallbacks: chegam em outras threads, e às vezes dentro do próprio startStream.
    override fun onCameraChanged(facing: CameraHelper.Facing) {
        handler.post { updateLantern() }
    }

    override fun onCameraOpened() {}

    override fun onCameraError(error: String) = onCameraLost("Erro ao abrir a câmera")

    override fun onCameraDisconnected() = onCameraLost("A câmera foi usada por outro app")

    // O app que toma a câmera costuma cobrir esta tela: o prazo deixa o onStop virar pausa em vez de erro.
    private fun onCameraLost(message: String) {
        handler.postDelayed({ if (state == State.LIVE) fail(message) }, CAMERA_LOST_DELAY_MS)
    }

    /** H.264 Baseline, que não tem quadros B: o WebRTC do navegador não os aceita (F08-08, M4). */
    private fun prepareBaselineVideo(): Boolean {
        val profile = MediaCodecInfo.CodecProfileLevel.AVCProfileBaseline
        // 3.1 é o nível de 1280x720 a 30 fps. Se o aparelho o recusar, ele escolhe o nível, mas não o perfil.
        return listOf(MediaCodecInfo.CodecProfileLevel.AVCLevel31, -1).any { level ->
            rtspCamera2.prepareVideo(1280, 720, 30, 1200 * 1024, 2, streamRotation, profile, level)
        }
    }

    private fun copyUrl() {
        if (localIp == NO_IP) return
        val clip = ClipData.newPlainText("RTSP Link", urlText.text)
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
                    // O IP da rede móvel não serve: ninguém no Wi-Fi chega a ele.
                    if (LOCAL_INTERFACES.none { networkInterface.name.startsWith(it) }) continue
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
        return NO_IP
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
            requestKeyFrame()
            announceReady()
            Toast.makeText(this, "Servidor RTSP transmitindo!", Toast.LENGTH_SHORT).show()
        }
    }

    override fun onConnectionFailed(reason: String) {
        handler.post { failUnlessPublishing("Erro no RTSP: $reason", CONNECTION_GRACE_MS) }
    }

    override fun onDisconnect() {
        runOnUiThread {
            if (state == State.OFFLINE) Toast.makeText(this, "Transmissão encerrada", Toast.LENGTH_SHORT).show()
        }
    }

    override fun onAuthError() {
        onConnectionFailed("autenticação recusada")
    }

    override fun onAuthSuccess() {}
    override fun onNewBitrate(bitrate: Long) {}

    private companion object {
        const val RTSP_PORT = 8554
        const val START_TIMEOUT_MS = 8_000L
        const val CONNECTION_GRACE_MS = 3_000L
        const val CAMERA_LOST_DELAY_MS = 1_500L
        const val NETWORK_SETTLE_MS = 500L
        const val ROTATE_TIMEOUT_MS = 1_500L
        const val NO_IP = "0.0.0.0"

        // Wi-Fi, ponto de acesso do próprio celular e cabo de rede.
        val LOCAL_INTERFACES = listOf("wlan", "swlan", "ap", "softap", "eth")
        val BACKGROUND = Color.parseColor("#101827")
        val WASHI = Color.parseColor("#F4F0E8")
        val BAMBOO = Color.parseColor("#C8A97E")
    }
}

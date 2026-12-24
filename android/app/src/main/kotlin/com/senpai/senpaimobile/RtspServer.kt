package com.senpai.senpaimobile

import java.io.BufferedInputStream
import java.io.EOFException
import java.io.IOException
import java.io.InputStream
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.concurrent.ConcurrentHashMap
import kotlin.concurrent.thread

/**
 * Servidor RTSP da SenpAI Camera (F08-08): recebe o vídeo do codificador do próprio aparelho (ANNOUNCE/RECORD) e o
 * repassa a quem assiste (DESCRIBE/PLAY), só por TCP. Todos se autenticam por Digest, inclusive o codificador.
 *
 * Uma instância vale por uma transmissão: usuário e senha nascem com ela, e [stop] fecha todos os sockets.
 * Sem dependência do Android, para ser testado na JVM.
 */
class RtspServer(
    val user: String = randomAlphanumeric(8),
    val password: String = randomAlphanumeric(20),
    private val isOwnDevice: (InetAddress) -> Boolean = { it.isLoopbackAddress },
    private val onViewerConnected: () -> Unit = {},
) {
    private val lock = Any()
    private val connections: MutableSet<Connection> = ConcurrentHashMap.newKeySet()

    @Volatile private var running = false
    @Volatile private var serverSocket: ServerSocket? = null

    // Protegidos por lock: o codificador atual e o SDP que ele anunciou.
    private var publisher: Connection? = null
    private var sdp: String? = null

    val port: Int get() = serverSocket?.localPort ?: -1

    fun url(ip: String) = "rtsp://$user:$password@$ip:$port/live"

    /** Abre a porta antes de voltar: quem chama já pode conectar o codificador. Lança IOException se estiver ocupada. */
    fun start(port: Int) {
        val listener = ServerSocket()
        try {
            listener.reuseAddress = true
            listener.bind(InetSocketAddress(port))
        } catch (e: IOException) {
            listener.close()
            throw e
        }
        serverSocket = listener
        running = true
        thread(name = "rtsp-accept", isDaemon = true) {
            while (running) {
                val socket = try { listener.accept() } catch (_: IOException) { break }
                accept(socket)
            }
        }
    }

    fun stop() {
        val open = synchronized(lock) {
            running = false
            publisher = null
            sdp = null
            connections.toList()
        }
        try { serverSocket?.close() } catch (_: IOException) {}
        open.forEach { it.close() }
    }

    private fun accept(socket: Socket) {
        val connection = Connection(socket)
        val accepted = synchronized(lock) {
            (running && connections.size < MAX_CONNECTIONS).also { if (it) connections.add(connection) }
        }
        if (accepted) thread(name = "rtsp-client", isDaemon = true) { connection.run() } else connection.close()
    }

    private inner class Connection(private val socket: Socket) {
        private val writeLock = Any()
        private val nonce = randomHex(16)
        private val session = randomHex(8)
        private var channels: Channels? = null
        private var recording = false
        @Volatile private var playing = false

        fun run() {
            try {
                socket.tcpNoDelay = true
                socket.soTimeout = UNAUTHENTICATED_TIMEOUT_MS
                val input = BufferedInputStream(socket.getInputStream(), 64 * 1024)
                while (running) {
                    val first = input.read()
                    when {
                        first == -1 -> break
                        first == '$'.code -> readFrame(input)
                        first == '\r'.code || first == '\n'.code -> continue
                        else -> if (!handle(readRequest(input, first))) break
                    }
                }
            } catch (_: IOException) {
                // Conexão encerrada, parada ou pedido inválido: só esta conexão termina.
            } finally {
                close()
                release()
            }
        }

        fun close() {
            playing = false
            try { socket.close() } catch (_: IOException) {}
        }

        private fun release() {
            val viewers = synchronized(lock) {
                connections.remove(this)
                if (publisher !== this) return
                publisher = null
                sdp = null
                connections.filter { it.playing }
            }
            // Sem codificador não há mais vídeo: quem assiste reconecta e recebe 503 até o próximo ANNOUNCE.
            viewers.forEach { it.close() }
        }

        private fun readFrame(input: InputStream) {
            val channel = input.readByteOrThrow()
            val payload = input.readFully((input.readByteOrThrow() shl 8) or input.readByteOrThrow())
            // Só o codificador transmite. O RTCP de quem assiste é lido e ignorado.
            if (!recording) return
            val source = channels ?: return
            for (viewer in connections) {
                if (!viewer.playing) continue
                val target = viewer.channels ?: continue
                when (channel) {
                    source.rtp -> viewer.sendFrame(target.rtp, payload)
                    source.rtcp -> viewer.sendFrame(target.rtcp, payload)
                }
            }
        }

        private fun sendFrame(channel: Int, payload: ByteArray) {
            val frame = ByteArray(4 + payload.size)
            frame[0] = '$'.code.toByte()
            frame[1] = channel.toByte()
            frame[2] = (payload.size shr 8).toByte()
            frame[3] = payload.size.toByte()
            payload.copyInto(frame, 4)
            try { write(frame) } catch (_: IOException) { close() }
        }

        // Quadros e respostas saem de threads diferentes pelo mesmo socket: a trava impede que se misturem.
        private fun write(bytes: ByteArray) = synchronized(writeLock) {
            socket.getOutputStream().write(bytes)
        }

        private fun reply(request: RtspRequest, status: String, vararg headers: String, body: String = "") {
            val bytes = body.toByteArray()
            val text = StringBuilder("RTSP/1.0 $status\r\nCSeq: ${request.header("CSeq") ?: "0"}\r\n")
            headers.forEach { text.append(it).append("\r\n") }
            if (bytes.isNotEmpty()) text.append("Content-Length: ${bytes.size}\r\n")
            write(text.append("\r\n").toString().toByteArray() + bytes)
        }

        /** Devolve false quando a conexão deve terminar. */
        private fun handle(request: RtspRequest): Boolean {
            if (request.method == "OPTIONS") {
                reply(request, "200 OK", "Public: $METHODS")
                return true
            }
            // A RootEncoder calcula o Digest no ANNOUNCE e o repete no SETUP e no RECORD, onde ele já não confere.
            // Por isso o codificador é autenticado no ANNOUNCE, e a conexão dele segue valendo.
            val isPublisher = synchronized(lock) { publisher === this }
            if ((!isPublisher || request.method == "ANNOUNCE") &&
                !DigestAuth.isValid(request.header("Authorization"), request.method, user, password, nonce)
            ) {
                reply(request, "401 Unauthorized", "WWW-Authenticate: ${DigestAuth.challenge(nonce)}")
                return true
            }
            socket.soTimeout = 0

            when (request.method) {
                "ANNOUNCE" -> announce(request)
                "RECORD" -> when {
                    !isPublisher -> reply(request, "403 Forbidden")
                    channels == null -> reply(request, NOT_VALID_IN_STATE)
                    else -> {
                        recording = true
                        reply(request, "200 OK", "Session: $session")
                    }
                }
                "DESCRIBE" -> {
                    val current = synchronized(lock) { sdp }
                    if (current == null) {
                        reply(request, NO_VIDEO_YET, "Retry-After: 1")
                    } else {
                        reply(
                            request, "200 OK",
                            "Content-Base: ${request.uri.trimEnd('/')}/",
                            "Content-Type: application/sdp",
                            body = current,
                        )
                    }
                }
                "SETUP" -> setup(request)
                "PLAY" -> when {
                    isPublisher || channels == null -> reply(request, NOT_VALID_IN_STATE)
                    synchronized(lock) { sdp } == null -> reply(request, NO_VIDEO_YET, "Retry-After: 1")
                    else -> {
                        reply(request, "200 OK", "Session: $session", "Range: npt=0.000-")
                        if (!playing) {
                            playing = true
                            onViewerConnected()
                        }
                    }
                }
                "PAUSE" -> {
                    playing = false
                    reply(request, "200 OK", "Session: $session")
                }
                "GET_PARAMETER" -> reply(request, "200 OK", "Session: $session")
                "TEARDOWN" -> {
                    playing = false
                    reply(request, "200 OK", "Session: $session")
                    return false
                }
                else -> reply(request, "501 Not Implemented", "Public: $METHODS")
            }
            return true
        }

        private fun announce(request: RtspRequest) {
            if (!isOwnDevice(socket.inetAddress)) return reply(request, "403 Forbidden")
            val video = videoSdp(request.body) ?: return reply(request, "400 Bad Request")
            val accepted = synchronized(lock) {
                (running && (publisher == null || publisher === this)).also {
                    if (it) {
                        publisher = this
                        sdp = video
                    }
                }
            }
            reply(request, if (accepted) "200 OK" else "403 Forbidden")
        }

        private fun setup(request: RtspRequest) {
            val chosen = Channels.fromTransport(request.header("Transport"))
                ?: return reply(request, "461 Unsupported Transport")
            // Trocar os canais com o vídeo correndo misturaria os fluxos.
            if (playing || recording) return reply(request, NOT_VALID_IN_STATE)
            channels = chosen
            reply(
                request, "200 OK",
                "Transport: RTP/AVP/TCP;unicast;interleaved=${chosen.rtp}-${chosen.rtcp}",
                "Session: $session",
            )
        }
    }

    companion object {
        private const val MAX_CONNECTIONS = 16
        private const val UNAUTHENTICATED_TIMEOUT_MS = 10_000
        private const val NOT_VALID_IN_STATE = "455 Method Not Valid in This State"
        private const val NO_VIDEO_YET = "503 Service Unavailable"
        private const val METHODS =
            "OPTIONS, DESCRIBE, SETUP, PLAY, PAUSE, GET_PARAMETER, TEARDOWN, ANNOUNCE, RECORD"
        private const val ALPHANUMERIC = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
        private val random = SecureRandom()

        /** Só letras e números: entra na URL sem precisar de escape. */
        fun randomAlphanumeric(length: Int) =
            String(CharArray(length) { ALPHANUMERIC[random.nextInt(ALPHANUMERIC.length)] })

        private fun randomHex(bytes: Int) = ByteArray(bytes).also(random::nextBytes).toHex()

        /** SDP para quem assiste: só a faixa de vídeo do ANNOUNCE, com os parâmetros reais (SPS/PPS). */
        internal fun videoSdp(announced: String): String? {
            val video = announced.lines()
                .dropWhile { !it.startsWith("m=video") }
                .withIndex()
                .takeWhile { (index, line) -> index == 0 || !line.startsWith("m=") }
                .map { it.value }
            if (video.none { it.startsWith("a=rtpmap:") }) return null
            val kept = video.filter { it.startsWith("m=") || it.startsWith("a=rtpmap:") || it.startsWith("a=fmtp:") }
            return (listOf(
                "v=0", "o=- 0 0 IN IP4 127.0.0.1", "s=SenpAI Camera", "c=IN IP4 0.0.0.0", "t=0 0",
            ) + kept + "a=control:trackID=0").joinToString("\r\n", postfix = "\r\n")
        }
    }
}

/** Canais do RTP e do RTCP dentro da conexão TCP, como pedidos no SETUP. */
internal data class Channels(val rtp: Int, val rtcp: Int) {
    companion object {
        private val interleaved = Regex("""interleaved=(\d{1,3})(?:-(\d{1,3}))?""", RegexOption.IGNORE_CASE)

        /** null quando o cliente não oferece TCP (UDP não é atendido) ou os canais são inválidos. */
        fun fromTransport(transport: String?): Channels? {
            val tcp = transport?.split(',')?.map { it.trim() }
                ?.firstOrNull { it.startsWith("RTP/AVP/TCP", ignoreCase = true) } ?: return null
            val match = interleaved.find(tcp) ?: return Channels(0, 1)
            val rtp = match.groupValues[1].toInt()
            val rtcp = match.groupValues[2].ifEmpty { "${rtp + 1}" }.toInt()
            return if (rtp > 255 || rtcp > 255 || rtp == rtcp) null else Channels(rtp, rtcp)
        }
    }
}

internal class RtspRequest(
    val method: String,
    val uri: String,
    private val headers: Map<String, String>,
    val body: String,
) {
    fun header(name: String) = headers[name.lowercase()]
}

/** Digest MD5 sem qop (RFC 2069), a forma que a RootEncoder, o VLC e o MediaMTX entendem. */
internal object DigestAuth {
    private const val REALM = "SenpAI Camera"
    private val parameter = Regex("""(\w+)\s*=\s*(?:"([^"]*)"|([^\s,]+))""")

    // A RootEncoder só reconhece realm e nonce nesta ordem, separados por vírgula e espaço.
    fun challenge(nonce: String) = "Digest realm=\"$REALM\", nonce=\"$nonce\""

    fun response(method: String, uri: String, user: String, password: String, nonce: String) =
        md5("${md5("$user:$REALM:$password")}:$nonce:${md5("$method:$uri")}")

    /** A uri vem do cabeçalho: há clientes que assinam o SETUP com o endereço base, e o servidor só tem um vídeo. */
    fun isValid(header: String?, method: String, user: String, password: String, nonce: String): Boolean {
        if (header == null || !header.startsWith("Digest ", ignoreCase = true)) return false
        val sent = parameter.findAll(header.substring(7))
            .associate { it.groupValues[1].lowercase() to it.groupValues[2].ifEmpty { it.groupValues[3] } }
        if (sent["username"] != user || sent["nonce"] != nonce) return false
        val expected = response(method, sent["uri"] ?: return false, user, password, nonce)
        return MessageDigest.isEqual(expected.toByteArray(), sent["response"].orEmpty().lowercase().toByteArray())
    }

    private fun md5(text: String) = MessageDigest.getInstance("MD5").digest(text.toByteArray()).toHex()
}

private const val MAX_HEADER_BYTES = 16 * 1024
private const val MAX_BODY_BYTES = 64 * 1024

private fun ByteArray.toHex() = joinToString("") { "%02x".format(it) }

private fun InputStream.readByteOrThrow(): Int = read().also { if (it == -1) throw EOFException() }

private fun InputStream.readFully(length: Int): ByteArray {
    val bytes = ByteArray(length)
    var count = 0
    while (count < length) {
        val read = read(bytes, count, length - count)
        if (read == -1) throw EOFException()
        count += read
    }
    return bytes
}

private fun readRequest(input: InputStream, first: Int): RtspRequest {
    val head = StringBuilder().append(first.toChar())
    while (!head.endsWith("\r\n\r\n")) {
        if (head.length >= MAX_HEADER_BYTES) throw IOException("Cabeçalho RTSP grande demais")
        head.append(input.readByteOrThrow().toChar())
    }
    val lines = head.trimEnd().split("\r\n")
    val start = lines[0].split(' ')
    if (start.size != 3 || !start[2].startsWith("RTSP/1.")) throw IOException("Pedido RTSP inválido")
    val headers = lines.drop(1).filter { ':' in it }
        .associate { it.substringBefore(':').trim().lowercase() to it.substringAfter(':').trim() }
    val length = headers["content-length"]?.let { it.toIntOrNull() ?: -1 } ?: 0
    if (length !in 0..MAX_BODY_BYTES) throw IOException("Corpo RTSP inválido")
    return RtspRequest(start[0], start[1], headers, String(input.readFully(length)))
}

package com.senpai.senpaimobile

import java.io.DataInputStream
import java.net.InetAddress
import java.net.Socket
import java.net.SocketException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class RtspServerTest {
    private val servers = mutableListOf<RtspServer>()
    private val clients = mutableListOf<Client>()

    @After
    fun closeAll() {
        clients.forEach { it.socket.close() }
        servers.forEach { it.stop() }
    }

    private fun server(ownDevice: (InetAddress) -> Boolean = { true }, onViewer: () -> Unit = {}) =
        RtspServer(isOwnDevice = ownDevice, onViewerConnected = onViewer).also { it.start(0); servers += it }

    private fun client(server: RtspServer) = Client(server).also { clients += it }

    private class Response(val status: Int, val head: String, val body: String) {
        fun header(name: String) =
            head.lines().firstOrNull { it.startsWith("$name:", true) }?.substringAfter(':')?.trim()
    }

    private class Client(val server: RtspServer) {
        val socket = Socket("127.0.0.1", server.port).apply { soTimeout = 5_000 }
        val input = DataInputStream(socket.getInputStream().buffered())
        val uri = "rtsp://127.0.0.1:${server.port}/live"
        var nonce = ""
        private var cseq = 0

        fun send(method: String, headers: List<String> = emptyList(), body: String = "", password: String? = server.password) {
            val lines = mutableListOf("$method $uri RTSP/1.0", "CSeq: ${++cseq}")
            if (password != null && nonce.isNotEmpty()) {
                val response = DigestAuth.response(method, uri, server.user, password, nonce)
                lines += "Authorization: Digest username=\"${server.user}\", realm=\"SenpAI Camera\", " +
                    "nonce=\"$nonce\", uri=\"$uri\", response=\"$response\""
            }
            lines += headers
            if (body.isNotEmpty()) lines += "Content-Length: ${body.toByteArray().size}"
            socket.getOutputStream().write((lines.joinToString("\r\n") + "\r\n\r\n" + body).toByteArray())
        }

        fun read(): Response {
            val head = StringBuilder()
            while (!head.endsWith("\r\n\r\n")) head.append(input.readUnsignedByte().toChar())
            val length = Regex("Content-Length: (\\d+)").find(head)?.groupValues?.get(1)?.toInt() ?: 0
            val body = ByteArray(length).also { input.readFully(it) }
            assertTrue("CSeq da resposta", head.contains("CSeq: $cseq\r\n"))
            return Response(head.substring(9, 12).toInt(), head.toString(), String(body))
        }

        fun ask(method: String, vararg headers: String, body: String = "", password: String? = server.password): Response {
            send(method, headers.toList(), body, password)
            return read()
        }

        fun login(): Client {
            val challenge = ask("DESCRIBE", password = null)
            assertEquals(401, challenge.status)
            nonce = Regex("nonce=\"(\\w+)\"").find(challenge.head)!!.groupValues[1]
            return this
        }

        fun frame(channel: Int, payload: ByteArray) {
            val header = byteArrayOf(0x24, channel.toByte(), (payload.size shr 8).toByte(), payload.size.toByte())
            socket.getOutputStream().write(header + payload)
        }

        fun readFrame(): Pair<Int, ByteArray> {
            assertEquals(0x24, input.readUnsignedByte())
            val channel = input.readUnsignedByte()
            return channel to ByteArray(input.readUnsignedShort()).also { input.readFully(it) }
        }

        fun isClosed() = try { input.read() == -1 } catch (_: SocketException) { true }
    }

    /** Como a RootEncoder: vídeo nos canais 2-3, e o Digest do ANNOUNCE não vale para os outros comandos. */
    private fun publisher(server: RtspServer): Client = client(server).login().apply {
        assertEquals(200, ask("ANNOUNCE", body = ANNOUNCED).status)
        assertEquals(200, ask("SETUP", "Transport: RTP/AVP/TCP;unicast;interleaved=2-3;mode=record", password = "x").status)
        assertEquals(200, ask("RECORD", password = "x").status)
    }

    private fun viewer(server: RtspServer, channels: String = "0-1"): Client = client(server).login().apply {
        assertEquals(200, ask("DESCRIBE").status)
        assertEquals(200, ask("SETUP", "Transport: RTP/AVP/TCP;unicast;interleaved=$channels").status)
        assertEquals(200, ask("PLAY").status)
    }

    @Test
    fun `credenciais sao alfanumericas e mudam a cada transmissao`() {
        val a = RtspServer()
        val b = RtspServer()
        for (value in listOf(a.user, a.password)) assertTrue(value.matches(Regex("[A-Za-z0-9]{8,}")))
        assertNotEquals(a.user, b.user)
        assertNotEquals(a.password, b.password)
    }

    @Test
    fun `url leva usuario, senha, ip e porta`() {
        val server = server()
        assertEquals("rtsp://${server.user}:${server.password}@10.0.0.7:${server.port}/live", server.url("10.0.0.7"))
    }

    @Test
    fun `sem Digest valido todos recebem 401, menos no OPTIONS`() {
        val client = client(server())
        assertEquals(200, client.ask("OPTIONS").status)
        for (method in listOf("DESCRIBE", "SETUP", "PLAY", "ANNOUNCE", "RECORD", "GET_PARAMETER", "TEARDOWN")) {
            assertEquals(method, 401, client.ask(method, password = null).status)
        }
        client.login()
        assertEquals(401, client.ask("DESCRIBE", password = "errada").status)
        assertEquals(503, client.ask("DESCRIBE").status)
    }

    @Test
    fun `nonce de outra conexao nao vale`() {
        val server = server()
        val first = client(server).login()
        val second = client(server).login()
        second.nonce = first.nonce
        assertEquals(401, second.ask("DESCRIBE").status)
    }

    @Test
    fun `desafio segue o formato que a RootEncoder reconhece`() {
        val challenge = client(server()).ask("DESCRIBE", password = null).header("WWW-Authenticate")!!
        assertTrue(Regex("realm=\"(.+)\",\\s+nonce=\"(\\w+)\"").containsMatchIn(challenge))
    }

    @Test
    fun `ANNOUNCE e RECORD so do proprio aparelho`() {
        val server = server(ownDevice = { false })
        val client = client(server).login()
        assertEquals(403, client.ask("ANNOUNCE", body = ANNOUNCED).status)
        client.ask("SETUP", "Transport: RTP/AVP/TCP;unicast;interleaved=0-1")
        assertEquals(403, client.ask("RECORD").status)
        assertEquals(503, client.ask("DESCRIBE").status)
    }

    @Test
    fun `por padrao so o loopback publica`() {
        assertEquals(200, client(RtspServer().also { it.start(0); servers += it }).login().ask("ANNOUNCE", body = ANNOUNCED).status)
    }

    @Test
    fun `segundo codificador e recusado`() {
        val server = server()
        publisher(server)
        assertEquals(403, client(server).login().ask("ANNOUNCE", body = ANNOUNCED).status)
    }

    @Test
    fun `DESCRIBE responde 503 ate o ANNOUNCE e depois so o video`() {
        val server = server()
        val viewer = client(server).login()
        assertEquals(503, viewer.ask("DESCRIBE").status)
        publisher(server)
        val answer = viewer.ask("DESCRIBE")
        assertEquals(200, answer.status)
        assertEquals("application/sdp", answer.header("Content-Type"))
        assertEquals("${viewer.uri}/", answer.header("Content-Base"))
        assertTrue(answer.body.contains("a=rtpmap:96 H264/90000\r\n"))
        assertTrue(answer.body.contains("sprop-parameter-sets=Z0LAHg==,aM4G4g=="))
        assertFalse(answer.body.contains("rtrmap"))
        assertFalse(answer.body.contains("audio"))
        assertFalse(answer.body.contains("MPEG4"))
    }

    @Test
    fun `ANNOUNCE sem video e recusado`() {
        assertNull(RtspServer.videoSdp("v=0\r\nm=audio 0 RTP/AVP 97\r\na=rtpmap:97 MPEG4-GENERIC/32000/2\r\n"))
        assertEquals(400, client(server()).login().ask("ANNOUNCE", body = "v=0\r\n").status)
    }

    @Test
    fun `transporte UDP recebe 461 e TCP usa os canais pedidos`() {
        val server = server()
        publisher(server)
        val client = client(server).login()
        assertEquals(461, client.ask("SETUP", "Transport: RTP/AVP;unicast;client_port=5000-5001").status)
        assertEquals(461, client.ask("SETUP").status)
        val answer = client.ask("SETUP", "Transport: RTP/AVP/TCP;unicast;interleaved=6-7")
        assertEquals("RTP/AVP/TCP;unicast;interleaved=6-7", answer.header("Transport"))
        assertEquals(Channels(4, 5), Channels.fromTransport("RTP/AVP;client_port=1-2,RTP/AVP/TCP;interleaved=4-5"))
        assertEquals(Channels(0, 1), Channels.fromTransport("RTP/AVP/TCP;unicast"))
        assertNull(Channels.fromTransport("RTP/AVP/TCP;interleaved=300-301"))
    }

    @Test
    fun `quadros chegam a cada espectador nos canais do SETUP dele`() {
        val server = server()
        val publisher = publisher(server)
        val first = viewer(server, "0-1")
        val second = viewer(server, "8-9")
        publisher.frame(2, byteArrayOf(1, 2, 3))
        publisher.frame(3, byteArrayOf(4))
        for ((viewer, rtp) in listOf(first to 0, second to 8)) {
            val (channel, payload) = viewer.readFrame()
            assertEquals(rtp, channel)
            assertArrayEquals(byteArrayOf(1, 2, 3), payload)
            assertEquals(rtp + 1, viewer.readFrame().first)
        }
    }

    @Test
    fun `quadros e RTCP de espectador sao ignorados`() {
        val server = server()
        val publisher = publisher(server)
        val watching = viewer(server)
        val intruder = viewer(server)
        intruder.frame(0, byteArrayOf(9, 9))
        intruder.frame(1, byteArrayOf(9, 9))
        intruder.frame(2, byteArrayOf(9, 9))
        assertEquals(200, intruder.ask("GET_PARAMETER").status)
        publisher.frame(2, byteArrayOf(7))
        assertArrayEquals(byteArrayOf(7), watching.readFrame().second)
    }

    @Test
    fun `respostas nao se misturam com os quadros`() {
        val server = server()
        val publisher = publisher(server)
        val viewer = viewer(server)
        val total = 2_000
        val payload = ByteArray(1_400) { 0x55 }
        val sender = thread { repeat(total) { publisher.frame(2, payload) } }
        val asker = thread { repeat(200) { viewer.send("GET_PARAMETER") } }
        var frames = 0
        var answers = 0
        while (frames < total || answers < 200) {
            when (val first = viewer.input.readUnsignedByte()) {
                0x24 -> {
                    assertEquals(0, viewer.input.readUnsignedByte())
                    val data = ByteArray(viewer.input.readUnsignedShort()).also { viewer.input.readFully(it) }
                    assertArrayEquals(payload, data)
                    frames++
                }
                else -> {
                    val head = StringBuilder().append(first.toChar())
                    while (!head.endsWith("\r\n\r\n")) head.append(viewer.input.readUnsignedByte().toChar())
                    assertTrue(head.toString(), head.startsWith("RTSP/1.0 200 OK\r\nCSeq: "))
                    answers++
                }
            }
        }
        sender.join()
        asker.join()
    }

    @Test
    fun `parar fecha todos os sockets e libera a porta`() {
        val server = server()
        val idle = client(server)
        idle.ask("OPTIONS")
        val open = listOf(idle, publisher(server), viewer(server))
        val port = server.port
        server.stop()
        for (client in open) assertTrue(client.isClosed())
        RtspServer().also { it.start(port); servers += it }
    }

    @Test
    fun `fim do codificador desconecta quem assiste e volta ao 503`() {
        val server = server()
        val publisher = publisher(server)
        val viewer = viewer(server)
        publisher.ask("TEARDOWN", password = "x")
        assertTrue(viewer.isClosed())
        assertEquals(503, client(server).login().ask("DESCRIBE").status)
    }

    @Test
    fun `avisa uma vez por espectador`() {
        val calls = java.util.concurrent.atomic.AtomicInteger()
        val connected = CountDownLatch(1)
        val server = server(onViewer = { calls.incrementAndGet(); connected.countDown() })
        publisher(server)
        val viewer = viewer(server)
        viewer.ask("PLAY")
        viewer.ask("GET_PARAMETER")
        assertTrue(connected.await(5, TimeUnit.SECONDS))
        assertEquals(1, calls.get())
    }

    private companion object {
        // Formato do ANNOUNCE da RootEncoder 2.4.3, com uma faixa de áudio que o servidor deve descartar.
        const val ANNOUNCED = "v=0\r\no=- 1 1 IN IP4 127.0.0.1\r\ns=Unnamed\r\ni=N/A\r\nc=IN IP4 127.0.0.1\r\nt=0 0\r\n" +
            "a=recvonly\r\nm=video 0 RTP/AVP 96\r\na=rtpmap:96 H264/90000\r\n" +
            "a=fmtp:96 packetization-mode=1; sprop-parameter-sets=Z0LAHg==,aM4G4g==\r\na=control:streamid=1\r\n" +
            "m=audio 0 RTP/AVP 97\r\na=rtpmap:97 MPEG4-GENERIC/32000/2\r\na=control:streamid=0\r\n"
    }
}

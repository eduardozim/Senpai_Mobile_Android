package com.senpai.senpaimobile

import android.content.Context
import java.io.File
import java.util.UUID

/**
 * Liga a [RtspCameraActivity] à [MainActivity], que tem o canal com o Flutter: é lá que ficam a sessão e o anúncio da
 * câmera na conta. As duas telas vivem no mesmo processo. Usar só na thread principal.
 */
object CameraBridge {
    /** Recebe o estado ("pronta", "pausada" ou "desligada"), o IP e a porta. */
    var onCameraChanged: ((state: String, ip: String, port: Int) -> Unit)? = null

    var onAccountStatus: ((String) -> Unit)? = null

    /** Situação do celular na conta, para a tela da câmera mostrar. */
    var accountStatus = ""
        set(value) {
            field = value
            onAccountStatus?.invoke(value)
        }

    /**
     * UUID sorteado na instalação. Fica fora do backup do Android: restaurado em outro celular, os dois apareceriam na
     * conta como a mesma câmera.
     */
    fun cameraId(context: Context): String {
        val file = File(context.noBackupFilesDir, "camera_id")
        val saved = if (file.exists()) file.readText() else ""
        return try {
            UUID.fromString(saved).toString()
        } catch (_: IllegalArgumentException) {
            UUID.randomUUID().toString().also { file.writeText(it) }
        }
    }
}

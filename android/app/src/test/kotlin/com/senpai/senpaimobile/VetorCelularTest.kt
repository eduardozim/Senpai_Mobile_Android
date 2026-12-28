package com.senpai.senpaimobile

import java.io.File
import java.security.KeyFactory
import java.security.Signature
import java.security.spec.X509EncodedKeySpec
import java.util.Base64
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Vetor fixo da A6, o mesmo do Senpai-MS: formato da chave, dos textos e da assinatura. */
class VetorCelularTest {
    private val vetor = generateSequence(File("").absoluteFile) { it.parentFile }
        .map { File(it, "test/apoio/vetor_celular.json") }.first { it.exists() }.readText()

    private fun campo(nome: String) =
        Regex("\"$nome\": \"([^\"]*)\"").find(vetor)!!.groupValues[1].replace("\\n", "\n")

    private fun confere(texto: String, assinatura: String): Boolean {
        val der = Base64.getDecoder().decode(campo("chave_publica"))
        assertEquals(91, der.size)
        return Signature.getInstance("SHA256withECDSA").run {
            initVerify(KeyFactory.getInstance("EC").generatePublic(X509EncodedKeySpec(der)))
            update(texto.toByteArray())
            verify(Base64.getDecoder().decode(assinatura))
        }
    }

    @Test
    fun assinaturasConferem() {
        assertTrue(confere(campo("texto_entrar"), campo("assinatura_entrar")))
        assertTrue(confere(campo("texto_registrar"), campo("assinatura_registrar")))
    }

    @Test
    fun assinaturaDeRegistroNaoServeParaEntrar() =
        assertFalse(confere(campo("texto_entrar"), campo("assinatura_registrar")))
}

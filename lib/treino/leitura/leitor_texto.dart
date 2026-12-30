import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'leitor_ficha.dart';

/// Extrai o texto de uma foto. Separado para os testes usarem um falso.
abstract interface class LeitorTexto {
  Future<List<TrechoTexto>> lerImagem(String caminho);
}

/// Reconhecimento de texto do Google ML Kit, no aparelho: sem internet e
/// sem a foto sair do celular (R8-A, D-008).
class LeitorTextoMlKit implements LeitorTexto {
  const LeitorTextoMlKit();

  @override
  Future<List<TrechoTexto>> lerImagem(String caminho) async {
    final reconhecedor = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final resultado = await reconhecedor.processImage(InputImage.fromFilePath(caminho));
      return trechosDaFoto([
        for (final bloco in resultado.blocks)
          for (final linha in bloco.lines)
            TextoOcr(
              linha.text,
              linha.cornerPoints,
              confianca: linha.confidence,
              palavras: [
                for (final p in linha.elements) TextoOcr(p.text, p.cornerPoints, confianca: p.confidence),
              ],
            ),
      ]);
    } finally {
      await reconhecedor.close();
    }
  }
}

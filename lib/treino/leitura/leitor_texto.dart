import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'leitor_ficha.dart';

/// Extrai o texto de uma foto. Separado para os testes usarem um falso.
abstract interface class LeitorTexto {
  Future<List<LinhaTexto>> lerImagem(String caminho);
}

/// Reconhecimento de texto do Google ML Kit, no aparelho: sem internet e
/// sem a foto sair do celular (R8-A, D-008).
class LeitorTextoMlKit implements LeitorTexto {
  const LeitorTextoMlKit();

  @override
  Future<List<LinhaTexto>> lerImagem(String caminho) async {
    final reconhecedor = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final resultado = await reconhecedor.processImage(InputImage.fromFilePath(caminho));
      return montarLinhas([
        for (final bloco in resultado.blocks)
          for (final linha in bloco.lines)
            TrechoTexto(
              linha.text,
              esquerda: linha.boundingBox.left,
              topo: linha.boundingBox.top,
              base: linha.boundingBox.bottom,
              confianca: linha.confidence,
            ),
      ]);
    } finally {
      await reconhecedor.close();
    }
  }
}

import 'package:crypto/crypto.dart';
import 'dart:convert';

import 'package:senpaimobile/senpai/anuncio_camera.dart';
import 'package:senpaimobile/senpai/chave_celular.dart';

/// Chave na memória: a "assinatura" é um resumo que o servidor falso refaz.
class ChaveFalsa implements ChaveCelular {
  bool temDigital = true;
  String? publica;
  FalhaChave? falha;
  int _n = 0;

  /// O que acontece enquanto a pessoa encosta o dedo.
  Future<void> Function()? durante;
  final assinados = <String>[];

  static String assinatura(String publica, String texto) =>
      base64Encode(sha256.convert(utf8.encode('$publica|$texto')).bytes);

  @override
  Future<bool> disponivel() async => temDigital;

  @override
  Future<String> criar() async => publica = 'chave-${++_n}';

  @override
  Future<String> assinar(String texto, {required String titulo}) async {
    if (publica == null) throw const ErroChave(FalhaChave.invalida);
    if (falha != null) throw ErroChave(falha!);
    await durante?.call();
    assinados.add(texto);
    return assinatura(publica!, texto);
  }

  @override
  Future<void> apagar() async => publica = null;
}

class AparelhoFalso implements AparelhoCamera {
  const AparelhoFalso();
  @override
  Future<String> id() async => 'c1';
  @override
  Future<String> modelo() async => 'edge 50\npro';
}

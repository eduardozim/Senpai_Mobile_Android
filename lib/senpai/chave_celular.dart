import 'package:flutter/services.dart';

enum FalhaChave { cancelada, bloqueada, invalida, falhou }

class ErroChave implements Exception {
  final FalhaChave falha;
  const ErroChave(this.falha);

  @override
  String toString() => 'ErroChave($falha)';
}

/// Chave que só assina com a digital (Android Keystore, `ChaveCelular.kt`).
abstract interface class ChaveCelular {
  /// Android 11 ou mais novo, com uma biometria forte cadastrada.
  Future<bool> disponivel();

  /// Troca a chave por uma nova e devolve a pública (DER, em base64).
  Future<String> criar();

  /// Pede a digital e assina (ECDSA P-256 com SHA-256, DER, em base64).
  Future<String> assinar(String texto, {required String titulo});
  Future<void> apagar();
}

class CanalChaveCelular implements ChaveCelular {
  const CanalChaveCelular();
  static const _canal = MethodChannel('com.senpai.senpaimobile/celular');

  @override
  Future<bool> disponivel() async {
    try {
      return await _canal.invokeMethod<bool>('disponivel') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<String> criar() => _chamar('criar');

  @override
  Future<String> assinar(String texto, {required String titulo}) =>
      _chamar('assinar', {'texto': texto, 'titulo': titulo});

  @override
  Future<void> apagar() => _canal.invokeMethod<void>('apagar');

  Future<String> _chamar(String metodo, [Map<String, String>? dados]) async {
    try {
      return (await _canal.invokeMethod<String>(metodo, dados))!;
    } on PlatformException catch (e) {
      throw ErroChave(FalhaChave.values.where((f) => f.name == e.code).firstOrNull ?? FalhaChave.falhou);
    }
  }
}

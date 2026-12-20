import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Onde o token da sessão fica guardado. No aparelho, o cofre do Android
/// (Keystore); nos testes, a memória.
abstract interface class Cofre {
  Future<String?> ler(String chave);
  Future<void> gravar(String chave, String valor);
  Future<void> apagar(String chave);
}

class CofreSeguro implements Cofre {
  const CofreSeguro();
  static const _armazenamento = FlutterSecureStorage();

  @override
  Future<String?> ler(String chave) => _armazenamento.read(key: chave);

  @override
  Future<void> gravar(String chave, String valor) => _armazenamento.write(key: chave, value: valor);

  @override
  Future<void> apagar(String chave) => _armazenamento.delete(key: chave);
}

class CofreMemoria implements Cofre {
  final valores = <String, String>{};

  @override
  Future<String?> ler(String chave) async => valores[chave];

  @override
  Future<void> gravar(String chave, String valor) async => valores[chave] = valor;

  @override
  Future<void> apagar(String chave) async => valores.remove(chave);
}

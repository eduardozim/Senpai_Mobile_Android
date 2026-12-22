import '../modelos/wearable.dart';

/// Se a fonte pode ser usada neste aparelho.
enum DisponibilidadeWearable {
  disponivel,

  /// Android 9 a 13 sem o app Health Connect (ou desatualizado).
  precisaInstalar,

  /// Sem suporte aqui (Android antigo, perfil de trabalho, outro sistema).
  indisponivel,
}

enum TipoErroWearable { indisponivel, semPermissao, temporario, outro }

class ErroWearable implements Exception {
  final TipoErroWearable tipo;
  final String? detalhe;
  const ErroWearable(this.tipo, [this.detalhe]);

  String get mensagem => switch (tipo) {
        TipoErroWearable.indisponivel => 'O Health Connect não está disponível neste celular.',
        TipoErroWearable.semPermissao => 'Falta a permissão para ler a frequência cardíaca no Health Connect.',
        TipoErroWearable.temporario => 'O Health Connect está ocupado agora. Tente de novo em instantes.',
        TipoErroWearable.outro => 'Não foi possível ler os dados do relógio.',
      };

  @override
  String toString() => 'ErroWearable($tipo${detalhe == null ? '' : ': $detalhe'})';
}

/// Interface única de wearable (T5.1, D-033). O app fala só com ela; o
/// Health Connect é a primeira implementação e a FC ao vivo por BLE (F5-B)
/// será outra. Nos testes, uma fonte falsa.
abstract interface class FonteWearable {
  /// Gravado no resumo da sessão (`healthConnect`, depois `ble`).
  String get id;

  Future<DisponibilidadeWearable> disponibilidade();

  /// Abre a loja para instalar ou atualizar o app da fonte.
  Future<void> instalar();

  /// Se já há permissão para ler a frequência cardíaca.
  Future<bool> temPermissao();

  /// Pede as permissões (FC e calorias ativas). Devolve [temPermissao] ao fim:
  /// o kendoca pode liberar as calorias e negar a FC, ou o contrário.
  Future<bool> pedirPermissao();

  /// FC e calorias ativas entre [inicio] e [fim]. Lança [ErroWearable].
  Future<LeituraFc> ler(DateTime inicio, DateTime fim);
}

import 'comum.dart';
import 'enums.dart';

/// Limite de outros nomes por exercício.
const maxSinonimos = 20;

/// Separa "stiff, RDL , terra" em nomes, sem vazios nem repetidos.
List<String> lerSinonimos(String texto) {
  final vistos = <String>{};
  return [
    for (final s in texto.split(RegExp(r'[,;\n]')))
      if (s.trim().isNotEmpty && vistos.add(s.trim().toLowerCase())) s.trim(),
  ];
}

/// Exercício do catálogo (pré-cadastrado) ou criado pelo kendoca.
class Exercicio {
  final String id;
  final String nome;
  final CategoriaExercicio categoria;
  final TipoMedida tipoMedida;
  final bool unilateral;
  final String equipamento;
  final String instrucoes;
  final List<FocoKendo> focos;

  /// Outros nomes pelos quais o exercício aparece em fichas (ex.: "stiff",
  /// "RDL"). Usados na busca e na leitura de ficha impressa (R8).
  final List<String> sinonimos;

  /// false para os itens do catálogo inicial, que não podem ser editados.
  final bool personalizado;
  final bool arquivado;

  const Exercicio({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.tipoMedida,
    this.unilateral = false,
    this.equipamento = '',
    this.instrucoes = '',
    this.focos = const [],
    this.sinonimos = const [],
    this.personalizado = true,
    this.arquivado = false,
  });

  Exercicio copyWith({
    String? nome,
    CategoriaExercicio? categoria,
    TipoMedida? tipoMedida,
    bool? unilateral,
    String? equipamento,
    String? instrucoes,
    List<FocoKendo>? focos,
    List<String>? sinonimos,
    bool? arquivado,
  }) =>
      Exercicio(
        id: id,
        nome: nome ?? this.nome,
        categoria: categoria ?? this.categoria,
        tipoMedida: tipoMedida ?? this.tipoMedida,
        unilateral: unilateral ?? this.unilateral,
        equipamento: equipamento ?? this.equipamento,
        instrucoes: instrucoes ?? this.instrucoes,
        focos: focos ?? this.focos,
        sinonimos: sinonimos ?? this.sinonimos,
        personalizado: personalizado,
        arquivado: arquivado ?? this.arquivado,
      );

  /// Mensagem do primeiro problema encontrado, ou null se válido.
  String? validar() {
    if (id.isEmpty) return 'Id é obrigatório';
    if (sinonimos.length > maxSinonimos) return 'No máximo $maxSinonimos outros nomes';
    if (sinonimos.any((s) => s.trim().isEmpty || s.length > LimitesTreino.nomeMax)) return 'Outro nome inválido';
    return validarNome('Nome do exercício', nome);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        'categoria': categoria.name,
        'tipoMedida': tipoMedida.name,
        'unilateral': unilateral,
        'equipamento': equipamento,
        'instrucoes': instrucoes,
        'focos': focos.map((f) => f.name).toList(),
        'sinonimos': sinonimos,
        'personalizado': personalizado,
        'arquivado': arquivado,
      };

  /// Retorna null se faltar campo obrigatório ou se um valor for desconhecido.
  /// Focos desconhecidos são ignorados.
  static Exercicio? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final nome = json['nome'];
    final categoria = enumPorNome(CategoriaExercicio.values, json['categoria']);
    final tipoMedida = enumPorNome(TipoMedida.values, json['tipoMedida']);
    if (id is! String || id.isEmpty || nome is! String || categoria == null || tipoMedida == null) {
      return null;
    }
    final focos = json['focos'];
    final sinonimos = json['sinonimos'];
    return Exercicio(
      id: id,
      nome: nome.trim(),
      categoria: categoria,
      tipoMedida: tipoMedida,
      unilateral: json['unilateral'] == true,
      equipamento: json['equipamento'] is String ? json['equipamento'] as String : '',
      instrucoes: json['instrucoes'] is String ? json['instrucoes'] as String : '',
      focos: focos is List
          ? focos.map((f) => enumPorNome(FocoKendo.values, f)).whereType<FocoKendo>().toList()
          : const [],
      sinonimos: sinonimos is List ? sinonimos.whereType<String>().map((s) => s.trim()).where((s) => s.isNotEmpty).toList() : const [],
      personalizado: json['personalizado'] != false,
      arquivado: json['arquivado'] == true,
    );
  }
}

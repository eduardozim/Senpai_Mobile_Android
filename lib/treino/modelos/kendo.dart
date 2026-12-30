import 'comum.dart';
import 'enums.dart';

/// Equipamento disponível para a musculação (perfil e modelos).
enum Equipamento {
  academia('Academia completa'),
  halteres('Halteres'),
  elastico('Elástico'),
  caixa('Caixa ou degrau'),
  corda('Corda de pular'),
  suburito('Suburito');

  final String rotulo;
  const Equipamento(this.rotulo);
}

/// Região do corpo que pede cuidado (perfil e, no futuro, a IA).
enum RegiaoSensivel {
  aquiles('Tendão de Aquiles'),
  panturrilha('Panturrilha'),
  joelho('Joelho'),
  lombar('Lombar'),
  ombro('Ombro'),
  cotovelo('Cotovelo'),
  punho('Punho');

  final String rotulo;
  const RegiaoSensivel(this.rotulo);
}

enum TipoEventoKendo {
  keiko('Keiko'),
  shiai('Shiai'),
  exame('Exame'),
  seminario('Seminário');

  final String rotulo;
  const TipoEventoKendo(this.rotulo);
}

enum IntensidadeKendo {
  leve('Leve'),
  normal('Normal'),
  forte('Forte');

  final String rotulo;
  const IntensidadeKendo(this.rotulo);
}

/// Graduações do Kendo, da menor para a maior: 6º kyu ... 1º kyu, 1º dan ...
/// 8º dan. Gravadas pelo código (`6k`, `1d`).
const graduacoes = [
  '6k', '5k', '4k', '3k', '2k', '1k', //
  '1d', '2d', '3d', '4d', '5d', '6d', '7d', '8d',
];

String rotuloGraduacao(String codigo) {
  final n = codigo.substring(0, codigo.length - 1);
  return codigo.endsWith('k') ? '$nº kyu' : '$nº dan';
}

/// Durações de sessão oferecidas no perfil, em minutos.
const duracoesSessao = [30, 45, 60, 90];

/// Perfil do kendoca. Há um só por aparelho (D-020).
class PerfilKendoca {
  /// Código de [graduacoes]; null se não informado.
  final String? graduacao;

  /// Dias da semana com keiko (1 = segunda ... 7 = domingo).
  final Set<int> diasKeiko;

  /// Subconjunto de [diasKeiko] em que o keiko costuma ser forte.
  final Set<int> diasKeikoForte;

  /// Dias disponíveis para a musculação.
  final Set<int> diasTreino;
  final int duracaoSessaoMin;
  final Set<Equipamento> equipamentos;
  final Set<RegiaoSensivel> regioesSensiveis;
  final String restricoes;

  /// FC máxima para as zonas (F5-A, D-035); null se não informada. Fica no
  /// aparelho e não vai para a IA.
  final int? fcMaxima;

  /// Se [fcMaxima] veio da estimativa 220 − idade, e não de um teste.
  final bool fcMaximaEstimada;

  const PerfilKendoca({
    this.graduacao,
    this.diasKeiko = const {},
    this.diasKeikoForte = const {},
    this.diasTreino = const {},
    this.duracaoSessaoMin = 45,
    this.equipamentos = const {},
    this.regioesSensiveis = const {},
    this.restricoes = '',
    this.fcMaxima,
    this.fcMaximaEstimada = false,
  });

  PerfilKendoca comFcMaxima(int? fcMaxima, {bool estimada = false}) => PerfilKendoca(
        graduacao: graduacao,
        diasKeiko: diasKeiko,
        diasKeikoForte: diasKeikoForte,
        diasTreino: diasTreino,
        duracaoSessaoMin: duracaoSessaoMin,
        equipamentos: equipamentos,
        regioesSensiveis: regioesSensiveis,
        restricoes: restricoes,
        fcMaxima: fcMaxima,
        fcMaximaEstimada: fcMaxima != null && estimada,
      );

  /// Perfil ainda não preenchido.
  static const vazio = PerfilKendoca();

  String? validar() {
    if (graduacao != null && !graduacoes.contains(graduacao)) return 'Graduação inválida';
    final dias = {...diasKeiko, ...diasKeikoForte, ...diasTreino};
    if (dias.any((d) => d < 1 || d > 7)) return 'Dia da semana inválido';
    if (!diasKeiko.containsAll(diasKeikoForte)) return 'Keiko forte precisa ser num dia de keiko';
    if (duracaoSessaoMin < 15 || duracaoSessaoMin > 180) return 'Duração deve estar entre 15 e 180 minutos';
    if (restricoes.length > 500) return 'Restrições devem ter no máximo 500 caracteres';
    if (fcMaxima != null && (fcMaxima! < 100 || fcMaxima! > 230)) return 'FC máxima deve estar entre 100 e 230 bpm';
    return null;
  }

  Map<String, dynamic> toJson() => {
        'graduacao': graduacao,
        'diasKeiko': _ordenados(diasKeiko),
        'diasKeikoForte': _ordenados(diasKeikoForte),
        'diasTreino': _ordenados(diasTreino),
        'duracaoSessaoMin': duracaoSessaoMin,
        'equipamentos': equipamentos.map((e) => e.name).toList(),
        'regioesSensiveis': regioesSensiveis.map((r) => r.name).toList(),
        'restricoes': restricoes,
        if (fcMaxima != null) 'fcMaxima': fcMaxima,
        if (fcMaxima != null) 'fcMaximaEstimada': fcMaximaEstimada,
      };

  static PerfilKendoca? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final graduacao = json['graduacao'];
    return PerfilKendoca(
      graduacao: graduacao is String && graduacoes.contains(graduacao) ? graduacao : null,
      diasKeiko: diasDeJson(json['diasKeiko']),
      diasKeikoForte: diasDeJson(json['diasKeikoForte']),
      diasTreino: diasDeJson(json['diasTreino']),
      duracaoSessaoMin: intDeJson(json['duracaoSessaoMin']) ?? 45,
      equipamentos: _enums(Equipamento.values, json['equipamentos']),
      regioesSensiveis: _enums(RegiaoSensivel.values, json['regioesSensiveis']),
      restricoes: json['restricoes'] is String ? json['restricoes'] as String : '',
      fcMaxima: intDeJson(json['fcMaxima']),
      fcMaximaEstimada: json['fcMaximaEstimada'] == true,
    );
  }

  static List<int> _ordenados(Set<int> dias) => dias.toList()..sort();

  static Set<T> _enums<T extends Enum>(List<T> valores, Object? lista) =>
      lista is List ? lista.map((v) => enumPorNome(valores, v)).whereType<T>().toSet() : <T>{};
}

/// Evento avulso da agenda de Kendo (shiai, exame, keiko extra, seminário).
/// O keiko semanal vem do perfil e não é gravado.
class EventoKendo {
  final String id;
  final TipoEventoKendo tipo;

  /// Só a data.
  final DateTime data;
  final IntensidadeKendo intensidade;
  final String? observacao;

  const EventoKendo({
    required this.id,
    required this.tipo,
    required this.data,
    this.intensidade = IntensidadeKendo.normal,
    this.observacao,
  });

  /// Shiai sempre conta como forte para a proteção de 48 h.
  bool get forte => intensidade == IntensidadeKendo.forte || tipo == TipoEventoKendo.shiai;

  String? validar() {
    if (id.isEmpty) return 'Id é obrigatório';
    if ((observacao?.length ?? 0) > 200) return 'Observação deve ter no máximo 200 caracteres';
    return null;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tipo': tipo.name,
        'data': dataParaJson(data),
        'intensidade': intensidade.name,
        'observacao': observacao,
      };

  static EventoKendo? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final tipo = enumPorNome(TipoEventoKendo.values, json['tipo']);
    final data = dataDeJson(json['data']);
    if (id is! String || id.isEmpty || tipo == null || data == null) return null;
    return EventoKendo(
      id: id,
      tipo: tipo,
      data: data,
      intensidade: enumPorNome(IntensidadeKendo.values, json['intensidade']) ?? IntensidadeKendo.normal,
      observacao: json['observacao'] is String ? json['observacao'] as String : null,
    );
  }
}

enum GrupoModalidade {
  fundamentos('Fundamentos'),
  dupla('Prática em dupla'),
  luta('Luta e formas');

  final String rotulo;
  const GrupoModalidade(this.rotulo);
}

/// As 14 modalidades de treino do SenpAI (D-048). [codigo] é o mesmo do
/// sistema SenpAI: não mude, ele vai no banco e no backup.
enum ModalidadeKendo {
  ashiSabaki('ashi_sabaki', 'Ashi-sabaki', GrupoModalidade.fundamentos),
  suburi('suburi', 'Suburi', GrupoModalidade.fundamentos),
  kihon('kihon', 'Kihon', GrupoModalidade.fundamentos),
  kirikaeshi('kirikaeshi', 'Kirikaeshi', GrupoModalidade.fundamentos),
  uchikomiGeiko('uchikomi_geiko', 'Uchikomi-geiko', GrupoModalidade.dupla),
  kakariGeiko('kakari_geiko', 'Kakari-geiko', GrupoModalidade.dupla),
  yakusokuGeiko('yakusoku_geiko', 'Yakusoku-geiko', GrupoModalidade.dupla),
  wazaGeiko('waza_geiko', 'Waza-geiko', GrupoModalidade.dupla),
  ojiWaza('oji_waza', 'Oji-waza', GrupoModalidade.dupla),
  jiGeiko('ji_geiko', 'Ji-geiko', GrupoModalidade.luta, 'luta livre'),
  shiaiGeiko('shiai_geiko', 'Shiai-geiko', GrupoModalidade.luta),
  nihonKendoKata('nihon_kendo_kata', 'Nihon Kendo Kata', GrupoModalidade.luta),
  bokutoKihonWaza('bokuto_kihon_waza', 'Bokuto Kihon-waza', GrupoModalidade.luta),
  shinsa('shinsa', 'Shinsa', GrupoModalidade.luta, 'preparação para exame');

  final String codigo;
  final String rotulo;
  final GrupoModalidade grupo;

  /// Explicação curta, só na lista de escolha.
  final String? detalhe;
  const ModalidadeKendo(this.codigo, this.rotulo, this.grupo, [this.detalhe]);
}

/// Modalidades de uma lista JSON de códigos, na ordem do enum. Códigos
/// desconhecidos são ignorados.
Set<ModalidadeKendo> modalidadesDeJson(Object? v) =>
    v is List ? {for (final m in ModalidadeKendo.values) if (v.contains(m.codigo)) m} : const {};

List<String> modalidadesParaJson(Set<ModalidadeKendo> v) =>
    [for (final m in ModalidadeKendo.values) if (v.contains(m)) m.codigo];

/// Resposta "Fui" ou "Não fui" para o keiko de um dia (D-047).
class PresencaKeiko {
  /// Só a data: uma resposta por dia.
  final DateTime data;
  final bool foi;

  /// O que foi treinado (D-048); vazio se não informado ou se não foi.
  final Set<ModalidadeKendo> modalidades;
  const PresencaKeiko({required this.data, required this.foi, this.modalidades = const {}});

  Map<String, dynamic> toJson() => {
        'data': dataParaJson(data),
        'foi': foi,
        if (modalidades.isNotEmpty) 'modalidades': modalidadesParaJson(modalidades),
      };

  static PresencaKeiko? fromJson(Map<String, dynamic> json) {
    final data = dataDeJson(json['data']);
    final foi = json['foi'];
    return data == null || foi is! bool ? null : PresencaKeiko(data: data, foi: foi, modalidades: foi ? modalidadesDeJson(json['modalidades']) : const {});
  }
}

/// Um compromisso de Kendo num dia: evento gravado ou keiko do perfil.
class CompromissoKendo {
  final DateTime data;
  final TipoEventoKendo tipo;
  final IntensidadeKendo intensidade;

  /// null para o keiko semanal (vem do perfil).
  final EventoKendo? evento;

  const CompromissoKendo({required this.data, required this.tipo, required this.intensidade, this.evento});

  bool get forte => intensidade == IntensidadeKendo.forte || tipo == TipoEventoKendo.shiai;
  bool get recorrente => evento == null;
}

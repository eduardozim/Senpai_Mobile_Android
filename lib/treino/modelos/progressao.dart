import 'comum.dart';
import 'datas.dart';
import 'enums.dart';
import 'ficha.dart';

/// O que uma sugestão muda.
enum TipoSugestao {
  reps('Repetições'),
  carga('Carga'),
  series('Séries'),
  descanso('Descanso'),
  reducaoCarga('Redução'),
  variacao('Variação'),
  deload('Semana leve'),
  shiai('Semana de shiai');

  final String rotulo;
  const TipoSugestao(this.rotulo);
}

enum StatusSugestao {
  pendente('Pendente'),
  aceita('Aceita'),
  recusada('Recusada'),

  /// O item mudou (ou sumiu) antes da resposta: a sugestão não vale mais.
  obsoleta('Obsoleta');

  final String rotulo;
  const StatusSugestao(this.rotulo);
}

/// Os valores de um item da ficha que a progressão pode mudar.
class ValoresItem {
  final int series;
  final int alvo;
  final double? cargaKg;
  final int descansoS;

  const ValoresItem({required this.series, required this.alvo, this.cargaKg, required this.descansoS});

  factory ValoresItem.deItem(ItemFicha i) =>
      ValoresItem(series: i.series, alvo: i.alvo, cargaKg: i.cargaKg, descansoS: i.descansoS);

  ValoresItem copyWith({int? series, int? alvo, double? cargaKg, int? descansoS}) => ValoresItem(
        series: series ?? this.series,
        alvo: alvo ?? this.alvo,
        cargaKg: cargaKg ?? this.cargaKg,
        descansoS: descansoS ?? this.descansoS,
      );

  /// O item ainda tem exatamente estes valores?
  bool igualA(ItemFicha i) =>
      i.series == series && i.alvo == alvo && i.cargaKg == cargaKg && i.descansoS == descansoS;

  ItemFicha aplicarEm(ItemFicha i) => ItemFicha(
        id: i.id,
        fichaId: i.fichaId,
        exercicioId: i.exercicioId,
        ordem: i.ordem,
        objetivo: i.objetivo,
        series: series,
        alvo: alvo,
        faixaMin: i.faixaMin,
        faixaMax: i.faixaMax,
        cargaKg: cargaKg,
        descansoS: descansoS,
        grupo: i.grupo,
      );

  @override
  bool operator ==(Object other) =>
      other is ValoresItem &&
      other.series == series &&
      other.alvo == alvo &&
      other.cargaKg == cargaKg &&
      other.descansoS == descansoS;

  @override
  int get hashCode => Object.hash(series, alvo, cargaKg, descansoS);

  Map<String, dynamic> toJson() => {'series': series, 'alvo': alvo, 'cargaKg': cargaKg, 'descansoS': descansoS};

  static ValoresItem? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final series = intDeJson(json['series']);
    final alvo = intDeJson(json['alvo']);
    final descanso = intDeJson(json['descansoS']);
    if (series == null || alvo == null || descanso == null) return null;
    return ValoresItem(series: series, alvo: alvo, cargaKg: doubleDeJson(json['cargaKg']), descansoS: descanso);
  }
}

/// Lista legível do que muda de [de] para [para], ex.: "Carga: 20 → 22,5 kg".
List<String> descreverMudancas(ValoresItem de, ValoresItem para, TipoMedida medida) {
  final rotuloAlvo = switch (medida) {
    TipoMedida.repeticoes => 'Repetições',
    TipoMedida.tempo => 'Tempo',
    TipoMedida.distancia => 'Distância',
  };
  String kg(double? v) => v == null ? 'sem carga' : '${formatarNumero(v)} kg';
  return [
    if (de.series != para.series) 'Séries: ${de.series} → ${para.series}',
    if (de.alvo != para.alvo) '$rotuloAlvo: ${de.alvo} → ${para.alvo} ${medida.unidade}',
    if (de.cargaKg != para.cargaKg) 'Carga: ${kg(de.cargaKg)} → ${kg(para.cargaKg)}',
    if (de.descansoS != para.descansoS) 'Descanso: ${de.descansoS} → ${para.descansoS} s',
  ];
}

/// Sugestão de progressão gerada pelas regras (PLANO.md, R3). Só muda a
/// ficha depois de aceita pelo kendoca.
class SugestaoProgressao {
  final String id;

  /// Nulos na semana leve e na de shiai, que valem para todas as fichas.
  final String? fichaId;
  final String? itemFichaId;
  final String? exercicioId;

  /// Sessão cuja finalização gerou a sugestão.
  final String? sessaoId;

  /// Shiai da sugestão de semana de shiai.
  final String? eventoId;
  final TipoSugestao tipo;

  /// Código da regra que gerou (ex.: `forca.carga`), para medir as regras.
  final String regra;
  final String motivo;

  /// Valores do item quando a sugestão foi criada e os propostos. Nulos na
  /// semana leve e na semana de shiai.
  final ValoresItem? de;
  final ValoresItem? para;
  final StatusSugestao status;
  final DateTime criadaEm;
  final DateTime? respondidaEm;

  const SugestaoProgressao({
    required this.id,
    this.fichaId,
    this.itemFichaId,
    this.exercicioId,
    this.sessaoId,
    this.eventoId,
    required this.tipo,
    required this.regra,
    required this.motivo,
    this.de,
    this.para,
    this.status = StatusSugestao.pendente,
    required this.criadaEm,
    this.respondidaEm,
  });

  SugestaoProgressao responder(StatusSugestao novo, DateTime quando) => SugestaoProgressao(
        id: id,
        fichaId: fichaId,
        itemFichaId: itemFichaId,
        exercicioId: exercicioId,
        sessaoId: sessaoId,
        eventoId: eventoId,
        tipo: tipo,
        regra: regra,
        motivo: motivo,
        de: de,
        para: para,
        status: novo,
        criadaEm: criadaEm,
        respondidaEm: quando,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'fichaId': fichaId,
        'itemFichaId': itemFichaId,
        'exercicioId': exercicioId,
        'sessaoId': sessaoId,
        'eventoId': eventoId,
        'tipo': tipo.name,
        'regra': regra,
        'motivo': motivo,
        'de': de?.toJson(),
        'para': para?.toJson(),
        'status': status.name,
        'criadaEm': criadaEm.toIso8601String(),
        'respondidaEm': respondidaEm?.toIso8601String(),
      };

  static SugestaoProgressao? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final tipo = enumPorNome(TipoSugestao.values, json['tipo']);
    final status = enumPorNome(StatusSugestao.values, json['status']);
    final criadaEm = dataHoraDeJson(json['criadaEm']);
    if (id is! String || tipo == null || status == null || criadaEm == null) return null;
    String? texto(String campo) => json[campo] is String ? json[campo] as String : null;
    return SugestaoProgressao(
      id: id,
      fichaId: texto('fichaId'),
      itemFichaId: texto('itemFichaId'),
      exercicioId: texto('exercicioId'),
      sessaoId: texto('sessaoId'),
      eventoId: texto('eventoId'),
      tipo: tipo,
      regra: texto('regra') ?? '',
      motivo: texto('motivo') ?? '',
      de: ValoresItem.fromJson(json['de']),
      para: ValoresItem.fromJson(json['para']),
      status: status,
      criadaEm: criadaEm,
      respondidaEm: dataHoraDeJson(json['respondidaEm']),
    );
  }
}

/// Dor ou desconforto registrado pelo kendoca. Com exercício informado,
/// bloqueia a progressão dele por um tempo (ver `RegrasProgressao`).
class RegistroDor {
  final String id;
  final String? exercicioId;
  final String regiao;

  /// 1 (leve) a 10 (máxima).
  final int intensidade;
  final DateTime data;
  final String? observacao;

  const RegistroDor({
    required this.id,
    this.exercicioId,
    required this.regiao,
    required this.intensidade,
    required this.data,
    this.observacao,
  });

  static const intensidadeMin = 1, intensidadeMax = 10;

  String? validar() {
    if (id.isEmpty) return 'Id é obrigatório';
    return validarNome('Região', regiao) ??
        validarFaixa('Intensidade', intensidade, intensidadeMin, intensidadeMax);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'exercicioId': exercicioId,
        'regiao': regiao,
        'intensidade': intensidade,
        'data': data.toIso8601String(),
        'observacao': observacao,
      };

  static RegistroDor? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final regiao = json['regiao'];
    final intensidade = intDeJson(json['intensidade']);
    final data = dataHoraDeJson(json['data']);
    if (id is! String || regiao is! String || intensidade == null || data == null) return null;
    return RegistroDor(
      id: id,
      exercicioId: json['exercicioId'] is String ? json['exercicioId'] as String : null,
      regiao: regiao.trim(),
      intensidade: intensidade,
      data: data,
      observacao: json['observacao'] is String ? json['observacao'] as String : null,
    );
  }
}

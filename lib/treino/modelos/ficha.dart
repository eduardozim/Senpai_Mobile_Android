import 'comum.dart';
import 'enums.dart';

/// Ficha de treino (ex.: "Treino A: pernas e explosão"), sem os itens.
/// Use [FichaCompleta] quando precisar dos itens junto.
class FichaTreino {
  final String id;
  final String nome;
  final FocoKendo? foco;
  final OrigemFicha origem;
  final bool arquivada;
  final DateTime criadaEm;

  const FichaTreino({
    required this.id,
    required this.nome,
    this.foco,
    this.origem = OrigemFicha.manual,
    this.arquivada = false,
    required this.criadaEm,
  });

  FichaTreino copyWith({String? nome, FocoKendo? foco, bool limparFoco = false, bool? arquivada}) =>
      FichaTreino(
        id: id,
        nome: nome ?? this.nome,
        foco: limparFoco ? null : (foco ?? this.foco),
        origem: origem,
        arquivada: arquivada ?? this.arquivada,
        criadaEm: criadaEm,
      );

  String? validar() {
    if (id.isEmpty) return 'Id é obrigatório';
    return validarNome('Nome da ficha', nome);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        'foco': foco?.name,
        'origem': origem.name,
        'arquivada': arquivada,
        'criadaEm': criadaEm.toIso8601String(),
      };

  static FichaTreino? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final nome = json['nome'];
    if (id is! String || id.isEmpty || nome is! String) return null;
    return FichaTreino(
      id: id,
      nome: nome.trim(),
      foco: enumPorNome(FocoKendo.values, json['foco']),
      origem: enumPorNome(OrigemFicha.values, json['origem']) ?? OrigemFicha.manual,
      arquivada: json['arquivada'] == true,
      criadaEm: dataHoraDeJson(json['criadaEm']) ?? DateTime.now(),
    );
  }
}

/// Um exercício dentro da ficha, com o que está planejado.
///
/// [alvo] é lido conforme o tipo de medida do exercício: repetições,
/// segundos ou metros. [faixaMin]/[faixaMax] são a faixa alvo usada pela
/// progressão (ex.: 8 a 12 repetições).
class ItemFicha {
  final String id;
  final String fichaId;
  final String exercicioId;
  final int ordem;
  final ObjetivoItem objetivo;
  final int series;
  final int alvo;
  final int? faixaMin;
  final int? faixaMax;
  final double? cargaKg;
  final int descansoS;

  const ItemFicha({
    required this.id,
    required this.fichaId,
    required this.exercicioId,
    required this.ordem,
    required this.objetivo,
    required this.series,
    required this.alvo,
    this.faixaMin,
    this.faixaMax,
    this.cargaKg,
    this.descansoS = 60,
  });

  ItemFicha copyWith({
    String? fichaId,
    int? ordem,
    ObjetivoItem? objetivo,
    int? series,
    int? alvo,
    int? faixaMin,
    int? faixaMax,
    double? cargaKg,
    int? descansoS,
    bool limparFaixa = false,
    bool limparCarga = false,
  }) =>
      ItemFicha(
        id: id,
        fichaId: fichaId ?? this.fichaId,
        exercicioId: exercicioId,
        ordem: ordem ?? this.ordem,
        objetivo: objetivo ?? this.objetivo,
        series: series ?? this.series,
        alvo: alvo ?? this.alvo,
        faixaMin: limparFaixa ? null : (faixaMin ?? this.faixaMin),
        faixaMax: limparFaixa ? null : (faixaMax ?? this.faixaMax),
        cargaKg: limparCarga ? null : (cargaKg ?? this.cargaKg),
        descansoS: descansoS ?? this.descansoS,
      );

  String? validar() {
    if (id.isEmpty || exercicioId.isEmpty) return 'Item sem id ou sem exercício';
    final erro = validarFaixa('Séries', series, LimitesTreino.seriesMin, LimitesTreino.seriesMax) ??
        validarFaixa('Alvo', alvo, LimitesTreino.alvoMin, LimitesTreino.alvoMax) ??
        validarFaixa('Faixa mínima', faixaMin, LimitesTreino.alvoMin, LimitesTreino.alvoMax) ??
        validarFaixa('Faixa máxima', faixaMax, LimitesTreino.alvoMin, LimitesTreino.alvoMax) ??
        validarFaixa('Descanso', descansoS, 0, LimitesTreino.descansoMaxS) ??
        validarCarga(cargaKg);
    if (erro != null) return erro;
    if ((faixaMin == null) != (faixaMax == null)) return 'Informe o mínimo e o máximo da faixa';
    if (faixaMin != null && faixaMin! > faixaMax!) return 'Faixa mínima maior que a máxima';
    return null;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'exercicioId': exercicioId,
        'ordem': ordem,
        'objetivo': objetivo.name,
        'series': series,
        'alvo': alvo,
        'faixaMin': faixaMin,
        'faixaMax': faixaMax,
        'cargaKg': cargaKg,
        'descansoS': descansoS,
      };

  /// [fichaId] vem do contexto (o item fica aninhado na ficha no JSON).
  static ItemFicha? fromJson(Map<String, dynamic> json, {required String fichaId}) {
    final id = json['id'];
    final exercicioId = json['exercicioId'];
    final objetivo = enumPorNome(ObjetivoItem.values, json['objetivo']);
    final series = intDeJson(json['series']);
    final alvo = intDeJson(json['alvo']);
    if (id is! String || exercicioId is! String || objetivo == null || series == null || alvo == null) {
      return null;
    }
    return ItemFicha(
      id: id,
      fichaId: fichaId,
      exercicioId: exercicioId,
      ordem: intDeJson(json['ordem']) ?? 0,
      objetivo: objetivo,
      series: series,
      alvo: alvo,
      faixaMin: intDeJson(json['faixaMin']),
      faixaMax: intDeJson(json['faixaMax']),
      cargaKg: doubleDeJson(json['cargaKg']),
      descansoS: intDeJson(json['descansoS']) ?? 60,
    );
  }
}

class FichaCompleta {
  final FichaTreino ficha;

  /// Em ordem de execução.
  final List<ItemFicha> itens;

  const FichaCompleta(this.ficha, this.itens);

  String? validar() {
    final erro = ficha.validar();
    if (erro != null) return erro;
    for (final item in itens) {
      final e = item.validar();
      if (e != null) return e;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        ...ficha.toJson(),
        'itens': itens.map((i) => i.toJson()).toList(),
      };

  /// Itens inválidos invalidam a ficha toda (null), para não importar pela metade.
  static FichaCompleta? fromJson(Map<String, dynamic> json) {
    final ficha = FichaTreino.fromJson(json);
    if (ficha == null) return null;
    final itensJson = json['itens'];
    final itens = <ItemFicha>[];
    if (itensJson is List) {
      for (final i in itensJson) {
        final item = i is Map<String, dynamic> ? ItemFicha.fromJson(i, fichaId: ficha.id) : null;
        if (item == null) return null;
        itens.add(item);
      }
    }
    itens.sort((a, b) => a.ordem.compareTo(b.ordem));
    return FichaCompleta(ficha, itens);
  }
}

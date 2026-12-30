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

  /// Validade do treino: só as datas, as duas opcionais (D-047).
  final DateTime? inicio;
  final DateTime? fim;

  /// Dias da semana da última repetição agendada (1 = segunda ... 7 =
  /// domingo). A fila usa para saber qual é o próximo dia de treino.
  final Set<int> diasSemana;

  const FichaTreino({
    required this.id,
    required this.nome,
    this.foco,
    this.origem = OrigemFicha.manual,
    this.arquivada = false,
    required this.criadaEm,
    this.inicio,
    this.fim,
    this.diasSemana = const {},
  });

  /// Dias até o fim da validade (negativo se já venceu); null sem fim.
  int? diasParaVencer(DateTime hoje) {
    final f = fim, h = soData(hoje);
    // Em UTC, para o horário de verão não tirar um dia da conta.
    return f == null
        ? null
        : DateTime.utc(f.year, f.month, f.day).difference(DateTime.utc(h.year, h.month, h.day)).inDays;
  }

  FichaTreino copyWith({
    String? nome,
    FocoKendo? foco,
    bool limparFoco = false,
    bool? arquivada,
    DateTime? fim,
    Set<int>? diasSemana,
  }) =>
      FichaTreino(
        id: id,
        nome: nome ?? this.nome,
        foco: limparFoco ? null : (foco ?? this.foco),
        origem: origem,
        arquivada: arquivada ?? this.arquivada,
        criadaEm: criadaEm,
        inicio: inicio,
        fim: fim ?? this.fim,
        diasSemana: diasSemana ?? this.diasSemana,
      );

  String? validar() {
    if (id.isEmpty) return 'Id é obrigatório';
    if (inicio != null && fim != null && fim!.isBefore(inicio!)) return 'O fim da validade é antes do início';
    return validarNome('Nome da ficha', nome);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        'foco': foco?.name,
        'origem': origem.name,
        'arquivada': arquivada,
        'criadaEm': criadaEm.toIso8601String(),
        if (inicio != null) 'inicio': dataParaJson(inicio!),
        if (fim != null) 'fim': dataParaJson(fim!),
        if (diasSemana.isNotEmpty) 'diasSemana': diasSemana.toList()..sort(),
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
      inicio: dataDeJson(json['inicio']),
      fim: dataDeJson(json['fim']),
      diasSemana: diasDeJson(json['diasSemana']),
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

  /// Itens seguidos com o mesmo grupo são feitos em conjunto: bi-set (2) ou
  /// tri-set (3), sem descanso entre eles. null = item sozinho.
  final int? grupo;

  /// O alvo vale para cada lado: primeiro o direito, depois o esquerdo
  /// ("16T", transversal, ou "3x15 cada perna" na ficha da academia).
  final bool cadaLado;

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
    this.grupo,
    this.cadaLado = false,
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
    int? grupo,
    bool? cadaLado,
    bool limparFaixa = false,
    bool limparCarga = false,
    bool limparGrupo = false,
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
        grupo: limparGrupo ? null : (grupo ?? this.grupo),
        cadaLado: cadaLado ?? this.cadaLado,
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
    if (grupo != null && grupo! < 1) return 'Grupo inválido';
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
        if (grupo != null) 'grupo': grupo,
        if (cadaLado) 'cadaLado': true,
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
      grupo: intDeJson(json['grupo']),
      cadaLado: json['cadaLado'] == true,
    );
  }
}

/// Maior bi-set/tri-set aceito.
const maxItensGrupo = 3;

/// "Bi-set" para 2 itens, "Tri-set" para 3.
String rotuloGrupo(int tamanho) => tamanho >= 3 ? 'Tri-set' : 'Bi-set';

/// Deixa os grupos coerentes com a ordem: só itens seguidos formam grupo,
/// grupo de um item só deixa de ser grupo, grupo maior que [maxItensGrupo]
/// é partido, e os números são refeitos a partir de 1.
List<ItemFicha> normalizarGrupos(List<ItemFicha> itens) {
  final saida = <ItemFicha>[];
  var proximo = 1;
  var i = 0;
  while (i < itens.length) {
    final g = itens[i].grupo;
    var fim = i + 1;
    if (g != null) {
      while (fim < itens.length && itens[fim].grupo == g) {
        fim++;
      }
    }
    for (var inicio = i; inicio < fim; inicio += maxItensGrupo) {
      final pedaco = itens.sublist(inicio, inicio + maxItensGrupo < fim ? inicio + maxItensGrupo : fim);
      if (g == null || pedaco.length < 2) {
        saida.addAll(pedaco.map((x) => x.copyWith(limparGrupo: true)));
      } else {
        final n = proximo++;
        saida.addAll(pedaco.map((x) => x.copyWith(grupo: n)));
      }
    }
    i = fim;
  }
  return saida;
}

/// Posição do item [i] no seu grupo (de 1) e o tamanho do grupo, ou null se
/// o item está sozinho. Espera itens normalizados.
({int posicao, int tamanho})? posicaoNoGrupo(List<ItemFicha> itens, int i) {
  final g = itens[i].grupo;
  if (g == null) return null;
  var inicio = i, fim = i;
  while (inicio > 0 && itens[inicio - 1].grupo == g) {
    inicio--;
  }
  while (fim < itens.length - 1 && itens[fim + 1].grupo == g) {
    fim++;
  }
  if (fim == inicio) return null;
  return (posicao: i - inicio + 1, tamanho: fim - inicio + 1);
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

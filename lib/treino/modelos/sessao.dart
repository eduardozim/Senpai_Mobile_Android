import 'comum.dart';
import 'enums.dart';

/// Sessão de treino agendada para um dia, a partir de uma ficha.
class Sessao {
  final String id;
  final String fichaId;

  /// Só a data (sem hora).
  final DateTime data;
  final StatusSessao status;
  final DateTime? iniciadaEm;
  final DateTime? concluidaEm;
  final int? rpeSessao;
  final String? observacao;

  /// Dias programados em que o treino não foi feito e passou para a frente
  /// (D-047). Contam na aderência.
  final List<DateTime> faltas;

  const Sessao({
    required this.id,
    required this.fichaId,
    required this.data,
    this.status = StatusSessao.planejada,
    this.iniciadaEm,
    this.concluidaEm,
    this.rpeSessao,
    this.observacao,
    this.faltas = const [],
  });

  Sessao copyWith({
    DateTime? data,
    StatusSessao? status,
    DateTime? iniciadaEm,
    DateTime? concluidaEm,
    int? rpeSessao,
    String? observacao,
    List<DateTime>? faltas,
  }) =>
      Sessao(
        id: id,
        fichaId: fichaId,
        data: data != null ? soData(data) : this.data,
        status: status ?? this.status,
        iniciadaEm: iniciadaEm ?? this.iniciadaEm,
        concluidaEm: concluidaEm ?? this.concluidaEm,
        rpeSessao: rpeSessao ?? this.rpeSessao,
        observacao: observacao ?? this.observacao,
        faltas: faltas ?? this.faltas,
      );

  String? validar() {
    if (id.isEmpty || fichaId.isEmpty) return 'Sessão sem id ou sem ficha';
    return validarFaixa('Esforço (RPE)', rpeSessao, LimitesTreino.rpeMin, LimitesTreino.rpeMax);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fichaId': fichaId,
        'data': dataParaJson(data),
        'status': status.name,
        'iniciadaEm': iniciadaEm?.toIso8601String(),
        'concluidaEm': concluidaEm?.toIso8601String(),
        'rpeSessao': rpeSessao,
        'observacao': observacao,
        if (faltas.isNotEmpty) 'faltas': faltas.map(dataParaJson).toList(),
      };

  static Sessao? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final fichaId = json['fichaId'];
    final data = dataDeJson(json['data']);
    final status = enumPorNome(StatusSessao.values, json['status']);
    if (id is! String || fichaId is! String || data == null || status == null) return null;
    return Sessao(
      id: id,
      fichaId: fichaId,
      data: data,
      status: status,
      iniciadaEm: dataHoraDeJson(json['iniciadaEm']),
      concluidaEm: dataHoraDeJson(json['concluidaEm']),
      rpeSessao: intDeJson(json['rpeSessao']),
      observacao: json['observacao'] is String ? json['observacao'] as String : null,
      faltas: datasDeJson(json['faltas']),
    );
  }
}

/// Uma série da sessão: o planejado é copiado da ficha no agendamento, então
/// editar a ficha depois não muda o histórico. O realizado é preenchido na
/// execução.
class RegistroSerie {
  final String id;
  final String sessaoId;

  /// Item da ficha de origem, só para referência (o item pode mudar ou sumir).
  final String itemFichaId;
  final String exercicioId;
  final int ordemItem;

  /// Número da série dentro do exercício, a partir de 1.
  final int numero;
  final ObjetivoItem objetivo;
  final int alvoPlanejado;
  final double? cargaPlanejadaKg;
  final int descansoS;

  final int? alvoFeito;
  final double? cargaFeitaKg;
  final bool concluida;
  final int? rpe;

  /// Execução marcada como rápida/explosiva (usada na progressão de velocidade).
  final bool? rapida;

  const RegistroSerie({
    required this.id,
    required this.sessaoId,
    required this.itemFichaId,
    required this.exercicioId,
    required this.ordemItem,
    required this.numero,
    required this.objetivo,
    required this.alvoPlanejado,
    this.cargaPlanejadaKg,
    required this.descansoS,
    this.alvoFeito,
    this.cargaFeitaKg,
    this.concluida = false,
    this.rpe,
    this.rapida,
  });

  /// Marca a série como feita. Sem valores informados, assume o planejado.
  RegistroSerie concluir({int? alvoFeito, double? cargaFeitaKg, int? rpe, bool? rapida}) => RegistroSerie(
        id: id,
        sessaoId: sessaoId,
        itemFichaId: itemFichaId,
        exercicioId: exercicioId,
        ordemItem: ordemItem,
        numero: numero,
        objetivo: objetivo,
        alvoPlanejado: alvoPlanejado,
        cargaPlanejadaKg: cargaPlanejadaKg,
        descansoS: descansoS,
        alvoFeito: alvoFeito ?? this.alvoFeito ?? alvoPlanejado,
        cargaFeitaKg: cargaFeitaKg ?? this.cargaFeitaKg ?? cargaPlanejadaKg,
        concluida: true,
        rpe: rpe ?? this.rpe,
        rapida: rapida ?? this.rapida,
      );

  /// Volta a série para não feita, apagando o realizado.
  RegistroSerie desfazer() => RegistroSerie(
        id: id,
        sessaoId: sessaoId,
        itemFichaId: itemFichaId,
        exercicioId: exercicioId,
        ordemItem: ordemItem,
        numero: numero,
        objetivo: objetivo,
        alvoPlanejado: alvoPlanejado,
        cargaPlanejadaKg: cargaPlanejadaKg,
        descansoS: descansoS,
      );

  String? validar() {
    if (id.isEmpty || sessaoId.isEmpty || exercicioId.isEmpty) return 'Série sem id, sessão ou exercício';
    return validarFaixa('Alvo planejado', alvoPlanejado, LimitesTreino.alvoMin, LimitesTreino.alvoMax) ??
        validarFaixa('Realizado', alvoFeito, 0, LimitesTreino.alvoMax) ??
        validarFaixa('Esforço (RPE)', rpe, LimitesTreino.rpeMin, LimitesTreino.rpeMax) ??
        validarFaixa('Descanso', descansoS, 0, LimitesTreino.descansoMaxS) ??
        validarCarga(cargaPlanejadaKg) ??
        validarCarga(cargaFeitaKg);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'itemFichaId': itemFichaId,
        'exercicioId': exercicioId,
        'ordemItem': ordemItem,
        'numero': numero,
        'objetivo': objetivo.name,
        'alvoPlanejado': alvoPlanejado,
        'cargaPlanejadaKg': cargaPlanejadaKg,
        'descansoS': descansoS,
        'alvoFeito': alvoFeito,
        'cargaFeitaKg': cargaFeitaKg,
        'concluida': concluida,
        'rpe': rpe,
        'rapida': rapida,
      };

  static RegistroSerie? fromJson(Map<String, dynamic> json, {required String sessaoId}) {
    final id = json['id'];
    final exercicioId = json['exercicioId'];
    final objetivo = enumPorNome(ObjetivoItem.values, json['objetivo']);
    final numero = intDeJson(json['numero']);
    final alvoPlanejado = intDeJson(json['alvoPlanejado']);
    if (id is! String || exercicioId is! String || objetivo == null || numero == null || alvoPlanejado == null) {
      return null;
    }
    return RegistroSerie(
      id: id,
      sessaoId: sessaoId,
      itemFichaId: json['itemFichaId'] is String ? json['itemFichaId'] as String : '',
      exercicioId: exercicioId,
      ordemItem: intDeJson(json['ordemItem']) ?? 0,
      numero: numero,
      objetivo: objetivo,
      alvoPlanejado: alvoPlanejado,
      cargaPlanejadaKg: doubleDeJson(json['cargaPlanejadaKg']),
      descansoS: intDeJson(json['descansoS']) ?? 60,
      alvoFeito: intDeJson(json['alvoFeito']),
      cargaFeitaKg: doubleDeJson(json['cargaFeitaKg']),
      concluida: json['concluida'] == true,
      rpe: intDeJson(json['rpe']),
      rapida: json['rapida'] is bool ? json['rapida'] as bool : null,
    );
  }
}

class SessaoCompleta {
  final Sessao sessao;

  /// Ordenados por exercício e número da série.
  final List<RegistroSerie> registros;

  const SessaoCompleta(this.sessao, this.registros);

  int get totalSeries => registros.length;
  int get seriesConcluidas => registros.where((r) => r.concluida).length;

  Map<String, dynamic> toJson() => {
        ...sessao.toJson(),
        'registros': registros.map((r) => r.toJson()).toList(),
      };

  static SessaoCompleta? fromJson(Map<String, dynamic> json) {
    final sessao = Sessao.fromJson(json);
    if (sessao == null) return null;
    final lista = json['registros'];
    final registros = <RegistroSerie>[];
    if (lista is List) {
      for (final r in lista) {
        final reg = r is Map<String, dynamic> ? RegistroSerie.fromJson(r, sessaoId: sessao.id) : null;
        if (reg == null) return null;
        registros.add(reg);
      }
    }
    return SessaoCompleta(sessao, registros);
  }
}

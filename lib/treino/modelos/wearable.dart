import 'dart:math';

import 'comum.dart';

/// Uma medida de frequência cardíaca lida do relógio ou da cinta.
class AmostraFc {
  final DateTime em;
  final int bpm;
  const AmostraFc(this.em, this.bpm);
}

/// O que uma fonte (Health Connect, depois BLE) devolve para um período.
class LeituraFc {
  final List<AmostraFc> amostras;

  /// Calorias ativas (kcal) do período; null se a fonte não tiver ou não
  /// houver permissão.
  final double? caloriasAtivas;
  const LeituraFc(this.amostras, {this.caloriasAtivas});
}

/// Zonas de FC por % da FC máxima (D-035). A zona 0 é "abaixo da zona 1",
/// comum no descanso entre séries.
abstract final class ZonasFc {
  /// Início de cada zona, de 1 a 5, em fração da FC máxima.
  static const inicios = [0.5, 0.6, 0.7, 0.8, 0.9];
  static const total = 6;
  static const nomes = ['Abaixo', 'Zona 1', 'Zona 2', 'Zona 3', 'Zona 4', 'Zona 5'];

  static const fcMaximaMin = 100, fcMaximaMax = 230;
  static const idadeMin = 10, idadeMax = 100;

  /// Uma amostra vale até a seguinte, mas no máximo este tempo: um buraco na
  /// leitura (relógio solto, sem sinal) não conta como tempo numa zona.
  static const intervaloMaximo = Duration(seconds: 60);

  /// Estimativa comum (220 − idade). É só uma estimativa: a FC máxima real
  /// varia muito de pessoa para pessoa.
  static int estimarFcMaxima(int idade) => 220 - idade;

  /// Zona (0 a 5) de [bpm] para a FC máxima [referencia].
  static int zonaDe(int bpm, int referencia) {
    final fracao = bpm / referencia;
    var zona = 0;
    for (final inicio in inicios) {
      if (fracao >= inicio) zona++;
    }
    return zona;
  }

  /// Faixa de bpm de cada zona (1 a 5), para mostrar ao kendoca.
  static String faixa(int zona, int referencia) {
    if (zona == 0) return '< ${(inicios[0] * referencia).round()} bpm';
    final de = (inicios[zona - 1] * referencia).round();
    if (zona == 5) return '≥ $de bpm';
    return '$de–${(inicios[zona] * referencia).round() - 1} bpm';
  }
}

/// Resumo da frequência cardíaca de uma sessão (D-034: só o resumo fica no
/// aparelho, sem as amostras).
class ResumoFc {
  final String sessaoId;

  /// Período lido (início e fim da sessão).
  final DateTime inicio;
  final DateTime fim;
  final int fcMedia;
  final int fcMaxima;

  /// FC máxima do perfil usada nas zonas; null se não estava informada.
  final int? fcReferencia;

  /// Segundos em cada zona (0 a 5); vazio sem [fcReferencia].
  final List<int> segundosPorZona;
  final double? caloriasAtivas;
  final int amostras;

  /// De onde veio: `healthConnect` (depois, `ble`).
  final String fonte;
  final DateTime lidoEm;

  const ResumoFc({
    required this.sessaoId,
    required this.inicio,
    required this.fim,
    required this.fcMedia,
    required this.fcMaxima,
    this.fcReferencia,
    this.segundosPorZona = const [],
    this.caloriasAtivas,
    required this.amostras,
    required this.fonte,
    required this.lidoEm,
  });

  /// Resume as amostras de [leitura] entre [inicio] e [fim]. Null se não
  /// houver nenhuma amostra válida no período.
  static ResumoFc? calcular({
    required String sessaoId,
    required DateTime inicio,
    required DateTime fim,
    required LeituraFc leitura,
    int? fcReferencia,
    required String fonte,
    required DateTime lidoEm,
  }) {
    final validas = [
      for (final a in leitura.amostras)
        if (!a.em.isBefore(inicio) && !a.em.isAfter(fim) && a.bpm >= LimitesFc.bpmMin && a.bpm <= LimitesFc.bpmMax) a,
    ]..sort((a, b) => a.em.compareTo(b.em));
    if (validas.isEmpty) return null;
    final segundos = List<int>.filled(ZonasFc.total, 0);
    if (fcReferencia != null) {
      for (var i = 0; i < validas.length; i++) {
        final ate = i + 1 < validas.length ? validas[i + 1].em : fim;
        final duracao = ate.difference(validas[i].em);
        final contada = duracao > ZonasFc.intervaloMaximo ? ZonasFc.intervaloMaximo : duracao;
        segundos[ZonasFc.zonaDe(validas[i].bpm, fcReferencia)] += contada.inSeconds;
      }
    }
    final soma = validas.fold<int>(0, (s, a) => s + a.bpm);
    final calorias = leitura.caloriasAtivas;
    return ResumoFc(
      sessaoId: sessaoId,
      inicio: inicio,
      fim: fim,
      fcMedia: (soma / validas.length).round(),
      fcMaxima: validas.map((a) => a.bpm).reduce(max),
      fcReferencia: fcReferencia,
      segundosPorZona: fcReferencia == null ? const [] : segundos,
      caloriasAtivas: calorias == null || calorias < 0 ? null : (calorias * 10).roundToDouble() / 10,
      amostras: validas.length,
      fonte: fonte,
      // O banco guarda até o segundo.
      lidoEm: lidoEm.subtract(Duration(microseconds: lidoEm.microsecond, milliseconds: lidoEm.millisecond)),
    );
  }

  String? validar() {
    if (sessaoId.isEmpty) return 'Resumo de FC sem sessão';
    if (fim.isBefore(inicio)) return 'Período de FC inválido';
    final erro = validarFaixa('FC média', fcMedia, LimitesFc.bpmMin, LimitesFc.bpmMax) ??
        validarFaixa('FC máxima', fcMaxima, LimitesFc.bpmMin, LimitesFc.bpmMax) ??
        validarFaixa('FC de referência', fcReferencia, ZonasFc.fcMaximaMin, ZonasFc.fcMaximaMax);
    if (erro != null) return erro;
    if (segundosPorZona.isNotEmpty && (segundosPorZona.length != ZonasFc.total || segundosPorZona.any((s) => s < 0))) {
      return 'Zonas de FC inválidas';
    }
    if (amostras < 1) return 'Resumo de FC sem amostras';
    if (caloriasAtivas != null && (caloriasAtivas! < 0 || caloriasAtivas! > 10000)) return 'Calorias inválidas';
    return null;
  }

  Map<String, dynamic> toJson() => {
        'sessaoId': sessaoId,
        'inicio': inicio.toIso8601String(),
        'fim': fim.toIso8601String(),
        'fcMedia': fcMedia,
        'fcMaxima': fcMaxima,
        'fcReferencia': fcReferencia,
        'segundosPorZona': segundosPorZona,
        'caloriasAtivas': caloriasAtivas,
        'amostras': amostras,
        'fonte': fonte,
        'lidoEm': lidoEm.toIso8601String(),
      };

  static ResumoFc? fromJson(Map<String, dynamic> json) {
    final sessaoId = json['sessaoId'];
    final inicio = dataHoraDeJson(json['inicio']);
    final fim = dataHoraDeJson(json['fim']);
    final media = intDeJson(json['fcMedia']);
    final maxima = intDeJson(json['fcMaxima']);
    final amostras = intDeJson(json['amostras']);
    final fonte = json['fonte'];
    final lidoEm = dataHoraDeJson(json['lidoEm']);
    final zonas = json['segundosPorZona'];
    if (sessaoId is! String || inicio == null || fim == null || media == null || maxima == null) return null;
    if (amostras == null || fonte is! String || lidoEm == null) return null;
    if (zonas != null && zonas is! List) return null;
    final segundos = <int>[];
    for (final s in (zonas as List?) ?? const []) {
      final v = intDeJson(s);
      if (v == null) return null;
      segundos.add(v);
    }
    return ResumoFc(
      sessaoId: sessaoId,
      inicio: inicio,
      fim: fim,
      fcMedia: media,
      fcMaxima: maxima,
      fcReferencia: intDeJson(json['fcReferencia']),
      segundosPorZona: segundos,
      caloriasAtivas: doubleDeJson(json['caloriasAtivas']),
      amostras: amostras,
      fonte: fonte,
      lidoEm: lidoEm,
    );
  }
}

abstract final class LimitesFc {
  /// Fora disso a amostra é tratada como erro de leitura.
  static const bpmMin = 25, bpmMax = 250;
}

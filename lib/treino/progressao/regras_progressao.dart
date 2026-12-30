import 'dart:math';

import '../modelos/comum.dart';
import '../modelos/datas.dart';
import '../modelos/enums.dart';
import '../modelos/ficha.dart';
import '../modelos/progressao.dart';
import '../modelos/sessao.dart';

/// Resultado das regras para um item da ficha.
sealed class ResultadoRegra {
  final String motivo;
  const ResultadoRegra(this.motivo);
}

/// Nada a mudar agora.
class Manter extends ResultadoRegra {
  const Manter(super.motivo);
}

/// Progressão suspensa (dor registrada no exercício).
class Bloqueado extends ResultadoRegra {
  const Bloqueado(super.motivo);
}

/// Mudança proposta. [para] é nulo na semana leve.
class Propor extends ResultadoRegra {
  final TipoSugestao tipo;
  final String regra;
  final ValoresItem? para;
  const Propor(this.tipo, this.regra, super.motivo, {this.para});
}

/// As séries de um item numa sessão finalizada.
class SessaoDoItem {
  final DateTime data;
  final int? rpeSessao;

  /// Séries deste item na sessão, em ordem.
  final List<RegistroSerie> series;

  const SessaoDoItem({required this.data, this.rpeSessao, required this.series});
}

/// Regras fixas de progressão (PLANO.md, R3; decisões D-003, D-012 a D-014).
///
/// Dart puro, sem banco nem Flutter. Os números são valores iniciais e
/// precisam de revisão por um profissional.
abstract final class RegrasProgressao {
  static const rpeLimite = 8;
  static const diasBloqueioDor = 14;
  static const falhasParaReduzir = 3;
  static const reducaoFalha = 0.10;
  static const sessoesRapidas = 2;

  /// Até aqui é treino de potência (3 a 6): as repetições não sobem. Faixas
  /// maiores vêm de fichas de academia ("12-15"): sobem dentro da faixa.
  static const repeticoesPotencia = 6;
  static const seriesMaxResistencia = 5;
  static const descansoMinResistencia = 30;
  static const passoDescanso = 15;
  static const diasProgressaoPrevencao = 14;
  static const incrementoVelocidadeKg = 2.5;
  static const incrementoPrevencaoKg = 1.0;
  static const semanasAteDeload = 5;
  static const reducaoDeload = 0.4;

  /// +5 kg em membros inferiores, +2,5 kg no resto.
  static double incrementoCarga(CategoriaExercicio c) => c == CategoriaExercicio.membrosInferiores ? 5 : 2.5;

  /// Avalia um item. [historico] traz as sessões finalizadas da ficha, da
  /// mais recente para a mais antiga, com as séries deste item.
  static ResultadoRegra avaliar({
    required ItemFicha item,
    required CategoriaExercicio categoria,
    required List<SessaoDoItem> historico,
    List<RegistroDor> dores = const [],
    required DateTime hoje,
  }) {
    final limiteDor = _somarDias(soData(hoje), -diasBloqueioDor);
    final comDor = dores.any((d) => d.exercicioId == item.exercicioId && !soData(d.data).isBefore(limiteDor));
    if (comDor) {
      return const Bloqueado('Dor registrada neste exercício nos últimos $diasBloqueioDor dias. '
          'Progressão suspensa: procure a avaliação de um profissional antes de aumentar o treino.');
    }

    // Só contam as sessões em que o item foi feito, com o planejado igual ao
    // atual. Assim, depois de uma mudança na ficha a contagem recomeça.
    final relevantes = historico
        .where((s) => s.series.any((r) => r.concluida))
        .takeWhile((s) => _mesmoPlanejado(s, item))
        .toList();
    if (relevantes.isEmpty) return const Manter('Ainda sem sessões com o planejado atual.');

    final ultima = relevantes.first;
    if (!_metaCumprida(ultima)) {
      final falhas = relevantes.takeWhile((s) => !_metaCumprida(s)).length;
      if (falhas >= falhasParaReduzir) return _reduzir(item, falhas);
      if (falhas == 2) return const Manter('Meta não atingida em 2 sessões seguidas: mantenha o planejado.');
      return const Manter('Meta não atingida na última sessão: repita o planejado.');
    }

    final rpe = _rpe(ultima);
    if (rpe != null && rpe > rpeLimite) {
      return Manter('Meta atingida, mas com esforço alto (RPE $rpe). Repita antes de progredir.');
    }

    final atual = ValoresItem.deItem(item);
    return switch (item.objetivo) {
      ObjetivoItem.forca => _forca(item, atual, categoria, ultima),
      ObjetivoItem.velocidade => _velocidade(item, atual, relevantes),
      ObjetivoItem.resistencia => _resistencia(item, atual, categoria, ultima),
      ObjetivoItem.prevencao => _prevencao(item, atual, relevantes, hoje),
    };
  }

  /// Semana leve depois de [semanasAteDeload] semanas seguidas com treino,
  /// contadas depois da última semana leve aceita. Não repete a sugestão por
  /// 7 dias depois da anterior.
  static Propor? avaliarDeload({
    required List<DateTime> datasTreinos,
    DateTime? ultimaSemanaLeve,
    DateTime? ultimaSugestao,
    required DateTime hoje,
  }) {
    final dia = soData(hoje);
    if (ultimaSugestao != null && dia.difference(soData(ultimaSugestao)).inDays < 7) return null;
    final semanas = datasTreinos.map(inicioSemana).toSet();
    final corte = ultimaSemanaLeve == null ? null : inicioSemana(ultimaSemanaLeve);
    var semana = inicioSemana(dia);
    if (!semanas.contains(semana)) semana = _somarDias(semana, -7);
    var seguidas = 0;
    while (semanas.contains(semana) && (corte == null || semana.isAfter(corte))) {
      seguidas++;
      semana = _somarDias(semana, -7);
    }
    if (seguidas < semanasAteDeload) return null;
    return Propor(
      TipoSugestao.deload,
      'deload',
      '$seguidas semanas seguidas de treino. Faça uma semana leve: '
          'as sessões dos próximos 7 dias ficam com ${(reducaoDeload * 100).round()}% menos séries.',
    );
  }

  /// Séries por item depois da redução da semana leve (mínimo 1).
  static int seriesSemanaLeve(int series) => max(1, (series * (1 - reducaoDeload)).round());

  /// Segunda-feira da semana de [d].
  static DateTime inicioSemana(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));

  // ---- objetivos ----

  static ResultadoRegra _forca(ItemFicha item, ValoresItem atual, CategoriaExercicio categoria, SessaoDoItem ultima) {
    final faixa = _temFaixa(item);
    if (faixa && item.alvo < item.faixaMax!) {
      final novo = _proximoAlvo(item, ultima);
      return Propor(TipoSugestao.reps, 'forca.reps',
          'Todas as séries feitas com esforço até $rpeLimite. Suba as repetições até o topo da faixa (${item.faixaMax}).',
          para: atual.copyWith(alvo: novo));
    }
    if (item.cargaKg != null) {
      final nova = item.cargaKg! + incrementoCarga(categoria);
      return Propor(
        TipoSugestao.carga,
        'forca.carga',
        faixa
            ? 'Topo da faixa em todas as séries com esforço até $rpeLimite. Suba a carga e volte para ${item.faixaMin} repetições.'
            : 'Meta cumprida com esforço até $rpeLimite. Suba a carga.',
        para: atual.copyWith(cargaKg: nova, alvo: faixa ? item.faixaMin : null),
      );
    }
    if (faixa) {
      return Propor(TipoSugestao.variacao, 'forca.variacao',
          'Topo da faixa sem carga. Passe para uma variação mais difícil ou acrescente carga ao item.',
          para: atual);
    }
    return Propor(TipoSugestao.reps, 'forca.alvo', 'Meta cumprida com esforço até $rpeLimite. Suba o alvo em 10%.',
        para: atual.copyWith(alvo: _mais10(item.alvo)));
  }

  static ResultadoRegra _velocidade(ItemFicha item, ValoresItem atual, List<SessaoDoItem> relevantes) {
    final rapidas =
        relevantes.takeWhile((s) => _metaCumprida(s) && s.series.every((r) => r.rapida == true)).length;
    if (rapidas < sessoesRapidas) {
      return const Manter('Para progredir, marque a execução como rápida em todas as séries '
          'por $sessoesRapidas sessões seguidas. Se o movimento ficar lento, não aumente.');
    }
    final faixaLonga = _temFaixa(item) && item.faixaMax! > repeticoesPotencia;
    if (faixaLonga && item.alvo < item.faixaMax!) {
      return Propor(TipoSugestao.reps, 'velocidade.reps',
          'Execução rápida em todas as séries por $sessoesRapidas sessões seguidas. '
          'Suba uma repetição, até ${item.faixaMax}, sem perder a velocidade.',
          para: atual.copyWith(alvo: item.alvo + 1));
    }
    if (item.cargaKg != null) {
      return Propor(TipoSugestao.carga, 'velocidade.carga',
          'Execução rápida em todas as séries por $sessoesRapidas sessões seguidas. Suba um pouco a carga, sem perder a velocidade'
          '${faixaLonga ? ', e volte para ${item.faixaMin} repetições' : ''}.',
          para: atual.copyWith(
              cargaKg: item.cargaKg! + incrementoVelocidadeKg, alvo: faixaLonga ? item.faixaMin : null));
    }
    return Propor(TipoSugestao.variacao, 'velocidade.variacao',
        'Execução rápida em todas as séries por $sessoesRapidas sessões seguidas. '
        'Aumente a dificuldade (salto mais alto ou variação mais difícil), sem mudar as repetições.',
        para: atual);
  }

  static ResultadoRegra _resistencia(
      ItemFicha item, ValoresItem atual, CategoriaExercicio categoria, SessaoDoItem ultima) {
    final faixa = _temFaixa(item);
    if (!faixa) {
      return Propor(TipoSugestao.reps, 'resistencia.alvo', 'Meta cumprida com esforço até $rpeLimite. Suba o alvo em 10%.',
          para: atual.copyWith(alvo: _mais10(item.alvo)));
    }
    if (item.alvo < item.faixaMax!) {
      return Propor(TipoSugestao.reps, 'resistencia.reps',
          'Todas as séries completas com esforço até $rpeLimite. Suba as repetições até o teto (${item.faixaMax}).',
          para: atual.copyWith(alvo: _proximoAlvo(item, ultima)));
    }
    if (item.series < seriesMaxResistencia) {
      return Propor(TipoSugestao.series, 'resistencia.series',
          'Teto de repetições atingido. Acrescente uma série (até $seriesMaxResistencia).',
          para: atual.copyWith(series: item.series + 1));
    }
    if (item.descansoS > descansoMinResistencia) {
      final novo = max(descansoMinResistencia, item.descansoS - passoDescanso);
      return Propor(TipoSugestao.descanso, 'resistencia.descanso',
          'Teto de repetições e de séries atingido. Diminua o descanso (mínimo $descansoMinResistencia s).',
          para: atual.copyWith(descansoS: novo));
    }
    if (item.cargaKg != null) {
      return Propor(TipoSugestao.carga, 'resistencia.carga',
          'Repetições, séries e descanso no limite. Suba a carga e volte para ${item.faixaMin} repetições.',
          para: atual.copyWith(cargaKg: item.cargaKg! + incrementoCarga(categoria), alvo: item.faixaMin));
    }
    return Propor(TipoSugestao.variacao, 'resistencia.variacao',
        'Repetições, séries e descanso no limite. Passe para uma variação mais difícil ou acrescente carga.',
        para: atual);
  }

  static ResultadoRegra _prevencao(ItemFicha item, ValoresItem atual, List<SessaoDoItem> relevantes, DateTime hoje) {
    final seguidas = relevantes.takeWhile(_metaCumprida).toList();
    final desde = soData(seguidas.last.data);
    if (soData(hoje).difference(desde).inDays < diasProgressaoPrevencao) {
      return Manter('Prevenção progride devagar: mantenha o planejado por 2 semanas sem dor '
          '(desde ${formatarData(desde, hoje: hoje)}).');
    }
    const motivo = '2 semanas cumprindo a meta sem dor registrada.';
    final faixa = _temFaixa(item);
    if (!faixa) {
      return Propor(TipoSugestao.reps, 'prevencao.alvo', '$motivo Suba o alvo em 10%, priorizando o controle.',
          para: atual.copyWith(alvo: _mais10(item.alvo)));
    }
    if (item.alvo < item.faixaMax!) {
      return Propor(TipoSugestao.reps, 'prevencao.reps', '$motivo Suba uma repetição, priorizando o controle.',
          para: atual.copyWith(alvo: item.alvo + 1));
    }
    if (item.cargaKg != null) {
      return Propor(TipoSugestao.carga, 'prevencao.carga', '$motivo Suba pouco a carga e volte para ${item.faixaMin} repetições.',
          para: atual.copyWith(cargaKg: item.cargaKg! + incrementoPrevencaoKg, alvo: item.faixaMin));
    }
    return Propor(TipoSugestao.variacao, 'prevencao.variacao',
        '$motivo Passe para uma variação um pouco mais difícil, mantendo o controle.',
        para: atual);
  }

  static ResultadoRegra _reduzir(ItemFicha item, int falhas) {
    final atual = ValoresItem.deItem(item);
    final motivo = 'Meta não atingida em $falhas sessões seguidas.';
    final carga = item.cargaKg;
    if (carga != null && carga > 0) {
      final nova = _arredondarMeioKg(carga * (1 - reducaoFalha));
      if (nova < carga) {
        return Propor(TipoSugestao.reducaoCarga, 'falha.reducao', '$motivo Reduza a carga em 10% e recupere a execução.',
            para: atual.copyWith(cargaKg: nova));
      }
    }
    final novoAlvo = max(LimitesTreino.alvoMin, (item.alvo * (1 - reducaoFalha)).floor());
    if (novoAlvo < item.alvo) {
      return Propor(TipoSugestao.reducaoCarga, 'falha.reducao', '$motivo Reduza o alvo em 10% e recupere a execução.',
          para: atual.copyWith(alvo: novoAlvo));
    }
    return Manter('$motivo Mantenha o planejado e confira a execução.');
  }

  // ---- auxiliares ----

  static bool _temFaixa(ItemFicha i) => i.faixaMin != null && i.faixaMax != null;

  static bool _mesmoPlanejado(SessaoDoItem s, ItemFicha item) =>
      s.series.length == item.series &&
      s.series.every((r) =>
          r.alvoPlanejado == item.alvo && r.cargaPlanejadaKg == item.cargaKg && r.descansoS == item.descansoS);

  /// Todas as séries feitas, com o alvo e a carga planejados (ou mais).
  static bool _metaCumprida(SessaoDoItem s) => s.series.every((r) =>
      r.concluida &&
      (r.alvoFeito ?? r.alvoPlanejado) >= r.alvoPlanejado &&
      (r.cargaPlanejadaKg == null || (r.cargaFeitaKg ?? r.cargaPlanejadaKg!) >= r.cargaPlanejadaKg! - 0.001));

  /// Maior RPE das séries ou, sem RPE por série, o da sessão.
  static int? _rpe(SessaoDoItem s) {
    final porSerie = s.series.map((r) => r.rpe).whereType<int>();
    return porSerie.isEmpty ? s.rpeSessao : porSerie.reduce(max);
  }

  /// +1 repetição, ou o menor realizado se todas as séries passaram disso,
  /// sem ultrapassar o topo da faixa.
  static int _proximoAlvo(ItemFicha item, SessaoDoItem ultima) {
    final menorFeito = ultima.series.map((r) => r.alvoFeito ?? r.alvoPlanejado).reduce(min);
    return min(item.faixaMax!, max(item.alvo + 1, menorFeito));
  }

  static int _mais10(int alvo) => min(LimitesTreino.alvoMax, alvo + max(1, (alvo * 0.1).round()));

  static double _arredondarMeioKg(double v) => (v * 2).round() / 2;

  static DateTime _somarDias(DateTime d, int dias) => DateTime(d.year, d.month, d.day + dias);
}

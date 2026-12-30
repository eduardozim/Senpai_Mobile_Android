import 'dart:math';

import '../modelos/comum.dart';
import '../modelos/enums.dart';
import '../modelos/exercicio.dart';
import '../modelos/kendo.dart';
import '../modelos/sessao.dart';
import '../progressao/regras_progressao.dart';

/// Sessões que contam como treino feito.
const statusFeitos = {StatusSessao.concluida, StatusSessao.parcial};

/// 1RM estimado pela fórmula de Epley: carga × (1 + reps / 30). Com 1
/// repetição, é a própria carga.
double umRmEpley(double carga, int reps) => reps <= 1 ? carga : carga * (1 + reps / 30);

/// Resultado de um exercício numa sessão (só séries feitas).
class PontoExercicio {
  final DateTime data;
  final String sessaoId;
  final int series;

  /// Maior realizado numa série (reps, segundos ou metros).
  final int melhorSerie;

  /// Soma do realizado nas séries.
  final int total;

  /// Nulos quando o exercício não usou carga.
  final double? cargaMax;

  /// Só para exercícios medidos em repetições, com carga.
  final double? umRm;
  final double? volumeKg;

  const PontoExercicio({
    required this.data,
    required this.sessaoId,
    required this.series,
    required this.melhorSerie,
    required this.total,
    this.cargaMax,
    this.umRm,
    this.volumeKg,
  });
}

/// Métricas que a evolução de um exercício pode mostrar.
enum MetricaExercicio {
  umRm('1RM estimado', 'kg'),
  cargaMax('Carga máxima', 'kg'),
  volume('Volume', 'kg'),
  melhorSerie('Melhor série', '');

  final String rotulo;
  final String unidade;
  const MetricaExercicio(this.rotulo, this.unidade);

  double? valor(PontoExercicio p) => switch (this) {
        MetricaExercicio.umRm => p.umRm,
        MetricaExercicio.cargaMax => p.cargaMax,
        MetricaExercicio.volume => p.volumeKg,
        MetricaExercicio.melhorSerie => p.melhorSerie.toDouble(),
      };
}

/// Um ponto por sessão finalizada em que o exercício teve série feita, da
/// mais antiga à mais recente.
List<PontoExercicio> evolucaoExercicio(
  String exercicioId,
  TipoMedida medida,
  Iterable<SessaoCompleta> sessoes,
) {
  final pontos = <PontoExercicio>[];
  for (final s in sessoes) {
    if (!statusFeitos.contains(s.sessao.status)) continue;
    final feitas = s.registros.where((r) => r.exercicioId == exercicioId && r.concluida).toList();
    if (feitas.isEmpty) continue;
    int valor(RegistroSerie r) => r.alvoFeito ?? r.alvoPlanejado;
    double? carga(RegistroSerie r) {
      final c = r.cargaFeitaKg ?? r.cargaPlanejadaKg;
      return c != null && c > 0 ? c : null;
    }

    final comCarga = feitas.where((r) => carga(r) != null).toList();
    final porReps = medida == TipoMedida.repeticoes && comCarga.isNotEmpty;
    pontos.add(PontoExercicio(
      data: s.sessao.data,
      sessaoId: s.sessao.id,
      series: feitas.length,
      melhorSerie: feitas.map(valor).reduce(max),
      total: feitas.map(valor).fold(0, (a, b) => a + b),
      cargaMax: comCarga.isEmpty ? null : comCarga.map((r) => carga(r)!).reduce(max),
      umRm: porReps ? comCarga.map((r) => umRmEpley(carga(r)!, valor(r))).reduce(max) : null,
      volumeKg: porReps ? comCarga.map((r) => carga(r)! * valor(r)).fold<double>(0, (a, b) => a + b) : null,
    ));
  }
  pontos.sort((a, b) => a.data.compareTo(b.data));
  return pontos;
}

class Recorde {
  final double valor;
  final DateTime data;
  const Recorde(this.valor, this.data);
}

/// Melhor valor de [metrica] (o mais antigo, em caso de empate), ou null.
Recorde? recorde(List<PontoExercicio> pontos, MetricaExercicio metrica) {
  Recorde? melhor;
  for (final p in pontos) {
    final v = metrica.valor(p);
    if (v != null && (melhor == null || v > melhor.valor)) melhor = Recorde(v, p.data);
  }
  return melhor;
}

/// Métricas com pelo menos um valor, na ordem do enum.
List<MetricaExercicio> metricasDisponiveis(List<PontoExercicio> pontos) =>
    [for (final m in MetricaExercicio.values) if (pontos.any((p) => m.valor(p) != null)) m];

/// Sessões feitas por semana nas últimas [semanas] semanas (incluindo a
/// atual), da mais antiga à mais recente. Cada item é (segunda-feira, total).
List<(DateTime, int)> sessoesPorSemana(Iterable<Sessao> sessoes, {required DateTime hoje, int semanas = 12}) {
  final atual = RegrasProgressao.inicioSemana(hoje);
  final inicios = [
    for (var k = semanas - 1; k >= 0; k--) DateTime(atual.year, atual.month, atual.day - 7 * k),
  ];
  final contagem = {for (final s in inicios) s: 0};
  for (final s in sessoes) {
    if (!statusFeitos.contains(s.status)) continue;
    final semana = RegrasProgressao.inicioSemana(s.data);
    if (contagem.containsKey(semana)) contagem[semana] = contagem[semana]! + 1;
  }
  return [for (final s in inicios) (s, contagem[s]!)];
}

/// Feitas (concluídas ou parciais) ÷ sessões que já deveriam ter acontecido:
/// data antes de hoje, mais as de hoje já finalizadas. Com [desde], só
/// sessões a partir dessa data. Cada falta de um treino que passou para a
/// frente também conta como prevista (D-047). Null se não houver nenhuma.
double? aderencia(Iterable<Sessao> sessoes, {required DateTime hoje, DateTime? desde}) {
  final dia = soData(hoje);
  var previstas = 0, feitas = 0;
  for (final s in sessoes) {
    previstas += s.faltas.where((f) => desde == null || !f.isBefore(soData(desde))).length;
    if (desde != null && s.data.isBefore(soData(desde))) continue;
    final finalizada = statusFeitos.contains(s.status) || s.status == StatusSessao.pulada;
    final contar = s.data.isBefore(dia) || (s.data == dia && finalizada);
    if (!contar) continue;
    previstas++;
    if (statusFeitos.contains(s.status)) feitas++;
  }
  return previstas == 0 ? null : feitas / previstas;
}

/// Semanas seguidas com pelo menos uma sessão feita, terminando na semana
/// atual (ou na anterior, se a atual ainda não teve treino).
int semanasSeguidas(Iterable<Sessao> sessoes, {required DateTime hoje}) {
  final semanas = {
    for (final s in sessoes)
      if (statusFeitos.contains(s.status)) RegrasProgressao.inicioSemana(s.data),
  };
  var semana = RegrasProgressao.inicioSemana(hoje);
  if (!semanas.contains(semana)) semana = DateTime(semana.year, semana.month, semana.day - 7);
  var n = 0;
  while (semanas.contains(semana)) {
    n++;
    semana = DateTime(semana.year, semana.month, semana.day - 7);
  }
  return n;
}

/// RPE médio das sessões feitas a partir de [desde]; null sem RPE.
double? rpeMedio(Iterable<Sessao> sessoes, {required DateTime desde}) {
  final rpes = [
    for (final s in sessoes)
      if (statusFeitos.contains(s.status) && !s.data.isBefore(soData(desde)) && s.rpeSessao != null) s.rpeSessao!,
  ];
  return rpes.isEmpty ? null : rpes.reduce((a, b) => a + b) / rpes.length;
}

/// Keikos feitos de [desde] a [hoje] e quantas vezes cada modalidade foi
/// treinada; todas aparecem, inclusive com zero (D-048).
({int keikos, Map<ModalidadeKendo, int> vezes}) resumoKeikos(
  Iterable<PresencaKeiko> presencas, {
  required DateTime desde,
  required DateTime hoje,
}) {
  final feitos = presencas
      .where((p) => p.foi && !p.data.isBefore(soData(desde)) && !p.data.isAfter(soData(hoje)))
      .toList();
  return (
    keikos: feitos.length,
    vezes: {
      for (final m in ModalidadeKendo.values) m: feitos.where((p) => p.modalidades.contains(m)).length,
    },
  );
}

/// Séries feitas por categoria a partir de [desde] (D-017: volume contado em
/// séries, que vale para qualquer tipo de exercício). Só categorias com séries.
Map<CategoriaExercicio, int> seriesPorCategoria(
  Iterable<SessaoCompleta> sessoes,
  Map<String, Exercicio> exercicios, {
  required DateTime desde,
}) {
  final total = <CategoriaExercicio, int>{};
  for (final s in sessoes) {
    if (!statusFeitos.contains(s.sessao.status) || s.sessao.data.isBefore(soData(desde))) continue;
    for (final r in s.registros) {
      final e = exercicios[r.exercicioId];
      if (!r.concluida || e == null) continue;
      total[e.categoria] = (total[e.categoria] ?? 0) + 1;
    }
  }
  return total;
}

/// Resumo de um exercício com histórico, para a lista do painel.
class ResumoExercicio {
  final Exercicio exercicio;
  final int sessoes;
  final DateTime ultima;
  const ResumoExercicio(this.exercicio, this.sessoes, this.ultima);
}

/// Exercícios com pelo menos uma série feita, do treinado mais recentemente
/// ao mais antigo.
List<ResumoExercicio> exerciciosComHistorico(Iterable<SessaoCompleta> sessoes, Map<String, Exercicio> exercicios) {
  final contagem = <String, int>{};
  final ultima = <String, DateTime>{};
  for (final s in sessoes) {
    if (!statusFeitos.contains(s.sessao.status)) continue;
    final ids = {for (final r in s.registros) if (r.concluida) r.exercicioId};
    for (final id in ids) {
      contagem[id] = (contagem[id] ?? 0) + 1;
      final u = ultima[id];
      if (u == null || s.sessao.data.isAfter(u)) ultima[id] = s.sessao.data;
    }
  }
  final lista = [
    for (final id in contagem.keys)
      if (exercicios[id] != null) ResumoExercicio(exercicios[id]!, contagem[id]!, ultima[id]!),
  ]..sort((a, b) {
      final c = b.ultima.compareTo(a.ultima);
      return c != 0 ? c : a.exercicio.nome.compareTo(b.exercicio.nome);
    });
  return lista;
}

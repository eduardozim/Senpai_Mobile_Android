import '../modelos/comum.dart';
import '../modelos/datas.dart';
import '../modelos/desempenho.dart';
import '../modelos/enums.dart';
import '../modelos/exercicio.dart';
import '../modelos/kendo.dart';
import '../modelos/progressao.dart';
import '../modelos/sessao.dart';
import 'desempenho.dart';
import 'estatisticas.dart';

/// Tipos de marco, na ordem em que aparecem num mesmo dia.
enum TipoMarco { kendo, recorde, testes, sugestao, constancia, dor }

class Marco {
  final DateTime data;
  final TipoMarco tipo;
  final String titulo;
  final String? detalhe;
  const Marco(this.data, this.tipo, this.titulo, [this.detalhe]);
}

/// Sessões feitas que viram marco de constância.
const marcosConstancia = [10, 25, 50, 100, 150, 200, 300, 500];

/// Métricas que geram recorde (o volume não: varia com o planejado).
const _metricasRecorde = [MetricaExercicio.cargaMax, MetricaExercicio.umRm, MetricaExercicio.melhorSerie];

/// Linha do tempo da evolução, do mais recente ao mais antigo (PLANO.md,
/// R5; D-025). Só entram coisas até [hoje].
List<Marco> linhaDoTempo({
  required List<SessaoCompleta> finalizadas,
  required Map<String, Exercicio> exercicios,
  List<SugestaoProgressao> sugestoes = const [],
  List<EventoKendo> eventos = const [],
  List<TesteDesempenho> testes = const [],
  List<RegistroDor> dores = const [],
  required DateTime hoje,
}) {
  final dia = soData(hoje);
  final marcos = <Marco>[
    ..._recordes(finalizadas, exercicios),
    ..._sugestoes(sugestoes, exercicios),
    for (final e in eventos)
      if (e.tipo != TipoEventoKendo.keiko && !e.data.isAfter(dia))
        Marco(e.data, TipoMarco.kendo, e.tipo.rotulo, e.observacao),
    ..._testes(testes),
    for (final d in dores)
      Marco(
        soData(d.data),
        TipoMarco.dor,
        'Dor: ${d.regiao} (${d.intensidade}/10)',
        _juntar([if (d.exercicioId != null) exercicios[d.exercicioId]?.nome, d.observacao]),
      ),
    ..._constancia(finalizadas),
  ].where((m) => !m.data.isAfter(dia)).toList()
    ..sort((a, b) {
      final c = b.data.compareTo(a.data);
      return c != 0 ? c : a.tipo.index.compareTo(b.tipo.index);
    });
  return marcos;
}

/// Um marco por exercício e sessão em que alguma métrica superou todas as
/// sessões anteriores. A primeira sessão é a referência, não recorde.
Iterable<Marco> _recordes(List<SessaoCompleta> finalizadas, Map<String, Exercicio> exercicios) sync* {
  final ids = {for (final s in finalizadas) for (final r in s.registros) if (r.concluida) r.exercicioId};
  for (final id in ids) {
    final e = exercicios[id];
    if (e == null) continue;
    final pontos = evolucaoExercicio(id, e.tipoMedida, finalizadas);
    final melhor = <MetricaExercicio, double>{};
    for (final p in pontos) {
      final novos = <String>[];
      for (final m in _metricasRecorde) {
        final v = m.valor(p);
        if (v == null) continue;
        final antes = melhor[m];
        if (antes != null && v > antes) {
          final unidade = m == MetricaExercicio.melhorSerie ? e.tipoMedida.unidade : m.unidade;
          novos.add('${m.rotulo} ${formatarNumero(v)} $unidade');
        }
        if (antes == null || v > antes) melhor[m] = v;
      }
      if (novos.isNotEmpty) yield Marco(p.data, TipoMarco.recorde, 'Recorde: ${e.nome}', novos.join(' · '));
    }
  }
}

Iterable<Marco> _sugestoes(List<SugestaoProgressao> sugestoes, Map<String, Exercicio> exercicios) sync* {
  for (final s in sugestoes) {
    if (s.status != StatusSugestao.aceita) continue;
    final data = soData(s.respondidaEm ?? s.criadaEm);
    switch (s.tipo) {
      case TipoSugestao.deload:
        yield Marco(data, TipoMarco.sugestao, 'Semana leve');
      case TipoSugestao.shiai:
        yield Marco(data, TipoMarco.sugestao, 'Semana de shiai');
      default:
        final e = exercicios[s.exercicioId];
        final mudancas = s.de != null && s.para != null
            ? descreverMudancas(s.de!, s.para!, e?.tipoMedida ?? TipoMedida.repeticoes)
            : const <String>[];
        yield Marco(
          data,
          TipoMarco.sugestao,
          'Progressão: ${e?.nome ?? 'exercício'}',
          mudancas.isEmpty ? s.tipo.rotulo : mudancas.join(' · '),
        );
    }
  }
}

/// Um marco por dia com testes, com a variação de cada um em relação ao
/// resultado anterior do mesmo tipo.
Iterable<Marco> _testes(List<TesteDesempenho> testes) sync* {
  final ordenados = ordenarTestes(testes);
  final anterior = <TipoTeste, double>{};
  final porDia = <DateTime, List<String>>{};
  for (final t in ordenados) {
    final antes = anterior[t.tipo];
    var texto = '${t.tipo.rotulo} ${formatarNumero(t.valor)} ${t.tipo.unidade}';
    if (antes != null) {
      texto += ' (${descreverVariacao(variacao(t.tipo, t.valor, antes))})';
    }
    (porDia[t.data] ??= []).add(texto);
    anterior[t.tipo] = t.valor;
  }
  for (final MapEntry(key: data, value: linhas) in porDia.entries) {
    yield Marco(data, TipoMarco.testes, 'Testes de desempenho', linhas.join('\n'));
  }
}

Iterable<Marco> _constancia(List<SessaoCompleta> finalizadas) sync* {
  final datas = [for (final s in finalizadas) if (statusFeitos.contains(s.sessao.status)) s.sessao.data]..sort();
  for (final n in marcosConstancia) {
    if (datas.length >= n) yield Marco(datas[n - 1], TipoMarco.constancia, '$nª sessão feita');
  }
}

/// Junta os textos não nulos com " · "; null se não sobrar nenhum.
String? _juntar(List<String?> partes) {
  final texto = partes.whereType<String>().join(' · ');
  return texto.isEmpty ? null : texto;
}

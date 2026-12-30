import 'package:drift/drift.dart';

import '../evolucao/estatisticas.dart';
import '../evolucao/linha_do_tempo.dart' as tempo;
import '../modelos/desempenho.dart';
import '../modelos/exercicio.dart';
import '../modelos/kendo.dart';
import '../modelos/progressao.dart';
import '../modelos/sessao.dart';
import 'banco.dart';

/// Dados do painel: todas as sessões (para aderência e semanas), as
/// finalizadas com séries e os exercícios por id.
class DadosEvolucao {
  final List<Sessao> sessoes;
  final List<SessaoCompleta> finalizadas;
  final Map<String, Exercicio> exercicios;
  final List<TesteDesempenho> testes;

  /// Eventos de Kendo a partir de hoje (para o lembrete dos testes).
  final List<EventoKendo> eventos;

  /// Respostas do keiko, com as modalidades (D-048).
  final List<PresencaKeiko> presencas;

  const DadosEvolucao(this.sessoes, this.finalizadas, this.exercicios,
      {this.testes = const [], this.eventos = const [], this.presencas = const []});
}

class EvolucaoRepositorio {
  final BancoTreino _db;
  EvolucaoRepositorio(this._db);

  Future<DadosEvolucao> carregar({DateTime? hoje}) async {
    final agora = hoje ?? DateTime.now();
    final sessoes = await (_db.select(_db.sessoes)..orderBy([(s) => OrderingTerm.asc(s.data)])).get();
    final idsFeitas = [for (final s in sessoes) if (statusFeitos.contains(s.status)) s.id];
    final registros = await (_db.select(_db.registrosSerie)
          ..where((r) => r.sessaoId.isIn(idsFeitas))
          ..orderBy([(r) => OrderingTerm.asc(r.ordemItem), (r) => OrderingTerm.asc(r.numero)]))
        .get();
    final porSessao = <String, List<RegistroSerie>>{};
    for (final r in registros) {
      (porSessao[r.sessaoId] ??= []).add(r);
    }
    final exercicios = {for (final e in await _db.select(_db.exercicios).get()) e.id: e};
    return DadosEvolucao(
      sessoes,
      [
        for (final s in sessoes)
          if (statusFeitos.contains(s.status)) SessaoCompleta(s, porSessao[s.id] ?? const []),
      ],
      exercicios,
      testes: await (_db.select(_db.testesDesempenho)..orderBy([(t) => OrderingTerm.asc(t.data)])).get(),
      eventos: await (_db.select(_db.eventosKendo)
            ..where((e) => e.data.isBiggerOrEqualValue(DateTime(agora.year, agora.month, agora.day))))
          .get(),
      presencas: await _db.select(_db.presencasKeiko).get(),
    );
  }

  /// Carrega agora e de novo sempre que sessões, séries, exercícios, testes,
  /// eventos ou presenças no keiko mudam.
  Stream<DadosEvolucao> observar({DateTime? hoje}) async* {
    yield await carregar(hoje: hoje);
    await for (final _ in _db.tableUpdates(
        TableUpdateQuery.onAllTables([_db.sessoes, _db.registrosSerie, _db.exercicios, _db.testesDesempenho, _db.eventosKendo, _db.presencasKeiko]))) {
      yield await carregar(hoje: hoje);
    }
  }

  /// Marcos da linha do tempo até [hoje], do mais recente ao mais antigo.
  Future<List<tempo.Marco>> linhaDoTempo(DateTime hoje) async {
    final dados = await carregar(hoje: hoje);
    return tempo.linhaDoTempo(
      finalizadas: dados.finalizadas,
      exercicios: dados.exercicios,
      sugestoes: await (_db.select(_db.sugestoesProgressao)
            ..where((s) => s.status.equalsValue(StatusSugestao.aceita)))
          .get(),
      eventos: await _db.select(_db.eventosKendo).get(),
      testes: await _db.select(_db.testesDesempenho).get(),
      dores: await _db.select(_db.registrosDor).get(),
      hoje: hoje,
    );
  }

  /// Sessões finalizadas com as séries de [exercicioId] (só as dele).
  Future<List<SessaoCompleta>> historicoExercicio(String exercicioId) async {
    final q = _db.select(_db.registrosSerie).join([
      innerJoin(_db.sessoes, _db.sessoes.id.equalsExp(_db.registrosSerie.sessaoId)),
    ])
      ..where(_db.registrosSerie.exercicioId.equals(exercicioId) & _db.sessoes.status.isInValues(statusFeitos))
      ..orderBy([OrderingTerm.asc(_db.sessoes.data), OrderingTerm.asc(_db.registrosSerie.numero)]);
    final linhas = await q.get();
    final sessoes = <String, Sessao>{};
    final porSessao = <String, List<RegistroSerie>>{};
    for (final l in linhas) {
      final s = l.readTable(_db.sessoes);
      sessoes[s.id] = s;
      (porSessao[s.id] ??= []).add(l.readTable(_db.registrosSerie));
    }
    return [for (final s in sessoes.values) SessaoCompleta(s, porSessao[s.id]!)];
  }
}

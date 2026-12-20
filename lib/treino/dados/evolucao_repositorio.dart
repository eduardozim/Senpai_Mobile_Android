import 'package:drift/drift.dart';

import '../evolucao/estatisticas.dart';
import '../modelos/exercicio.dart';
import '../modelos/sessao.dart';
import 'banco.dart';

/// Dados do painel: todas as sessões (para aderência e semanas), as
/// finalizadas com séries e os exercícios por id.
class DadosEvolucao {
  final List<Sessao> sessoes;
  final List<SessaoCompleta> finalizadas;
  final Map<String, Exercicio> exercicios;
  const DadosEvolucao(this.sessoes, this.finalizadas, this.exercicios);
}

class EvolucaoRepositorio {
  final BancoTreino _db;
  EvolucaoRepositorio(this._db);

  Future<DadosEvolucao> carregar() async {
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
    );
  }

  /// Carrega agora e de novo sempre que sessões, séries ou exercícios mudam.
  Stream<DadosEvolucao> observar() async* {
    yield await carregar();
    await for (final _ in _db.tableUpdates(
        TableUpdateQuery.onAllTables([_db.sessoes, _db.registrosSerie, _db.exercicios]))) {
      yield await carregar();
    }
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

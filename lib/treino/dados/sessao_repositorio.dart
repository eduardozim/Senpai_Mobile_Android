import 'package:drift/drift.dart';

import '../modelos/comum.dart';
import '../modelos/enums.dart';
import '../modelos/sessao.dart';
import 'banco.dart';
import 'ficha_repositorio.dart';

class SessaoRepositorio {
  final BancoTreino _db;
  SessaoRepositorio(this._db);

  /// Cria uma sessão planejada para [data] com uma série por linha, copiando
  /// o planejado da ficha nesse momento.
  Future<SessaoCompleta> agendar({required String fichaId, required DateTime data}) async {
    final completa = await FichaRepositorio(_db).obter(fichaId);
    if (completa == null) throw ArgumentError('Ficha não encontrada: $fichaId');
    if (completa.ficha.arquivada) throw StateError('Ficha arquivada não pode ser agendada');
    if (completa.itens.isEmpty) throw StateError('A ficha não tem exercícios');

    final sessao = Sessao(id: novoId(), fichaId: fichaId, data: soData(data));
    final registros = [
      for (final item in completa.itens)
        for (var n = 1; n <= item.series; n++)
          RegistroSerie(
            id: novoId(),
            sessaoId: sessao.id,
            itemFichaId: item.id,
            exercicioId: item.exercicioId,
            ordemItem: item.ordem,
            numero: n,
            objetivo: item.objetivo,
            alvoPlanejado: item.alvo,
            cargaPlanejadaKg: item.cargaKg,
            descansoS: item.descansoS,
          ),
    ];
    await _db.transaction(() async {
      await _db.into(_db.sessoes).insert(sessao.toInsertable());
      await _db.batch((b) => b.insertAll(_db.registrosSerie, registros.map((r) => r.toInsertable())));
    });
    return SessaoCompleta(sessao, registros);
  }

  /// Sessões entre [de] e [ate] (inclusive, por dia), da mais antiga à mais
  /// recente. Sem limites, lista todas.
  Future<List<Sessao>> listar({DateTime? de, DateTime? ate, StatusSessao? status}) {
    final q = _db.select(_db.sessoes)..orderBy([(s) => OrderingTerm.asc(s.data)]);
    if (de != null) q.where((s) => s.data.isBiggerOrEqualValue(soData(de)));
    if (ate != null) q.where((s) => s.data.isSmallerOrEqualValue(soData(ate)));
    if (status != null) q.where((s) => s.status.equalsValue(status));
    return q.get();
  }

  Future<SessaoCompleta?> obter(String id) async {
    final sessao = await (_db.select(_db.sessoes)..where((s) => s.id.equals(id))).getSingleOrNull();
    if (sessao == null) return null;
    final registros = await (_db.select(_db.registrosSerie)
          ..where((r) => r.sessaoId.equals(id))
          ..orderBy([(r) => OrderingTerm.asc(r.ordemItem), (r) => OrderingTerm.asc(r.numero)]))
        .get();
    return SessaoCompleta(sessao, registros);
  }

  Future<void> atualizarSessao(Sessao sessao) async {
    final erro = sessao.validar();
    if (erro != null) throw ArgumentError(erro);
    final ok = await _db.update(_db.sessoes).replace(sessao.toInsertable());
    if (!ok) throw ArgumentError('Sessão não encontrada: ${sessao.id}');
  }

  Future<void> atualizarRegistro(RegistroSerie registro) async {
    final erro = registro.validar();
    if (erro != null) throw ArgumentError(erro);
    final ok = await _db.update(_db.registrosSerie).replace(registro.toInsertable());
    if (!ok) throw ArgumentError('Série não encontrada: ${registro.id}');
  }

  /// Exclui a sessão e as séries dela.
  Future<void> excluir(String id) => (_db.delete(_db.sessoes)..where((s) => s.id.equals(id))).go();
}

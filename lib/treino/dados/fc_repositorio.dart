import 'package:drift/drift.dart';

import '../modelos/wearable.dart';
import 'banco.dart';

/// Resumos de frequência cardíaca das sessões (um por sessão).
class FcRepositorio {
  final BancoTreino _db;
  FcRepositorio(this._db);

  Future<void> salvar(ResumoFc resumo) async {
    final erro = resumo.validar();
    if (erro != null) throw ArgumentError(erro);
    await _db.into(_db.resumosFc).insertOnConflictUpdate(resumo.toInsertable());
  }

  Future<ResumoFc?> obter(String sessaoId) =>
      (_db.select(_db.resumosFc)..where((r) => r.sessaoId.equals(sessaoId))).getSingleOrNull();

  Future<List<ResumoFc>> listar() =>
      (_db.select(_db.resumosFc)..orderBy([(r) => OrderingTerm.asc(r.inicio)])).get();

  Future<void> excluir(String sessaoId) => (_db.delete(_db.resumosFc)..where((r) => r.sessaoId.equals(sessaoId))).go();
}

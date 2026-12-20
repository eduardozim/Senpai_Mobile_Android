import 'package:drift/drift.dart';

import '../modelos/comum.dart';
import '../modelos/desempenho.dart';
import 'banco.dart';

class DesempenhoRepositorio {
  final BancoTreino _db;
  DesempenhoRepositorio(this._db);

  /// Grava uma bateria (todos os resultados de uma vez). Valida tudo antes:
  /// com um valor inválido, nada é gravado.
  Future<void> registrar(List<TesteDesempenho> testes) async {
    for (final t in testes) {
      final erro = t.validar();
      if (erro != null) throw ArgumentError(erro);
    }
    await _db.transaction(() async {
      for (final t in testes) {
        final obs = t.observacao?.trim();
        await _db.into(_db.testesDesempenho).insertOnConflictUpdate(TesteDesempenho(
              id: t.id,
              tipo: t.tipo,
              valor: t.valor,
              data: soData(t.data),
              observacao: (obs == null || obs.isEmpty) ? null : obs,
            ).toInsertable());
      }
    });
  }

  Future<void> excluir(String id) => (_db.delete(_db.testesDesempenho)..where((t) => t.id.equals(id))).go();

  Future<List<TesteDesempenho>> listar() => _consulta().get();

  Stream<List<TesteDesempenho>> observar() => _consulta().watch();

  SimpleSelectStatement<$TestesDesempenhoTable, TesteDesempenho> _consulta() =>
      _db.select(_db.testesDesempenho)..orderBy([(t) => OrderingTerm.asc(t.data), (t) => OrderingTerm.asc(t.id)]);
}

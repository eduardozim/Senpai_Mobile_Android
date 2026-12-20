import 'package:drift/drift.dart';

import '../modelos/progressao.dart';
import 'banco.dart';

/// Registro de dor com o nome do exercício (se houver).
class DorDetalhada {
  final RegistroDor dor;
  final String? nomeExercicio;
  const DorDetalhada(this.dor, this.nomeExercicio);
}

class DorRepositorio {
  final BancoTreino _db;
  DorRepositorio(this._db);

  Future<void> registrar(RegistroDor dor) async {
    final erro = dor.validar();
    if (erro != null) throw ArgumentError(erro);
    final limpo = RegistroDor(
      id: dor.id,
      exercicioId: dor.exercicioId,
      regiao: dor.regiao.trim(),
      intensidade: dor.intensidade,
      data: dor.data,
      observacao: (dor.observacao?.trim().isEmpty ?? true) ? null : dor.observacao!.trim(),
    );
    await _db.into(_db.registrosDor).insertOnConflictUpdate(limpo.toInsertable());
  }

  /// Registros a partir de [desde] (inclusive), do mais recente ao mais antigo.
  Future<List<RegistroDor>> listar({DateTime? desde}) {
    final q = _db.select(_db.registrosDor)..orderBy([(d) => OrderingTerm.desc(d.data)]);
    if (desde != null) q.where((d) => d.data.isBiggerOrEqualValue(desde));
    return q.get();
  }

  /// Todos os registros, do mais recente ao mais antigo, com o nome do exercício.
  Stream<List<DorDetalhada>> observar() {
    final q = _db.select(_db.registrosDor).join([
      leftOuterJoin(_db.exercicios, _db.exercicios.id.equalsExp(_db.registrosDor.exercicioId)),
    ])
      ..orderBy([OrderingTerm.desc(_db.registrosDor.data)]);
    return q.watch().map((linhas) => [
          for (final l in linhas) DorDetalhada(l.readTable(_db.registrosDor), l.readTableOrNull(_db.exercicios)?.nome),
        ]);
  }

  Future<void> excluir(String id) => (_db.delete(_db.registrosDor)..where((d) => d.id.equals(id))).go();
}

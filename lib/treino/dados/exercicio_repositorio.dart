import 'package:drift/drift.dart';

import '../modelos/enums.dart';
import '../modelos/exercicio.dart';
import 'banco.dart';

class ExercicioRepositorio {
  final BancoTreino _db;
  ExercicioRepositorio(this._db);

  /// Exercícios ordenados por nome. [busca] filtra pelo nome, sem diferenciar
  /// maiúsculas nem acentos simples digitados sem acento.
  Future<List<Exercicio>> listar({
    CategoriaExercicio? categoria,
    FocoKendo? foco,
    String? busca,
    bool incluirArquivados = false,
  }) async {
    final q = _db.select(_db.exercicios)
      ..where((e) => incluirArquivados ? const Constant(true) : e.arquivado.equals(false))
      ..orderBy([(e) => OrderingTerm.asc(e.nome.collate(Collate.noCase))]);
    if (categoria != null) q.where((e) => e.categoria.equalsValue(categoria));
    var lista = await q.get();
    if (foco != null) lista = lista.where((e) => e.focos.contains(foco)).toList();
    final termo = busca == null ? '' : _normalizar(busca.trim());
    if (termo.isNotEmpty) lista = lista.where((e) => _normalizar(e.nome).contains(termo)).toList();
    return lista;
  }

  Future<Exercicio?> obter(String id) =>
      (_db.select(_db.exercicios)..where((e) => e.id.equals(id))).getSingleOrNull();

  /// Cria ou atualiza um exercício personalizado. Exercícios do catálogo só
  /// podem ser arquivados ou desarquivados ([arquivar]).
  Future<void> salvar(Exercicio exercicio) async {
    final erro = exercicio.validar();
    if (erro != null) throw ArgumentError(erro);
    final atual = await obter(exercicio.id);
    if (atual != null && !atual.personalizado) {
      throw StateError('Exercícios do catálogo não podem ser editados');
    }
    if (!exercicio.personalizado) {
      throw ArgumentError('Exercício salvo pelo usuário precisa ser personalizado');
    }
    await _db.into(_db.exercicios).insertOnConflictUpdate(exercicio.toInsertable());
  }

  /// Arquivar esconde o exercício das listas sem apagar o histórico.
  Future<void> arquivar(String id, {bool arquivado = true}) async {
    final n = await (_db.update(_db.exercicios)..where((e) => e.id.equals(id)))
        .write(ExerciciosCompanion(arquivado: Value(arquivado)));
    if (n == 0) throw ArgumentError('Exercício não encontrado: $id');
  }

  static String _normalizar(String s) {
    const de = 'áàâãäéèêëíìîïóòôõöúùûüç';
    const para = 'aaaaaeeeeiiiiooooouuuuc';
    final buffer = StringBuffer();
    for (final ch in s.toLowerCase().split('')) {
      final i = de.indexOf(ch);
      buffer.write(i >= 0 ? para[i] : ch);
    }
    return buffer.toString();
  }
}

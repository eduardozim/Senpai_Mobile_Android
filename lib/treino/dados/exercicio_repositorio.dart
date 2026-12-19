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
  }) async =>
      filtrar(await _consulta(incluirArquivados).get(), categoria: categoria, foco: foco, busca: busca);

  /// Como [listar], mas emite de novo sempre que a tabela muda.
  Stream<List<Exercicio>> observar({bool incluirArquivados = false}) => _consulta(incluirArquivados).watch();

  SimpleSelectStatement<$ExerciciosTable, Exercicio> _consulta(bool incluirArquivados) => _db.select(_db.exercicios)
    ..where((e) => incluirArquivados ? const Constant(true) : e.arquivado.equals(false))
    ..orderBy([(e) => OrderingTerm.asc(e.nome.collate(Collate.noCase))]);

  /// Filtros aplicados em memória (o catálogo é pequeno).
  static List<Exercicio> filtrar(
    List<Exercicio> lista, {
    CategoriaExercicio? categoria,
    FocoKendo? foco,
    String? busca,
  }) {
    final termo = busca == null ? '' : _normalizar(busca.trim());
    return lista
        .where((e) =>
            (categoria == null || e.categoria == categoria) &&
            (foco == null || e.focos.contains(foco)) &&
            (termo.isEmpty || _normalizar(e.nome).contains(termo)))
        .toList();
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

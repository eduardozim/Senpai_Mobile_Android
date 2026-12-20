import 'package:drift/drift.dart';

import '../modelos/enums.dart';
import '../modelos/exercicio.dart';
import '../leitura/busca_exercicio.dart';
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

  /// Filtros aplicados em memória (o catálogo é pequeno). A busca olha o
  /// nome e os outros nomes, sem diferenciar maiúsculas nem acentos, e aceita
  /// nomes aproximados ("agachamenlo"); com busca, os mais parecidos vêm
  /// primeiro.
  static List<Exercicio> filtrar(
    List<Exercicio> lista, {
    CategoriaExercicio? categoria,
    FocoKendo? foco,
    String? busca,
  }) {
    final termo = busca == null ? '' : normalizarTexto(busca);
    final filtrados = lista.where((e) =>
        (categoria == null || e.categoria == categoria) && (foco == null || e.focos.contains(foco)));
    if (termo.isEmpty) return filtrados.toList();
    final notas = <Exercicio, double>{};
    for (final e in filtrados) {
      final nota = normalizarTexto(e.nome).contains(termo)
          ? 2.0
          : e.sinonimos.any((s) => normalizarTexto(s).contains(termo))
              ? 1.5
              : termo.length >= 3
                  ? avaliarExercicio(termo, e).nota
                  : 0.0;
      if (nota >= 0.75) notas[e] = nota;
    }
    return notas.keys.toList()
      ..sort((a, b) {
        final c = notas[b]!.compareTo(notas[a]!);
        return c != 0 ? c : a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
      });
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
}

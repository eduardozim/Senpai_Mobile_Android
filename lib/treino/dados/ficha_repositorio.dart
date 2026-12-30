import 'package:drift/drift.dart';

import '../modelos/comum.dart';
import '../modelos/ficha.dart';
import 'banco.dart';

class FichaRepositorio {
  final BancoTreino _db;
  FichaRepositorio(this._db);

  /// Fichas ordenadas por nome, sem os itens.
  Future<List<FichaTreino>> listar({bool incluirArquivadas = false}) => _consulta(incluirArquivadas).get();

  /// Como [listar], mas emite de novo sempre que a tabela muda.
  Stream<List<FichaTreino>> observar({bool incluirArquivadas = false}) => _consulta(incluirArquivadas).watch();

  SimpleSelectStatement<$FichasTable, FichaTreino> _consulta(bool incluirArquivadas) => _db.select(_db.fichas)
    ..where((f) => incluirArquivadas ? const Constant(true) : f.arquivada.equals(false))
    ..orderBy([(f) => OrderingTerm.asc(f.nome.collate(Collate.noCase))]);

  Future<FichaCompleta?> obter(String id) async {
    final ficha = await (_db.select(_db.fichas)..where((f) => f.id.equals(id))).getSingleOrNull();
    if (ficha == null) return null;
    final itens = await (_db.select(_db.itensFicha)
          ..where((i) => i.fichaId.equals(id))
          ..orderBy([(i) => OrderingTerm.asc(i.ordem)]))
        .get();
    return FichaCompleta(ficha, itens);
  }

  /// Grava a ficha e os itens na ordem da lista (a `ordem` é renumerada a
  /// partir de 0). Itens que saíram da lista são removidos. Sessões já
  /// agendadas não mudam: elas guardam a própria cópia do planejado.
  Future<FichaCompleta> salvar(FichaCompleta completa) async {
    final erro = completa.validar();
    if (erro != null) throw ArgumentError(erro);
    final ficha = completa.ficha;
    final normalizados = normalizarGrupos(completa.itens);
    final itens = [
      for (var i = 0; i < normalizados.length; i++) normalizados[i].copyWith(fichaId: ficha.id, ordem: i),
    ];
    final ids = itens.map((i) => i.id).toSet();
    if (ids.length != itens.length) throw ArgumentError('Itens com id repetido');

    await _db.transaction(() async {
      // Upsert (e não replace): replace apagaria os itens pelo cascade.
      await _db.into(_db.fichas).insertOnConflictUpdate(ficha.toInsertable());
      await (_db.delete(_db.itensFicha)
            ..where((i) => i.fichaId.equals(ficha.id) & i.id.isNotIn(ids)))
          .go();
      for (final item in itens) {
        await _db.into(_db.itensFicha).insertOnConflictUpdate(item.toInsertable());
      }
    });
    return FichaCompleta(ficha, itens);
  }

  /// Cópia da ficha com novos ids, para variar um treino sem perder o original.
  Future<FichaCompleta> duplicar(String id, {required String novoNome}) async {
    final original = await obter(id);
    if (original == null) throw ArgumentError('Ficha não encontrada: $id');
    final novoFichaId = novoId();
    final copia = FichaCompleta(
      FichaTreino(
        id: novoFichaId,
        nome: novoNome,
        foco: original.ficha.foco,
        origem: original.ficha.origem,
        criadaEm: DateTime.now(),
      ),
      [
        for (final item in original.itens)
          ItemFicha(
            id: novoId(),
            fichaId: novoFichaId,
            exercicioId: item.exercicioId,
            ordem: item.ordem,
            objetivo: item.objetivo,
            series: item.series,
            alvo: item.alvo,
            faixaMin: item.faixaMin,
            faixaMax: item.faixaMax,
            cargaKg: item.cargaKg,
            descansoS: item.descansoS,
            grupo: item.grupo,
            cadaLado: item.cadaLado,
          ),
      ],
    );
    return salvar(copia);
  }

  Future<void> arquivar(String id, {bool arquivada = true}) async {
    final n = await (_db.update(_db.fichas)..where((f) => f.id.equals(id)))
        .write(FichasCompanion(arquivada: Value(arquivada)));
    if (n == 0) throw ArgumentError('Ficha não encontrada: $id');
  }

  /// Guarda os dias da semana em que a ficha foi agendada.
  Future<void> definirDias(String id, Set<int> dias) => (_db.update(_db.fichas)..where((f) => f.id.equals(id)))
      .write(FichasCompanion(diasSemana: Value(dias)));

  /// Muda o fim da validade.
  Future<void> estenderValidade(String id, DateTime fim) => (_db.update(_db.fichas)..where((f) => f.id.equals(id)))
      .write(FichasCompanion(fim: Value(soData(fim))));

  Future<bool> temSessoes(String id) async {
    final q = _db.selectOnly(_db.sessoes)
      ..addColumns([_db.sessoes.id.count()])
      ..where(_db.sessoes.fichaId.equals(id));
    final n = await q.map((r) => r.read(_db.sessoes.id.count())).getSingle();
    return (n ?? 0) > 0;
  }

  /// Exclui uma ficha sem sessões. Com sessões, ela deve ser arquivada para
  /// não perder o histórico.
  Future<void> excluir(String id) async {
    if (await temSessoes(id)) {
      throw StateError('A ficha tem sessões registradas: arquive em vez de excluir');
    }
    await (_db.delete(_db.fichas)..where((f) => f.id.equals(id))).go();
  }
}

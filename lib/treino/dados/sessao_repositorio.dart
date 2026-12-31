import 'package:drift/drift.dart';

import '../agenda/fila_treinos.dart';
import '../modelos/comum.dart';
import '../modelos/enums.dart';
import '../modelos/ficha.dart';
import '../modelos/sessao.dart';
import 'banco.dart';
import 'ficha_repositorio.dart';
import 'kendo_repositorio.dart';

/// Linha da agenda: a sessão, o nome da ficha e o progresso das séries.
class ResumoSessao {
  final Sessao sessao;
  final FichaTreino ficha;
  final int totalSeries;
  final int seriesConcluidas;

  const ResumoSessao(this.sessao, this.ficha, this.totalSeries, this.seriesConcluidas);

  String get nomeFicha => ficha.nome;

  /// O treino está marcado para depois do fim da validade da ficha.
  bool get foraDaValidade => ficha.fim != null && sessao.data.isAfter(ficha.fim!);
}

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

  /// Agenda [fichaId] em todas as [datas] de uma vez (repetição semanal). Com
  /// [diasSemana], guarda a programação na ficha.
  Future<List<SessaoCompleta>> agendarVarias({
    required String fichaId,
    required List<DateTime> datas,
    Set<int>? diasSemana,
  }) async {
    if (datas.isEmpty) throw ArgumentError('Nenhuma data escolhida');
    return _db.transaction(() async {
      if (diasSemana != null) await FichaRepositorio(_db).definirDias(fichaId, diasSemana);
      return [
        for (final d in datas) await agendar(fichaId: fichaId, data: d),
      ];
    });
  }

  /// Deixa um treino por dia e passa os que ficaram para trás para os
  /// próximos dias de treino ([organizarFila], D-047). Devolve null se nada
  /// mudou.
  Future<AjusteFila?> organizar(DateTime hoje) => _db.transaction(() async {
        final dia = soData(hoje);
        final todas = await listar();
        bool pendente(Sessao s) => s.status == StatusSessao.planejada || s.status == StatusSessao.andamento;
        final fila = todas.where(pendente).toList();
        if (fila.isEmpty) return null;
        final fichas = {for (final f in await _db.select(_db.fichas).get()) f.id: f};
        final mudancas = organizarFila(
          fila,
          hoje: dia,
          diasSemana: _diasDeTreino(fila, fichas, (await KendoRepositorio(_db).perfil()).diasTreino),
          ocupados: {for (final s in todas) if (!pendente(s) && !s.data.isBefore(dia)) s.data},
        );
        if (mudancas.isEmpty) return null;
        AjusteFila? ajuste;
        for (final s in fila) {
          final nova = mudancas[s.id];
          if (nova == null) continue;
          // Treino já começado não é falta.
          final faltou = s.data.isBefore(dia) && s.status == StatusSessao.planejada;
          await atualizarSessao(s.copyWith(data: nova, faltas: faltou ? [...s.faltas, s.data] : null));
          ajuste ??= AjusteFila(
            nomeFicha: fichas[s.fichaId]?.nome ?? '',
            de: s.data,
            para: nova,
            total: mudancas.length,
          );
        }
        return ajuste;
      });

  /// Ficha de cada dia com treino entre [hoje] e [dias] dias depois, como a
  /// Agenda mostraria em cada um se nada fosse feito até lá (D-049). Não grava
  /// nada. O treino de hoje já começado fica de fora.
  Future<Map<DateTime, String>> proximosTreinos(DateTime hoje, int dias) async {
    final h = soData(hoje);
    final todas = await listar();
    bool pendente(Sessao s) => s.status == StatusSessao.planejada || s.status == StatusSessao.andamento;
    final fila = todas.where(pendente).toList();
    if (fila.isEmpty) return const {};
    final fichas = {for (final f in await _db.select(_db.fichas).get()) f.id: f};
    final diasSemana = _diasDeTreino(fila, fichas, (await KendoRepositorio(_db).perfil()).diasTreino);
    final ocupados = {for (final s in todas) if (!pendente(s) && !s.data.isBefore(h)) s.data};
    final treinos = <DateTime, String>{};
    for (var i = 0; i < dias; i++) {
      final dia = DateTime(h.year, h.month, h.day + i);
      final mudancas = organizarFila(fila, hoje: dia, diasSemana: diasSemana, ocupados: ocupados);
      final s = fila.where((s) => (mudancas[s.id] ?? s.data) == dia).firstOrNull;
      if (s == null || (i == 0 && s.status == StatusSessao.andamento)) continue;
      treinos[dia] = fichas[s.fichaId]?.nome ?? 'treino';
    }
    return treinos;
  }

  /// Dias de treino: os da programação das fichas na fila; sem ela (fichas
  /// agendadas antes da D-047), os das datas marcadas; com uma data só, os do
  /// perfil.
  static Set<int> _diasDeTreino(List<Sessao> fila, Map<String, FichaTreino> fichas, Set<int> perfil) {
    final programados = {for (final s in fila) ...?fichas[s.fichaId]?.diasSemana};
    if (programados.isNotEmpty) return programados;
    final marcados = {for (final s in fila) s.data.weekday};
    return marcados.length < 2 && perfil.isNotEmpty ? perfil : marcados;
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

  /// Última carga usada em cada exercício, nas séries concluídas.
  Future<Map<String, double>> ultimasCargas() async {
    final q = _db.select(_db.registrosSerie).join([
      innerJoin(_db.sessoes, _db.sessoes.id.equalsExp(_db.registrosSerie.sessaoId)),
    ])
      ..where(_db.registrosSerie.concluida.equals(true))
      ..orderBy([OrderingTerm.asc(_db.sessoes.data), OrderingTerm.asc(_db.registrosSerie.numero)]);
    final cargas = <String, double>{};
    for (final linha in await q.get()) {
      final r = linha.readTable(_db.registrosSerie);
      final carga = r.cargaFeitaKg ?? r.cargaPlanejadaKg;
      if (carga != null && carga > 0) cargas[r.exercicioId] = carga;
    }
    return cargas;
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

  /// Todas as sessões com nome da ficha e progresso, da mais antiga à mais
  /// recente. Emite de novo quando sessões, séries ou fichas mudam.
  Stream<List<ResumoSessao>> observarResumos() {
    final total = _db.registrosSerie.id.count();
    final feitas = _db.registrosSerie.concluida.cast<int>().sum();
    final q = _db.select(_db.sessoes).join([
      innerJoin(_db.fichas, _db.fichas.id.equalsExp(_db.sessoes.fichaId)),
      leftOuterJoin(_db.registrosSerie, _db.registrosSerie.sessaoId.equalsExp(_db.sessoes.id)),
    ])
      ..addColumns([total, feitas])
      ..groupBy([_db.sessoes.id])
      ..orderBy([OrderingTerm.asc(_db.sessoes.data)]);
    return q.watch().map((linhas) => [
          for (final l in linhas)
            ResumoSessao(
              l.readTable(_db.sessoes),
              l.readTable(_db.fichas),
              l.read(total) ?? 0,
              l.read(feitas) ?? 0,
            ),
        ]);
  }

  /// Marca como em andamento na primeira série feita (não mexe em sessões já
  /// finalizadas).
  Future<void> iniciar(String id) async {
    await (_db.update(_db.sessoes)..where((s) => s.id.equals(id) & s.status.equalsValue(StatusSessao.planejada)))
        .write(SessoesCompanion(status: const Value(StatusSessao.andamento), iniciadaEm: Value(DateTime.now())));
  }

  /// Finaliza: concluída se todas as séries foram feitas, parcial se alguma,
  /// pulada se nenhuma.
  Future<Sessao> finalizar(String id, {int? rpe, String? observacao}) async {
    final completa = await obter(id);
    if (completa == null) throw ArgumentError('Sessão não encontrada: $id');
    final feitas = completa.seriesConcluidas;
    final status = feitas == 0
        ? StatusSessao.pulada
        : (feitas == completa.totalSeries ? StatusSessao.concluida : StatusSessao.parcial);
    final obs = observacao?.trim();
    final s = completa.sessao;
    final finalizada = Sessao(
      id: s.id,
      fichaId: s.fichaId,
      data: s.data,
      status: status,
      iniciadaEm: s.iniciadaEm,
      concluidaEm: DateTime.now(),
      rpeSessao: rpe,
      observacao: (obs == null || obs.isEmpty) ? null : obs,
      faltas: s.faltas,
    );
    await atualizarSessao(finalizada);
    return finalizada;
  }

  Future<void> pular(String id) => _definirStatus(id, StatusSessao.pulada);

  /// Muda a data. Uma sessão pulada volta a ficar planejada; a que já tinha
  /// passado do dia (antes de [hoje]) guarda a falta.
  Future<void> reagendar(String id, DateTime data, {DateTime? hoje}) async {
    final s = (await obter(id))?.sessao;
    if (s == null) throw ArgumentError('Sessão não encontrada: $id');
    await atualizarSessao(s.copyWith(
      data: data,
      status: s.status == StatusSessao.pulada ? StatusSessao.planejada : null,
      faltas: s.status == StatusSessao.planejada &&
              s.data.isBefore(soData(hoje ?? DateTime.now())) &&
              soData(data).isAfter(s.data)
          ? [...s.faltas, s.data]
          : null,
    ));
  }

  Future<void> _definirStatus(String id, StatusSessao status) async {
    final n = await (_db.update(_db.sessoes)..where((s) => s.id.equals(id)))
        .write(SessoesCompanion(status: Value(status)));
    if (n == 0) throw ArgumentError('Sessão não encontrada: $id');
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

import 'package:drift/drift.dart';

import '../modelos/comum.dart';
import '../modelos/enums.dart';
import '../modelos/kendo.dart';
import '../modelos/progressao.dart';
import '../modelos/sessao.dart';
import '../progressao/regras_kendo.dart';
import '../progressao/regras_progressao.dart';
import 'banco.dart';
import 'dor_repositorio.dart';
import 'ficha_repositorio.dart';

/// Sugestão com os nomes do exercício e da ficha, para exibir.
class SugestaoDetalhada {
  final SugestaoProgressao sugestao;
  final String? nomeExercicio;
  final TipoMedida? tipoMedida;
  final String? nomeFicha;
  const SugestaoDetalhada(this.sugestao, this.nomeExercicio, this.tipoMedida, this.nomeFicha);
}

/// O que a finalização de uma sessão gerou.
class ResultadoGeracao {
  final List<SugestaoProgressao> novas;

  /// Avisos de progressão bloqueada por dor, um por exercício.
  final List<String> avisos;
  const ResultadoGeracao(this.novas, this.avisos);

  bool get vazio => novas.isEmpty && avisos.isEmpty;
}

/// Resultado de aceitar uma sugestão.
class ResultadoAceite {
  /// false se a sugestão ficou obsoleta (o item mudou ou saiu da ficha).
  final bool aplicada;
  final int sessoesAtualizadas;
  final String mensagem;
  const ResultadoAceite(this.aplicada, this.sessoesAtualizadas, this.mensagem);
}

class SugestaoRepositorio {
  final BancoTreino _db;
  SugestaoRepositorio(this._db);

  static const _finalizadas = [StatusSessao.concluida, StatusSessao.parcial];

  /// Quantas sessões anteriores da ficha entram na avaliação.
  static const _historicoMax = 12;

  /// Roda as regras para cada item da ficha da sessão finalizada e grava as
  /// sugestões novas. Itens com sugestão pendente são pulados.
  Future<ResultadoGeracao> gerarParaSessao(String sessaoId, {DateTime? hoje}) async {
    final agora = hoje ?? DateTime.now();
    final sessao = await (_db.select(_db.sessoes)..where((s) => s.id.equals(sessaoId))).getSingleOrNull();
    if (sessao == null || !_finalizadas.contains(sessao.status)) return const ResultadoGeracao([], []);
    final ficha = await FichaRepositorio(_db).obter(sessao.fichaId);
    if (ficha == null) return const ResultadoGeracao([], []);

    final sessoes = await (_db.select(_db.sessoes)
          ..where((s) => s.fichaId.equals(sessao.fichaId) & s.status.isInValues(_finalizadas))
          ..orderBy([(s) => OrderingTerm.desc(s.data), (s) => OrderingTerm.desc(s.concluidaEm)])
          ..limit(_historicoMax))
        .get();
    final registros = await (_db.select(_db.registrosSerie)
          ..where((r) => r.sessaoId.isIn(sessoes.map((s) => s.id)))
          ..orderBy([(r) => OrderingTerm.asc(r.numero)]))
        .get();
    final dores = await DorRepositorio(_db)
        .listar(desde: DateTime(agora.year, agora.month, agora.day - RegrasProgressao.diasBloqueioDor));
    final pendentes = await (_db.select(_db.sugestoesProgressao)
          ..where((s) => s.status.equalsValue(StatusSugestao.pendente)))
        .get();
    final exercicios = {for (final e in await _db.select(_db.exercicios).get()) e.id: e};

    final novas = <SugestaoProgressao>[];
    final avisos = <String>[];
    final shiai = await avaliarShiai(hoje: agora, sessaoId: sessaoId);
    if (shiai != null) novas.add(shiai);

    // Na janela de shiai não se progride nem se sugere semana leve (D-021).
    final suspensao = RegrasKendo.motivoSuspensao(await _eventos(agora), agora);
    if (suspensao != null) {
      avisos.add(suspensao);
      return ResultadoGeracao(novas, avisos);
    }

    for (final item in ficha.itens) {
      final exercicio = exercicios[item.exercicioId];
      if (exercicio == null || pendentes.any((p) => p.itemFichaId == item.id)) continue;
      final historico = [
        for (final s in sessoes)
          SessaoDoItem(
            data: s.data,
            rpeSessao: s.rpeSessao,
            series: registros.where((r) => r.sessaoId == s.id && r.itemFichaId == item.id).toList(),
          ),
      ];
      final resultado = RegrasProgressao.avaliar(
        item: item,
        categoria: exercicio.categoria,
        historico: historico,
        dores: dores,
        hoje: agora,
      );
      switch (resultado) {
        case Propor():
          novas.add(SugestaoProgressao(
            id: novoId(),
            fichaId: ficha.ficha.id,
            itemFichaId: item.id,
            exercicioId: item.exercicioId,
            sessaoId: sessaoId,
            tipo: resultado.tipo,
            regra: resultado.regra,
            motivo: resultado.motivo,
            de: ValoresItem.deItem(item),
            para: resultado.para,
            criadaEm: agora,
          ));
        case Bloqueado():
          avisos.add('${exercicio.nome}: ${resultado.motivo}');
        case Manter():
          break;
      }
    }

    final deload = await _avaliarDeload(agora, pendentes);
    if (deload != null) {
      novas.add(SugestaoProgressao(
        id: novoId(),
        sessaoId: sessaoId,
        tipo: deload.tipo,
        regra: deload.regra,
        motivo: deload.motivo,
        criadaEm: agora,
      ));
    }

    final itens = novas.where((n) => n.tipo != TipoSugestao.shiai);
    await _db.batch((b) => b.insertAll(_db.sugestoesProgressao, itens.map((s) => s.toInsertable())));
    return ResultadoGeracao(novas, avisos);
  }

  Future<List<EventoKendo>> _eventos(DateTime agora) => (_db.select(_db.eventosKendo)
        ..where((e) => e.data.isBiggerOrEqualValue(DateTime(agora.year, agora.month, agora.day))))
      .get();

  /// Grava a sugestão de semana de shiai se houver shiai na janela de
  /// redução ainda sem sugestão. Chamada ao
  /// finalizar sessão, ao salvar um shiai e ao abrir a agenda.
  Future<SugestaoProgressao?> avaliarShiai({DateTime? hoje, String? sessaoId}) async {
    final agora = hoje ?? DateTime.now();
    final ja = await (_db.selectOnly(_db.sugestoesProgressao)
          ..addColumns([_db.sugestoesProgressao.eventoId])
          ..where(_db.sugestoesProgressao.tipo.equalsValue(TipoSugestao.shiai)))
        .map((r) => r.read(_db.sugestoesProgressao.eventoId))
        .get();
    final eventos = await _eventos(agora);
    final proposta = RegrasKendo.avaliarShiai(
      eventos: eventos,
      shiaisComSugestao: ja.whereType<String>().toSet(),
      hoje: agora,
    );
    if (proposta == null) return null;
    final shiai = RegrasKendo.shiaiDaJanela(eventos, agora)!;
    final sugestao = SugestaoProgressao(
      id: novoId(),
      sessaoId: sessaoId,
      eventoId: shiai.id,
      tipo: proposta.tipo,
      regra: proposta.regra,
      motivo: proposta.motivo,
      criadaEm: agora,
    );
    await _db.into(_db.sugestoesProgressao).insert(sugestao.toInsertable());
    return sugestao;
  }

  Future<Propor?> _avaliarDeload(DateTime agora, List<SugestaoProgressao> pendentes) async {
    if (pendentes.any((p) => p.tipo == TipoSugestao.deload)) return null;
    final datas = await (_db.selectOnly(_db.sessoes)
          ..addColumns([_db.sessoes.data])
          ..where(_db.sessoes.status.isInValues(_finalizadas)))
        .map((r) => r.read(_db.sessoes.data)!)
        .get();
    final anteriores = await (_db.select(_db.sugestoesProgressao)
          ..where((s) => s.tipo.equalsValue(TipoSugestao.deload))
          ..orderBy([(s) => OrderingTerm.desc(s.criadaEm)]))
        .get();
    final ultimaAceita = anteriores.where((s) => s.status == StatusSugestao.aceita).firstOrNull;
    return RegrasProgressao.avaliarDeload(
      datasTreinos: datas,
      ultimaSemanaLeve: ultimaAceita?.respondidaEm ?? ultimaAceita?.criadaEm,
      ultimaSugestao: anteriores.firstOrNull?.criadaEm,
      hoje: agora,
    );
  }

  Future<SugestaoProgressao?> obter(String id) =>
      (_db.select(_db.sugestoesProgressao)..where((s) => s.id.equals(id))).getSingleOrNull();

  /// Todas as sugestões, da mais recente à mais antiga, com nomes.
  Stream<List<SugestaoDetalhada>> observar() {
    final q = _db.select(_db.sugestoesProgressao).join([
      leftOuterJoin(_db.exercicios, _db.exercicios.id.equalsExp(_db.sugestoesProgressao.exercicioId)),
      leftOuterJoin(_db.fichas, _db.fichas.id.equalsExp(_db.sugestoesProgressao.fichaId)),
    ])
      ..orderBy([OrderingTerm.desc(_db.sugestoesProgressao.criadaEm)]);
    return q.watch().map((linhas) => [
          for (final l in linhas)
            SugestaoDetalhada(
              l.readTable(_db.sugestoesProgressao),
              l.readTableOrNull(_db.exercicios)?.nome,
              l.readTableOrNull(_db.exercicios)?.tipoMedida,
              l.readTableOrNull(_db.fichas)?.nome,
            ),
        ]);
  }

  Stream<int> observarPendentes() {
    final n = _db.sugestoesProgressao.id.count();
    final q = _db.selectOnly(_db.sugestoesProgressao)
      ..addColumns([n])
      ..where(_db.sugestoesProgressao.status.equalsValue(StatusSugestao.pendente));
    return q.map((r) => r.read(n) ?? 0).watchSingle();
  }

  Future<void> recusar(String id, {DateTime? quando}) async {
    final s = await _pendente(id);
    await _responder(s, StatusSugestao.recusada, quando ?? DateTime.now());
  }

  /// Aplica a sugestão: muda o item da ficha e as sessões ainda planejadas
  /// dessa ficha (D-012). O histórico não muda. A semana leve reduz as
  /// séries das sessões planejadas dos próximos 7 dias, sem mexer na ficha.
  Future<ResultadoAceite> aceitar(String id, {DateTime? hoje}) async {
    final agora = hoje ?? DateTime.now();
    final s = await _pendente(id);
    if (s.tipo == TipoSugestao.deload) return _aceitarDeload(s, agora);
    if (s.tipo == TipoSugestao.shiai) return _aceitarShiai(s, agora);

    final itemId = s.itemFichaId;
    final item = itemId == null
        ? null
        : await (_db.select(_db.itensFicha)..where((i) => i.id.equals(itemId))).getSingleOrNull();
    if (item == null || s.de == null || s.para == null || !s.de!.igualA(item)) {
      await _responder(s, StatusSugestao.obsoleta, agora);
      return const ResultadoAceite(false, 0, 'O exercício mudou na ficha depois da sugestão. Ela foi descartada.');
    }
    if (s.para == s.de) {
      await _responder(s, StatusSugestao.aceita, agora);
      return const ResultadoAceite(true, 0, 'Sugestão anotada. Troque a variação quando for treinar.');
    }

    final novo = s.para!.aplicarEm(item);
    final erro = novo.validar();
    if (erro != null) throw ArgumentError(erro);

    var atualizadas = 0;
    await _db.transaction(() async {
      await _db.update(_db.itensFicha).replace(novo.toInsertable());
      final planejadas = await (_db.select(_db.sessoes)
            ..where((x) => x.fichaId.equals(item.fichaId) & x.status.equalsValue(StatusSessao.planejada)))
          .get();
      for (final sessao in planejadas) {
        if (await _ajustarSessao(sessao.id, novo.id, s.para!)) atualizadas++;
      }
      await _responder(s, StatusSugestao.aceita, agora);
    });
    final plural = atualizadas == 1 ? 'sessão agendada atualizada' : 'sessões agendadas atualizadas';
    return ResultadoAceite(true, atualizadas, 'Ficha atualizada. $atualizadas $plural.');
  }

  /// Muda o planejado das séries do item numa sessão planejada e acerta o
  /// número de séries. Devolve false se a sessão não tem o item.
  Future<bool> _ajustarSessao(String sessaoId, String itemId, ValoresItem para) async {
    final series = await (_db.select(_db.registrosSerie)
          ..where((r) => r.sessaoId.equals(sessaoId) & r.itemFichaId.equals(itemId))
          ..orderBy([(r) => OrderingTerm.asc(r.numero)]))
        .get();
    if (series.isEmpty) return false;
    await (_db.update(_db.registrosSerie)
          ..where((r) => r.sessaoId.equals(sessaoId) & r.itemFichaId.equals(itemId)))
        .write(RegistrosSerieCompanion(
      alvoPlanejado: Value(para.alvo),
      cargaPlanejadaKg: Value(para.cargaKg),
      descansoS: Value(para.descansoS),
    ));
    await (_db.delete(_db.registrosSerie)
          ..where((r) =>
              r.sessaoId.equals(sessaoId) & r.itemFichaId.equals(itemId) & r.numero.isBiggerThanValue(para.series)))
        .go();
    final base = series.first;
    for (var n = series.length + 1; n <= para.series; n++) {
      await _db.into(_db.registrosSerie).insert(RegistroSerie(
            id: novoId(),
            sessaoId: sessaoId,
            itemFichaId: itemId,
            exercicioId: base.exercicioId,
            ordemItem: base.ordemItem,
            numero: n,
            objetivo: base.objetivo,
            alvoPlanejado: para.alvo,
            cargaPlanejadaKg: para.cargaKg,
            descansoS: para.descansoS,
          ).toInsertable());
    }
    return true;
  }

  Future<ResultadoAceite> _aceitarDeload(SugestaoProgressao s, DateTime agora) async {
    var atualizadas = 0;
    await _db.transaction(() async {
      atualizadas = await _reduzirSessoes(
        soData(agora),
        DateTime(agora.year, agora.month, agora.day + 6),
        RegrasProgressao.seriesSemanaLeve,
      );
      await _responder(s, StatusSugestao.aceita, agora);
    });
    if (atualizadas == 0) {
      return const ResultadoAceite(true, 0,
          'Nenhuma sessão planejada nos próximos 7 dias para reduzir. Faça os próximos treinos mais leves.');
    }
    final plural = atualizadas == 1 ? 'sessão ficou mais leve' : 'sessões ficaram mais leves';
    return ResultadoAceite(true, atualizadas, 'Semana leve: $atualizadas $plural.');
  }

  /// Reduz as sessões planejadas de hoje até a véspera do shiai (D-021).
  Future<ResultadoAceite> _aceitarShiai(SugestaoProgressao s, DateTime agora) async {
    final eventoId = s.eventoId;
    final shiai = eventoId == null
        ? null
        : await (_db.select(_db.eventosKendo)..where((e) => e.id.equals(eventoId))).getSingleOrNull();
    if (shiai == null || !shiai.data.isAfter(soData(agora))) {
      await _responder(s, StatusSugestao.obsoleta, agora);
      return const ResultadoAceite(false, 0, 'O shiai foi removido ou já passou. A sugestão foi descartada.');
    }
    var atualizadas = 0;
    await _db.transaction(() async {
      atualizadas = await _reduzirSessoes(
        soData(agora),
        DateTime(shiai.data.year, shiai.data.month, shiai.data.day - 1),
        RegrasKendo.seriesShiai,
      );
      await _responder(s, StatusSugestao.aceita, agora);
    });
    if (atualizadas == 0) {
      return const ResultadoAceite(true, 0, 'Nenhuma sessão planejada até o shiai. Mantenha os treinos leves.');
    }
    final plural = atualizadas == 1 ? 'sessão ficou mais leve' : 'sessões ficaram mais leves';
    return ResultadoAceite(true, atualizadas, 'Semana de shiai: $atualizadas $plural.');
  }

  /// Corta séries de cada item nas sessões planejadas entre [de] e [ate],
  /// mantendo [manter] séries. Devolve quantas sessões mudaram.
  Future<int> _reduzirSessoes(DateTime de, DateTime ate, int Function(int) manter) async {
    final sessoes = await (_db.select(_db.sessoes)
          ..where((x) =>
              x.status.equalsValue(StatusSessao.planejada) &
              x.data.isBiggerOrEqualValue(de) &
              x.data.isSmallerOrEqualValue(ate)))
        .get();
    var atualizadas = 0;
    for (final sessao in sessoes) {
      final series = await (_db.select(_db.registrosSerie)..where((r) => r.sessaoId.equals(sessao.id))).get();
      final porItem = <String, int>{};
      for (final r in series) {
        porItem[r.itemFichaId] = (porItem[r.itemFichaId] ?? 0) + 1;
      }
      var mudou = false;
      for (final MapEntry(key: itemId, value: total) in porItem.entries) {
        final ficam = manter(total);
        if (ficam >= total) continue;
        mudou = true;
        await (_db.delete(_db.registrosSerie)
              ..where((r) =>
                  r.sessaoId.equals(sessao.id) & r.itemFichaId.equals(itemId) & r.numero.isBiggerThanValue(ficam)))
            .go();
      }
      if (mudou) atualizadas++;
    }
    return atualizadas;
  }

  Future<SugestaoProgressao> _pendente(String id) async {
    final s = await obter(id);
    if (s == null) throw ArgumentError('Sugestão não encontrada: $id');
    if (s.status != StatusSugestao.pendente) throw StateError('A sugestão já foi respondida');
    return s;
  }

  Future<void> _responder(SugestaoProgressao s, StatusSugestao status, DateTime quando) =>
      _db.update(_db.sugestoesProgressao).replace(s.responder(status, quando).toInsertable());
}

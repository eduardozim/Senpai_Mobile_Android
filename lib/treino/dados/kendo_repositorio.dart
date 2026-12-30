import 'package:drift/drift.dart';

import '../modelos/comum.dart';
import '../modelos/enums.dart';
import '../modelos/kendo.dart';
import '../progressao/regras_kendo.dart';
import 'banco.dart';

/// O que a aba Agenda mostra da agenda de Kendo.
class AgendaKendo {
  /// Compromissos de hoje até [KendoRepositorio.diasAgenda] dias depois.
  final List<CompromissoKendo> compromissos;
  final EventoKendo? proximoShiai;

  /// Aviso de pernas pesadas por id de sessão pendente.
  final Map<String, String> avisos;

  /// Último keiko antes de hoje, sem resposta. Null se já foi respondido ou se
  /// hoje há outro compromisso, que toma o lugar dele (D-047).
  final CompromissoKendo? keikoAtrasado;

  /// Respostas "Fui" e "Não fui", com as modalidades, por dia.
  final Map<DateTime, PresencaKeiko> presencas;

  /// Keikos passados, do mais recente ao mais antigo; null = sem resposta.
  final List<({DateTime data, bool? foi})> historico;

  const AgendaKendo(
    this.compromissos,
    this.proximoShiai,
    this.avisos, {
    this.keikoAtrasado,
    this.presencas = const {},
    this.historico = const [],
  });

  static const vazia = AgendaKendo([], null, {});
}

/// Perfil do kendoca e agenda de Kendo.
class KendoRepositorio {
  final BancoTreino _db;
  KendoRepositorio(this._db);

  static const _idPerfil = 1;

  /// Perfil salvo, ou [PerfilKendoca.vazio] se ainda não foi preenchido.
  Future<PerfilKendoca> perfil() async =>
      (await (_db.select(_db.perfis)..where((p) => p.id.equals(_idPerfil))).getSingleOrNull())?.dados ??
      PerfilKendoca.vazio;

  /// O perfil já foi salvo alguma vez?
  Future<bool> temPerfil() async =>
      await (_db.select(_db.perfis)..where((p) => p.id.equals(_idPerfil))).getSingleOrNull() != null;

  Stream<PerfilKendoca> observarPerfil() => (_db.select(_db.perfis)..where((p) => p.id.equals(_idPerfil)))
      .watchSingleOrNull()
      .map((linha) => linha?.dados ?? PerfilKendoca.vazio);

  Future<void> salvarPerfil(PerfilKendoca perfil) async {
    final erro = perfil.validar();
    if (erro != null) throw ArgumentError(erro);
    await _db.into(_db.perfis).insertOnConflictUpdate(PerfisCompanion.insert(id: const Value(_idPerfil), dados: perfil));
  }

  Future<void> salvarEvento(EventoKendo evento) async {
    final erro = evento.validar();
    if (erro != null) throw ArgumentError(erro);
    final obs = evento.observacao?.trim();
    await _db.into(_db.eventosKendo).insertOnConflictUpdate(EventoKendo(
          id: evento.id,
          tipo: evento.tipo,
          data: soData(evento.data),
          intensidade: evento.intensidade,
          observacao: (obs == null || obs.isEmpty) ? null : obs,
        ).toInsertable());
  }

  Future<void> excluirEvento(String id) => (_db.delete(_db.eventosKendo)..where((e) => e.id.equals(id))).go();

  /// Eventos a partir de [desde] (inclusive), em ordem de data. Sem limite,
  /// todos.
  Future<List<EventoKendo>> eventos({DateTime? desde}) => _consultaEventos(desde).get();

  Stream<List<EventoKendo>> observarEventos({DateTime? desde}) => _consultaEventos(desde).watch();

  SimpleSelectStatement<$EventosKendoTable, EventoKendo> _consultaEventos(DateTime? desde) {
    final q = _db.select(_db.eventosKendo)..orderBy([(e) => OrderingTerm.asc(e.data)]);
    if (desde != null) q.where((e) => e.data.isBiggerOrEqualValue(soData(desde)));
    return q;
  }

  /// Responde se foi ao keiko de [data]; [foi] null apaga a resposta. Sem
  /// [modalidades], quem já tinha respondido "Fui" mantém as marcadas; "Não
  /// fui" apaga.
  Future<void> responderKeiko(DateTime data, bool? foi, {Set<ModalidadeKendo>? modalidades}) async {
    final dia = soData(data);
    if (foi == null) {
      await (_db.delete(_db.presencasKeiko)..where((p) => p.data.equals(dia))).go();
    } else {
      await _db.into(_db.presencasKeiko).insertOnConflictUpdate(PresencasKeikoCompanion(
            data: Value(dia),
            foi: Value(foi),
            modalidades: !foi
                ? const Value({})
                : modalidades == null
                    ? const Value.absent()
                    : Value(modalidades),
          ));
    }
  }

  Future<List<PresencaKeiko>> presencas() =>
      (_db.select(_db.presencasKeiko)..orderBy([(p) => OrderingTerm.asc(p.data)])).get();

  /// Compromissos (eventos e keiko semanal) entre [de] e [ate].
  Future<List<CompromissoKendo>> compromissos(DateTime de, DateTime ate) async => RegrasKendo.compromissos(
        perfil: await perfil(),
        eventos: await eventos(desde: de),
        de: de,
        ate: ate,
      );

  /// Quantos dias à frente a Agenda mostra os compromissos de Kendo.
  static const diasAgenda = 14;

  /// Quantos dias para trás o histórico mostra os keikos.
  static const diasHistorico = 30;

  Future<AgendaKendo> agenda(DateTime hoje) async {
    final dia = soData(hoje);
    final fim = DateTime(dia.year, dia.month, dia.day + diasAgenda);
    final perfil = await this.perfil();
    final eventos = await this.eventos(desde: dia);
    final lista = RegrasKendo.compromissos(perfil: perfil, eventos: eventos, de: dia, ate: fim);
    // Para os avisos, considera compromissos até 2 dias depois do fim.
    final paraAvisos = RegrasKendo.compromissos(
      perfil: perfil,
      eventos: eventos,
      de: dia,
      ate: DateTime(fim.year, fim.month, fim.day + RegrasKendo.diasProtecao),
    );
    final pendentes = await (_db.select(_db.sessoes)
          ..where((x) =>
              x.status.isInValues([StatusSessao.planejada, StatusSessao.andamento]) &
              x.data.isBiggerOrEqualValue(dia) &
              x.data.isSmallerOrEqualValue(fim)))
        .get();
    final avisos = <String, String>{};
    if (pendentes.isNotEmpty && paraAvisos.any((c) => c.forte)) {
      final exercicios = {for (final e in await _db.select(_db.exercicios).get()) e.id: e};
      final registros = await (_db.select(_db.registrosSerie)
            ..where((r) => r.sessaoId.isIn(pendentes.map((p) => p.id))))
          .get();
      for (final sessao in pendentes) {
        final daSessao = registros.where((r) => r.sessaoId == sessao.id);
        if (!RegrasKendo.pernasPesadas(daSessao, exercicios)) continue;
        final aviso = RegrasKendo.avisoPernas(sessao.data, paraAvisos, hoje: dia);
        if (aviso != null) avisos[sessao.id] = aviso;
      }
    }
    final respostas = {for (final p in await presencas()) p.data: p};
    final passados = RegrasKendo.keikosPassados(
      perfil: perfil,
      eventos: await this.eventos(),
      respostas: {for (final p in respostas.values) p.data: p.foi},
      hoje: dia,
      dias: diasHistorico,
    );
    return AgendaKendo(
      RegrasKendo.semKeikoRepetido(lista),
      RegrasKendo.proximoShiai(eventos, dia),
      avisos,
      presencas: respostas,
      historico: passados.historico,
      keikoAtrasado: lista.any((c) => c.data == dia) ? null : passados.atrasado,
    );
  }

  /// [agenda] agora e de novo quando sessões, séries, perfil ou eventos mudam.
  Stream<AgendaKendo> observarAgenda(DateTime hoje) async* {
    yield await agenda(hoje);
    await for (final _ in _db.tableUpdates(TableUpdateQuery.onAllTables(
        [_db.sessoes, _db.registrosSerie, _db.perfis, _db.eventosKendo, _db.presencasKeiko]))) {
      yield await agenda(hoje);
    }
  }
}

import 'package:drift/drift.dart';

import '../modelos/enums.dart';
import '../modelos/sessao.dart';
import 'backup.dart';
import 'banco.dart';
import 'desempenho_repositorio.dart';
import 'fc_repositorio.dart';
import 'ficha_repositorio.dart';
import 'kendo_repositorio.dart';

/// Quantidades gravadas por uma importação.
class ResumoImportacao {
  final int exercicios, fichas, sessoes, series, sugestoes, dores, eventos, testes;
  const ResumoImportacao({
    required this.exercicios,
    required this.fichas,
    required this.sessoes,
    required this.series,
    required this.sugestoes,
    required this.dores,
    this.eventos = 0,
    this.testes = 0,
  });
}

/// Backup (JSON), planilha (CSV) e restauração (D-018, D-019).
class ExportacaoRepositorio {
  final BancoTreino _db;
  ExportacaoRepositorio(this._db);

  Future<BackupTreino> gerarBackup({DateTime? agora}) async {
    final exercicios = await _db.select(_db.exercicios).get();
    final kendo = KendoRepositorio(_db);
    final fichaRepo = FichaRepositorio(_db);
    final fichas = [
      for (final f in await fichaRepo.listar(incluirArquivadas: true)) (await fichaRepo.obter(f.id))!,
    ];
    return BackupTreino(
      exportadoEm: agora ?? DateTime.now(),
      exercicios: [for (final e in exercicios) if (e.personalizado) e],
      catalogoArquivado: [for (final e in exercicios) if (!e.personalizado && e.arquivado) e.id],
      fichas: fichas,
      sessoes: await _sessoesCompletas(),
      sugestoes: await (_db.select(_db.sugestoesProgressao)..orderBy([(s) => OrderingTerm.asc(s.criadaEm)])).get(),
      dores: await (_db.select(_db.registrosDor)..orderBy([(d) => OrderingTerm.asc(d.data)])).get(),
      perfil: await kendo.temPerfil() ? await kendo.perfil() : null,
      eventos: await kendo.eventos(),
      presencasKeiko: await kendo.presencas(),
      testes: await DesempenhoRepositorio(_db).listar(),
      resumosFc: await FcRepositorio(_db).listar(),
    );
  }

  Future<List<SessaoCompleta>> _sessoesCompletas({bool semPlanejadas = false}) async {
    final q = _db.select(_db.sessoes)..orderBy([(s) => OrderingTerm.asc(s.data)]);
    if (semPlanejadas) q.where((s) => s.status.equalsValue(StatusSessao.planejada).not());
    final sessoes = await q.get();
    final registros = await (_db.select(_db.registrosSerie)
          ..orderBy([(r) => OrderingTerm.asc(r.ordemItem), (r) => OrderingTerm.asc(r.numero)]))
        .get();
    final porSessao = <String, List<RegistroSerie>>{};
    for (final r in registros) {
      (porSessao[r.sessaoId] ??= []).add(r);
    }
    return [for (final s in sessoes) SessaoCompleta(s, porSessao[s.id] ?? const [])];
  }

  /// Planilha com uma linha por série das sessões já iniciadas ou
  /// finalizadas (as só planejadas ficam de fora). Separador `;`, vírgula
  /// decimal e BOM UTF-8, para abrir direto no Excel em português (D-019).
  Future<String> gerarCsv() async {
    final sessoes = await _sessoesCompletas(semPlanejadas: true);
    final fichas = {for (final f in await _db.select(_db.fichas).get()) f.id: f.nome};
    final exercicios = {for (final e in await _db.select(_db.exercicios).get()) e.id: e};
    final fc = {for (final r in await FcRepositorio(_db).listar()) r.sessaoId: r};
    final linhas = <List<String>>[
      [
        'data', 'ficha', 'status_sessao', 'exercicio', 'categoria', 'objetivo', 'serie', 'unidade', //
        'planejado', 'carga_planejada_kg', 'realizado', 'carga_realizada_kg', 'feita', 'rapida', //
        'rpe_serie', 'rpe_sessao', 'fc_media_sessao', 'fc_maxima_sessao', 'calorias_ativas_sessao', //
        'observacao_sessao',
      ],
    ];
    for (final s in sessoes) {
      final resumo = fc[s.sessao.id];
      for (final r in s.registros) {
        final e = exercicios[r.exercicioId];
        linhas.add([
          _data(s.sessao.data),
          fichas[s.sessao.fichaId] ?? '',
          s.sessao.status.rotulo,
          e?.nome ?? r.exercicioId,
          e?.categoria.rotulo ?? '',
          r.objetivo.rotulo,
          '${r.numero}',
          e?.tipoMedida.unidade ?? '',
          '${r.alvoPlanejado}',
          _numero(r.cargaPlanejadaKg),
          r.concluida ? '${r.alvoFeito ?? r.alvoPlanejado}' : '',
          r.concluida ? _numero(r.cargaFeitaKg ?? r.cargaPlanejadaKg) : '',
          r.concluida ? 'sim' : 'não',
          r.rapida == null ? '' : (r.rapida! ? 'sim' : 'não'),
          r.rpe?.toString() ?? '',
          s.sessao.rpeSessao?.toString() ?? '',
          resumo?.fcMedia.toString() ?? '',
          resumo?.fcMaxima.toString() ?? '',
          _numero(resumo?.caloriasAtivas),
          s.sessao.observacao ?? '',
        ]);
      }
    }
    return '\uFEFF${linhas.map((l) => l.map(campoCsv).join(';')).join('\r\n')}\r\n';
  }

  /// Grava o backup mesclando pelo id (D-018): registros com o mesmo id ficam
  /// iguais aos do backup (fichas com os itens dele, sessões com as séries
  /// dele) e nada que esteja só no aparelho é apagado. Confere as referências
  /// antes de gravar; em caso de erro, nada é gravado.
  Future<ResumoImportacao> importar(BackupTreino b) async {
    final noBanco = {for (final e in await _db.select(_db.exercicios).get()) e.id: e};
    for (final e in b.exercicios) {
      final atual = noBanco[e.id];
      if (atual != null && !atual.personalizado) {
        throw StateError('O exercício "${e.nome}" usa o id de um exercício do catálogo.');
      }
    }
    final exercicios = {...noBanco.keys, ...b.exercicios.map((e) => e.id)};
    final fichas = {
      ...(await _db.select(_db.fichas).get()).map((f) => f.id),
      ...b.fichas.map((f) => f.ficha.id),
    };
    String? faltando(Iterable<String> ids) => ids.where((id) => !exercicios.contains(id)).firstOrNull;
    final semExercicio = faltando([
      ...b.fichas.expand((f) => f.itens.map((i) => i.exercicioId)),
      ...b.sessoes.expand((s) => s.registros.map((r) => r.exercicioId)),
      ...b.dores.map((d) => d.exercicioId).whereType<String>(),
    ]);
    if (semExercicio != null) {
      throw StateError('O backup cita um exercício que não existe neste app ($semExercicio). '
          'Atualize o app e tente de novo.');
    }
    final semFicha = b.sessoes.where((s) => !fichas.contains(s.sessao.fichaId)).firstOrNull;
    if (semFicha != null) throw StateError('O backup tem uma sessão de uma ficha que não está no arquivo.');
    final sessoes = {
      ...(await _db.select(_db.sessoes).get()).map((s) => s.id),
      ...b.sessoes.map((s) => s.sessao.id),
    };
    if (b.resumosFc.any((r) => !sessoes.contains(r.sessaoId))) {
      throw StateError('O backup tem dados do relógio de uma sessão que não está no arquivo.');
    }

    await _db.transaction(() async {
      for (final e in b.exercicios) {
        await _db.into(_db.exercicios).insertOnConflictUpdate(e.toInsertable());
      }
      final arquivar = b.catalogoArquivado.where(noBanco.containsKey).toList();
      if (arquivar.isNotEmpty) {
        await (_db.update(_db.exercicios)..where((e) => e.id.isIn(arquivar)))
            .write(const ExerciciosCompanion(arquivado: Value(true)));
      }
      final fichaRepo = FichaRepositorio(_db);
      for (final f in b.fichas) {
        await fichaRepo.salvar(f);
      }
      for (final s in b.sessoes) {
        await _db.into(_db.sessoes).insertOnConflictUpdate(s.sessao.toInsertable());
        final ids = s.registros.map((r) => r.id).toList();
        await (_db.delete(_db.registrosSerie)..where((r) => r.sessaoId.equals(s.sessao.id) & r.id.isNotIn(ids)))
            .go();
        for (final r in s.registros) {
          await _db.into(_db.registrosSerie).insertOnConflictUpdate(r.toInsertable());
        }
      }
      for (final s in b.sugestoes) {
        await _db.into(_db.sugestoesProgressao).insertOnConflictUpdate(s.toInsertable());
      }
      for (final d in b.dores) {
        await _db.into(_db.registrosDor).insertOnConflictUpdate(d.toInsertable());
      }
      final kendo = KendoRepositorio(_db);
      if (b.perfil != null) await kendo.salvarPerfil(b.perfil!);
      for (final e in b.eventos) {
        await kendo.salvarEvento(e);
      }
      for (final p in b.presencasKeiko) {
        await kendo.responderKeiko(p.data, p.foi, modalidades: p.modalidades);
      }
      if (b.testes.isNotEmpty) await DesempenhoRepositorio(_db).registrar(b.testes);
      for (final r in b.resumosFc) {
        await _db.into(_db.resumosFc).insertOnConflictUpdate(r.toInsertable());
      }
    });
    return ResumoImportacao(
      exercicios: b.exercicios.length,
      fichas: b.fichas.length,
      sessoes: b.sessoes.length,
      series: b.totalSeries,
      sugestoes: b.sugestoes.length,
      dores: b.dores.length,
      eventos: b.eventos.length,
      testes: b.testes.length,
    );
  }

  static String _data(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// Número com vírgula decimal, sem casas desnecessárias: 22.5 -> "22,5".
  static String _numero(double? v) {
    if (v == null) return '';
    final texto = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
    return texto.replaceAll('.', ',');
  }
}

/// Campo de CSV com `;`: entre aspas se tiver `;`, aspas ou quebra de linha.
String campoCsv(String v) =>
    v.contains(RegExp(r'[;"\r\n]')) ? '"${v.replaceAll('"', '""')}"' : v;

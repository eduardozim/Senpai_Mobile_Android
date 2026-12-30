import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/treino/dados/backup.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/dados/catalogo_inicial.dart';
import 'package:senpaimobile/treino/dados/modelos_prontos.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/modelos/kendo.dart';
import 'package:senpaimobile/treino/modelos/progressao.dart';
import 'package:senpaimobile/treino/modelos/sessao.dart';
import 'package:senpaimobile/treino/progressao/regras_kendo.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';

final hoje = DateTime(2026, 12, 21); // segunda-feira

EventoKendo shiai(int emDias, {String id = 'sh1'}) => EventoKendo(
      id: id,
      tipo: TipoEventoKendo.shiai,
      data: DateTime(hoje.year, hoje.month, hoje.day + emDias),
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('perfil', () {
    test('ida e volta em JSON e validação', () {
      const p = PerfilKendoca(
        graduacao: '2d',
        diasKeiko: {2, 4, 6},
        diasKeikoForte: {6},
        diasTreino: {1, 3},
        duracaoSessaoMin: 60,
        equipamentos: {Equipamento.halteres, Equipamento.suburito},
        regioesSensiveis: {RegiaoSensivel.aquiles},
        restricoes: 'Tendinite antiga',
      );
      expect(p.validar(), isNull);
      expect(PerfilKendoca.fromJson(p.toJson())!.toJson(), p.toJson());
      expect(const PerfilKendoca(diasKeiko: {2}, diasKeikoForte: {3}).validar(), isNotNull);
      expect(const PerfilKendoca(graduacao: '9d').validar(), isNotNull);
      expect(rotuloGraduacao('3k'), '3º kyu');
      expect(rotuloGraduacao('1d'), '1º dan');
    });
  });

  group('compromissos', () {
    const perfil = PerfilKendoca(diasKeiko: {2, 6}, diasKeikoForte: {6});

    test('keiko semanal do perfil e eventos, sem repetir keiko gravado', () {
      final extra = EventoKendo(
        id: 'k',
        tipo: TipoEventoKendo.keiko,
        data: DateTime(2026, 12, 22),
        intensidade: IntensidadeKendo.leve,
      );
      final lista = RegrasKendo.compromissos(
        perfil: perfil,
        eventos: [extra, shiai(6)],
        de: hoje,
        ate: DateTime(2026, 12, 27),
      );
      expect(lista.map((c) => (c.data.day, c.tipo, c.intensidade, c.recorrente)), [
        (22, TipoEventoKendo.keiko, IntensidadeKendo.leve, false),
        (26, TipoEventoKendo.keiko, IntensidadeKendo.forte, true),
        (27, TipoEventoKendo.shiai, IntensidadeKendo.normal, false),
      ]);
      expect(lista.last.forte, isTrue);
    });
  });

  group('shiai', () {
    test('janela de 1 a 10 dias antes', () {
      expect(RegrasKendo.shiaiDaJanela([shiai(10)], hoje), isNotNull);
      expect(RegrasKendo.shiaiDaJanela([shiai(1)], hoje), isNotNull);
      expect(RegrasKendo.shiaiDaJanela([shiai(11)], hoje), isNull);
      expect(RegrasKendo.shiaiDaJanela([shiai(0)], hoje), isNull);
      expect(RegrasKendo.proximoShiai([shiai(20), shiai(5, id: 'b')], hoje)!.id, 'b');
    });

    test('sugere uma vez por shiai', () {
      expect(RegrasKendo.avaliarShiai(eventos: [shiai(7)], shiaisComSugestao: {}, hoje: hoje)!.tipo,
          TipoSugestao.shiai);
      expect(RegrasKendo.avaliarShiai(eventos: [shiai(7)], shiaisComSugestao: {'sh1'}, hoje: hoje), isNull);
      expect(RegrasKendo.avaliarShiai(eventos: [shiai(15)], shiaisComSugestao: {}, hoje: hoje), isNull);
    });

    test('reduz 50% das séries, mínimo 1', () {
      expect([1, 2, 3, 4, 5].map(RegrasKendo.seriesShiai), [1, 1, 2, 2, 3]);
    });
  });

  group('aviso de pernas pesadas', () {
    final exercicios = {for (final e in catalogoInicial) e.id: e};
    RegistroSerie serie(String exercicio, ObjetivoItem objetivo) => RegistroSerie(
          id: 'r',
          sessaoId: 's',
          itemFichaId: 'i',
          exercicioId: exercicio,
          ordemItem: 0,
          numero: 1,
          objetivo: objetivo,
          alvoPlanejado: 8,
          descansoS: 60,
        );

    test('pernas pesadas: inferiores ou pliometria com força ou velocidade', () {
      expect(RegrasKendo.pernasPesadas([serie('cat-agachamento-bulgaro', ObjetivoItem.forca)], exercicios), isTrue);
      expect(RegrasKendo.pernasPesadas([serie('cat-salto-caixa', ObjetivoItem.velocidade)], exercicios), isTrue);
      expect(RegrasKendo.pernasPesadas([serie('cat-afundo-lateral', ObjetivoItem.resistencia)], exercicios), isFalse);
      expect(RegrasKendo.pernasPesadas([serie('cat-remada', ObjetivoItem.forca)], exercicios), isFalse);
    });

    test('avisa até 2 dias antes de shiai ou keiko forte', () {
      final compromissos = RegrasKendo.compromissos(
        perfil: const PerfilKendoca(diasKeiko: {3, 5}, diasKeikoForte: {5}),
        eventos: const [],
        de: hoje,
        ate: DateTime(2026, 12, 31),
      );
      // Keiko forte na sexta (25); normal na quarta (23).
      expect(RegrasKendo.avisoPernas(DateTime(2026, 12, 23), compromissos, hoje: hoje), contains('em 2 dias'));
      expect(RegrasKendo.avisoPernas(DateTime(2026, 12, 24), compromissos, hoje: hoje), contains('no dia seguinte'));
      expect(RegrasKendo.avisoPernas(DateTime(2026, 12, 22), compromissos, hoje: hoje), isNull);
      expect(RegrasKendo.avisoPernas(DateTime(2026, 12, 26), compromissos, hoje: hoje), isNull);
      expect(
        RegrasKendo.avisoPernas(hoje, RegrasKendo.compromissos(
          perfil: PerfilKendoca.vazio, eventos: [shiai(0)], de: hoje, ate: hoje)),
        contains('shiai no mesmo dia'),
      );
    });
  });

  group('modelos prontos', () {
    test('um por foco, só com exercícios do catálogo, e fichas válidas', () {
      expect(modelosProntos.map((m) => m.foco).toSet(), FocoKendo.values.toSet());
      final ids = catalogoInicial.map((e) => e.id).toSet();
      for (final m in modelosProntos) {
        expect(m.itens.every((i) => ids.contains(i.exercicioId)), isTrue, reason: m.foco.name);
        final ficha = montarFicha(m, PerfilKendoca.vazio);
        expect(ficha.validar(), isNull, reason: m.foco.name);
        expect(ficha.ficha.origem, OrigemFicha.modelo);
        expect(ficha.itens, hasLength(5), reason: m.foco.name); // 45 min
      }
    });

    test('duração decide quantos exercícios entram', () {
      final m = modeloDoFoco(FocoKendo.ashisabaki);
      expect(montarFicha(m, const PerfilKendoca(duracaoSessaoMin: 30)).itens, hasLength(4));
      expect(montarFicha(m, const PerfilKendoca(duracaoSessaoMin: 90)).itens, hasLength(7));
    });

    test('sem equipamento troca pelo substituto ou tira', () {
      const soCorpo = PerfilKendoca(equipamentos: {Equipamento.suburito}, duracaoSessaoMin: 90);
      final ficha = montarFicha(modeloDoFoco(FocoKendo.explosao), soCorpo);
      final ids = ficha.itens.map((i) => i.exercicioId).toList();
      expect(ids, isNot(contains('cat-salto-caixa')));
      expect(ids, isNot(contains('cat-terra-romeno')));
      expect(ids.toSet(), hasLength(ids.length)); // sem repetidos
      expect(ids.first, 'cat-salto-unilateral-frente');

      const academia = PerfilKendoca(equipamentos: {Equipamento.academia});
      expect(montarFicha(modeloDoFoco(FocoKendo.explosao), academia).itens.first.exercicioId, 'cat-salto-caixa');
    });

    test('valores próprios do modelo e padrões do objetivo', () {
      final ficha = montarFicha(modeloDoFoco(FocoKendo.velocidade), const PerfilKendoca(duracaoSessaoMin: 60));
      final suburi = ficha.itens.firstWhere((i) => i.exercicioId == 'cat-suburi-suburito');
      expect((suburi.series, suburi.alvo, suburi.faixaMin, suburi.faixaMax, suburi.descansoS), (4, 10, 8, 12, 90));
      final skipping = ficha.itens.first;
      expect(skipping.alvo, 15); // velocidade medida em tempo
      expect(skipping.faixaMin, isNull);
    });
  });

  group('banco', () {
    late TreinoServicos sv;
    setUp(() => sv = TreinoServicos(BancoTreino(NativeDatabase.memory())));
    tearDown(() => sv.banco.close());

    Future<void> ficha() => sv.fichas.salvar(FichaCompleta(
          FichaTreino(id: 'f1', nome: 'Pernas', criadaEm: DateTime(2026)),
          const [
            ItemFicha(
              id: 'i1',
              fichaId: 'f1',
              exercicioId: 'cat-agachamento-bulgaro',
              ordem: 0,
              objetivo: ObjetivoItem.forca,
              series: 4,
              alvo: 12,
              faixaMin: 8,
              faixaMax: 12,
              cargaKg: 20,
              descansoS: 90,
            ),
          ],
        ));

    test('perfil salvo e lido; vazio antes de salvar', () async {
      expect(await sv.kendo.temPerfil(), isFalse);
      expect((await sv.kendo.perfil()).toJson(), PerfilKendoca.vazio.toJson());
      await sv.kendo.salvarPerfil(const PerfilKendoca(graduacao: '1k', diasKeiko: {2}));
      expect(await sv.kendo.temPerfil(), isTrue);
      expect((await sv.kendo.perfil()).graduacao, '1k');
      expect(() => sv.kendo.salvarPerfil(const PerfilKendoca(duracaoSessaoMin: 5)), throwsArgumentError);
    });

    test('semana de shiai: sugere, suspende a progressão e reduz até a véspera', () async {
      await ficha();
      await sv.kendo.salvarEvento(shiai(5));
      final feita = await sv.sessoes.agendar(fichaId: 'f1', data: hoje);
      for (final r in feita.registros) {
        await sv.sessoes.atualizarRegistro(r.concluir());
      }
      await sv.sessoes.finalizar(feita.sessao.id, rpe: 7);
      final antes = await sv.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 25)); // véspera
      final depois = await sv.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 27));

      final r = await sv.sugestoes.gerarParaSessao(feita.sessao.id, hoje: hoje);
      // Sem a janela, a regra de força sugeriria carga (topo da faixa).
      expect(r.novas.single.tipo, TipoSugestao.shiai);
      expect(r.avisos.single, contains('Semana de shiai'));
      expect(await sv.sugestoes.avaliarShiai(hoje: hoje), isNull); // não repete

      final res = await sv.sugestoes.aceitar(r.novas.single.id, hoje: hoje);
      expect(res.sessoesAtualizadas, 1);
      expect((await sv.sessoes.obter(antes.sessao.id))!.totalSeries, 2);
      expect((await sv.sessoes.obter(depois.sessao.id))!.totalSeries, 4);
    });

    test('shiai removido deixa a sugestão obsoleta', () async {
      await sv.kendo.salvarEvento(shiai(3));
      final s = (await sv.sugestoes.avaliarShiai(hoje: hoje))!;
      await sv.kendo.excluirEvento('sh1');
      final res = await sv.sugestoes.aceitar(s.id, hoje: hoje);
      expect(res.aplicada, isFalse);
      expect((await sv.sugestoes.obter(s.id))!.status, StatusSugestao.obsoleta);
    });

    test('backup leva perfil e eventos', () async {
      await sv.kendo.salvarPerfil(const PerfilKendoca(graduacao: '3d', diasKeiko: {2, 4}));
      await sv.kendo.salvarEvento(shiai(30));
      final texto = (await sv.exportacao.gerarBackup()).paraTexto();
      final destino = TreinoServicos(BancoTreino(NativeDatabase.memory()));
      try {
        await destino.exportacao.importar(BackupTreino.ler(texto).backup!);
        expect((await destino.kendo.perfil()).graduacao, '3d');
        expect((await destino.kendo.eventos()).single.tipo, TipoEventoKendo.shiai);
      } finally {
        await destino.banco.close();
      }
    });

    test('migra o banco da versão 2 para a 3', () async {
      await sv.banco.close();
      final dir = await Directory.systemTemp.createTemp('treino_v2');
      final arquivo = File('${dir.path}/treino.sqlite');
      try {
        final v2 = BancoTreino(NativeDatabase(arquivo));
        await v2.customStatement('DROP TABLE perfis');
        await v2.customStatement('DROP TABLE eventos_kendo');
        await v2.customStatement('DROP TABLE testes_desempenho');
        await v2.customStatement('ALTER TABLE sugestoes_progressao DROP COLUMN evento_id');
        await v2.customStatement('ALTER TABLE exercicios DROP COLUMN sinonimos');
        await v2.customStatement('ALTER TABLE itens_ficha DROP COLUMN grupo');
        await v2.customStatement('ALTER TABLE itens_ficha DROP COLUMN cada_lado');
        await v2.customStatement('DROP TABLE presencas_keiko');
        await v2.customStatement('ALTER TABLE fichas DROP COLUMN inicio');
        await v2.customStatement('ALTER TABLE fichas DROP COLUMN fim');
        await v2.customStatement('ALTER TABLE fichas DROP COLUMN dias_semana');
        await v2.customStatement('ALTER TABLE sessoes DROP COLUMN faltas');
        await v2.customStatement('PRAGMA user_version = 2');
        await v2.close();

        final v3 = TreinoServicos(BancoTreino(NativeDatabase(arquivo)));
        await v3.kendo.salvarEvento(shiai(4));
        expect(await v3.sugestoes.avaliarShiai(hoje: hoje), isNotNull);
        await v3.banco.close();
      } finally {
        await dir.delete(recursive: true);
      }
      sv = TreinoServicos(BancoTreino(NativeDatabase.memory()));
    });
  });

}

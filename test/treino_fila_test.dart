import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/pages/treino/agenda_aba.dart';
import 'package:senpaimobile/pages/treino/agendar_page.dart';
import 'package:senpaimobile/pages/treino/ficha_editor_page.dart';
import 'package:senpaimobile/treino/agenda/fila_treinos.dart';
import 'package:senpaimobile/treino/dados/backup.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/evolucao/estatisticas.dart';
import 'package:senpaimobile/treino/leitura/leitor_ficha.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/modelos/kendo.dart';
import 'package:senpaimobile/treino/modelos/sessao.dart';
import 'package:senpaimobile/treino/progressao/regras_kendo.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';

/// Dezembro de 2026: 21 e 28 são segundas-feiras.
DateTime dez(int d) => DateTime(2026, 12, d);

void main() {
  group('fila de treinos', () {
    const segQuaSex = {1, 3, 5};
    List<Sessao> fila(Map<String, DateTime> datas) =>
        [for (final e in datas.entries) Sessao(id: e.key, fichaId: 'f', data: e.value)];

    /// Datas finais de todos, na ordem da fila.
    Map<String, DateTime> depois(Map<String, DateTime> antes, DateTime hoje,
        {Set<int> dias = segQuaSex, Set<DateTime> ocupados = const {}}) {
      final m = organizarFila(fila(antes), diasSemana: dias, hoje: hoje, ocupados: ocupados);
      return {...antes, ...m};
    }

    test('falta na segunda: na terça espera, na quarta todos andam', () {
      final antes = {'a': dez(21), 'b': dez(23), 'c': dez(25)};
      expect(depois(antes, dez(21)), antes);
      expect(depois(antes, dez(22)), antes);
      expect(depois(antes, dez(23)), {'a': dez(23), 'b': dez(25), 'c': dez(28)});
    });

    test('vários atrasados: só o primeiro espera, os outros vão para os próximos dias', () {
      final antes = {'a': dez(14), 'b': dez(16), 'c': dez(18), 'd': dez(23)};
      expect(depois(antes, dez(22)), {'a': dez(14), 'b': dez(23), 'c': dez(25), 'd': dez(28)});
      expect(depois(antes, dez(21)), {'a': dez(21), 'b': dez(23), 'c': dez(25), 'd': dez(28)});
    });

    test('dois no mesmo dia ficam intercalados, um por dia, e a virada do ano funciona', () {
      final antes = {'a1': dez(28), 'b1': dez(28), 'a2': dez(30), 'b2': dez(30)};
      expect(depois(antes, dez(28)),
          {'a1': dez(28), 'b1': dez(30), 'a2': DateTime(2027, 1, 1), 'b2': DateTime(2027, 1, 4)});
    });

    test('folga na agenda absorve o atraso; dia avulso marcado também vale', () {
      expect(depois({'a': dez(21), 'b': dez(30)}, dez(23)), {'a': dez(23), 'b': dez(30)});
      expect(depois({'a': dez(23), 'b': dez(25), 'c': dez(26)}, dez(25)), {'a': dez(25), 'b': dez(26), 'c': dez(28)});
    });

    test('dia com treino já feito não recebe outro', () {
      final antes = {'a': dez(21), 'b': dez(25)};
      expect(depois(antes, dez(23), ocupados: {dez(23)}), antes);
      expect(depois({'a': dez(18), 'b': dez(21)}, dez(23), ocupados: {dez(23), dez(25)}),
          {'a': dez(18), 'b': dez(28)});
    });

    test('nunca perde treino, não repete dia, mantém a ordem e é estável', () {
      // Combinações de datas e de "hoje", de forma determinística.
      for (var semente = 0; semente < 400; semente++) {
        final antes = {
          for (var i = 0; i < 7; i++) 's$i': dez(10 + (semente * (i + 3) * 7 + i * i) % 20),
        };
        final hoje = dez(12 + semente % 16);
        final d = depois(antes, hoje);
        final ordem = fila(antes)..sort((a, b) {
            final c = a.data.compareTo(b.data);
            return c != 0 ? c : a.id.compareTo(b.id);
          });
        final datas = [for (final s in ordem) d[s.id]!];
        expect(d, hasLength(7));
        for (var i = 1; i < datas.length; i++) {
          expect(datas[i].isAfter(datas[i - 1]), isTrue, reason: '$semente: $datas');
        }
        expect(datas.where((x) => !x.isAfter(hoje)).length, lessThanOrEqualTo(1), reason: '$semente');
        expect(organizarFila(fila(d), diasSemana: segQuaSex, hoje: hoje), isEmpty, reason: '$semente');
      }
    });
  });

  group('banco', () {
    late TreinoServicos sv;
    setUp(() => sv = TreinoServicos(BancoTreino(NativeDatabase.memory())));
    tearDown(() => sv.banco.close());

    test('guarda a falta, que conta na aderência, e segue a programação', () async {
      await sv.fichas.salvar(_ficha('f1', 'Treino A'));
      await sv.sessoes.agendarVarias(fichaId: 'f1', datas: [dez(21), dez(23)], diasSemana: {1, 3, 5});
      expect((await sv.fichas.obter('f1'))!.ficha.diasSemana, {1, 3, 5});
      expect(await sv.sessoes.organizar(dez(22)), isNull);

      final a = (await sv.sessoes.organizar(dez(23)))!;
      expect((a.nomeFicha, a.de, a.para, a.total), ('Treino A', dez(21), dez(23), 2));
      var todas = await sv.sessoes.listar();
      expect(todas.map((s) => s.data), [dez(23), dez(25)]);
      expect(todas.map((s) => s.faltas), [
        [dez(21)],
        isEmpty,
      ]);
      expect(await sv.sessoes.organizar(dez(23)), isNull);

      // Feito na segunda tentativa: 1 de 2 previstos. Finalizar mantém a falta.
      final s = (await sv.sessoes.obter(todas.first.id))!;
      await sv.sessoes.atualizarRegistro(s.registros.single.concluir());
      await sv.sessoes.finalizar(s.sessao.id);
      todas = await sv.sessoes.listar();
      expect(aderencia(todas, hoje: dez(23)), 0.5);
      expect(aderencia(todas, hoje: dez(23), desde: dez(22)), 1);
      expect(await sv.sessoes.organizar(dez(23)), isNull);
    });

    test('treino começado não vira falta; reagendar o que passou guarda a falta', () async {
      await sv.fichas.salvar(_ficha('f1', 'Treino A'));
      final s = await sv.sessoes.agendar(fichaId: 'f1', data: dez(21));
      await sv.sessoes.iniciar(s.sessao.id);
      await sv.sessoes.organizar(dez(28));
      final lida = (await sv.sessoes.obter(s.sessao.id))!.sessao;
      expect([lida.data, lida.status, lida.faltas], [dez(28), StatusSessao.andamento, isEmpty]);

      final t = await sv.sessoes.agendar(fichaId: 'f1', data: dez(22));
      await sv.sessoes.reagendar(t.sessao.id, dez(29), hoje: dez(28));
      expect((await sv.sessoes.obter(t.sessao.id))!.sessao.faltas, [dez(22)]);
    });

    test('uma data só: usa os dias de treino do perfil', () async {
      await sv.kendo.salvarPerfil(const PerfilKendoca(diasTreino: {2, 4}));
      await sv.fichas.salvar(_ficha('f1', 'Treino A'));
      final s = await sv.sessoes.agendar(fichaId: 'f1', data: dez(21));
      expect(await sv.sessoes.organizar(dez(23)), isNull);
      await sv.sessoes.organizar(dez(24));
      expect((await sv.sessoes.obter(s.sessao.id))!.sessao.data, dez(24));
    });

    test('validade: limpar grava, fim antes do início é recusado, backup leva tudo', () async {
      final f = _ficha('f1', 'Treino A', inicio: dez(1), fim: dez(31));
      await sv.fichas.salvar(f);
      await sv.sessoes.agendarVarias(fichaId: 'f1', datas: [dez(21)], diasSemana: {1});
      await sv.sessoes.organizar(dez(28));
      await sv.kendo.responderKeiko(dez(22), true);
      await sv.kendo.responderKeiko(dez(24), false);
      final b = BackupTreino.ler((await sv.exportacao.gerarBackup()).paraTexto());
      expect(b.erro, isNull);

      final outro = TreinoServicos(BancoTreino(NativeDatabase.memory()));
      await outro.exportacao.importar(b.backup!);
      final lida = (await outro.fichas.obter('f1'))!.ficha;
      expect([lida.inicio, lida.fim, lida.diasSemana], [dez(1), dez(31), {1}]);
      expect((await outro.sessoes.listar()).single.faltas, [dez(21)]);
      expect({for (final p in await outro.kendo.presencas()) p.data: p.foi}, {dez(22): true, dez(24): false});
      await outro.banco.close();

      await sv.fichas.salvar(_ficha('f1', 'Treino A'));
      final limpa = (await sv.fichas.obter('f1'))!.ficha;
      expect((limpa.inicio, limpa.fim), (null, null));
      expect(_ficha('f1', 'A', inicio: dez(2), fim: dez(1)).validar(), contains('antes do início'));
      expect(f.ficha.diasParaVencer(dez(24)), 7);
      expect(f.ficha.diasParaVencer(DateTime(2027, 1, 2)), -2);
    });

    test('migra a versão 7 para a 8 sem perder os dados', () async {
      final dir = await Directory.systemTemp.createTemp('treino_v7');
      final arquivo = File('${dir.path}/treino.sqlite');
      final v7 = TreinoServicos(BancoTreino(NativeDatabase(arquivo)));
      await v7.fichas.salvar(_ficha('f1', 'Treino A'));
      await v7.sessoes.agendar(fichaId: 'f1', data: dez(21));
      for (final q in [
        'DROP TABLE presencas_keiko',
        'ALTER TABLE fichas DROP COLUMN inicio',
        'ALTER TABLE fichas DROP COLUMN fim',
        'ALTER TABLE fichas DROP COLUMN dias_semana',
        'ALTER TABLE sessoes DROP COLUMN faltas',
        'PRAGMA user_version = 7',
      ]) {
        await v7.banco.customStatement(q);
      }
      await v7.banco.close();

      final v8 = TreinoServicos(BancoTreino(NativeDatabase(arquivo)));
      try {
        final ficha = (await v8.fichas.obter('f1'))!.ficha;
        expect([ficha.nome, ficha.fim, ficha.diasSemana], ['Treino A', null, isEmpty]);
        final s = (await v8.sessoes.listar()).single;
        expect([s.data, s.faltas], [dez(21), isEmpty]);
        await v8.kendo.responderKeiko(dez(22), true);
        expect(await v8.kendo.presencas(), hasLength(1));
      } finally {
        await v8.banco.close();
        await dir.delete(recursive: true);
      }
    });
  });

  group('keiko', () {
    const perfil = PerfilKendoca(diasKeiko: {2, 4}); // ter e qui

    test('atrasado é só o último sem resposta; histórico começa na primeira resposta', () {
      ({CompromissoKendo? atrasado, List<({DateTime data, bool? foi})> historico}) em(DateTime hoje,
              [Map<DateTime, bool> r = const {}, List<EventoKendo> eventos = const []]) =>
          RegrasKendo.keikosPassados(perfil: perfil, eventos: eventos, respostas: r, hoje: hoje);

      expect(em(dez(23)).atrasado?.data, dez(22));
      expect(em(dez(23)).historico, isEmpty);
      expect(em(dez(23), {dez(22): false}).atrasado, isNull);
      expect(em(dez(28), {dez(17): true}).atrasado?.data, dez(24));
      expect(em(dez(28), {dez(17): true}).historico, [(data: dez(22), foi: null), (data: dez(17), foi: true)]);
      // Shiai na quinta: não houve keiko nesse dia.
      final shiai = EventoKendo(id: 's', tipo: TipoEventoKendo.shiai, data: dez(24));
      expect(em(dez(25), const {}, [shiai]).atrasado?.data, dez(22));
    });

    test('shiai em dia de keiko aparece no lugar dele', () {
      final eventos = [
        EventoKendo(id: 'k', tipo: TipoEventoKendo.keiko, data: dez(26)),
        EventoKendo(id: 's', tipo: TipoEventoKendo.shiai, data: dez(24)),
        EventoKendo(id: 'e', tipo: TipoEventoKendo.exame, data: dez(26)),
      ];
      final lista = RegrasKendo.semKeikoRepetido(
          RegrasKendo.compromissos(perfil: perfil, eventos: eventos, de: dez(21), ate: dez(27)));
      expect([for (final c in lista) (c.data, c.tipo)], [
        (dez(22), TipoEventoKendo.keiko),
        (dez(24), TipoEventoKendo.shiai),
        (dez(26), TipoEventoKendo.exame),
        (dez(26), TipoEventoKendo.keiko),
      ]);
    });
  });

  test('lê a validade impressa em vários formatos', () {
    final esperado = (inicio: DateTime(2026, 9, 24), fim: DateTime(2027, 1, 20));
    expect(lerValidade(['Data:  21/12/2026 06:33:33', 'Início:  24/09/2026', 'Fim:  20/01/2027']), esperado);
    expect(lerValidade(['INICIO 24/09/26   TERMINO 20/01/27']), esperado);
    expect(lerValidade(['Validade: 24/09/2026 a 20/01/2027']), esperado);
    expect(lerValidade(['Vencimento: 20-01-2027']), (inicio: null, fim: esperado.fim));
    expect(lerValidade(['Início: 20/01/2027', 'Fim: 24/09/2026']), (inicio: null, fim: null));
    expect(lerValidade(['Data: 21/12/2026', 'Fim: 31/02/2027', 'Supino 3x10']), (inicio: null, fim: null));
  });

  group('telas', () {
    late TreinoServicos sv;
    setUp(() {
      sv = TreinoServicos(BancoTreino(NativeDatabase.memory()));
      TreinoServicos.usar(sv);
    });

    Future<void> encerrar(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      await sv.banco.close();
    }

    Future<void> abrir(WidgetTester tester, DateTime hoje) async {
      tester.view.physicalSize = const Size(1080, 4800);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: AgendaAba(key: ValueKey(hoje), hoje: hoje))));
      await tester.pumpAndSettle();
    }

    testWidgets('um de Kendo e um de academia; Fui e Não fui', (tester) async {
      await sv.kendo.salvarPerfil(const PerfilKendoca(diasKeiko: {2, 4}));
      await sv.fichas.salvar(_ficha('f1', 'Treino A'));
      await sv.fichas.salvar(_ficha('f2', 'Treino B'));
      await sv.sessoes.agendarVarias(fichaId: 'f1', datas: [dez(14), dez(21)], diasSemana: {1, 3});
      await sv.sessoes.agendarVarias(fichaId: 'f2', datas: [dez(16), dez(23)], diasSemana: {1, 3});

      // Sexta: um atrasado de cada, e nada hoje.
      await abrir(tester, dez(25));
      expect(find.text('ATRASADOS'), findsOneWidget);
      expect(find.text('Você foi ao keiko?'), findsOneWidget);
      expect(find.text('Seg, 14/12 · 0/1 séries'), findsOneWidget);
      expect(find.text('Nenhum treino para hoje.'), findsOneWidget);
      expect((await sv.sessoes.listar()).map((s) => s.data), [dez(14), dez(28), dez(30), DateTime(2027, 1, 4)]);

      await tester.tap(find.text('Não fui'));
      await tester.pumpAndSettle();
      expect(find.text('Você foi ao keiko?'), findsNothing);
      expect(find.text('Qui, 24/12 · Não fui'), findsOneWidget);

      // Terça com keiko: responder marca, tocar de novo apaga.
      await abrir(tester, dez(29));
      expect(find.text('Você foi ao keiko?'), findsOneWidget);
      await tester.tap(find.text('Fui'));
      await tester.pumpAndSettle();
      // Fechar a lista de modalidades mantém o "Fui".
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Fui')).selected, isTrue);
      await tester.tap(find.text('Fui'));
      await tester.pumpAndSettle();
      expect((await sv.kendo.presencas()).map((p) => p.data), [dez(24)]);
      await encerrar(tester);
    });

    testWidgets('fila passa do fim da validade: avisa e estende', (tester) async {
      await sv.fichas.salvar(_ficha('f1', 'Treino A', inicio: dez(1), fim: dez(24)));
      await sv.sessoes.agendarVarias(fichaId: 'f1', datas: [dez(21), dez(23)], diasSemana: {1, 3});
      await abrir(tester, dez(21));
      expect(find.text('Treino A: vence em 3 dias.'), findsOneWidget);

      await abrir(tester, dez(23));
      expect(find.textContaining('com 1 treino marcado para depois'), findsOneWidget);
      await tester.tap(find.textContaining('ESTENDER ATÉ'));
      await tester.pumpAndSettle();
      expect((await sv.fichas.obter('f1'))!.ficha.fim, dez(28));
      expect(find.text('Treino A: vence em 5 dias.'), findsOneWidget);
      await encerrar(tester);
    });

    testWidgets('agenda até o fim da validade e guarda os dias', (tester) async {
      final f = _ficha('f1', 'Treino A', fim: DateTime(2027, 1, 8));
      await sv.fichas.salvar(f);
      await tester.pumpWidget(MaterialApp(home: AgendarPage(ficha: f.ficha, dataInicial: dez(21))));
      await tester.tap(find.text('Repetir semanalmente'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sex'));
      await tester.pumpAndSettle();
      expect(find.text('Até o fim da validade (08/01/2027)'), findsOneWidget);
      await tester.scrollUntilVisible(find.widgetWithText(ElevatedButton, 'AGENDAR'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.textContaining('Serão criadas 6 sessões'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'AGENDAR'));
      await tester.pumpAndSettle();
      expect((await sv.sessoes.listar()).last.data, DateTime(2027, 1, 8));
      expect((await sv.fichas.obter('f1'))!.ficha.diasSemana, {1, 5});
      await encerrar(tester);
    });

    testWidgets('o editor mostra, limpa e mantém a validade e os dias', (tester) async {
      await sv.fichas.salvar(_ficha('f1', 'Treino A', inicio: dez(1), fim: dez(31)));
      await sv.fichas.definirDias('f1', {1, 3});
      await tester.pumpWidget(MaterialApp(home: FichaEditorPage(original: await sv.fichas.obter('f1'))));
      await tester.pumpAndSettle();
      expect(find.text('01/12/2026'), findsOneWidget);
      expect(find.text('31/12/2026'), findsOneWidget);
      await tester.tap(find.byTooltip('Limpar início'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Salvar'));
      await tester.pumpAndSettle();
      final ficha = (await sv.fichas.obter('f1'))!.ficha;
      expect([ficha.inicio, ficha.fim, ficha.diasSemana], [null, dez(31), {1, 3}]);
      await encerrar(tester);
    });
  });
}

FichaCompleta _ficha(String id, String nome, {DateTime? inicio, DateTime? fim}) => FichaCompleta(
      FichaTreino(id: id, nome: nome, criadaEm: DateTime(2026), inicio: inicio, fim: fim),
      [
        ItemFicha(
          id: 'i-$id',
          fichaId: id,
          exercicioId: 'cat-remada',
          ordem: 0,
          objetivo: ObjetivoItem.forca,
          series: 1,
          alvo: 10,
        ),
      ],
    );

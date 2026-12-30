import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/pages/treino/agenda_aba.dart';
import 'package:senpaimobile/pages/treino/dores_page.dart';
import 'package:senpaimobile/pages/treino/evolucao_exercicio_page.dart';
import 'package:senpaimobile/pages/treino/ficha_editor_page.dart';
import 'package:senpaimobile/pages/treino/linha_do_tempo_page.dart';
import 'package:senpaimobile/pages/treino/painel_aba.dart';
import 'package:senpaimobile/pages/treino/perfil_page.dart';
import 'package:senpaimobile/pages/treino/sessao_page.dart';
import 'package:senpaimobile/pages/treino/sugestoes_page.dart';
import 'package:senpaimobile/pages/treino/treino_home_page.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/modelos/desempenho.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/modelos/kendo.dart';
import 'package:senpaimobile/treino/modelos/progressao.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late TreinoServicos servicos;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    servicos = TreinoServicos(BancoTreino(NativeDatabase.memory()));
    TreinoServicos.usar(servicos);
  });

  /// Desmonta a tela (encerra os streams do banco) antes de fechar o banco.
  Future<void> encerrar(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await servicos.banco.close();
  }

  Future<FichaCompleta> criarFicha() => servicos.fichas.salvar(FichaCompleta(
        FichaTreino(id: 'f1', nome: 'Treino A', criadaEm: DateTime(2026)),
        const [
          ItemFicha(
            id: 'i1',
            fichaId: 'f1',
            exercicioId: 'cat-saltos-laterais',
            ordem: 0,
            objetivo: ObjetivoItem.velocidade,
            series: 2,
            alvo: 6,
            descansoS: 30,
          ),
          ItemFicha(
            id: 'i2',
            fichaId: 'f1',
            exercicioId: 'cat-remada',
            ordem: 1,
            objetivo: ObjetivoItem.forca,
            series: 1,
            alvo: 10,
            cargaKg: 20,
            descansoS: 60,
          ),
        ],
      ));

  testWidgets('cria uma ficha com um exercício pela tela', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TreinoHomePage(abaInicial: 1)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhuma ficha ainda'), findsOneWidget);

    await tester.tap(find.byTooltip('Nova ficha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manual'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nome da ficha'), 'Treino A');

    await tester.tap(find.text('EXERCÍCIO'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Buscar exercício'), 'prancha');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prancha'));
    await tester.pumpAndSettle();

    // Prancha é de core: objetivo sugerido resistência, alvo em segundos.
    expect(find.text('s'), findsWidgets);
    await tester.tap(find.byTooltip('Confirmar'));
    await tester.pumpAndSettle();
    expect(find.text('Prancha'), findsOneWidget);
    expect(find.textContaining('3 × 30 s'), findsOneWidget);

    await tester.tap(find.byTooltip('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Treino A'), findsOneWidget);

    final fichas = await servicos.fichas.listar();
    final salva = (await servicos.fichas.obter(fichas.single.id))!;
    expect(salva.itens.single.exercicioId, 'cat-prancha');
    expect(salva.itens.single.objetivo, ObjetivoItem.resistencia);

    await encerrar(tester);
  });

  testWidgets('agenda: o atrasado vira o de hoje, os outros andam e o histórico fica', (tester) async {
    await criarFicha();
    final hoje = DateTime(2026, 12, 21);
    await servicos.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 19));
    await servicos.sessoes.agendar(fichaId: 'f1', data: hoje);
    await servicos.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 23));
    final feita = await servicos.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 18));
    await servicos.sessoes.finalizar(feita.sessao.id, rpe: 6);

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: AgendaAba(hoje: hoje))));
    await tester.pumpAndSettle();

    expect(find.text('ATRASADOS'), findsNothing);
    expect(find.text('Treino A passou de Sáb, 19/12 para hoje. Mais 2 treinos mudaram de dia.'), findsOneWidget);
    expect(find.text('HOJE'), findsOneWidget);
    expect(find.text('PRÓXIMAS'), findsOneWidget);
    expect(find.text('HISTÓRICO'), findsOneWidget);
    expect(find.text('Seg, 21/12 · 0/3 séries · adiado de Sáb, 19/12'), findsOneWidget);
    // Dias marcados: seg, qua e sáb.
    expect(find.text('Qua, 23/12 · 0/3 séries'), findsOneWidget);
    expect(find.text('Sáb, 26/12 · 0/3 séries'), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar aviso'));
    await tester.pumpAndSettle();
    expect(find.textContaining('passou de'), findsNothing);
    expect(find.textContaining('Pulada · RPE 6'), findsOneWidget);

    await encerrar(tester);
  });

  testWidgets('executa a sessão: marca séries, descanso e finaliza', (tester) async {
    await criarFicha();
    final s = await servicos.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21));

    await tester.pumpWidget(MaterialApp(home: SessaoPage(sessaoId: s.sessao.id)));
    await tester.pumpAndSettle();
    expect(find.text('Saltos laterais'), findsOneWidget);
    expect(find.text('Remada'), findsOneWidget);
    expect(find.textContaining('1 × 10 reps · 20 kg · 60 s'), findsOneWidget);

    // Marca a 1ª série: sessão em andamento e descanso de 30 s.
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    expect(find.text('DESCANSO'), findsOneWidget);
    expect(find.text('0:30'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('0:28'), findsOneWidget);
    await tester.tap(find.text('PULAR'));
    await tester.pump();
    expect(find.text('DESCANSO'), findsNothing);
    expect((await servicos.sessoes.obter(s.sessao.id))!.sessao.status, StatusSessao.andamento);

    // Marca execução rápida na 1ª série de velocidade.
    await tester.tap(find.byTooltip('Execução rápida/explosiva').first);
    await tester.pump();

    // Ajusta a remada para 8 repetições antes de marcar.
    await tester.tap(find.textContaining('10 reps · 20 kg').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Realizado'), '8');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining('8 reps · 20 kg (ajustado)'), findsOneWidget);

    // Marca as outras duas (a última não liga o descanso).
    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pump();
    await tester.tap(find.text('PULAR'));
    await tester.pump();
    await tester.tap(find.byType(Checkbox).at(2));
    await tester.pump();
    expect(find.text('DESCANSO'), findsNothing);

    await tester.tap(find.text('FINALIZAR SESSÃO'));
    await tester.pumpAndSettle();
    expect(find.text('3 de 3 séries feitas.'), findsOneWidget);
    await tester.tap(find.text('FINALIZAR'));
    await tester.pumpAndSettle();

    final lida = (await servicos.sessoes.obter(s.sessao.id))!;
    expect(lida.sessao.status, StatusSessao.concluida);
    expect(lida.sessao.rpeSessao, 7);
    expect(lida.registros.first.rapida, isTrue);
    expect(lida.registros.last.alvoFeito, 8);

    await encerrar(tester);
  });

  testWidgets('aceita uma sugestão pela tela e a ficha muda', (tester) async {
    await criarFicha();
    // Remada no topo (10 reps, sem faixa): a regra de força sobe a carga.
    final s = await servicos.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21));
    for (final r in s.registros) {
      await servicos.sessoes.atualizarRegistro(r.concluir());
    }
    await servicos.sessoes.finalizar(s.sessao.id, rpe: 7);
    final geradas = await servicos.sugestoes.gerarParaSessao(s.sessao.id, hoje: DateTime(2026, 12, 21));
    expect(geradas.novas.single.regra, 'forca.carga');

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: AgendaAba(hoje: DateTime(2026, 12, 21)))));
    await tester.pumpAndSettle();
    expect(find.text('1 sugestão de progressão'), findsOneWidget);

    await tester.tap(find.text('1 sugestão de progressão'));
    await tester.pumpAndSettle();
    expect(find.byType(SugestoesPage), findsOneWidget);
    expect(find.text('Remada'), findsOneWidget);
    expect(find.text('Carga: 20 kg → 22,5 kg'), findsOneWidget);

    await tester.tap(find.text('ACEITAR'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ficha atualizada'), findsOneWidget);
    expect(find.text('ACEITAR'), findsNothing);
    expect(find.text('RESPONDIDAS'), findsOneWidget);

    final item = (await servicos.fichas.obter('f1'))!.itens.last;
    expect(item.cargaKg, 22.5);

    await encerrar(tester);
  });

  testWidgets('registra uma dor pela tela', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DoresPage()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhuma dor registrada'), findsOneWidget);

    await tester.tap(find.byTooltip('Registrar dor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Joelho'));
    await tester.pump();
    await tester.tap(find.text('REGISTRAR'));
    await tester.pumpAndSettle();

    expect(find.text('Joelho'), findsOneWidget);
    final dores = await servicos.dores.listar();
    expect(dores.single.regiao, 'Joelho');
    expect(dores.single.intensidade, 3);
    expect(dores.single, isA<RegistroDor>());

    await encerrar(tester);
  });

  testWidgets('painel mostra indicadores e abre a evolução do exercício', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PainelAba(hoje: DateTime(2026, 12, 23)))));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhuma sessão finalizada'), findsOneWidget);

    await criarFicha();
    final s = await servicos.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21));
    for (final r in s.registros) {
      await servicos.sessoes.atualizarRegistro(r.concluir());
    }
    await servicos.sessoes.finalizar(s.sessao.id, rpe: 7);
    await servicos.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 22)); // atrasada
    await tester.pumpAndSettle();

    expect(find.text('ADERÊNCIA'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('semanas seguidas'), findsOneWidget);
    expect(find.text('SESSÕES POR SEMANA'), findsOneWidget);
    expect(find.text('Membros inferiores'), findsNothing);
    expect(find.text('Pliometria'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Remada'), 200);
    await tester.tap(find.text('Remada'));
    await tester.pumpAndSettle();
    expect(find.byType(EvolucaoExercicioPage), findsOneWidget);
    expect(find.text('1 sessão com séries feitas'), findsOneWidget);
    expect(find.text('1RM estimado'), findsWidgets);
    await tester.scrollUntilVisible(find.text('RECORDES'), 200);
    expect(find.text('20 kg'), findsOneWidget); // carga máxima

    await encerrar(tester);
  });

  testWidgets('cria uma ficha a partir de um modelo, ajustada ao perfil', (tester) async {
    await servicos.kendo.salvarPerfil(const PerfilKendoca(duracaoSessaoMin: 30));
    await tester.pumpWidget(const MaterialApp(home: TreinoHomePage(abaInicial: 1)));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Nova ficha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A partir de modelo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sessão de 30 min: 4 exercícios'), findsOneWidget);

    await tester.tap(find.text('USAR MODELO').first); // Ashisabaki
    await tester.pumpAndSettle();
    expect(find.text('NOVA FICHA'), findsOneWidget);
    expect(find.text('Saltos laterais'), findsOneWidget);

    await tester.tap(find.byTooltip('Salvar'));
    await tester.pumpAndSettle();
    final ficha = (await servicos.fichas.obter((await servicos.fichas.listar()).single.id))!;
    expect(ficha.ficha.nome, 'Ashisabaki');
    expect(ficha.ficha.origem, OrigemFicha.modelo);
    expect(ficha.ficha.foco, FocoKendo.ashisabaki);
    expect(ficha.itens, hasLength(4));

    await encerrar(tester);
  });

  testWidgets('agenda mostra shiai, keiko e aviso de pernas pesadas', (tester) async {
    final hoje = DateTime(2026, 12, 21); // segunda
    await servicos.kendo.salvarPerfil(const PerfilKendoca(diasKeiko: {3}, diasKeikoForte: {3}));
    await servicos.kendo.salvarEvento(EventoKendo(id: 'sh', tipo: TipoEventoKendo.shiai, data: DateTime(2026, 12, 27)));
    await servicos.fichas.salvar(FichaCompleta(
      FichaTreino(id: 'f1', nome: 'Pernas', criadaEm: DateTime(2026)),
      const [
        ItemFicha(
          id: 'i1',
          fichaId: 'f1',
          exercicioId: 'cat-agachamento-bulgaro',
          ordem: 0,
          objetivo: ObjetivoItem.forca,
          series: 3,
          alvo: 8,
          descansoS: 90,
        ),
      ],
    ));
    await servicos.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 22)); // véspera do keiko forte

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: AgendaAba(hoje: hoje))));
    await tester.pumpAndSettle();

    expect(find.textContaining('Shiai em 6 dias'), findsOneWidget);
    expect(find.text('Semana de shiai: volume menor e sem progressão.'), findsOneWidget);
    expect(find.text('Keiko forte'), findsWidgets);
    expect(find.textContaining('Pernas pesadas com keiko forte no dia seguinte'), findsOneWidget);
    // Shiai dentro da janela gera a sugestão ao abrir a agenda.
    expect(find.text('1 sugestão de progressão'), findsOneWidget);

    await encerrar(tester);
  });

  testWidgets('salva o perfil pela tela', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PerfilPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ter').first); // dia de keiko
    await tester.pump();
    expect(find.text('KEIKO FORTE'), findsOneWidget);
    await tester.tap(find.text('60 min'));
    await tester.pump();
    await tester.tap(find.byTooltip('Salvar'));
    await tester.pumpAndSettle();

    final p = await servicos.kendo.perfil();
    expect(p.diasKeiko, {2});
    expect(p.duracaoSessaoMin, 60);

    await encerrar(tester);
  });

  testWidgets('registra uma bateria de testes pelo painel', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PainelAba(hoje: DateTime(2026, 12, 21)))));
    await tester.pumpAndSettle();
    expect(find.text('Faça sua primeira bateria de testes'), findsOneWidget);

    await tester.tap(find.text('Faça sua primeira bateria de testes'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Prancha'), '60');
    await tester.enterText(find.widgetWithText(TextField, 'Hexágono'), '11,5');
    await tester.tap(find.byTooltip('Salvar'));
    await tester.pumpAndSettle();

    final testes = await servicos.desempenho.listar();
    expect(testes.map((t) => (t.tipo, t.valor)).toSet(), {(TipoTeste.prancha, 60.0), (TipoTeste.hexagono, 11.5)});
    expect(find.text('Faça sua primeira bateria de testes'), findsNothing);
    expect(find.text('60 s'), findsOneWidget);

    // Novo hexágono mais rápido: aparece como melhora.
    await servicos.desempenho.registrar([
      TesteDesempenho(id: 'h2', tipo: TipoTeste.hexagono, valor: 10.35, data: DateTime(2027, 2, 1)),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('10% melhor'), findsOneWidget);

    await encerrar(tester);
  });

  testWidgets('linha do tempo agrupa os marcos por mês', (tester) async {
    await servicos.desempenho.registrar([
      TesteDesempenho(id: 't1', tipo: TipoTeste.prancha, valor: 60, data: DateTime(2026, 11, 3)),
      TesteDesempenho(id: 't2', tipo: TipoTeste.prancha, valor: 75, data: DateTime(2026, 12, 15)),
    ]);
    await servicos.dores.registrar(
        RegistroDor(id: 'd', regiao: 'Joelho', intensidade: 4, data: DateTime(2026, 12, 10, 18)));

    await tester.pumpWidget(MaterialApp(home: LinhaDoTempoPage(hoje: DateTime(2026, 12, 21))));
    await tester.pumpAndSettle();

    expect(find.text('DEZEMBRO DE 2026'), findsOneWidget);
    expect(find.text('NOVEMBRO DE 2026'), findsOneWidget);
    expect(find.text('Testes de desempenho'), findsNWidgets(2));
    expect(find.textContaining('Prancha 75 s (25% melhor)'), findsOneWidget);
    expect(find.text('Dor: Joelho (4/10)'), findsOneWidget);

    await encerrar(tester);
  });

  testWidgets('lê uma ficha colada, revisa, cria o exercício que falta e salva com bi-set', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TreinoHomePage(abaInicial: 1)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nova ficha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ler ficha impressa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Colar texto'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'Treino B - costas\nBi-set: Remada 3x12 + Face pull 3x15\nArremesso de medicine ball 4x10 30kg\nPrancha 3x30s',
    );
    await tester.tap(find.text('LER'));
    await tester.pumpAndSettle();

    expect(find.text('4 exercícios lidos, 1 para conferir.'), findsOneWidget);
    expect(find.text('BI-SET'), findsNWidgets(2));
    // As cargas leves aparecem como sugestão.
    expect(find.text('Carga leve sugerida para começar (a ficha não informa)'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Escolher exercício'), 200, scrollable: find.byType(Scrollable).first);

    // Sem exercício escolhido, não continua.
    await tester.tap(find.byTooltip('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Escolha o exercício de "Arremesso de medicine ball".'), findsOneWidget);
    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).removeCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('CADASTRAR'));
    await tester.tap(find.text('CADASTRAR'));
    await tester.pumpAndSettle();
    // Só para esta ficha: não aparece no catálogo.
    await tester.tap(find.text('Guardar no catálogo'));
    await tester.pumpAndSettle();
    expect(find.text('Vale só para esta ficha'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'CADASTRAR'));
    await tester.pumpAndSettle();
    expect(find.text('Arremesso de medicine ball'), findsOneWidget);
    expect(await servicos.exercicios.listar(busca: 'medicine ball'), isEmpty);
    await tester.drag(find.byType(ListView), const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(find.text('4 exercícios lidos.'), findsOneWidget);

    await tester.tap(find.byTooltip('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('NOVA FICHA'), findsOneWidget);
    expect(find.text('BI-SET 1/2'), findsOneWidget);
    await tester.tap(find.byTooltip('Salvar'));
    await tester.pumpAndSettle();

    final ficha = (await servicos.fichas.listar()).single;
    expect(ficha.nome, 'Treino B - costas');
    expect(ficha.origem, OrigemFicha.foto);
    final itens = (await servicos.fichas.obter(ficha.id))!.itens;
    expect(itens.map((i) => (i.series, i.alvo, i.cargaKg, i.grupo)), [
      (3, 12, 4.0, 1), // carga leve sugerida
      (3, 15, 10.0, 1),
      (4, 10, 30.0, null),
      (3, 30, null, null),
    ]);

    await encerrar(tester);
  });

  testWidgets('junta exercícios em bi-set no editor e a sessão não descansa entre eles', (tester) async {
    final ficha = await criarFicha();
    await tester.pumpWidget(MaterialApp(home: FichaEditorPage(original: ficha)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Juntar com o próximo (bi-set/tri-set)'));
    await tester.pumpAndSettle();
    expect(find.text('BI-SET 1/2'), findsOneWidget);
    expect(find.text('BI-SET 2/2'), findsOneWidget);
    await tester.tap(find.byTooltip('Salvar'));
    await tester.pumpAndSettle();
    expect((await servicos.fichas.obter('f1'))!.itens.map((i) => i.grupo), [1, 1]);

    final s = await servicos.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21));
    await tester.pumpWidget(const SizedBox()); // o editor fechou a única rota
    await tester.pumpWidget(MaterialApp(home: SessaoPage(sessaoId: s.sessao.id)));
    await tester.pumpAndSettle();
    expect(find.textContaining('BI-SET 1/2'), findsOneWidget);

    // 1º exercício do bi-set: sem descanso. Último: descanso normal.
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    expect(find.text('DESCANSO'), findsNothing);
    await tester.tap(find.byType(Checkbox).last);
    await tester.pump();
    expect(find.text('DESCANSO'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    await tester.tap(find.text('PULAR'));
    await tester.pump();

    await encerrar(tester);
  });
}

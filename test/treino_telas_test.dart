import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/pages/treino/agenda_aba.dart';
import 'package:senpaimobile/pages/treino/sessao_page.dart';
import 'package:senpaimobile/pages/treino/treino_home_page.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late TreinoServicos servicos;

  setUp(() {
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

  testWidgets('agenda separa atrasadas, hoje, próximas e histórico', (tester) async {
    await criarFicha();
    final hoje = DateTime(2026, 12, 21);
    await servicos.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 19));
    await servicos.sessoes.agendar(fichaId: 'f1', data: hoje);
    await servicos.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 23));
    final feita = await servicos.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 18));
    await servicos.sessoes.finalizar(feita.sessao.id, rpe: 6);

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: AgendaAba(hoje: hoje))));
    await tester.pumpAndSettle();

    expect(find.text('ATRASADAS (1)'), findsOneWidget);
    expect(find.text('HOJE'), findsOneWidget);
    expect(find.text('PRÓXIMAS'), findsOneWidget);
    expect(find.text('HISTÓRICO'), findsOneWidget);
    expect(find.textContaining('Seg, 21/12 · 0/3 séries'), findsOneWidget);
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
}

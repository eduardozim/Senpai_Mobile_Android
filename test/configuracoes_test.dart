import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:senpaimobile/pages/configuracoes_page.dart';
import 'package:senpaimobile/pages/menu_page.dart';
import 'package:senpaimobile/pages/treino/conta_senpai_page.dart';
import 'package:senpaimobile/pages/treino/relogio_page.dart';
import 'package:senpaimobile/pages/treino/treino_home_page.dart';
import 'package:senpaimobile/senpai/config_senpai.dart';
import 'package:senpaimobile/senpai/cofre.dart';
import 'package:senpaimobile/senpai/senpai_servicos.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoio/fonte_wearable_falsa.dart';
import 'apoio/servidor_falso.dart';

const _movidos = [
  'Conta SenpAI',
  'Relógio e saúde',
  'Exportar backup (JSON)',
  'Exportar planilha (CSV)',
  'Importar backup',
];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late TreinoServicos servicos;

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    servicos = TreinoServicos(BancoTreino(NativeDatabase.memory()), wearable: FonteWearableFalsa());
    TreinoServicos.usar(servicos);
    SenpaiServicos.usar(SenpaiServicos(
      cofre: CofreMemoria(),
      cliente: ServidorFalso().cliente,
      config: ConfigSenpai(AmbienteSenpai.dev, Uri.parse('http://pc:8080')),
      intervaloTarefas: Duration.zero,
    ));
  });

  tearDown(() => SenpaiServicos.usar(null));

  Future<void> encerrar(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await servicos.banco.close();
  }

  testWidgets('o cartão do menu principal abre Configurações com todos os itens', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MenuPage()));
    await tester.scrollUntilVisible(find.text('Configurações'), 100);
    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();

    expect(find.byType(ConfiguracoesPage), findsOneWidget);
    for (final item in _movidos) {
      await tester.scrollUntilVisible(find.text(item), 100);
    }
    await encerrar(tester);
  });

  testWidgets('ordem dos cartões do menu principal', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: MenuPage()));
    final alturas = [
      for (final t in ['Preparação Física', 'Timer de Treino', 'SenpAI Camera', 'Configurações'])
        tester.getTopLeft(find.text(t)).dy,
    ];
    expect(alturas, [...alturas]..sort());
    await encerrar(tester);
  });

  testWidgets('Conta SenpAI e Relógio e saúde abrem por Configurações', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ConfiguracoesPage()));
    await tester.tap(find.text('Conta SenpAI'));
    await tester.pumpAndSettle();
    expect(find.byType(ContaSenpaiPage), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Relógio e saúde'));
    await tester.pumpAndSettle();
    expect(find.byType(RelogioPage), findsOneWidget);
    await encerrar(tester);
  });

  testWidgets('o menu da Preparação Física fica só com os itens de treino', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TreinoHomePage()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mais opções'));
    await tester.pumpAndSettle();

    for (final item in ['Perfil do kendoca', 'Agenda de Kendo', 'Registro de dor']) {
      expect(find.text(item), findsOneWidget);
    }
    for (final item in _movidos) {
      expect(find.text(item), findsNothing);
    }
    await encerrar(tester);
  });
}

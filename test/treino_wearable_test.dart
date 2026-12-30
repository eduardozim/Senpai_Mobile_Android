import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/pages/treino/relogio_page.dart';
import 'package:senpaimobile/pages/treino/resumo_fc_card.dart';
import 'package:senpaimobile/pages/treino/sessao_page.dart';
import 'package:senpaimobile/treino/dados/backup.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/ia/contrato_ia.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/modelos/kendo.dart';
import 'package:senpaimobile/treino/modelos/sessao.dart';
import 'package:senpaimobile/treino/modelos/wearable.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';
import 'package:senpaimobile/treino/wearable/fonte_wearable.dart';
import 'package:senpaimobile/treino/wearable/servico_fc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoio/fonte_wearable_falsa.dart';

final inicio = DateTime(2026, 12, 22, 18);
final fim = inicio.add(const Duration(minutes: 10));

ResumoFc? calcular(List<AmostraFc> amostras, {int? referencia = 200, double? calorias}) => ResumoFc.calcular(
      sessaoId: 's',
      inicio: inicio,
      fim: fim,
      leitura: LeituraFc(amostras, caloriasAtivas: calorias),
      fcReferencia: referencia,
      fonte: 'falsa',
      lidoEm: fim,
    );

AmostraFc aos(int segundos, int bpm) => AmostraFc(inicio.add(Duration(seconds: segundos)), bpm);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('zonas e resumo', () {
    test('zona por % da FC máxima, faixas e estimativa', () {
      expect(ZonasFc.zonaDe(99, 200), 0);
      expect(ZonasFc.zonaDe(100, 200), 1);
      expect(ZonasFc.zonaDe(139, 200), 2);
      expect(ZonasFc.zonaDe(160, 200), 4);
      expect(ZonasFc.zonaDe(190, 200), 5);
      expect(ZonasFc.faixa(0, 200), '< 100 bpm');
      expect(ZonasFc.faixa(1, 200), '100–119 bpm');
      expect(ZonasFc.faixa(5, 200), '≥ 180 bpm');
      expect(ZonasFc.estimarFcMaxima(30), 190);
    });

    test('média, máxima e tempo em cada zona, com buraco limitado a 60 s', () {
      final r = calcular([
        aos(0, 90), // abaixo: 30 s
        aos(30, 150), // zona 3: 30 s
        aos(60, 185), // zona 5: buraco de 5 min conta só 60 s
        aos(360, 120), // zona 2: até o fim (240 s), conta 60 s
        AmostraFc(inicio.subtract(const Duration(minutes: 1)), 200), // fora do período
        aos(400, 300), // leitura impossível
      ], calorias: 123.456)!;
      expect(r.amostras, 4);
      expect(r.fcMedia, 136); // (90 + 150 + 185 + 120) / 4 = 136,25
      expect(r.fcMaxima, 185);
      expect(r.segundosPorZona, [30, 0, 60, 30, 0, 60]);
      expect(r.caloriasAtivas, 123.5);
      expect(r.validar(), isNull);
    });

    test('sem FC máxima, sem zonas; sem amostras, sem resumo', () {
      final r = calcular([aos(0, 120), aos(30, 130)], referencia: null)!;
      expect(r.segundosPorZona, isEmpty);
      expect(r.fcReferencia, isNull);
      expect(r.caloriasAtivas, isNull);
      expect(calcular(const []), isNull);
      expect(calcular([aos(0, 10)]), isNull);
      expect(calcular([aos(0, 120)], calorias: -5)!.caloriasAtivas, isNull);
    });

    test('JSON vai e volta; JSON incompleto ou inválido é recusado', () {
      final r = calcular([aos(0, 120), aos(30, 160)], calorias: 80)!;
      final lido = ResumoFc.fromJson(r.toJson())!;
      expect(lido.toJson(), r.toJson());
      expect(ResumoFc.fromJson({...r.toJson(), 'fcMedia': null}), isNull);
      expect(ResumoFc.fromJson({...r.toJson(), 'segundosPorZona': 'x'}), isNull);
      expect(ResumoFc.fromJson({...r.toJson(), 'segundosPorZona': [1, 'a']}), isNull);
      expect(ResumoFc.fromJson({...r.toJson(), 'segundosPorZona': [1, 2]})!.validar(), 'Zonas de FC inválidas');
      expect(ResumoFc.fromJson({...r.toJson(), 'fcMedia': 400})!.validar(), contains('FC média'));
      expect(ResumoFc.fromJson({...r.toJson(), 'fcReferencia': 50})!.validar(), contains('referência'));
      expect(ResumoFc.fromJson({...r.toJson(), 'fim': inicio.subtract(const Duration(hours: 1)).toIso8601String()})!
          .validar(), 'Período de FC inválido');
    });

    test('duração curta', () {
      expect(duracaoCurta(45), '45 s');
      expect(duracaoCurta(720), '12 min');
      expect(duracaoCurta(3900), '1 h 05');
    });
  });

  group('perfil', () {
    test('FC máxima: faixa, JSON e cópia; não vai para a IA', () {
      const p = PerfilKendoca(duracaoSessaoMin: 60);
      final com = p.comFcMaxima(190, estimada: true);
      expect(com.duracaoSessaoMin, 60);
      expect(com.fcMaximaEstimada, isTrue);
      expect(PerfilKendoca.fromJson(com.toJson())!.fcMaxima, 190);
      expect(PerfilKendoca.fromJson(com.toJson())!.fcMaximaEstimada, isTrue);
      expect(p.comFcMaxima(null, estimada: true).fcMaximaEstimada, isFalse);
      expect(p.toJson().containsKey('fcMaxima'), isFalse);
      expect(p.comFcMaxima(90).validar(), contains('FC máxima'));
      expect(p.comFcMaxima(240).validar(), contains('FC máxima'));
      expect(perfilParaIa(com).keys, isNot(contains('fc_maxima')));
      expect(perfilParaIa(com).values, isNot(contains(190)));
    });
  });

  group('serviço e banco', () {
    late TreinoServicos sv;
    late FonteWearableFalsa fonte;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      fonte = FonteWearableFalsa();
      sv = TreinoServicos(BancoTreino(NativeDatabase.memory()), wearable: fonte);
    });
    tearDown(() => sv.banco.close());

    test('liga e desliga a leitura (preferência do aparelho)', () async {
      expect(await sv.fc.ligado(), isFalse);
      await sv.fc.definirLigado(true);
      expect(await sv.fc.ligado(), isTrue);
    });

    test('lê o período da sessão, usa a FC máxima do perfil e grava', () async {
      await sv.kendo.salvarPerfil(const PerfilKendoca(fcMaxima: 200));
      final sessao = await sessaoFeita(sv);
      final r = (await sv.fc.buscar(sessao))!;
      expect(r.inicio, inicio);
      expect(r.fim, fim);
      expect(r.fonte, 'falsa');
      expect(r.fcReferencia, 200);
      expect(r.amostras, 21);
      expect(r.segundosPorZona.reduce((a, b) => a + b), 600);
      expect((await sv.resumosFc.obter(sessao.id))!.fcMedia, r.fcMedia);

      // Ler de novo substitui o resumo.
      fonte.bpm = (_) => 120;
      await sv.fc.buscar(sessao);
      expect((await sv.resumosFc.obter(sessao.id))!.fcMedia, 120);
      expect(await sv.resumosFc.listar(), hasLength(1));

      // Apagar a sessão apaga o resumo.
      await sv.sessoes.excluir(sessao.id);
      expect(await sv.resumosFc.listar(), isEmpty);
    });

    test('sem período, sem dados ou com erro: nada é gravado', () async {
      final planejada = (await sessaoFeita(sv, semPeriodo: true));
      expect(ServicoFc.temPeriodo(planejada), isFalse);
      expect(await sv.fc.buscar(planejada), isNull);
      expect(fonte.leituras, 0);

      final sessao = await sessaoFeita(sv, id: 'f2');
      fonte.semDados = true;
      expect(await sv.fc.buscar(sessao), isNull);
      fonte
        ..semDados = false
        ..erro = const ErroWearable(TipoErroWearable.semPermissao);
      await expectLater(sv.fc.buscar(sessao), throwsA(isA<ErroWearable>()));
      expect(await sv.resumosFc.listar(), isEmpty);
      expect(const ErroWearable(TipoErroWearable.temporario).mensagem, contains('ocupado'));
    });

    test('resumo inválido não é gravado', () async {
      final sessao = await sessaoFeita(sv);
      final r = ResumoFc(
        sessaoId: sessao.id,
        inicio: inicio,
        fim: fim,
        fcMedia: 120,
        fcMaxima: 400,
        amostras: 1,
        fonte: 'falsa',
        lidoEm: fim,
      );
      await expectLater(sv.resumosFc.salvar(r), throwsArgumentError);
    });

    test('backup e planilha levam o resumo; importação confere a sessão', () async {
      await sv.kendo.salvarPerfil(const PerfilKendoca(fcMaxima: 190, fcMaximaEstimada: true));
      final sessao = await sessaoFeita(sv);
      final r = (await sv.fc.buscar(sessao))!;

      final b = await sv.exportacao.gerarBackup();
      final lido = BackupTreino.ler(b.paraTexto()).backup!;
      expect(lido.resumosFc.single.toJson(), r.toJson());
      expect(lido.perfil!.fcMaxima, 190);

      final csv = await sv.exportacao.gerarCsv();
      final linhas = csv.substring(1).trim().split('\r\n');
      expect(linhas.first, contains(';rpe_sessao;fc_media_sessao;fc_maxima_sessao;calorias_ativas_sessao;'));
      expect(linhas[1], contains(';${r.fcMedia};${r.fcMaxima};250;'));

      final destino = TreinoServicos(BancoTreino(NativeDatabase.memory()), wearable: fonte);
      try {
        await destino.exportacao.importar(lido);
        expect((await destino.resumosFc.obter(sessao.id))!.fcMaxima, r.fcMaxima);

        final orfao = BackupTreino(exportadoEm: fim, resumosFc: [r.copiaPara('outra')]);
        await expectLater(destino.exportacao.importar(orfao), throwsStateError);
      } finally {
        await destino.banco.close();
      }

      final repetido = {
        ...b.toJson(),
        'resumosFc': [r.toJson(), r.toJson()],
      };
      expect(BackupTreino.ler(jsonTexto(repetido)).erro, contains('repetidos'));
      final invalido = {
        ...b.toJson(),
        'resumosFc': [
          {...r.toJson(), 'amostras': 0},
        ],
      };
      expect(BackupTreino.ler(jsonTexto(invalido)).erro, contains('Resumo de FC'));
    });

    test('migra o banco da versão 5 para a 6', () async {
      final dir = await Directory.systemTemp.createTemp('treino_v5');
      final arquivo = File('${dir.path}/treino.sqlite');
      try {
        final v5 = BancoTreino(NativeDatabase(arquivo));
        await v5.customStatement('DROP TABLE resumos_fc');
        await v5.customStatement('ALTER TABLE itens_ficha DROP COLUMN cada_lado');
        await v5.customStatement('DROP TABLE presencas_keiko');
        await v5.customStatement('ALTER TABLE fichas DROP COLUMN inicio');
        await v5.customStatement('ALTER TABLE fichas DROP COLUMN fim');
        await v5.customStatement('ALTER TABLE fichas DROP COLUMN dias_semana');
        await v5.customStatement('ALTER TABLE sessoes DROP COLUMN faltas');
        await v5.customStatement('PRAGMA user_version = 5');
        await v5.close();

        final v6 = TreinoServicos(BancoTreino(NativeDatabase(arquivo)), wearable: fonte);
        final sessao = await sessaoFeita(v6);
        expect(await v6.fc.buscar(sessao), isNotNull);
        await v6.banco.close();
      } finally {
        await dir.delete(recursive: true);
      }
    });
  });

  group('telas', () {
    late TreinoServicos servicos;
    late FonteWearableFalsa fonte;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      fonte = FonteWearableFalsa();
      servicos = TreinoServicos(BancoTreino(NativeDatabase.memory()), wearable: fonte);
      TreinoServicos.usar(servicos);
    });

    Future<void> encerrar(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await servicos.banco.close();
    }

    testWidgets('sessão finalizada: busca os dados do relógio e mostra as zonas', (tester) async {
      await servicos.kendo.salvarPerfil(const PerfilKendoca(fcMaxima: 200));
      await servicos.fc.definirLigado(true);
      fonte.semDados = true; // o relógio ainda não sincronizou
      final sessao = await tester.runAsync(() => sessaoFeita(servicos));

      await tester.pumpWidget(MaterialApp(home: SessaoPage(sessaoId: sessao!.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BUSCAR DADOS DO RELÓGIO'));
      await tester.pumpAndSettle();
      expect(find.textContaining('ainda não tem dados'), findsOneWidget);

      fonte.semDados = false;
      await tester.tap(find.text('BUSCAR DADOS DO RELÓGIO'));
      await tester.pumpAndSettle();
      expect(find.byType(ResumoFcCard), findsOneWidget);
      expect(find.textContaining('250 kcal'), findsOneWidget);
      expect(find.text('Zona 3'), findsOneWidget);
      expect(find.text('BUSCAR DADOS DO RELÓGIO'), findsNothing);

      fonte.erro = const ErroWearable(TipoErroWearable.semPermissao);
      await tester.tap(find.byTooltip('Ler de novo do relógio'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Falta a permissão'), findsOneWidget);
      expect(find.byType(ResumoFcCard), findsOneWidget);

      await encerrar(tester);
    });

    testWidgets('sessão finalizada sem a leitura ligada não oferece buscar', (tester) async {
      final sessao = await tester.runAsync(() => sessaoFeita(servicos));
      await tester.pumpWidget(MaterialApp(home: SessaoPage(sessaoId: sessao!.id)));
      await tester.pumpAndSettle();
      expect(find.text('BUSCAR DADOS DO RELÓGIO'), findsNothing);
      await encerrar(tester);
    });

    testWidgets('ao finalizar a sessão, lê o relógio', (tester) async {
      await servicos.fc.definirLigado(true);
      final sessao = await tester.runAsync(() async {
        final s = await sessaoFeita(servicos, finalizar: false);
        final iniciada = s.copyWith(
          status: StatusSessao.andamento,
          iniciadaEm: DateTime.now().subtract(const Duration(minutes: 10)),
        );
        await servicos.sessoes.atualizarSessao(iniciada);
        return iniciada;
      });
      await tester.pumpWidget(MaterialApp(home: SessaoPage(sessaoId: sessao!.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('FINALIZAR SESSÃO'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('FINALIZAR'));
      await tester.pumpAndSettle();
      expect(fonte.leituras, 1);
      expect(await tester.runAsync(() => servicos.resumosFc.obter(sessao.id)), isNotNull);
      await encerrar(tester);
    });

    testWidgets('Relógio e saúde: liga com permissão, estima e salva a FC máxima', (tester) async {
      fonte.permissao = false;
      await tester.pumpWidget(const MaterialApp(home: RelogioPage()));
      await tester.pumpAndSettle();
      expect(find.text('Disponível neste celular'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(fonte.pedidos, 1);
      expect(find.text('Ligado'), findsOneWidget);
      expect(await tester.runAsync(() => servicos.fc.ligado()), isTrue);

      await tester.tap(find.text('ESTIMAR PELA IDADE'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Idade'), '5');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Idade entre'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Idade'), '30');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('190'), findsOneWidget);
      expect(find.text('Estimada pela idade'), findsOneWidget);
      await tester.dragUntilVisible(find.text('152–170 bpm'), find.byType(ListView), const Offset(0, -200));
      expect(find.text('152–170 bpm'), findsOneWidget); // zona 4

      await tester.tap(find.byTooltip('Salvar'));
      await tester.pumpAndSettle();
      final perfil = await tester.runAsync(() => servicos.kendo.perfil());
      expect(perfil!.fcMaxima, 190);
      expect(perfil.fcMaximaEstimada, isTrue);

      await encerrar(tester);
    });

    testWidgets('Relógio e saúde: permissão negada, desligar e FC inválida', (tester) async {
      fonte
        ..permissao = false
        ..concedeAoPedir = false;
      await tester.pumpWidget(const MaterialApp(home: RelogioPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.textContaining('Falta a permissão'), findsOneWidget);
      expect(await tester.runAsync(() => servicos.fc.ligado()), isFalse);

      fonte.concedeAoPedir = true;
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.textContaining('Leitura desligada'), findsOneWidget);
      expect(await tester.runAsync(() => servicos.fc.ligado()), isFalse);

      await tester.enterText(find.widgetWithText(TextField, 'FC máxima'), '300');
      await tester.tap(find.byTooltip('Salvar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('entre 100 e 230'), findsOneWidget);

      await encerrar(tester);
    });

    testWidgets('Relógio e saúde: sem Health Connect, oferece instalar', (tester) async {
      fonte.estado = DisponibilidadeWearable.precisaInstalar;
      await tester.pumpWidget(const MaterialApp(home: RelogioPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ABRIR A LOJA'));
      await tester.pumpAndSettle();
      expect(fonte.instalacoes, 1);
      expect(fonte.pedidos, 0);

      await tester.tap(find.text('Privacidade dos dados de saúde'));
      await tester.pumpAndSettle();
      expect(find.textContaining('não grava nada no Health Connect'), findsOneWidget);

      await encerrar(tester);
    });

    testWidgets('Relógio e saúde: indisponível desliga o interruptor', (tester) async {
      fonte.estado = DisponibilidadeWearable.indisponivel;
      await tester.pumpWidget(const MaterialApp(home: RelogioPage()));
      await tester.pumpAndSettle();
      expect(find.text('Não disponível neste celular'), findsOneWidget);
      expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged, isNull);
      await encerrar(tester);
    });
  });
}

/// Sessão concluída das 18:00 às 18:10 de 22/12/2026, de uma ficha nova.
Future<Sessao> sessaoFeita(TreinoServicos sv, {String id = 'f1', bool semPeriodo = false, bool finalizar = true}) async {
  await sv.fichas.salvar(FichaCompleta(
    FichaTreino(id: id, nome: 'Treino $id', criadaEm: DateTime(2026)),
    [
      ItemFicha(
        id: '$id-i1',
        fichaId: id,
        exercicioId: 'cat-remada',
        ordem: 0,
        objetivo: ObjetivoItem.forca,
        series: 1,
        alvo: 10,
        cargaKg: 20,
        descansoS: 60,
      ),
    ],
  ));
  final s = await sv.sessoes.agendar(fichaId: id, data: DateTime(2026, 12, 22));
  if (!finalizar) return s.sessao;
  final feita = s.sessao.copyWith(
    status: StatusSessao.concluida,
    iniciadaEm: semPeriodo ? null : inicio,
    concluidaEm: semPeriodo ? null : fim,
  );
  await sv.sessoes.atualizarSessao(feita);
  for (final r in s.registros) {
    await sv.sessoes.atualizarRegistro(r.concluir());
  }
  return feita;
}

String jsonTexto(Map<String, dynamic> json) => jsonEncode(json);

extension on ResumoFc {
  ResumoFc copiaPara(String sessaoId) => ResumoFc(
        sessaoId: sessaoId,
        inicio: inicio,
        fim: fim,
        fcMedia: fcMedia,
        fcMaxima: fcMaxima,
        fcReferencia: fcReferencia,
        segundosPorZona: segundosPorZona,
        caloriasAtivas: caloriasAtivas,
        amostras: amostras,
        fonte: fonte,
        lidoEm: lidoEm,
      );
}

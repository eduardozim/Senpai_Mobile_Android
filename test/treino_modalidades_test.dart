import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/pages/treino/agenda_aba.dart';
import 'package:senpaimobile/pages/treino/painel_aba.dart';
import 'package:senpaimobile/treino/dados/backup.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/evolucao/estatisticas.dart';
import 'package:senpaimobile/treino/modelos/kendo.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';

/// Dezembro de 2026: 22 é terça e 24 é quinta.
DateTime dez(int d) => DateTime(2026, 12, d);

void main() {
  late TreinoServicos sv;
  setUp(() {
    sv = TreinoServicos(BancoTreino(NativeDatabase.memory()));
    TreinoServicos.usar(sv);
  });

  Future<PresencaKeiko?> presenca(DateTime d) async =>
      (await sv.kendo.presencas()).where((p) => p.data == d).firstOrNull;

  test('são as 14 do SenpAI, com os mesmos códigos', () {
    expect(ModalidadeKendo.values.map((m) => m.codigo), [
      'ashi_sabaki', 'suburi', 'kihon', 'kirikaeshi', 'uchikomi_geiko', 'kakari_geiko', 'yakusoku_geiko', //
      'waza_geiko', 'oji_waza', 'ji_geiko', 'shiai_geiko', 'nihon_kendo_kata', 'bokuto_kihon_waza', 'shinsa',
    ]);
  });

  group('banco', () {
    tearDown(() => sv.banco.close());

    test('"Fui" mantém o que estava marcado, "Não fui" apaga', () async {
      await sv.kendo.responderKeiko(dez(22), true);
      expect((await presenca(dez(22)))!.modalidades, isEmpty);
      await sv.kendo.responderKeiko(dez(22), true,
          modalidades: {ModalidadeKendo.jiGeiko, ModalidadeKendo.suburi});
      await sv.kendo.responderKeiko(dez(22), true);
      // Na ordem da lista, não na de escolha.
      expect((await presenca(dez(22)))!.modalidades.toList(), [ModalidadeKendo.suburi, ModalidadeKendo.jiGeiko]);
      await sv.kendo.responderKeiko(dez(22), false);
      expect((await presenca(dez(22)))!.modalidades, isEmpty);
    });

    test('backup leva as modalidades e ignora código desconhecido', () async {
      await sv.kendo.responderKeiko(dez(22), true, modalidades: {ModalidadeKendo.kihon});
      await sv.kendo.responderKeiko(dez(24), false);
      final texto = (await sv.exportacao.gerarBackup()).paraTexto();
      final b = BackupTreino.ler(texto.replaceFirst('"kihon"', '"kihon", "do_futuro"'));
      expect(b.erro, isNull);
      final outro = TreinoServicos(BancoTreino(NativeDatabase.memory()));
      await outro.exportacao.importar(b.backup!);
      expect([for (final p in await outro.kendo.presencas()) (p.foi, p.modalidades.firstOrNull)],
          [(true, ModalidadeKendo.kihon), (false, null)]);
      await outro.banco.close();
      // Backup de antes da D-048.
      expect(PresencaKeiko.fromJson({'data': '2026-12-22', 'foi': true})!.modalidades, isEmpty);
    });

    test('migra a versão 8 para a 9 mantendo as respostas', () async {
      final dir = await Directory.systemTemp.createTemp('treino_v8');
      final arquivo = File('${dir.path}/treino.sqlite');
      final v8 = TreinoServicos(BancoTreino(NativeDatabase(arquivo)));
      await v8.kendo.responderKeiko(dez(22), true);
      await v8.banco.customStatement('ALTER TABLE presencas_keiko DROP COLUMN modalidades');
      await v8.banco.customStatement('PRAGMA user_version = 8');
      await v8.banco.close();
      final v9 = TreinoServicos(BancoTreino(NativeDatabase(arquivo)));
      try {
        final p = (await v9.kendo.presencas()).single;
        expect([p.data, p.foi, p.modalidades], [dez(22), true, isEmpty]);
      } finally {
        await v9.banco.close();
        await dir.delete(recursive: true);
      }
    });

    test('resumo do período conta keikos feitos e mostra o que ficou sem treino', () {
      PresencaKeiko p(int d, bool foi, [Set<ModalidadeKendo> m = const {}]) =>
          PresencaKeiko(data: dez(d), foi: foi, modalidades: m);
      final r = resumoKeikos([
        p(1, true, {ModalidadeKendo.kihon}), // antes do período
        p(8, true, {ModalidadeKendo.kihon, ModalidadeKendo.suburi}),
        p(10, false),
        p(15, true, {ModalidadeKendo.suburi}),
        p(22, true),
      ], desde: dez(8), hoje: dez(22));
      expect(r.keikos, 3);
      expect(r.vezes, hasLength(14));
      expect((r.vezes[ModalidadeKendo.suburi], r.vezes[ModalidadeKendo.kihon], r.vezes[ModalidadeKendo.shinsa]),
          (2, 1, 0));
    });
  });

  group('telas', () {
    Future<void> abrir(WidgetTester tester, Widget tela, {Size tamanho = const Size(1080, 4800)}) async {
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: tela)));
      await tester.pumpAndSettle();
    }

    Future<void> encerrar(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      await sv.banco.close();
    }

    testWidgets('"Fui" abre a lista; repetir, corrigir e apagar com confirmação', (tester) async {
      await sv.kendo.salvarPerfil(const PerfilKendoca(diasKeiko: {2, 4}));
      await sv.kendo.responderKeiko(dez(22), true, modalidades: {ModalidadeKendo.suburi, ModalidadeKendo.jiGeiko});
      await abrir(tester, AgendaAba(hoje: dez(24)));
      expect(find.textContaining('Suburi, Ji-geiko'), findsOneWidget); // histórico

      await tester.tap(find.text('Fui'));
      await tester.pumpAndSettle();
      expect(find.text('O que você treinou?'), findsOneWidget);
      // A presença já está salva antes de escolher.
      expect((await presenca(dez(24)))!.foi, isTrue);
      expect(find.byType(FilterChip), findsNWidgets(14));
      await tester.tap(find.text('Repetir o último keiko'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kirikaeshi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SALVAR (3)'));
      await tester.pumpAndSettle();
      expect(find.text('Suburi, Kirikaeshi, Ji-geiko'), findsOneWidget);

      await tester.tap(find.text('O que treinei'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Suburi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SALVAR (2)'));
      await tester.pumpAndSettle();
      expect((await presenca(dez(24)))!.modalidades, {ModalidadeKendo.kirikaeshi, ModalidadeKendo.jiGeiko});

      await tester.tap(find.text('Não fui'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CANCELAR'));
      await tester.pumpAndSettle();
      expect((await presenca(dez(24)))!.foi, isTrue);
      await tester.tap(find.text('Não fui'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('APAGAR'));
      await tester.pumpAndSettle();
      final p = (await presenca(dez(24)))!;
      expect([p.foi, p.modalidades], [false, isEmpty]);
      await encerrar(tester);
    });

    testWidgets('corrige um keiko do histórico numa tela pequena', (tester) async {
      await sv.kendo.salvarPerfil(const PerfilKendoca(diasKeiko: {2}));
      await sv.kendo.responderKeiko(dez(22), true);
      await abrir(tester, AgendaAba(hoje: dez(23)), tamanho: const Size(1080, 1920));
      await tester.scrollUntilVisible(find.byTooltip('Opções do keiko'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byTooltip('Opções do keiko'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('O que treinei'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.textContaining('Shinsa'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Shinsa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SALVAR (1)'));
      await tester.pumpAndSettle();
      expect((await presenca(dez(22)))!.modalidades, {ModalidadeKendo.shinsa});
      await encerrar(tester);
    });

    testWidgets('painel mostra o Kendo mesmo sem treino de academia', (tester) async {
      await abrir(tester, PainelAba(hoje: dez(24)));
      expect(find.text('KENDO · 4 SEMANAS'), findsNothing);
      await sv.kendo.responderKeiko(dez(22), true, modalidades: {ModalidadeKendo.kihon});
      await tester.pumpAndSettle();
      expect(find.text('KENDO · 4 SEMANAS'), findsOneWidget);
      expect(find.text('1 keiko feito.'), findsOneWidget);
      expect(find.text('Kihon'), findsOneWidget);
      expect(find.textContaining('Sem treino: Ashi-sabaki, Suburi, Kirikaeshi'), findsOneWidget);
      await encerrar(tester);
    });
  });
}

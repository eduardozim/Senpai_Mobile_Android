import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/treino/dados/backup.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/dados/catalogo_inicial.dart';
import 'package:senpaimobile/treino/evolucao/desempenho.dart';
import 'package:senpaimobile/treino/evolucao/linha_do_tempo.dart';
import 'package:senpaimobile/treino/modelos/desempenho.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/kendo.dart';
import 'package:senpaimobile/treino/modelos/progressao.dart';
import 'package:senpaimobile/treino/modelos/sessao.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';

final hoje = DateTime(2026, 12, 21);

TesteDesempenho teste(TipoTeste tipo, double valor, DateTime data, {String? id}) =>
    TesteDesempenho(id: id ?? '${tipo.name}-${data.toIso8601String()}', tipo: tipo, valor: valor, data: data);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('testes de desempenho', () {
    test('variação respeita a direção do teste', () {
      expect(variacao(TipoTeste.saltoHorizontal, 220, 200), closeTo(0.10, 0.0001));
      expect(variacao(TipoTeste.hexagono, 9, 10), closeTo(0.10, 0.0001)); // tempo menor = melhora
      expect(variacao(TipoTeste.hexagono, 11, 10), closeTo(-0.10, 0.0001));
      expect(descreverVariacao(0.104), '10% melhor');
      expect(descreverVariacao(-0.05), '5% pior');
      expect(descreverVariacao(0.001), 'igual');
    });

    test('resumo: último, anterior e recorde', () {
      final r = resumirTestes([
        teste(TipoTeste.hexagono, 12, DateTime(2026, 9, 1)),
        teste(TipoTeste.hexagono, 10.5, DateTime(2026, 10, 15)),
        teste(TipoTeste.hexagono, 11, DateTime(2026, 12, 1)),
        teste(TipoTeste.prancha, 90, DateTime(2026, 12, 1)),
      ]);
      expect(r.keys, [TipoTeste.hexagono, TipoTeste.prancha]);
      final h = r[TipoTeste.hexagono]!;
      expect(h.ultimo.valor, 11);
      expect(h.anterior!.valor, 10.5);
      expect(h.recorde.valor, 10.5);
      expect(h.variacaoUltima, lessThan(0));
      expect(r[TipoTeste.prancha]!.variacaoUltima, isNull);
    });

    test('hora dos testes: nunca feitos, 6 semanas, não na semana de shiai', () {
      expect(horaDosTestes(const [], const [], hoje), isTrue);
      expect(horaDosTestes([teste(TipoTeste.prancha, 60, DateTime(2026, 11, 9))], const [], hoje), isTrue); // 42 dias
      expect(horaDosTestes([teste(TipoTeste.prancha, 60, DateTime(2026, 11, 20))], const [], hoje), isFalse);
      final shiai = EventoKendo(id: 's', tipo: TipoEventoKendo.shiai, data: DateTime(2026, 12, 26));
      expect(horaDosTestes(const [], [shiai], hoje), isFalse);
    });

    test('validação e JSON', () {
      final t = teste(TipoTeste.saltoVertical, 45.5, DateTime(2026, 12, 1));
      expect(t.validar(), isNull);
      expect(TesteDesempenho.fromJson(t.toJson())!.toJson(), t.toJson());
      expect(teste(TipoTeste.saltoVertical, 0, hoje).validar(), isNotNull);
      expect(teste(TipoTeste.saltoVertical, 500, hoje).validar(), isNotNull);
    });
  });

  group('linha do tempo', () {
    final exercicios = {for (final e in catalogoInicial) e.id: e};
    SessaoCompleta sessao(String id, DateTime data, double carga, int reps) => SessaoCompleta(
          Sessao(id: id, fichaId: 'f', data: data, status: StatusSessao.concluida),
          [
            RegistroSerie(
              id: '$id-1',
              sessaoId: id,
              itemFichaId: 'i',
              exercicioId: 'cat-remada',
              ordemItem: 0,
              numero: 1,
              objetivo: ObjetivoItem.forca,
              alvoPlanejado: reps,
              cargaPlanejadaKg: carga,
              descansoS: 60,
              alvoFeito: reps,
              cargaFeitaKg: carga,
              concluida: true,
            ),
          ],
        );

    test('recordes depois da primeira sessão, marcos e ordem', () {
      final sessoes = [
        sessao('a', DateTime(2026, 12, 1), 20, 10),
        sessao('b', DateTime(2026, 12, 8), 20, 8), // pior: sem recorde
        sessao('c', DateTime(2026, 12, 15), 22.5, 10), // carga e 1RM
      ];
      final marcos = linhaDoTempo(
        finalizadas: sessoes,
        exercicios: exercicios,
        sugestoes: [
          SugestaoProgressao(
            id: 's1',
            exercicioId: 'cat-remada',
            tipo: TipoSugestao.carga,
            regra: 'forca.carga',
            motivo: 'm',
            de: const ValoresItem(series: 1, alvo: 10, cargaKg: 20, descansoS: 60),
            para: const ValoresItem(series: 1, alvo: 8, cargaKg: 22.5, descansoS: 60),
            status: StatusSugestao.aceita,
            criadaEm: DateTime(2026, 12, 8, 10),
            respondidaEm: DateTime(2026, 12, 9, 8),
          ),
          SugestaoProgressao(
            id: 's2',
            tipo: TipoSugestao.deload,
            regra: 'deload',
            motivo: 'm',
            status: StatusSugestao.recusada,
            criadaEm: DateTime(2026, 12, 10),
          ),
        ],
        eventos: [
          EventoKendo(id: 'e1', tipo: TipoEventoKendo.shiai, data: DateTime(2026, 12, 12), observacao: 'Regional'),
          EventoKendo(id: 'e2', tipo: TipoEventoKendo.shiai, data: DateTime(2027, 1, 10)), // futuro
          EventoKendo(id: 'e3', tipo: TipoEventoKendo.keiko, data: DateTime(2026, 12, 3)),
        ],
        testes: [
          teste(TipoTeste.prancha, 60, DateTime(2026, 11, 1)),
          teste(TipoTeste.prancha, 66, DateTime(2026, 12, 15)),
          teste(TipoTeste.hexagono, 11, DateTime(2026, 12, 15)),
        ],
        dores: [
          RegistroDor(id: 'd', exercicioId: 'cat-remada', regiao: 'Ombro', intensidade: 3, data: DateTime(2026, 12, 2, 20)),
        ],
        hoje: hoje,
      );

      expect(marcos.map((m) => (m.data.day, m.tipo, m.titulo)), [
        (15, TipoMarco.recorde, 'Recorde: Remada'),
        (15, TipoMarco.testes, 'Testes de desempenho'),
        (12, TipoMarco.kendo, 'Shiai'),
        (9, TipoMarco.sugestao, 'Progressão: Remada'),
        (2, TipoMarco.dor, 'Dor: Ombro (3/10)'),
        (1, TipoMarco.testes, 'Testes de desempenho'),
      ]);
      expect(marcos.first.detalhe, 'Carga máxima 22,5 kg · 1RM estimado 30 kg');
      expect(marcos[1].detalhe, 'Hexágono 11 s\nPrancha 66 s (10% melhor)');
      expect(marcos[2].detalhe, 'Regional');
      expect(marcos[3].detalhe, 'Repetições: 10 → 8 reps · Carga: 20 kg → 22,5 kg');
      expect(marcos[4].detalhe, 'Remada');
    });

    test('marcos de constância', () {
      final sessoes = [for (var i = 1; i <= 26; i++) sessao('s$i', DateTime(2026, 6, 1).add(Duration(days: i)), 10, 10)];
      final constancia = linhaDoTempo(finalizadas: sessoes, exercicios: exercicios, hoje: hoje)
          .where((m) => m.tipo == TipoMarco.constancia)
          .map((m) => (m.titulo, m.data.day))
          .toList();
      expect(constancia, [('25ª sessão feita', 26), ('10ª sessão feita', 11)]);
    });
  });

  group('banco', () {
    late TreinoServicos sv;
    setUp(() => sv = TreinoServicos(BancoTreino(NativeDatabase.memory())));
    tearDown(() => sv.banco.close());

    test('bateria é tudo ou nada', () async {
      await sv.desempenho.registrar([
        teste(TipoTeste.prancha, 60, hoje),
        teste(TipoTeste.suburi1min, 70, hoje),
      ]);
      expect(await sv.desempenho.listar(), hasLength(2));
      expect(
        () => sv.desempenho.registrar([teste(TipoTeste.prancha, 70, hoje, id: 'ok'), teste(TipoTeste.hexagono, -1, hoje)]),
        throwsArgumentError,
      );
      expect(await sv.desempenho.listar(), hasLength(2));
    });

    test('backup leva os testes e a linha do tempo lê do banco', () async {
      await sv.desempenho.registrar([teste(TipoTeste.saltoHorizontal, 210, DateTime(2026, 12, 1))]);
      final texto = (await sv.exportacao.gerarBackup()).paraTexto();
      final destino = TreinoServicos(BancoTreino(NativeDatabase.memory()));
      try {
        await destino.exportacao.importar(BackupTreino.ler(texto).backup!);
        expect((await destino.desempenho.listar()).single.valor, 210);
        final marcos = await destino.evolucao.linhaDoTempo(hoje);
        expect(marcos.single.titulo, 'Testes de desempenho');
      } finally {
        await destino.banco.close();
      }
    });

    test('migra o banco da versão 3 para a 4', () async {
      await sv.banco.close();
      final dir = await Directory.systemTemp.createTemp('treino_v3');
      final arquivo = File('${dir.path}/treino.sqlite');
      try {
        final v3 = BancoTreino(NativeDatabase(arquivo));
        await v3.customStatement('DROP TABLE testes_desempenho');
        await v3.customStatement('DROP TABLE resumos_fc');
        await v3.customStatement('ALTER TABLE exercicios DROP COLUMN sinonimos');
        await v3.customStatement('ALTER TABLE itens_ficha DROP COLUMN grupo');
        await v3.customStatement('ALTER TABLE itens_ficha DROP COLUMN cada_lado');
        await v3.customStatement('DROP TABLE presencas_keiko');
        await v3.customStatement('ALTER TABLE fichas DROP COLUMN inicio');
        await v3.customStatement('ALTER TABLE fichas DROP COLUMN fim');
        await v3.customStatement('ALTER TABLE fichas DROP COLUMN dias_semana');
        await v3.customStatement('ALTER TABLE sessoes DROP COLUMN faltas');
        await v3.customStatement('PRAGMA user_version = 3');
        await v3.close();

        final v4 = TreinoServicos(BancoTreino(NativeDatabase(arquivo)));
        await v4.desempenho.registrar([teste(TipoTeste.prancha, 60, hoje)]);
        expect(await v4.desempenho.listar(), hasLength(1));
        await v4.banco.close();
      } finally {
        await dir.delete(recursive: true);
      }
      sv = TreinoServicos(BancoTreino(NativeDatabase.memory()));
    });
  });
}

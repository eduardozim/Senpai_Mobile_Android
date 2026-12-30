import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/treino/dados/backup.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/dados/exportacao_repositorio.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/exercicio.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/modelos/progressao.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late TreinoServicos origem;
  late TreinoServicos destino;

  setUp(() {
    origem = TreinoServicos(BancoTreino(NativeDatabase.memory()));
    destino = TreinoServicos(BancoTreino(NativeDatabase.memory()));
  });

  tearDown(() async {
    await origem.banco.close();
    await destino.banco.close();
  });

  /// Exercício próprio, ficha com 2 itens, sessão feita, sessão planejada,
  /// catálogo arquivado, sugestão e dor.
  Future<void> popular(TreinoServicos sv) async {
    await sv.exercicios.salvar(const Exercicio(
      id: 'meu-suburi',
      nome: 'Suburi; pesado "haya"',
      categoria: CategoriaExercicio.antebracoPunho,
      tipoMedida: TipoMedida.repeticoes,
    ));
    await sv.exercicios.arquivar('cat-corda');
    await sv.fichas.salvar(FichaCompleta(
      FichaTreino(id: 'f1', nome: 'Treino A', criadaEm: DateTime(2026, 12, 1)),
      const [
        ItemFicha(
          id: 'i1',
          fichaId: 'f1',
          exercicioId: 'cat-remada',
          ordem: 0,
          objetivo: ObjetivoItem.forca,
          series: 2,
          alvo: 10,
          cargaKg: 22.5,
          descansoS: 90,
        ),
        ItemFicha(
          id: 'i2',
          fichaId: 'f1',
          exercicioId: 'meu-suburi',
          ordem: 1,
          objetivo: ObjetivoItem.resistencia,
          series: 1,
          alvo: 100,
          descansoS: 60,
        ),
      ],
    ));
    final s = await sv.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21));
    await sv.sessoes.atualizarRegistro(s.registros[0].concluir(alvoFeito: 8, rpe: 8));
    await sv.sessoes.atualizarRegistro(s.registros[2].concluir());
    await sv.sessoes.finalizar(s.sessao.id, rpe: 7, observacao: 'Cansado; dormi mal');
    await sv.sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 24));
    await sv.dores.registrar(RegistroDor(
      id: 'd1',
      exercicioId: 'cat-remada',
      regiao: 'Ombro',
      intensidade: 4,
      data: DateTime(2026, 12, 21, 19),
    ));
    await sv.banco.into(sv.banco.sugestoesProgressao).insert(SugestaoProgressao(
          id: 'sg1',
          fichaId: 'f1',
          itemFichaId: 'i2',
          exercicioId: 'meu-suburi',
          tipo: TipoSugestao.reps,
          regra: 'resistencia.alvo',
          motivo: 'teste',
          de: const ValoresItem(series: 1, alvo: 100, descansoS: 60),
          para: const ValoresItem(series: 1, alvo: 110, descansoS: 60),
          criadaEm: DateTime(2026, 12, 21, 20),
        ).toInsertable());
  }

  /// JSON do backup sem a data de exportação, para comparar dois bancos.
  Future<Map<String, dynamic>> conteudo(TreinoServicos sv) async {
    final json = (await sv.exportacao.gerarBackup(agora: DateTime(2026))).toJson();
    return json;
  }

  test('exportar e importar em outro aparelho deixa os dados iguais', () async {
    await popular(origem);
    final texto = (await origem.exportacao.gerarBackup()).paraTexto();

    final lido = BackupTreino.ler(texto);
    expect(lido.erro, isNull);
    final resumo = await destino.exportacao.importar(lido.backup!);
    expect(resumo.fichas, 1);
    expect(resumo.sessoes, 2);
    expect(resumo.series, 6);

    expect(jsonEncode(await conteudo(destino)), jsonEncode(await conteudo(origem)));
    expect((await destino.exercicios.obter('cat-corda'))!.arquivado, isTrue);
  });

  test('importar duas vezes não duplica e não apaga o que é só do aparelho', () async {
    await popular(origem);
    final backup = BackupTreino.ler((await origem.exportacao.gerarBackup()).paraTexto()).backup!;
    await destino.fichas.salvar(FichaCompleta(FichaTreino(id: 'local', nome: 'Só aqui', criadaEm: DateTime(2026)), const []));

    await destino.exportacao.importar(backup);
    await destino.exportacao.importar(backup);
    final fichas = await destino.fichas.listar();
    expect(fichas.map((f) => f.id).toSet(), {'f1', 'local'});
    expect(await destino.sessoes.listar(), hasLength(2));
  });

  group('arquivo inválido', () {
    test('mensagens claras', () {
      expect(BackupTreino.ler('não é json').erro, contains('JSON'));
      expect(BackupTreino.ler('{"a": 1}').erro, contains('não é um backup'));
      expect(BackupTreino.ler('{"formato": "senpai.treino", "schemaVersion": 99}').erro, contains('mais nova'));
      expect(
        BackupTreino.ler(jsonEncode({
          'formato': 'senpai.treino',
          'schemaVersion': 1,
          'fichas': [
            {'id': 'f1', 'nome': '', 'criadaEm': '2026-01-01T00:00:00.000'},
          ],
        })).erro,
        contains('Ficha nº 1'),
      );
    });

    test('exercício inexistente: nada é gravado', () async {
      final b = BackupTreino.ler(jsonEncode({
        'formato': 'senpai.treino',
        'schemaVersion': 1,
        'fichas': [
          {
            'id': 'f9',
            'nome': 'Ficha nova',
            'criadaEm': '2026-01-01T00:00:00.000',
            'itens': [
              {'id': 'x', 'exercicioId': 'cat-nao-existe', 'objetivo': 'forca', 'series': 3, 'alvo': 8},
            ],
          },
        ],
        'dores': [
          {'id': 'd1', 'regiao': 'Joelho', 'intensidade': 3, 'data': '2026-12-01T10:00:00.000'},
        ],
      })).backup!;
      await expectLater(destino.exportacao.importar(b), throwsStateError);
      expect(await destino.fichas.listar(), isEmpty);
      expect(await destino.dores.listar(), isEmpty);
    });
  });

  test('CSV: uma linha por série, sem sessões só planejadas', () async {
    await popular(origem);
    final csv = await origem.exportacao.gerarCsv();
    expect(csv.startsWith('\uFEFFdata;ficha;status_sessao;exercicio;'), isTrue);
    final linhas = csv.substring(1).trim().split('\r\n');
    expect(linhas, hasLength(4)); // cabeçalho + 3 séries da sessão feita
    expect(linhas[1], startsWith('21/12/2026;Treino A;Parcial;Remada;Tronco superior;Força;1;reps;10;22,5;8;22,5;sim;;8;7;'));
    expect(linhas[1], endsWith('"Cansado; dormi mal"'));
    expect(linhas[2], contains(';2;reps;10;22,5;;;não;'));
    expect(linhas[3], contains('"Suburi; pesado ""haya"""'));
  });

  test('campo CSV com aspas e separador', () {
    expect(campoCsv('simples'), 'simples');
    expect(campoCsv('a;b'), '"a;b"');
    expect(campoCsv('diz "oi"'), '"diz ""oi"""');
  });
}

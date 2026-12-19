import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/dados/catalogo_inicial.dart';
import 'package:senpaimobile/treino/dados/exercicio_repositorio.dart';
import 'package:senpaimobile/treino/dados/ficha_repositorio.dart';
import 'package:senpaimobile/treino/dados/sessao_repositorio.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/exercicio.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late BancoTreino db;
  late ExercicioRepositorio exercicios;
  late FichaRepositorio fichas;
  late SessaoRepositorio sessoes;

  setUp(() {
    db = BancoTreino(NativeDatabase.memory());
    exercicios = ExercicioRepositorio(db);
    fichas = FichaRepositorio(db);
    sessoes = SessaoRepositorio(db);
  });

  tearDown(() => db.close());

  ItemFicha item(String id, String exercicioId, {int series = 3, int alvo = 10, double? carga}) => ItemFicha(
        id: id,
        fichaId: 'f1',
        exercicioId: exercicioId,
        ordem: 99,
        objetivo: ObjetivoItem.forca,
        series: series,
        alvo: alvo,
        cargaKg: carga,
        descansoS: 90,
      );

  Future<FichaCompleta> fichaA() => fichas.salvar(FichaCompleta(
        FichaTreino(id: 'f1', nome: 'Treino A', foco: FocoKendo.explosao, criadaEm: DateTime(2026, 12, 19)),
        [
          item('i1', 'cat-agachamento-bulgaro', series: 3, alvo: 10, carga: 20),
          item('i2', 'cat-prancha', series: 2, alvo: 45),
        ],
      ));

  group('catálogo', () {
    test('é carregado ao abrir o banco', () async {
      final lista = await exercicios.listar();
      expect(lista.length, catalogoInicial.length);
    });

    test('filtra por categoria, foco e busca sem acento', () async {
      final core = await exercicios.listar(categoria: CategoriaExercicio.core);
      expect(core.every((e) => e.categoria == CategoriaExercicio.core), isTrue);
      expect(core, isNotEmpty);

      final prevencao = await exercicios.listar(foco: FocoKendo.prevencao);
      expect(prevencao.every((e) => e.focos.contains(FocoKendo.prevencao)), isTrue);

      final busca = await exercicios.listar(busca: 'agachamento bulgaro');
      expect(busca.map((e) => e.id), ['cat-agachamento-bulgaro']);
    });

    test('exercício do catálogo não pode ser editado, só arquivado', () async {
      final e = (await exercicios.obter('cat-remada'))!;
      await expectLater(exercicios.salvar(e.copyWith(nome: 'Outro')), throwsA(isA<StateError>()));

      await exercicios.arquivar('cat-remada');
      expect((await exercicios.listar()).any((e) => e.id == 'cat-remada'), isFalse);
      expect((await exercicios.listar(incluirArquivados: true)).any((e) => e.id == 'cat-remada'), isTrue);
    });

    test('arquivamento sobrevive a reabrir o banco (catálogo não sobrescreve)', () async {
      final arquivo = File('${Directory.systemTemp.createTempSync('treino').path}/treino.sqlite');
      var banco = BancoTreino(NativeDatabase(arquivo));
      await ExercicioRepositorio(banco).arquivar('cat-remada');
      await banco.close();

      banco = BancoTreino(NativeDatabase(arquivo));
      final repo = ExercicioRepositorio(banco);
      expect((await repo.obter('cat-remada'))!.arquivado, isTrue);
      expect((await repo.listar(incluirArquivados: true)).length, catalogoInicial.length);
      await banco.close();
      arquivo.parent.deleteSync(recursive: true);
    });

    test('cria e edita exercício personalizado', () async {
      const meu = Exercicio(
        id: 'meu-1',
        nome: 'Fumikomi com elástico',
        categoria: CategoriaExercicio.pliometria,
        tipoMedida: TipoMedida.repeticoes,
        focos: [FocoKendo.explosao],
      );
      await exercicios.salvar(meu);
      await exercicios.salvar(meu.copyWith(nome: 'Fumikomi resistido'));
      final salvo = (await exercicios.obter('meu-1'))!;
      expect(salvo.nome, 'Fumikomi resistido');
      expect(salvo.focos, [FocoKendo.explosao]);
    });
  });

  group('fichas', () {
    test('salva e renumera a ordem dos itens', () async {
      await fichaA();
      final lida = (await fichas.obter('f1'))!;
      expect(lida.itens.map((i) => (i.id, i.ordem)), [('i1', 0), ('i2', 1)]);
      expect(lida.ficha.foco, FocoKendo.explosao);
    });

    test('reordenar, editar e remover itens', () async {
      final a = await fichaA();
      await fichas.salvar(FichaCompleta(a.ficha, [a.itens[1], a.itens[0].copyWith(cargaKg: 25)]));
      var lida = (await fichas.obter('f1'))!;
      expect(lida.itens.map((i) => i.id), ['i2', 'i1']);
      expect(lida.itens[1].cargaKg, 25);

      await fichas.salvar(FichaCompleta(a.ficha, [a.itens[0].copyWith(limparCarga: true)]));
      lida = (await fichas.obter('f1'))!;
      expect(lida.itens.map((i) => i.id), ['i1']);
      expect(lida.itens.single.cargaKg, isNull);

      await fichas.salvar(FichaCompleta(a.ficha, const []));
      expect((await fichas.obter('f1'))!.itens, isEmpty);
    });

    test('rejeita item inválido e exercício inexistente', () async {
      final ficha = FichaTreino(id: 'f2', nome: 'B', criadaEm: DateTime(2026));
      await expectLater(fichas.salvar(FichaCompleta(ficha, [item('x', 'cat-remada', series: 0)])),
          throwsA(isA<ArgumentError>()));
      await expectLater(fichas.salvar(FichaCompleta(ficha, [item('x', 'nao-existe')])), throwsA(anything));
    });

    test('duplicar cria cópia independente', () async {
      await fichaA();
      final copia = await fichas.duplicar('f1', novoNome: 'Treino A (leve)');
      expect(copia.ficha.id, isNot('f1'));
      expect(copia.itens.map((i) => i.exercicioId), ['cat-agachamento-bulgaro', 'cat-prancha']);
      expect(copia.itens.map((i) => i.id).toSet().intersection({'i1', 'i2'}), isEmpty);
      expect((await fichas.obter('f1'))!.itens.length, 2);
    });

    test('ficha com sessões não pode ser excluída, só arquivada', () async {
      await fichaA();
      await sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21));
      await expectLater(fichas.excluir('f1'), throwsA(isA<StateError>()));

      await fichas.arquivar('f1');
      expect(await fichas.listar(), isEmpty);
      expect((await fichas.listar(incluirArquivadas: true)).single.id, 'f1');
    });

    test('ficha sem sessões é excluída com os itens', () async {
      await fichaA();
      await fichas.excluir('f1');
      expect(await fichas.obter('f1'), isNull);
      expect(await db.select(db.itensFicha).get(), isEmpty);
    });
  });

  group('sessões', () {
    test('agendar cria uma linha por série com o planejado copiado', () async {
      await fichaA();
      final s = await sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21, 18, 45));
      expect(s.sessao.data, DateTime(2026, 12, 21), reason: 'a hora é descartada');
      expect(s.sessao.status, StatusSessao.planejada);
      expect(s.totalSeries, 5);
      expect(s.registros.map((r) => (r.exercicioId, r.numero)), [
        ('cat-agachamento-bulgaro', 1),
        ('cat-agachamento-bulgaro', 2),
        ('cat-agachamento-bulgaro', 3),
        ('cat-prancha', 1),
        ('cat-prancha', 2),
      ]);
      expect(s.registros.first.cargaPlanejadaKg, 20);
    });

    test('editar a ficha depois não muda a sessão já agendada', () async {
      final a = await fichaA();
      final s = await sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21));
      await fichas.salvar(FichaCompleta(a.ficha, [a.itens[0].copyWith(cargaKg: 30, series: 5)]));

      final lida = (await sessoes.obter(s.sessao.id))!;
      expect(lida.totalSeries, 5);
      expect(lida.registros.first.cargaPlanejadaKg, 20);
      expect(lida.registros.where((r) => r.exercicioId == 'cat-prancha').length, 2);
    });

    test('não agenda ficha vazia, arquivada ou inexistente', () async {
      final a = await fichaA();
      await expectLater(sessoes.agendar(fichaId: 'nada', data: DateTime(2026)), throwsA(isA<ArgumentError>()));
      await fichas.salvar(FichaCompleta(a.ficha, const []));
      await expectLater(sessoes.agendar(fichaId: 'f1', data: DateTime(2026)), throwsA(isA<StateError>()));
      await fichas.salvar(a);
      await fichas.arquivar('f1');
      await expectLater(sessoes.agendar(fichaId: 'f1', data: DateTime(2026)), throwsA(isA<StateError>()));
    });

    test('registra o realizado e o status', () async {
      await fichaA();
      final s = await sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21));
      await sessoes.atualizarRegistro(s.registros.first.concluir(alvoFeito: 8, rpe: 9));
      await sessoes.atualizarSessao(s.sessao.copyWith(status: StatusSessao.parcial, rpeSessao: 8));

      final lida = (await sessoes.obter(s.sessao.id))!;
      expect(lida.seriesConcluidas, 1);
      expect(lida.registros.first.alvoFeito, 8);
      expect(lida.registros.first.cargaFeitaKg, 20);
      expect(lida.sessao.status, StatusSessao.parcial);
      await expectLater(sessoes.atualizarRegistro(lida.registros.first.concluir(rpe: 11)), throwsA(isA<ArgumentError>()));
    });

    test('lista por período e status, e excluir apaga as séries', () async {
      await fichaA();
      final s1 = await sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 21));
      await sessoes.agendar(fichaId: 'f1', data: DateTime(2026, 12, 28));
      await sessoes.agendar(fichaId: 'f1', data: DateTime(2027, 1, 4));

      final dezembro = await sessoes.listar(de: DateTime(2026, 12, 1), ate: DateTime(2026, 12, 28, 23));
      expect(dezembro.map((s) => s.data.day), [21, 28]);
      expect(await sessoes.listar(status: StatusSessao.concluida), isEmpty);

      await sessoes.excluir(s1.sessao.id);
      expect(await sessoes.obter(s1.sessao.id), isNull);
      expect((await db.select(db.registrosSerie).get()).length, 10);
    });
  });
}

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/treino/dados/backup.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/dados/catalogo_inicial.dart';
import 'package:senpaimobile/treino/dados/exercicio_repositorio.dart';
import 'package:senpaimobile/treino/leitura/busca_exercicio.dart';
import 'package:senpaimobile/treino/leitura/leitor_ficha.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/exercicio.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';

LeituraFicha ler(String texto, [List<Exercicio>? extra]) =>
    lerFicha([for (final l in texto.split('\n')) LinhaTexto(l)], [...catalogoInicial, ...?extra]);

const supino = Exercicio(
  id: 'p-supino',
  nome: 'Supino reto',
  categoria: CategoriaExercicio.ombro,
  tipoMedida: TipoMedida.repeticoes,
  sinonimos: ['Supino com barra'],
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('busca aproximada', () {
    String? melhor(String texto) => buscarExercicios(texto, catalogoInicial).firstOrNull?.exercicio.id;

    test('nome, sinônimo, acento, abreviação e erro de OCR', () {
      expect(melhor('Agachamento búlgaro'), 'cat-agachamento-bulgaro');
      expect(melhor('AGACHAMENTO BULGARO'), 'cat-agachamento-bulgaro');
      expect(melhor('agachamenlo bulgaro'), 'cat-agachamento-bulgaro');
      expect(melhor('Stiff'), 'cat-terra-romeno');
      expect(melhor('RDL'), 'cat-terra-romeno');
      expect(melhor('Desenv. militar'), 'cat-desenvolvimento');
      expect(melhor('Prancha'), 'cat-prancha');
      expect(melhor('prancha lateral'), 'cat-prancha-lateral');
      expect(buscarExercicios('Supino reto', catalogoInicial).where((c) => c.nota >= notaConfiavel), isEmpty);
    });

    test('nota confiável só para nomes próximos', () {
      expect(avaliarExercicio('Remada curvada', catalogoInicial.firstWhere((e) => e.id == 'cat-remada')).nota, 1);
      expect(notaNome('Leg press', 'Remada'), lessThan(notaConfiavel));
    });

    test('filtro do catálogo usa sinônimos e nomes aproximados', () {
      List<String> ids(String busca) =>
          ExercicioRepositorio.filtrar(catalogoInicial, busca: busca).map((e) => e.id).toList();
      expect(ids('stiff'), ['cat-terra-romeno']);
      expect(ids('agachamenlo'), contains('cat-agachamento-bulgaro'));
      expect(ids('prancha').take(2), ['cat-prancha', 'cat-prancha-lateral']);
    });
  });

  group('leitor de ficha', () {
    test('formatos comuns de séries, repetições, carga e descanso', () {
      final l = ler('''
TREINO A - PERNAS
1. Agachamento búlgaro 4x10 20kg desc. 60s
2) Stiff 3 x 8-12 40 kg descanso 1min30
- Remada curvada 4X12 c/ 30kg 90''
Prancha 3x30s
Farmer walk 3x20m
Desenvolvimento: 4 séries de 10 repetições, 1'30" de descanso
Panturrilha em pé 3x15 cada perna''');
      expect(l.titulo, 'TREINO A - PERNAS');
      expect(l.ignoradas, isEmpty);
      final r = [
        for (final i in l.itens) (i.exercicio?.id, i.series, i.alvo, i.faixaMin, i.faixaMax, i.cargaKg, i.descansoS),
      ];
      expect(r, [
        ('cat-agachamento-bulgaro', 4, 10, null, null, 20.0, 60),
        ('cat-terra-romeno', 3, 8, 8, 12, 40.0, 90),
        ('cat-remada', 4, 12, null, null, 30.0, 90),
        ('cat-prancha', 3, 30, null, null, null, null),
        ('cat-farmer-walk', 3, 20, null, null, null, null),
        ('cat-desenvolvimento', 4, 10, null, null, null, 90),
        ('cat-panturrilha-unilateral', 3, 15, null, null, null, null),
      ]);
      expect(l.itens.last.cadaLado, isTrue);
      expect(l.itens.first.duvidas, isEmpty);
      expect(l.itens[3].unidade, UnidadeLida.segundos);
      expect(l.itens[4].unidade, UnidadeLida.metros);
    });

    test('bi-set e tri-set marcados numa linha antes dos exercícios', () {
      final l = ler('''
Bi-set:
Remada 3x12
Face pull 3x15
Prancha 3x30s
TRI-SET
Rosca de punho 3x15
Extensão de punho 3x15
Pronação e supinação 3x12
Skipping 3x20s''');
      expect([for (final i in l.itens) i.grupo], [1, 1, null, 2, 2, 2, null]);
    });

    test('bi-set na mesma linha com "+", conjugado e rótulos A1/A2', () {
      expect(
        [for (final i in ler('Bi-set: Remada 3x12 + Face pull 3x15\nPrancha 3x30s').itens) (i.exercicio?.id, i.grupo)],
        [('cat-remada', 1), ('cat-face-pull', 1), ('cat-prancha', null)],
      );
      expect([for (final i in ler('Stiff 3x10 + Búlgaro 3x10').itens) i.grupo], [1, 1]);
      expect([for (final i in ler('Conjugado\nRemada 3x10\nDesenvolvimento 3x10').itens) i.grupo], [1, 1]);
      expect(
        [
          for (final i in ler(
            'A1. Remada 3x10\nA2. Face pull 3x15\nB1. Prancha 3x30s\nC1 Stiff 3x8\nC2 Búlgaro 3x8',
          ).itens)
            i.grupo,
        ],
        [1, 1, null, 2, 2],
      );
    });

    test('bi-set com um exercício só não vira grupo', () {
      expect([for (final i in ler('Bi-set\nRemada 3x12').itens) i.grupo], [null]);
    });

    test('tabela: nome e números em colunas ou em duas linhas', () {
      final colunas = ler('Exercício  Séries  Reps  Carga\nRemada  3  12  30\nStiff  4  8  40');
      expect(
        [for (final i in colunas.itens) (i.exercicio?.id, i.series, i.alvo, i.cargaKg)],
        [('cat-remada', 3, 12, 30.0), ('cat-terra-romeno', 4, 8, 40.0)],
      );
      expect(colunas.itens.first.duvidas.single, contains('colunas'));

      final duasLinhas = ler('Agachamento búlgaro\n4x10 20kg\nFace pull\n3x15');
      expect(
        [for (final i in duasLinhas.itens) (i.exercicio?.id, i.series, i.alvo, i.original)],
        [
          ('cat-agachamento-bulgaro', 4, 10, 'Agachamento búlgaro\n4x10 20kg'),
          ('cat-face-pull', 3, 15, 'Face pull\n3x15'),
        ],
      );
    });

    test('exercício desconhecido, valores faltando e fora do limite viram dúvida', () {
      final l = ler(
        'Supino inclinado 4x10 30kg\nFace pull\nRemada 50x10\nAcademia Corpo em Forma\nRua das Flores, 123',
        [],
      );
      expect(l.titulo, isNull);
      expect(l.itens.map((i) => i.nome), ['Supino inclinado', 'Face pull', 'Remada']);
      expect(l.itens[0].exercicio, isNull);
      expect(l.itens[0].duvidas.first, contains('não reconhecido'));
      expect(l.itens[1].duvidas, [
        'Séries não encontradas: usei o padrão',
        'Repetições ou tempo não encontrados: usei o padrão',
      ]);
      expect(l.itens[2].series, isNull);
      expect(l.itens[2].duvidas.first, contains('Séries fora do esperado'));
      expect(l.ignoradas, ['Academia Corpo em Forma', 'Rua das Flores, 123']);
    });

    test('exercício personalizado pelo sinônimo; título e várias fichas', () {
      final l = ler('Treino A\nSupino com barra 4x8\nTreino B\nRemada 3x10', [supino]);
      expect(l.titulo, 'Treino A');
      expect(l.itens.map((i) => i.exercicio?.id), ['p-supino', 'cat-remada']);
      expect(l.variasFichas, isTrue);
    });

    test('confiança baixa do OCR e unidade diferente do exercício', () {
      final l = lerFicha(const [LinhaTexto('Remada 3x30s', 0.5)], catalogoInicial);
      expect(l.itens.single.duvidas, containsAll(['Texto pouco legível na foto', contains('mede diferente')]));
    });

    test('item da ficha usa o padrão no que a ficha não traz', () {
      final l = ler('Remada 4x12 30kg\nStiff\nPrancha 3x45s').itens;
      final remada = catalogoInicial.firstWhere((e) => e.id == 'cat-remada');
      final stiff = catalogoInicial.firstWhere((e) => e.id == 'cat-terra-romeno');
      final i1 = itemDaLinha(l[0], remada, id: '1', fichaId: 'f');
      expect(
        (i1.series, i1.alvo, i1.faixaMin, i1.cargaKg, i1.descansoS, i1.objetivo),
        (4, 12, null, 30.0, 90, ObjetivoItem.forca),
      );
      final i2 = itemDaLinha(l[1], stiff, id: '2', fichaId: 'f');
      expect((i2.series, i2.alvo, i2.faixaMin, i2.faixaMax), (3, 8, 8, 12));
      expect(i1.validar(), isNull);
      expect(i2.validar(), isNull);
    });

    test('monta as linhas da foto pela posição', () {
      final linhas = montarLinhas(const [
        TrechoTexto('3x12', esquerda: 200, topo: 52, base: 70, confianca: 0.9),
        TrechoTexto('Remada', esquerda: 10, topo: 50, base: 70, confianca: 0.95),
        TrechoTexto('TREINO A', esquerda: 10, topo: 10, base: 30),
        TrechoTexto('Face pull', esquerda: 10, topo: 90, base: 110, confianca: 0.6),
        TrechoTexto('3x15', esquerda: 200, topo: 92, base: 108),
      ]);
      expect(
        [for (final l in linhas) (l.texto, l.confianca)],
        [('TREINO A', null), ('Remada  3x12', 0.9), ('Face pull  3x15', 0.6)],
      );
    });
  });

  group('bi-set e tri-set na ficha', () {
    ItemFicha item(String id, int? grupo) => ItemFicha(
      id: id,
      fichaId: 'f',
      exercicioId: 'e',
      ordem: 0,
      objetivo: ObjetivoItem.forca,
      series: 3,
      alvo: 10,
      grupo: grupo,
    );

    test('normaliza grupos soltos, partidos e grandes', () {
      final n = normalizarGrupos([
        item('a', 7), item('b', 7), // bi-set
        item('c', 3), // sozinho
        item('d', 9), item('e', 9), item('f', 9), item('g', 9), // 4 itens: tri-set + sobra
        item('h', 7), // mesmo número de antes, mas separado
      ]);
      expect(n.map((i) => i.grupo), [1, 1, null, 2, 2, 2, null, null]);
      expect(posicaoNoGrupo(n, 1), (posicao: 2, tamanho: 2));
      expect(posicaoNoGrupo(n, 2), isNull);
      expect(rotuloGrupo(3), 'Tri-set');
    });

    test('grupo vai e volta no JSON', () {
      final i = item('a', 2);
      expect(ItemFicha.fromJson(i.toJson(), fichaId: 'f')!.grupo, 2);
      expect(item('b', null).toJson().containsKey('grupo'), isFalse);
    });
  });

  group('banco', () {
    FichaCompleta fichaComBiset() =>
        FichaCompleta(FichaTreino(id: 'f', nome: 'Lida', origem: OrigemFicha.foto, criadaEm: DateTime(2026, 12, 20)), [
          for (final (i, e) in ['cat-remada', 'cat-face-pull', 'cat-prancha'].indexed)
            ItemFicha(
              id: 'i$i',
              fichaId: 'f',
              exercicioId: e,
              ordem: i,
              objetivo: ObjetivoItem.forca,
              series: 3,
              alvo: 10,
              grupo: i < 2 ? 5 : null,
            ),
        ]);

    test('salva bi-set normalizado, sinônimos e backup', () async {
      final sv = TreinoServicos(BancoTreino(NativeDatabase.memory()));
      try {
        final salva = await sv.fichas.salvar(fichaComBiset());
        expect(salva.itens.map((i) => i.grupo), [1, 1, null]);
        expect((await sv.fichas.obter('f'))!.itens.map((i) => i.grupo), [1, 1, null]);
        expect((await sv.exercicios.obter('cat-terra-romeno'))!.sinonimos, contains('Stiff'));
        await sv.exercicios.salvar(supino);
        expect((await sv.exercicios.listar(busca: 'supino com barra')).single.id, 'p-supino');

        final texto = (await sv.exportacao.gerarBackup()).paraTexto();
        final destino = TreinoServicos(BancoTreino(NativeDatabase.memory()));
        try {
          await destino.exportacao.importar(BackupTreino.ler(texto).backup!);
          expect((await destino.fichas.obter('f'))!.itens.map((i) => i.grupo), [1, 1, null]);
          expect((await destino.exercicios.obter('p-supino'))!.sinonimos, ['Supino com barra']);
        } finally {
          await destino.banco.close();
        }
      } finally {
        await sv.banco.close();
      }
    });

    test('migra o banco da versão 4 para a 5', () async {
      final dir = await Directory.systemTemp.createTemp('treino_v4');
      final arquivo = File('${dir.path}/treino.sqlite');
      try {
        final v4 = BancoTreino(NativeDatabase(arquivo));
        await v4.customStatement('DROP TABLE resumos_fc');
        await v4.customStatement('ALTER TABLE exercicios DROP COLUMN sinonimos');
        await v4.customStatement('ALTER TABLE itens_ficha DROP COLUMN grupo');
        await v4.customStatement('PRAGMA user_version = 4');
        await v4.close();

        final v5 = TreinoServicos(BancoTreino(NativeDatabase(arquivo)));
        expect((await v5.exercicios.obter('cat-terra-romeno'))!.sinonimos, contains('RDL'));
        await v5.fichas.salvar(fichaComBiset());
        expect((await v5.fichas.obter('f'))!.itens.first.grupo, 1);
        await v5.banco.close();
      } finally {
        await dir.delete(recursive: true);
      }
    });
  });
}

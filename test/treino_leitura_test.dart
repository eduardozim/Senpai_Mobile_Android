import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senpaimobile/treino/dados/backup.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/dados/catalogo_inicial.dart';
import 'package:senpaimobile/treino/dados/exercicio_repositorio.dart';
import 'package:senpaimobile/treino/leitura/busca_exercicio.dart';
import 'package:senpaimobile/treino/leitura/cadastro_rapido.dart';
import 'package:senpaimobile/treino/leitura/leitor_ficha.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/exercicio.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/progressao/carga_inicial.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';

LeituraFicha ler(String texto, [List<Exercicio>? extra]) =>
    lerFicha([for (final l in texto.split('\n')) LinhaTexto(l)], [...catalogoInicial, ...?extra]);

const supino = Exercicio(
  id: 'p-supino',
  nome: 'Supino do sensei',
  categoria: CategoriaExercicio.ombro,
  tipoMedida: TipoMedida.repeticoes,
  sinonimos: ['Supino do dojo'],
);

/// Texto com letras de 14 x 30, dividido em palavras como no OCR.
TextoOcr _ocr(String t, double x, double y, {double? largura}) {
  List<Point<num>> caixa(double x, double largura) =>
      [Point(x, y), Point(x + largura, y), Point(x + largura, y + 30), Point(x, y + 30)];
  var inicio = 0;
  final palavras = <TextoOcr>[];
  for (final p in t.split(' ')) {
    // O OCR tira o hífen do fim da palavra.
    final texto = p.endsWith('-') ? p.substring(0, p.length - 1) : p;
    palavras.add(TextoOcr(texto, caixa(x + inicio * 14, largura ?? p.length * 14)));
    inicio += p.length + 1;
  }
  return TextoOcr(t, caixa(x, largura ?? t.length * 14), palavras: palavras);
}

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
      expect(buscarExercicios('Arremesso de medicine ball', catalogoInicial).where((c) => c.nota >= notaConfiavel), isEmpty);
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
        'Arremesso de medicine ball 4x10 30kg\nFace pull\nRemada 50x10\nAcademia Corpo em Forma\nRua das Flores, 123',
        [],
      );
      expect(l.titulo, isNull);
      expect(l.itens.map((i) => i.nome), ['Arremesso de medicine ball', 'Face pull', 'Remada']);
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
      final l = ler('Treino A\nSupino do dojo 4x8\nTreino B\nRemada 3x10', [supino]);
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

  group('foto em tabela, pela posição do texto', () {
    /// Uma linha impressa: (x, palavra), como o OCR devolve.
    List<TextoOcr> linha(double y, List<(double, String)> partes) => [
      for (final (x, t) in partes) _ocr(t, x, y),
    ];

    LeituraFicha daFoto(List<TextoOcr> ocr) => lerFichaDaFoto(trechosDaFoto(ocr), catalogoInicial);

    // Formato de recibo de academia, com nomes fictícios. Números, letras
    // trocadas, colunas coladas e o apóstrofo perdido vêm de uma foto real.
    final recibo = [
      ...linha(0, [(0, 'TREIN0: FORTALECIMENTO 4')]),
      ...linha(50, [(0, 'Série: FB 1')]),
      ...linha(100, [(0, 'Aluno(a):'), (250, 'FULANO DE TAL')]),
      ...linha(140, [(0, 'Professor(a):'), (250, 'BELTRANO DA SILVA')]),
      ...linha(180, [(0, 'Sessões:'), (250, '6/12')]),
      ...linha(220, [(0, 'Data:'), (250, '21/12/2026 06:33:33')]),
      ...linha(260, [(0, 'Início:'), (250, '24/09/2026')]),
      ...linha(300, [(0, 'Fim:'), (250, '20/01/2027')]),
      ...linha(380, [(0, 'Exercicio (obs)'), (380, 'Série'), (540, 'Flepet.'), (705, 'Interv.')]),
      ...linha(420, [(0, 'Carga/Tempo'), (360, 'Posiçäo')]),
      ...linha(510, [(0, 'QUADRIL PASSADA'), (420, '1'), (570, '16T')]),
      ...linha(552, [(0, 'LATERAL ROTAÇÃO')]),
      ...linha(660, [(0, 'ROTAÇÃo'), (420, '2'), (580, '10'), (730, 'SEM')]),
      ...linha(702, [(0, 'EXTERNA')]),
      ...linha(800, [(0, 'ANTI-ROTAÇÃO'), (420, '2'), (580, '10'), (740, '40"')]),
      ...linha(842, [(0, 'DINÄMICO')]),
      // Dobra do papel: só o descanso foi lido.
      ...linha(960, [(0, 'AGACHAMENTO'), (740, '120"')]),
      ...linha(1002, [(0, 'COMPLETO BARRA')]),
      ...linha(1044, [(0, 'ART')]),
      ...linha(1086, [(0, 'AFUNDO RECU0 C/')]),
      ...linha(1128, [(0, 'DESENVOLVI-')]),
      ...linha(1170, [(0, 'MENTO UNI')]),
      ...linha(1270, [(0, 'SUPINO RETO'), (420, '3'), (560, '1:2-15'), (735, '120"')]),
      ...linha(1312, [(0, 'HALTER')]),
      ...linha(1420, [(0, 'ELEVAÇĀO LATE-'), (420, '3'), (560, '12-15'), (735, '120')]),
      ...linha(1462, [(0, 'RAL HALTER')]),
      // "3" e "12-15" lidos como uma palavra só.
      _ocr('LEG PRESS 90*', 0, 1570),
      _ocr('312-15', 420, 1570, largura: 240),
      _ocr('120"', 735, 1570),
      ...linha(1750, [(0, 'Anotações do treino:')]),
    ];

    test('recibo de academia: nomes em várias linhas, faixa, T e descanso', () {
      final l = daFoto(recibo);
      expect(l.titulo, 'Fortalecimento 4');
      expect(l.variasFichas, isFalse);
      expect(
        [for (final i in l.itens) (i.exercicio?.id, i.series, i.alvo, i.faixaMin, i.faixaMax, i.descansoS, i.cadaLado)],
        [
          ('cat-quadril-passada-lateral', 1, 16, null, null, null, true),
          ('cat-rotacao-externa', 2, 10, null, null, 0, false),
          ('cat-pallof-press', 2, 10, null, null, 40, false),
          ('cat-agachamento-afundo-desenvolvimento', null, null, null, null, 80, false),
          ('cat-supino-reto', 3, 12, 12, 15, 80, false),
          ('cat-elevacao-lateral', 3, 12, 12, 15, 80, false),
          ('cat-leg-press', 3, 12, 12, 15, 80, false),
        ],
      );
      expect([for (final i in l.itens) i.nome], [
        'Quadril passada lateral rotação',
        'Rotação externa',
        'Anti-rotação dinâmico',
        'Agachamento completo barra art afundo recuo desenvolvimento uni',
        'Supino reto halter',
        'Elevação lateral halter',
        'Leg press 90°',
      ]);
      expect(l.itens[0].duvidas, ['Descanso não encontrado: usei o padrão']);
      // O aviso do 120" aparece uma vez só.
      expect(l.itens.expand((i) => i.duvidas).where((d) => d.contains('entendi 1 min 20 s')), hasLength(1));
      expect(l.ignoradas, contains('Anotações do treino:'));
    });

    test('foto torta dá a mesma leitura', () {
      for (final graus in [-6, 5]) {
        final a = graus * pi / 180;
        TextoOcr girar(TextoOcr t) => TextoOcr(
          t.texto,
          [for (final p in t.cantos) Point(p.x * cos(a) - p.y * sin(a) + 300, p.x * sin(a) + p.y * cos(a) + 300)],
          palavras: t.palavras.map(girar).toList(),
        );
        final reta = daFoto(recibo), torta = daFoto(recibo.map(girar).toList());
        String resumo(LeituraFicha l) =>
            [for (final i in l.itens) '${i.nome} ${i.series} ${i.alvo} ${i.faixaMax} ${i.descansoS}'].join('\n');
        expect(resumo(torta), resumo(reta), reason: '$graus graus');
      }
    });

    test('outra ordem de colunas, com carga, "3x12" e bi-set', () {
      final l = daFoto([
        ...linha(0, [(0, 'TREINO A')]),
        ...linha(80, [(0, 'Séries'), (150, 'Exercício'), (500, 'Peso'), (650, 'Reps'), (800, 'Descanso')]),
        ...linha(160, [(20, '4'), (150, 'Remada curvada'), (500, '22,5 kg'), (650, '10'), (800, "2'")]),
        ...linha(220, [(150, 'BI-SET')]),
        ...linha(280, [(20, '3'), (150, 'Rosca direta'), (500, '10'), (650, '12'), (800, '0')]),
        ...linha(340, [(20, '3'), (150, 'Prancha'), (650, '30s'), (800, '60')]),
        ...linha(440, [(0, 'TREINO B')]),
        ...linha(500, [(150, 'Exercício'), (500, 'Séries'), (590, 'x'), (620, 'Reps')]),
        ...linha(560, [(150, 'Leg press'), (540, '3x12')]),
      ]);
      expect(l.titulo, 'TREINO A');
      expect(l.variasFichas, isTrue);
      expect(
        [for (final i in l.itens) (i.exercicio?.id, i.series, i.alvo, i.cargaKg, i.descansoS, i.grupo)],
        [
          ('cat-remada', 4, 10, 22.5, 120, null),
          ('cat-rosca-direta', 3, 12, 10.0, 0, 1),
          ('cat-prancha', 3, 30, null, 60, 1),
          ('cat-leg-press', 3, 12, null, null, null),
        ],
      );
    });

    test('números no meio do nome: o espaço entre as linhas separa os exercícios', () {
      final l = daFoto([
        ...linha(0, [(0, 'Exercício'), (400, 'Séries'), (550, 'Reps')]),
        ...linha(80, [(0, 'Supino')]),
        ...linha(100, [(400, '3'), (550, '10')]),
        ...linha(120, [(0, 'inclinado')]),
        ...linha(200, [(0, 'Cadeira')]),
        ...linha(220, [(400, '4'), (550, '12')]),
        ...linha(240, [(0, 'extensora')]),
      ]);
      expect(
        [for (final i in l.itens) (i.exercicio?.id, i.series, i.alvo)],
        [('cat-supino-inclinado', 3, 10), ('cat-cadeira-extensora', 4, 12)],
      );
    });

    test('sem cabeçalho de tabela, lê linha por linha', () {
      final l = daFoto([
        ...linha(0, [(0, 'Professor: BELTRANO')]),
        ...linha(60, [(0, 'Supino reto'), (400, '3'), (550, '12-15'), (700, '1\'20"')]),
        ...linha(120, [(0, 'Remada'), (400, '3x10')]),
      ]);
      expect(
        [for (final i in l.itens) (i.exercicio?.id, i.series, i.alvo, i.faixaMax, i.descansoS)],
        [('cat-supino-reto', 3, 12, 15, 80), ('cat-remada', 3, 10, null, null)],
      );
    });

    test('junta e separa itens na revisão', () {
      final l = daFoto(recibo).itens;
      final junto = linhaComNome(l[0], ['LEG'], catalogoInicial, completar: l[4]);
      expect((junto.series, junto.alvo, junto.descansoS), (1, 16, 80));
      final a = linhaComNome(l[3], l[3].linhasNome.sublist(0, 3), catalogoInicial);
      final b = linhaComNome(l[3], l[3].linhasNome.sublist(3), catalogoInicial);
      expect((a.nome, a.descansoS), ('Agachamento completo barra art', 80));
      expect(b.nome, 'Afundo recuo desenvolvimento uni');
    });
  });

  group('cadastro simples e carga inicial', () {
    test('nome curto', () {
      expect(
        nomeCurto('Agachamento completo barra art afundo recuo c/ desenvolvimento uni'),
        'Agachamento + afundo com desenvolvimento',
      );
      expect(nomeCurto('Leg press 90°'), 'Leg press 90°');
      expect(nomeCurto('Arremesso de medicine ball na parede com giro de tronco'), 'Arremesso de medicine ball na parede com');
    });

    test('o texto da ficha vira outro nome e é reconhecido depois', () {
      const nome = 'Arremesso de medicine ball na parede com giro de tronco';
      final e = exercicioDaLinha(ler('$nome 3x10').itens.single);
      expect(e.validar(), isNull);
      expect(e.sinonimos, [nome]);
      expect(ler('$nome 3x10', [e]).itens.single.exercicio?.id, e.id);
    });

    test('carga leve por equipamento, sem palpite quando não há base', () {
      double? carga(String id, [String lido = '']) =>
          cargaInicialSugerida(catalogoInicial.firstWhere((e) => e.id == 'cat-$id'), textoLido: lido);
      expect(carga('leg-press'), 20);
      expect(carga('supino-reto', 'Supino reto halter'), 4);
      expect(carga('supino-reto', 'Supino reto barra'), 10);
      expect(carga('elevacao-lateral'), 2);
      expect(carga('puxada-frente'), 10);
      expect(carga('agachamento-afundo-desenvolvimento'), isNull);
      expect(carga('barra-fixa'), isNull);
      expect(carga('flexao-braco'), isNull);
      expect(carga('prancha'), isNull);
      expect(carga('rotacao-externa'), isNull);
    });

    test('catálogo sem ids nem nomes repetidos, e tudo válido', () {
      expect(catalogoInicial.map((e) => e.id).toSet(), hasLength(catalogoInicial.length));
      expect(catalogoInicial.map((e) => normalizarTexto(e.nome)).toSet(), hasLength(catalogoInicial.length));
      expect([for (final e in catalogoInicial) ?e.validar()], isEmpty);
      // Cada nome encontra o próprio exercício.
      for (final e in catalogoInicial) {
        expect(buscarExercicios(e.nome, catalogoInicial).first.exercicio.id, e.id);
      }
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
        expect((await sv.exercicios.listar(busca: 'supino do dojo')).first.id, 'p-supino');

        final texto = (await sv.exportacao.gerarBackup()).paraTexto();
        final destino = TreinoServicos(BancoTreino(NativeDatabase.memory()));
        try {
          await destino.exportacao.importar(BackupTreino.ler(texto).backup!);
          expect((await destino.fichas.obter('f'))!.itens.map((i) => i.grupo), [1, 1, null]);
          expect((await destino.exercicios.obter('p-supino'))!.sinonimos, ['Supino do dojo']);
        } finally {
          await destino.banco.close();
        }
      } finally {
        await sv.banco.close();
      }
    });

    test('migra a versão 6 para a 7 e guarda "cada lado" e a última carga', () async {
      final dir = await Directory.systemTemp.createTemp('treino_v6');
      final arquivo = File('${dir.path}/treino.sqlite');
      final v6 = BancoTreino(NativeDatabase(arquivo));
      await v6.customStatement('ALTER TABLE itens_ficha DROP COLUMN cada_lado');
      await v6.customStatement('DROP TABLE presencas_keiko');
      await v6.customStatement('ALTER TABLE fichas DROP COLUMN inicio');
      await v6.customStatement('ALTER TABLE fichas DROP COLUMN fim');
      await v6.customStatement('ALTER TABLE fichas DROP COLUMN dias_semana');
      await v6.customStatement('ALTER TABLE sessoes DROP COLUMN faltas');
      await v6.customStatement('PRAGMA user_version = 6');
      await v6.close();

      final sv = TreinoServicos(BancoTreino(NativeDatabase(arquivo)));
      try {
        final f = fichaComBiset();
        await sv.fichas.salvar(FichaCompleta(f.ficha, [f.itens.first.copyWith(cadaLado: true, cargaKg: 12), f.itens[1]]));
        expect((await sv.fichas.obter('f'))!.itens.map((i) => i.cadaLado), [true, false]);
        expect((await sv.fichas.duplicar('f', novoNome: 'Cópia')).itens.first.cadaLado, isTrue);
        expect(ItemFicha.fromJson((await sv.fichas.obter('f'))!.itens.first.toJson(), fichaId: 'f')!.cadaLado, isTrue);

        expect(await sv.sessoes.ultimasCargas(), isEmpty);
        final s = await sv.sessoes.agendar(fichaId: 'f', data: DateTime(2026, 12, 21));
        await sv.sessoes.atualizarRegistro(s.registros.first.concluir());
        expect(await sv.sessoes.ultimasCargas(), {'cat-remada': 12.0});
      } finally {
        await sv.banco.close();
        await dir.delete(recursive: true);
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
        await v4.customStatement('ALTER TABLE itens_ficha DROP COLUMN cada_lado');
        await v4.customStatement('DROP TABLE presencas_keiko');
        await v4.customStatement('ALTER TABLE fichas DROP COLUMN inicio');
        await v4.customStatement('ALTER TABLE fichas DROP COLUMN fim');
        await v4.customStatement('ALTER TABLE fichas DROP COLUMN dias_semana');
        await v4.customStatement('ALTER TABLE sessoes DROP COLUMN faltas');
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

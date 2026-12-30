import 'dart:math';

import '../modelos/comum.dart';
import '../modelos/datas.dart';
import '../modelos/enums.dart';
import '../modelos/exercicio.dart';
import '../modelos/ficha.dart';
import '../modelos/padroes.dart';
import 'busca_exercicio.dart';

part 'leitor_tabela.dart';

/// Leitor de fichas de academia em texto (R8-A, D-026). Recebe as linhas
/// (do OCR ou coladas) e devolve os itens com o exercício provável, os
/// valores lidos e o que precisa de conferência. Nada aqui é salvo: a tela
/// de revisão decide.

/// Linha de texto, com a confiança do OCR (null quando o texto foi colado).
class LinhaTexto {
  final String texto;
  final double? confianca;
  const LinhaTexto(this.texto, [this.confianca]);
}

/// Pedaço de texto com a posição na foto, como o OCR devolve.
class TrechoTexto {
  final String texto;
  final double esquerda, topo, base;
  final double? confianca;
  final double? direitaMedida;

  /// As palavras do trecho, com a posição de cada uma (vazio se não houver).
  final List<TrechoTexto> palavras;
  const TrechoTexto(
    this.texto, {
    required this.esquerda,
    required this.topo,
    required this.base,
    this.direitaMedida,
    this.confianca,
    this.palavras = const [],
  });

  /// Sem a medida, estima pela quantidade de letras.
  double get direita => direitaMedida ?? esquerda + texto.length * altura * 0.55;
  double get centro => (topo + base) / 2;
  double get altura => base - topo;
}

/// Junta os trechos na mesma altura numa linha só (tabelas: o nome numa
/// coluna e os números em outra), de cima para baixo e da esquerda para a
/// direita.
List<LinhaTexto> montarLinhas(List<TrechoTexto> trechos) => [
  for (final l in _agrupar(trechos))
    LinhaTexto(
      l.map((t) => t.texto.trim()).join('  '),
      l.map((t) => t.confianca).whereType<double>().fold<double?>(null, _menor),
    ),
];

/// Trechos da mesma altura juntos, da esquerda para a direita.
List<List<TrechoTexto>> _agrupar(List<TrechoTexto> trechos) {
  final ordenados = [...trechos.where((t) => t.texto.trim().isNotEmpty)]..sort((a, b) => a.centro.compareTo(b.centro));
  final linhas = <List<TrechoTexto>>[];
  for (final t in ordenados) {
    final atual = linhas.isEmpty ? null : linhas.last;
    if (atual != null) {
      final centro = atual.map((x) => x.centro).reduce((a, b) => a + b) / atual.length;
      final altura = atual.map((x) => x.altura).reduce((a, b) => a > b ? a : b);
      if ((t.centro - centro).abs() <= altura / 2) {
        atual.add(t);
        continue;
      }
    }
    linhas.add([t]);
  }
  return [for (final l in linhas) l..sort((a, b) => a.esquerda.compareTo(b.esquerda))];
}

/// Palavra ou linha como o OCR devolve: os quatro cantos, a partir do
/// superior esquerdo, no sentido horário.
class TextoOcr {
  final String texto;
  final List<Point<num>> cantos;
  final double? confianca;
  final List<TextoOcr> palavras;
  const TextoOcr(this.texto, this.cantos, {this.confianca, this.palavras = const []});
}

/// Endireita a foto pela inclinação do texto e devolve os trechos com a
/// posição de cada palavra.
List<TrechoTexto> trechosDaFoto(List<TextoOcr> linhas) {
  // Mediana da inclinação, com peso pelo comprimento da linha.
  final angulos = <({double angulo, double peso})>[
    for (final l in linhas)
      if (l.cantos.length == 4)
        (
          angulo: atan2(l.cantos[1].y - l.cantos[0].y, l.cantos[1].x - l.cantos[0].x),
          peso: l.cantos[0].distanceTo(l.cantos[1]),
        ),
  ]..sort((a, b) => a.angulo.compareTo(b.angulo));
  final total = angulos.fold(0.0, (s, a) => s + a.peso);
  var angulo = 0.0, soma = 0.0;
  for (final a in angulos) {
    soma += a.peso;
    if (soma >= total / 2) {
      angulo = a.angulo;
      break;
    }
  }
  final c = cos(-angulo), s = sin(-angulo);
  TrechoTexto? trecho(TextoOcr t, [List<TrechoTexto> palavras = const []]) {
    if (t.cantos.length != 4) return null;
    final xs = [for (final p in t.cantos) p.x * c - p.y * s], ys = [for (final p in t.cantos) p.x * s + p.y * c];
    return TrechoTexto(
      t.texto,
      esquerda: xs.reduce(min),
      direitaMedida: xs.reduce(max),
      topo: ys.reduce(min),
      base: ys.reduce(max),
      confianca: t.confianca,
      palavras: palavras,
    );
  }

  return [
    for (final l in linhas)
      ?trecho(l, [
        for (final (i, p) in l.palavras.indexed)
          // O OCR tira o hífen do fim da linha das palavras ("LATE-").
          ?trecho(
            i == l.palavras.length - 1 && l.texto.trimRight().endsWith('-') && !p.texto.endsWith('-')
                ? TextoOcr('${p.texto}-', p.cantos, confianca: p.confianca)
                : p,
          ),
      ]),
  ];
}

enum UnidadeLida { repeticoes, segundos, metros }

/// Um exercício lido da ficha.
class LinhaLida {
  /// Texto como veio da ficha (uma ou duas linhas, se o nome e os números
  /// estavam separados).
  final String original;

  /// O que sobrou como nome do exercício.
  final String nome;

  /// As linhas impressas que formam o nome (vazio se foi uma só).
  final List<String> linhasNome;
  final int? series, alvo, faixaMin, faixaMax, descansoS;
  final double? cargaKg;
  final UnidadeLida? unidade;
  final bool cadaLado;

  /// Bi-set/tri-set: itens seguidos com o mesmo número.
  final int? grupo;
  final List<Candidato> candidatos;

  /// Motivos para conferir esta linha; vazia = leitura confiável.
  final List<String> duvidas;

  const LinhaLida({
    required this.original,
    required this.nome,
    this.linhasNome = const [],
    this.series,
    this.alvo,
    this.faixaMin,
    this.faixaMax,
    this.descansoS,
    this.cargaKg,
    this.unidade,
    this.cadaLado = false,
    this.grupo,
    this.candidatos = const [],
    this.duvidas = const [],
  });

  bool get baixaConfianca => duvidas.isNotEmpty;

  /// O melhor candidato, se a nota for confiável.
  Exercicio? get exercicio {
    final c = candidatos.firstOrNull;
    return c != null && c.nota >= notaConfiavel ? c.exercicio : null;
  }
}

class LeituraFicha {
  /// Primeira linha que parece título ("Treino A: pernas").
  final String? titulo;
  final List<LinhaLida> itens;

  /// Linhas sem exercício nem valores (nome da academia, datas...).
  final List<String> ignoradas;

  /// A foto parece ter mais de uma ficha ("Treino A" e "Treino B").
  final bool variasFichas;

  /// Validade impressa na ficha, se houver.
  final DateTime? inicio, fim;

  const LeituraFicha({
    this.titulo,
    this.itens = const [],
    this.ignoradas = const [],
    this.variasFichas = false,
    this.inicio,
    this.fim,
  });

  LeituraFicha comValidade(({DateTime? inicio, DateTime? fim}) v) => LeituraFicha(
    titulo: titulo,
    itens: itens,
    ignoradas: ignoradas,
    variasFichas: variasFichas,
    inicio: v.inicio,
    fim: v.fim,
  );
}

/// Monta o item da ficha a partir da linha lida e do exercício escolhido:
/// o que a ficha não traz vem do padrão do objetivo sugerido. Com
/// [focoVelocidade], os exercícios de força entram com o objetivo de
/// velocidade: carga leve e execução rápida (D-046).
ItemFicha itemDaLinha(
  LinhaLida l,
  Exercicio e, {
  required String id,
  required String fichaId,
  int ordem = 0,
  bool focoVelocidade = false,
}) {
  final objetivo = objetivoSugerido(e.categoria);
  final p = PadraoItem.para(objetivo, e.tipoMedida);
  final usaFaixa = e.tipoMedida == TipoMedida.repeticoes;
  final temFaixaLida = usaFaixa && l.faixaMin != null && l.faixaMax != null;
  return ItemFicha(
    id: id,
    fichaId: fichaId,
    exercicioId: e.id,
    ordem: ordem,
    objetivo: focoVelocidade && objetivo == ObjetivoItem.forca ? ObjetivoItem.velocidade : objetivo,
    series: l.series ?? p.series,
    alvo: l.alvo ?? p.alvo,
    faixaMin: temFaixaLida ? l.faixaMin : (l.alvo != null || !usaFaixa ? null : p.faixaMin),
    faixaMax: temFaixaLida ? l.faixaMax : (l.alvo != null || !usaFaixa ? null : p.faixaMax),
    cargaKg: l.cargaKg,
    descansoS: l.descansoS ?? p.descansoS,
    grupo: l.grupo,
    cadaLado: l.cadaLado && !e.unilateral,
  );
}

// ---------------------------------------------------------------------------
// Padrões

const _letra = r'A-Za-zÀ-ÿ';
final _reGrupo = RegExp(
  r'\b(bi|tri)[\s\-]?s[eé]t(s)?\b|\bconjugad[oa]s?\b|\bsuper[\s\-]?s[eé]ries?\b',
  caseSensitive: false,
);
final _reRotuloGrupo = RegExp(r'^([A-Ha-h])\s?([1-3])(?:\s*[.):\-–]\s*|\s+)');
final _reTitulo = RegExp(r'^(treino|ficha|dia|semana)\b', caseSensitive: false);
final _reDescanso = RegExp(
  r'''(?:\bdesc(?:anso)?\b\.?|\bintervalo\b|\bint\.|\bpausa\b|\brest\b|\brecupera[çc][ãa]o\b)\s*[:=]?\s*(\d{1,2}\s*['’]\s*\d{1,2}\s*(?:"|''|”)?|\d{1,2}\s*min(?:utos?)?\s*(?:e\s*)?\d{1,2}\s*(?:segundos|seg|s)?|\d{1,4}\s*(?:segundos|seg|s|"|''|”|minutos|min|m|['’])?)''',
  caseSensitive: false,
);
final _reTempoSolto = RegExp(r'''(\d{1,2}\s*['’]\s*\d{1,2}\s*(?:"|''|”)?|\d{1,4}\s*(?:"|''|”|['’]))''');
final _reCarga = RegExp(r'(\d{1,4}(?:[.,]\d{1,2})?)\s*(?:kgs?|quilos|k)\b', caseSensitive: false);
final _reSeriesX = RegExp(
  r'(\d{1,2})\s*[xX×]\s*(\d{1,4})(?:\s*(?:-|–|a|até|/)\s*(\d{1,4}))?\s*(repetições|repeticoes|reps?|segundos|seg|s\b|"|minutos|min|metros|m\b)?',
  caseSensitive: false,
);
final _reSeriesDe = RegExp(
  r'(\d{1,2})\s*s[ée]ries?\s*(?:de|x|com)?\s*(\d{1,4})(?:\s*(?:-|–|a|até)\s*(\d{1,4}))?\s*(repetições|repeticoes|reps?|segundos|seg|s\b|minutos|min|metros|m\b)?',
  caseSensitive: false,
);
final _reAlvoSolto = RegExp(
  r'(\d{1,4})\s*(repetições|repeticoes|reps?|segundos|seg|s\b|"|minutos|min|metros|m\b)',
  caseSensitive: false,
);
final _reCadaLado = RegExp(r'cada\s+(lado|perna|bra[çc]o)|c/\s*lado|por\s+lado', caseSensitive: false);

/// "16T": transversal, um lado e depois o outro.
final _reTransversal = RegExp(r'(?<=\d)\s?T(?![A-Za-zÀ-ÿ])');

/// Dados da ficha que não são exercícios.
final _reMetadado = RegExp(
  r'^\s*(?:(?:alun[oa]|professora?|prof|instrutora?|treinadora?|sess[oõ]es|data|in[ií]cio|fim|t[ée]rmino|validade|vencimento|'
  r'objetivo|matr[ií]cula|cref|telefone|fone|cpf|idade|altura|anota[çc][õo]es|observa[çc][õo]es|assinatura|'
  r'frequ[êe]ncia)(?![A-Za-zÀ-ÿ])|s[ée]rie\s*:)',
  caseSensitive: false,
);
final _reData = RegExp(r'\b\d{1,2}/\d{1,2}/\d{2,4}\b');

/// "3  12-15  1'20"": séries, repetições ou faixa e descanso, sem "x".
final _reColunas = RegExp(
  r'''(?<![\d.,/])(\d{1,2})\s+(\d{1,3})(?:\s*[-–]\s*(\d{1,3}))?\s*(T\b)?\s+(\d{1,2}\s*'\s*\d{1,2}\s*"?|\d{1,4}\s*(?:"|''|s\b|seg\b)|SEM\b)''',
);
final _reColunasFaixa = RegExp(r'(?<![\d.,/])(\d{1,2})\s+(\d{1,3})\s*[-–]\s*(\d{1,3})(?![\d/])\s*(T\b)?');
final _reNumero = RegExp(r'(?<![\d.,])\d{1,4}(?:[.,]\d{1,2})?(?![\d.,])');
final _reLixoNome = RegExp(r'\b(s[ée]ries?|repeti[çc][õo]es|reps?|carga|desc\.?|x)\b|\bc/', caseSensitive: false);

int _segundos(String texto) {
  final t = texto.toLowerCase().replaceAll('’', "'").replaceAll('”', '"');
  final ms = RegExp(r"(\d+)\s*(?:'|min(?:utos?)?)\s*(?:e\s*)?(\d+)").firstMatch(t);
  if (ms != null) return int.parse(ms[1]!) * 60 + int.parse(ms[2]!);
  final n = int.parse(RegExp(r'\d+').firstMatch(t)![0]!);
  if (RegExp(r"min|minutos|'(?!')|m\b").hasMatch(t) && !t.contains("''")) return n * 60;
  if (RegExp(r'''s|seg|"|''').hasMatch(t)) return n;
  return n <= 10 ? n * 60 : n; // "desc 2" = 2 minutos; "desc 60" = 60 s
}

UnidadeLida? _unidade(String? u) {
  if (u == null) return null;
  final t = u.toLowerCase();
  if (t.startsWith('rep')) return UnidadeLida.repeticoes;
  if (t == 'm' || t == 'metros') return UnidadeLida.metros;
  return UnidadeLida.segundos;
}

int? _alvoEmSegundos(int valor, String? u) => u != null && u.toLowerCase().startsWith('min') ? valor * 60 : valor;

/// Valores de um trecho, com o nome que sobrou.
class _Partes {
  String resto;
  int? series, alvo, faixaMin, faixaMax, descansoS;
  double? cargaKg;
  UnidadeLida? unidade;
  bool cadaLado = false;
  bool porColunas = false;
  final duvidas = <String>[];
  _Partes(this.resto);

  bool get temValores => series != null || alvo != null || cargaKg != null || descansoS != null;

  void tirar(Match m) => resto = resto.replaceRange(m.start, m.end, ' ' * (m.end - m.start));
}

_Partes _analisar(String texto, {required bool aceitaColunas}) {
  final p = _Partes(texto);

  if (aceitaColunas && _reSeriesX.firstMatch(texto) == null) {
    final m = _reColunas.firstMatch(texto) ?? _reColunasFaixa.firstMatch(texto);
    if (m != null) {
      p.series = int.parse(m[1]!);
      _lerCelulaReps(p, '${m[2]}${m[3] == null ? '' : '-${m[3]}'}${m[4] ?? ''}');
      if (m.groupCount >= 5) {
        final d = _lerDescansoFoto(m[5]!);
        p.descansoS = d?.segundos;
        if (d != null && d.duvida) {
          p.duvidas.add('Descanso lido como ${m[5]}: entendi ${d.segundos ~/ 60} min ${d.segundos % 60} s');
        }
      }
      p.tirar(m);
      final carga = _reCarga.firstMatch(p.resto);
      if (carga != null) {
        p.cargaKg = lerNumero(carga[1]!);
        p.tirar(carga);
      }
      _conferirLimites(p);
      return p;
    }
  }
  final transversal = _reTransversal.firstMatch(p.resto);
  if (transversal != null) {
    p.cadaLado = true;
    p.tirar(transversal);
  }

  final cada = _reCadaLado.firstMatch(p.resto);
  if (cada != null) {
    p.cadaLado = true;
    p.tirar(cada);
  }
  final desc = _reDescanso.firstMatch(p.resto);
  if (desc != null) {
    p.descansoS = _segundos(desc[1]!);
    p.tirar(desc);
  }
  final carga = _reCarga.firstMatch(p.resto);
  if (carga != null) {
    p.cargaKg = lerNumero(carga[1]!);
    p.tirar(carga);
  }
  final sx = _reSeriesX.firstMatch(p.resto) ?? _reSeriesDe.firstMatch(p.resto);
  if (sx != null) {
    p.series = int.parse(sx[1]!);
    p.unidade = _unidade(sx[4]);
    final a = int.parse(sx[2]!);
    p.alvo = p.unidade == UnidadeLida.segundos ? _alvoEmSegundos(a, sx[4]) : a;
    if (sx[3] != null) {
      final b = int.parse(sx[3]!);
      if (b > a) {
        p.faixaMin = a;
        p.faixaMax = b;
      }
    }
    p.tirar(sx);
  } else {
    final solto = _reAlvoSolto.firstMatch(p.resto);
    if (solto != null) {
      p.unidade = _unidade(solto[2]);
      final a = int.parse(solto[1]!);
      p.alvo = p.unidade == UnidadeLida.segundos ? _alvoEmSegundos(a, solto[2]) : a;
      p.tirar(solto);
    }
  }
  // "Remada 3x12 60''": tempo que sobrou depois de séries e repetições é o
  // descanso.
  if (p.descansoS == null && p.series != null && p.unidade != UnidadeLida.segundos) {
    final t = _reTempoSolto.firstMatch(p.resto);
    if (t != null) {
      p.descansoS = _segundos(t[1]!);
      p.tirar(t);
    }
  }
  // Tabela sem "x": "Remada   3   12   40" = séries, repetições e carga.
  if (aceitaColunas && p.series == null && p.alvo == null) {
    final numeros = _reNumero.allMatches(p.resto).toList();
    if (numeros.length >= 2 && numeros.length <= 3) {
      p.series = int.tryParse(numeros[0][0]!);
      p.alvo = int.tryParse(numeros[1][0]!);
      if (numeros.length == 3 && p.cargaKg == null) p.cargaKg = lerNumero(numeros[2][0]!);
      p.porColunas = true;
      for (final m in numeros.reversed) {
        p.tirar(m);
      }
    }
  }
  _conferirLimites(p);
  return p;
}

void _conferirLimites(_Partes p) {
  if (p.series != null && (p.series! < LimitesTreino.seriesMin || p.series! > LimitesTreino.seriesMax)) {
    p.duvidas.add('Séries fora do esperado (${p.series}): ignoradas');
    p.series = null;
  }
  if (p.alvo != null && (p.alvo! < LimitesTreino.alvoMin || p.alvo! > LimitesTreino.alvoMax)) {
    p.duvidas.add('Alvo fora do esperado (${p.alvo}): ignorado');
    p.alvo = p.faixaMin = p.faixaMax = null;
  }
  if (p.cargaKg != null && (p.cargaKg! <= 0 || p.cargaKg! > LimitesTreino.cargaMaxKg)) {
    p.duvidas.add('Carga fora do esperado: ignorada');
    p.cargaKg = null;
  }
  if (p.descansoS != null && p.descansoS! > LimitesTreino.descansoMaxS) {
    p.duvidas.add('Descanso fora do esperado: ignorado');
    p.descansoS = null;
  }
}

String _limparNome(String s) => s
    .replaceAll(_reLixoNome, ' ')
    .replaceAll(RegExp(r'^\s*(\d{1,2}\s*[.)\-–ºª°]|[-•*·>]|\d{1,2}\s+(?=[' + _letra + r']))\s*'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(RegExp(r'^[\s\-–:;,.|/()]+|[\s\-–:;,.|/(]+$'), '')
    .trim();

bool _temLetras(String s) => RegExp('[$_letra]{2,}').hasMatch(s);

// ---------------------------------------------------------------------------
// Leitura

class _Lido {
  final List<String> original;
  final String nome;
  final _Partes partes;
  final double? confianca;
  final int? grupoForcado; // do "+" ou do rótulo A1/A2
  final List<String> linhasNome;
  _Lido(this.original, this.nome, this.partes, this.confianca, this.grupoForcado, {this.linhasNome = const []});
}

/// Lê a foto: pelas colunas, se houver um cabeçalho de tabela; senão, linha
/// por linha.
LeituraFicha lerFichaDaFoto(List<TrechoTexto> trechos, List<Exercicio> exercicios) =>
    _lerTabela(trechos, exercicios.where((e) => !e.arquivado).toList())
        ?.comValidade(lerValidade(montarLinhas(trechos).map((l) => l.texto))) ??
    lerFicha(montarLinhas(trechos), exercicios);

final _reDataLida = RegExp(r'(?<!\d)(\d{1,2})\s*[/.-]\s*(\d{1,2})\s*[/.-]\s*(\d{4}|\d{2})(?!\d)');
final _reRotuloInicio = RegExp(r'[iíl][nm][ií]cio', caseSensitive: false);
final _reRotuloFim = RegExp(
  r'(?<![A-Za-zÀ-ÿ])(?:fim|t[ée]rmino|validade|vencimento|v[áa]lid[oa]\s+at[ée]|vence)(?![A-Za-zÀ-ÿ])',
  caseSensitive: false,
);

/// Início e fim da validade: "Início: 24/09/2026" e "Fim: 20/01/2027", em
/// linhas separadas ou não, ou "Validade: 24/09/2026 a 20/01/2027".
({DateTime? inicio, DateTime? fim}) lerValidade(Iterable<String> linhas) {
  DateTime? inicio, fim;
  for (final linha in linhas) {
    final datas = <({int posicao, DateTime data})>[];
    for (final m in _reDataLida.allMatches(linha)) {
      final dia = int.parse(m[1]!), mes = int.parse(m[2]!), ano = int.parse(m[3]!);
      final d = DateTime(ano < 100 ? 2000 + ano : ano, mes, dia);
      if (d.day == dia && d.month == mes && d.year > 2000 && d.year < 2100) datas.add((posicao: m.start, data: d));
    }
    if (datas.isEmpty) continue;
    DateTime? depois(RegExp rotulo) {
      final m = rotulo.firstMatch(linha);
      return m == null ? null : datas.where((d) => d.posicao >= m.end).firstOrNull?.data;
    }

    final i = depois(_reRotuloInicio), f = depois(_reRotuloFim);
    if (i == null && f != null && datas.length > 1) {
      inicio ??= datas[0].data;
      fim ??= datas[1].data;
    } else {
      inicio ??= i;
      fim ??= f;
    }
  }
  // Fim antes do início é leitura errada: melhor não preencher.
  if (inicio != null && fim != null && fim.isBefore(inicio)) return (inicio: null, fim: null);
  return (inicio: inicio, fim: fim);
}

/// A mesma linha com outro nome (itens juntados ou separados na revisão),
/// com os exercícios parecidos procurados de novo. [completar] cede os
/// valores que faltam em [l].
LinhaLida linhaComNome(LinhaLida l, List<String> linhasNome, List<Exercicio> exercicios, {LinhaLida? completar}) {
  final p = _Partes('')
    ..series = l.series ?? completar?.series
    ..alvo = l.alvo ?? completar?.alvo
    ..faixaMin = l.alvo == null ? completar?.faixaMin : l.faixaMin
    ..faixaMax = l.alvo == null ? completar?.faixaMax : l.faixaMax
    ..descansoS = l.descansoS ?? completar?.descansoS
    ..cargaKg = l.cargaKg ?? completar?.cargaKg
    ..unidade = l.alvo == null ? completar?.unidade : l.unidade
    ..cadaLado = l.cadaLado || (completar?.cadaLado ?? false);
  final nome = _caixa(_limparNome(juntarLinhasNome(linhasNome.map(_consertarLetras))));
  return _linhaLida(
    _Lido([linhasNome.join('\n')], nome, p, null, null, linhasNome: linhasNome),
    l.grupo,
    exercicios.where((e) => !e.arquivado).toList(),
  );
}

/// Lê as [linhas] procurando os exercícios em [exercicios].
LeituraFicha lerFicha(List<LinhaTexto> linhas, List<Exercicio> exercicios) {
  final ativos = exercicios.where((e) => !e.arquivado).toList();
  final lidos = <_Lido>[];
  final ignoradas = <String>[];
  final grupoDoLido = <_Lido, int>{};
  String? titulo;
  var variasFichas = false;
  var proximoGrupo = 1;
  ({int grupo, int restantes})? marcador; // "Bi-set:" numa linha antes dos exercícios
  String? letraAnterior;
  int? grupoDaLetra;
  _Lido? pendente; // nome sem valores, esperando a linha dos números

  bool pareceExercicio(String nome) => buscarExercicios(nome, ativos, minimo: 0.6, maximo: 1).isNotEmpty;

  void emitir(_Lido l) {
    lidos.add(l);
    if (l.grupoForcado != null) {
      grupoDoLido[l] = l.grupoForcado!;
    } else if (marcador != null && marcador!.restantes > 0) {
      grupoDoLido[l] = marcador!.grupo;
      marcador = (grupo: marcador!.grupo, restantes: marcador!.restantes - 1);
    }
  }

  void ignorar(String texto) {
    final t = texto.trim();
    if (t.isEmpty) return;
    if (_reTitulo.hasMatch(t) && lidos.isNotEmpty) variasFichas = true;
    if (titulo == null && lidos.isEmpty && _temLetras(t)) {
      titulo = t;
    } else {
      ignoradas.add(t);
    }
  }

  void soltarPendente() {
    final p = pendente;
    if (p == null) return;
    pendente = null;
    if (pareceExercicio(p.nome)) {
      emitir(p);
    } else {
      ignorar(p.original.join(' '));
    }
  }

  for (final linha in linhas) {
    var texto = linha.texto
        .replaceAll('×', 'x')
        .replaceAll(RegExp('[‘’´`]'), "'")
        .replaceAll(RegExp('[“”]'), '"')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (texto.isEmpty) continue;
    // "TREINO A - PERNAS" é título, mesmo parecendo um exercício.
    if (_reTitulo.hasMatch(texto) && !_analisar(texto, aceitaColunas: false).temValores) {
      soltarPendente();
      ignorar(texto);
      continue;
    }
    if (_reMetadado.hasMatch(texto) || _reData.hasMatch(texto)) {
      soltarPendente();
      ignoradas.add(texto);
      continue;
    }

    // Rótulo "A1." / "A2." agrupa os exercícios da mesma letra.
    int? grupoLetra;
    final rotulo = _reRotuloGrupo.firstMatch(texto);
    if (rotulo != null) {
      final letra = rotulo[1]!.toUpperCase();
      if (letra != letraAnterior || grupoDaLetra == null) grupoDaLetra = proximoGrupo++;
      letraAnterior = letra;
      grupoLetra = grupoDaLetra;
      texto = texto.substring(rotulo.end);
    } else {
      letraAnterior = null;
    }

    // "Bi-set" / "Tri-set" / "Conjugado" / "Superset".
    final g = _reGrupo.firstMatch(texto);
    if (g != null) {
      soltarPendente();
      final tamanho = g[1]?.toLowerCase() == 'tri' ? 3 : 2;
      marcador = (grupo: proximoGrupo++, restantes: tamanho);
      texto = texto.replaceRange(g.start, g.end, ' ').replaceAll(RegExp(r'^[\s:\-–()]+|[\s:\-–()]+$'), '');
      if (!_temLetras(texto)) continue; // linha só com o marcador
    }

    // "Remada 3x12 + Face pull 3x15": exercícios juntos na mesma linha.
    final partes = texto.split(RegExp(r'\s*\+\s*')).where((p) => p.trim().isNotEmpty).toList();
    final juntos = partes.length > 1 && partes.every(_temLetras);
    final grupoJuntos = juntos && grupoLetra == null && marcador == null ? proximoGrupo++ : null;

    for (final parte in juntos ? partes : [texto]) {
      final analise = _analisar(parte, aceitaColunas: true);
      final nome = _limparNome(analise.resto);
      final temNome = _temLetras(nome);
      final forcado = grupoLetra ?? grupoJuntos;
      if (!temNome) {
        // Só números: completa o nome da linha anterior (tabela em duas linhas).
        final p = pendente;
        if (p != null && analise.temValores) {
          pendente = null;
          emitir(
            _Lido(
              [...p.original, linha.texto],
              p.nome,
              analise,
              _menor(p.confianca, linha.confianca),
              p.grupoForcado ?? forcado,
            ),
          );
        } else {
          ignorar(linha.texto);
        }
        continue;
      }
      soltarPendente();
      final lido = _Lido([juntos ? parte : linha.texto], nome, analise, linha.confianca, forcado);
      if (analise.temValores) {
        emitir(lido);
      } else {
        pendente = lido;
      }
    }
  }
  soltarPendente();

  // Grupo com um item só deixa de ser grupo; os números são refeitos.
  final tamanhos = <int, int>{};
  for (final g in grupoDoLido.values) {
    tamanhos[g] = (tamanhos[g] ?? 0) + 1;
  }
  final renumerar = <int, int>{};
  final itens = <LinhaLida>[];
  for (final l in lidos) {
    final g = grupoDoLido[l];
    final grupo = g != null && tamanhos[g]! >= 2 ? (renumerar[g] ??= renumerar.length + 1) : null;
    itens.add(_linhaLida(l, grupo, ativos));
  }
  return LeituraFicha(
    titulo: titulo,
    itens: itens,
    ignoradas: ignoradas,
    variasFichas: variasFichas,
  ).comValidade(lerValidade(linhas.map((l) => l.texto)));
}

double? _menor(double? a, double? b) => a == null ? b : (b == null || a < b ? a : b);

LinhaLida _linhaLida(_Lido l, int? grupo, List<Exercicio> exercicios) {
  final p = l.partes;
  final candidatos = buscarExercicios(l.nome.replaceAll(RegExp(r'\d'), ' '), exercicios);
  final duvidas = <String>[...p.duvidas];
  final melhor = candidatos.firstOrNull;
  if (melhor == null || melhor.nota < notaConfiavel) {
    duvidas.insert(0, 'Exercício não reconhecido: escolha no catálogo ou crie um');
  } else if (candidatos.length > 1 && candidatos[1].nota >= melhor.nota - 0.05 && melhor.nota < 1) {
    duvidas.insert(0, 'Confira o exercício: também parece ${candidatos[1].exercicio.nome}');
  }
  // Papel térmico fica perto de 0,7 mesmo com o texto certo.
  if (l.confianca != null && l.confianca! < (l.linhasNome.isEmpty ? 0.7 : 0.45)) duvidas.add('Texto pouco legível na foto');
  if (p.series == null) duvidas.add('Séries não encontradas: usei o padrão');
  if (p.alvo == null) duvidas.add('Repetições ou tempo não encontrados: usei o padrão');
  if (p.porColunas) duvidas.add('Valores lidos por colunas (séries, repetições, carga): confira');
  final e = melhor != null && melhor.nota >= notaConfiavel ? melhor.exercicio : null;
  if (e != null && p.unidade != null) {
    final esperada = switch (e.tipoMedida) {
      TipoMedida.repeticoes => UnidadeLida.repeticoes,
      TipoMedida.tempo => UnidadeLida.segundos,
      TipoMedida.distancia => UnidadeLida.metros,
    };
    if (p.unidade != esperada) {
      duvidas.add('A ficha mede diferente do exercício (${e.tipoMedida.unidade}): confira o alvo');
    }
  }
  return LinhaLida(
    original: l.original.join('\n'),
    nome: l.nome,
    linhasNome: l.linhasNome,
    series: p.series,
    alvo: p.alvo,
    faixaMin: p.faixaMin,
    faixaMax: p.faixaMax,
    descansoS: p.descansoS,
    cargaKg: p.cargaKg,
    unidade: p.unidade,
    cadaLado: p.cadaLado,
    grupo: grupo,
    candidatos: candidatos,
    duvidas: duvidas,
  );
}

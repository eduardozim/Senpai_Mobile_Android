part of 'leitor_ficha.dart';

/// Leitura de ficha em tabela pela posição do texto na foto (D-046).
///
/// O cabeçalho ("Exercício | Série | Repet. | Interv.") diz onde fica cada
/// coluna, em qualquer ordem. Uma linha com números começa um exercício; as
/// linhas sem números completam o nome do exercício mais próximo.

enum _Coluna { nome, series, reps, carga, descanso, outra }

const _titulosColuna = {
  _Coluna.nome: ['exercicio', 'exercicios', 'movimento', 'aparelho'],
  _Coluna.series: ['serie', 'series', 'sets', 'ser'],
  _Coluna.reps: ['repeticao', 'repeticoes', 'repet', 'reps', 'rep'],
  _Coluna.carga: ['carga', 'cargas', 'peso', 'kg'],
  _Coluna.descanso: ['intervalo', 'interv', 'int', 'descanso', 'desc', 'pausa', 'rest', 'recuperacao'],
  _Coluna.outra: ['posicao', 'obs', 'observacao', 'observacoes', 'metodo', 'tempo', 'cadencia', 'ajuste', 'grupo'],
};

/// Títulos de seção que não são exercícios.
const _secoes = {
  'peito', 'costas', 'pernas', 'perna', 'ombro', 'ombros', 'biceps', 'triceps', 'gluteos', 'abdomen', 'core', //
  'aquecimento', 'alongamento', 'superiores', 'inferiores', 'membros superiores', 'membros inferiores',
};

_Coluna? _colunaDe(String palavra) {
  final p = normalizarTexto(palavra).replaceAll(' ', '');
  if (p.isEmpty) return null;
  for (final c in _titulosColuna.entries) {
    if (c.value.contains(p)) return c.key;
  }
  if (p.length < 5) return null;
  for (final c in _titulosColuna.entries) {
    if (c.value.any((t) => t.length >= 5 && semelhancaPalavra(p, t) >= 0.65)) return c.key;
  }
  return null;
}

class _Cabecalho {
  /// Colunas da esquerda para a direita.
  final List<({_Coluna coluna, double esquerda, double direita})> colunas;
  const _Cabecalho(this.colunas);

  static _Cabecalho? de(List<TrechoTexto> palavras) {
    if (palavras.any((p) => p.texto.contains(RegExp(r'\d')))) return null;
    final achadas = <({_Coluna coluna, double esquerda, double direita})>[];
    for (final p in palavras) {
      final c = _colunaDe(p.texto);
      if (c == null || achadas.any((a) => a.coluna == c)) continue;
      achadas.add((coluna: c, esquerda: p.esquerda, direita: p.direita));
    }
    final tipos = {for (final a in achadas) a.coluna};
    final numericas = tipos.intersection({_Coluna.series, _Coluna.reps, _Coluna.carga, _Coluna.descanso});
    if (numericas.length < 2 || !(tipos.contains(_Coluna.series) || tipos.contains(_Coluna.reps))) return null;
    // "Exercício (obs)": a observação junto do nome não é uma coluna.
    final nome = achadas.where((a) => a.coluna == _Coluna.nome).firstOrNull;
    if (nome != null) {
      achadas.removeWhere(
        (a) => a.coluna == _Coluna.outra && a.esquerda > nome.direita && a.esquerda - nome.direita < nome.direita - nome.esquerda,
      );
    }
    return _Cabecalho(achadas..sort((a, b) => a.esquerda.compareTo(b.esquerda)));
  }

  /// Coluna de uma palavra pela posição. O nome ocupa todo o espaço até a
  /// coluna seguinte; as outras ficam com a mais próxima.
  _Coluna colunaEm(TrechoTexto p) {
    final centro = (p.esquerda + p.direita) / 2;
    final i = colunas.indexWhere((c) => c.coluna == _Coluna.nome);
    // Sem o título do nome, ele é o que vem antes da primeira coluna.
    final inicio = i > 0 ? (colunas[i - 1].direita + colunas[i].esquerda) / 2 : double.negativeInfinity;
    final depois = i < 0 ? colunas.first : (i + 1 < colunas.length ? colunas[i + 1] : null);
    final fim = depois == null ? double.infinity : depois.esquerda - p.altura / 4;
    if (centro >= inicio && centro < fim) return _Coluna.nome;
    var melhor = _Coluna.outra;
    var distancia = double.infinity;
    for (final c in colunas) {
      if (c.coluna == _Coluna.nome) continue;
      final d = ((c.esquerda + c.direita) / 2 - centro).abs();
      if (d < distancia) (melhor, distancia) = (c.coluna, d);
    }
    return melhor;
  }
}

class _LinhaTabela {
  final double centro, altura;
  final double? confianca;
  String nome;
  final Map<_Coluna, String> celulas;

  /// "Bi-set"/"Tri-set" escrito antes ou no nome do exercício.
  int? tamanhoGrupo;
  _LinhaTabela(this.centro, this.altura, this.confianca, this.nome, this.celulas);

  /// Basta um valor: numa dobra do papel, o OCR pode perder os outros.
  bool get temValores => [
        for (final c in [_Coluna.series, _Coluna.reps, _Coluna.carga, _Coluna.descanso]) ?celulas[c],
      ].any((c) => c.contains(RegExp(r'\d|^\s*(?:sem|falha|m[aá]x)', caseSensitive: false)));

  String get original => [
        nome,
        for (final c in [_Coluna.series, _Coluna.reps, _Coluna.carga, _Coluna.descanso]) ?celulas[c],
      ].where((t) => t.isNotEmpty).join(' · ');
}

/// "312-15" lido de uma vez por cima de duas colunas: separa a série.
List<TrechoTexto> _separarColunas(TrechoTexto p, _Cabecalho cab) {
  double? centroDe(_Coluna c) {
    final achada = cab.colunas.where((x) => x.coluna == c).firstOrNull;
    return achada == null ? null : (achada.esquerda + achada.direita) / 2;
  }

  final s = centroDe(_Coluna.series), r = centroDe(_Coluna.reps);
  final m = RegExp(r'^(\d)(\d{1,2}[-–:]?\d*[-–]?\d*T?)$').firstMatch(p.texto);
  if (m == null || s == null || r == null || s >= r) return [p];
  final folga = p.altura / 2;
  if (p.esquerda > s + folga || p.direita < r - folga) return [p];
  TrechoTexto parte(String t, double esquerda, double direita) => TrechoTexto(
    t,
    esquerda: esquerda,
    direitaMedida: direita,
    topo: p.topo,
    base: p.base,
    confianca: p.confianca,
  );
  return [parte(m[1]!, p.esquerda, s + folga), parte(m[2]!, r - folga, p.direita)];
}

/// Troca letras que o OCR confunde com números dentro de um número.
String _consertarDigitos(String s) => s
    .replaceAll(RegExp(r'(?<=\d)[oO]|[oO](?=\d)'), '0')
    .replaceAll(RegExp(r'(?<=\d)[lI|]|[lI|](?=\d)'), '1')
    .replaceAll(RegExp('[‘’´`]'), "'")
    .replaceAll(RegExp('[“”]'), '"');

/// Troca o zero por "O" dentro de uma palavra ("AFUND0").
String _consertarLetras(String s) =>
    s.replaceAll(RegExp(r'(?<=\d)\*'), '°').replaceAll(RegExp('(?<=[A-Za-zÀ-ÿ]{2})0(?![0-9])|(?<![0-9])0(?=[A-Za-zÀ-ÿ]{2})'), 'O');

/// Nome sem ser todo em maiúsculas.
/// O OCR mistura umas minúsculas ("ROTAÇÃo") e troca o til ("DINÄMICO").
String _caixa(String s) {
  final t = s
      .replaceAll(RegExp('(?<=[çÇ])[āäáàĀÄÁÀ](?=[oO])'), 'Ã')
      .replaceAll(RegExp('[āä]'), 'â')
      .replaceAll(RegExp('[ĀÄ]'), 'Â');
  final letras = t.replaceAll(RegExp('[^$_letra]'), '');
  final maiusculas = letras.split('').where((c) => c != c.toLowerCase()).length;
  if (letras.length < 3 || maiusculas < letras.length * 0.6) return t;
  return t[0].toUpperCase() + t.substring(1).toLowerCase();
}

/// Junta as linhas do nome, refazendo a palavra cortada ("LATE-" + "RAL").
String juntarLinhasNome(Iterable<String> linhas) {
  final b = StringBuffer();
  for (final l in linhas.map((l) => l.trim()).where((l) => l.isNotEmpty)) {
    final antes = b.toString();
    if (antes.isEmpty) {
      b.write(l);
    } else if (RegExp('[$_letra]-\$').hasMatch(antes)) {
      b
        ..clear()
        ..write(antes.substring(0, antes.length - 1))
        ..write(l);
    } else {
      b.write(' $l');
    }
  }
  return b.toString();
}

void _lerCelulaReps(_Partes p, String bruto) {
  // "1:2-15": sujeira do papel lida como dois pontos.
  final t = _consertarDigitos(bruto).replaceAll(RegExp(r'(?<=\d)\s?:\s?(?=\d)'), '');
  final varias = RegExp(r'\d+(?:\s*/\s*\d+)+').firstMatch(t);
  if (varias != null) {
    final n = [for (final m in RegExp(r'\d+').allMatches(varias[0]!)) int.parse(m[0]!)];
    p.alvo = n.first;
    if (n.length == 2 && n[0] == n[1]) {
      p.cadaLado = true;
    } else {
      p.duvidas.add('Repetições diferentes por série (${varias[0]}): usei a primeira');
    }
    return;
  }
  final m = RegExp(
    r'(\d{1,4})\s*(?:(?:-|–|—|a|à|até|ate)\s*(\d{1,4}))?\s*(repetições|reps?|segundos|seg|s\b|"|minutos|min|metros|m\b)?',
    caseSensitive: false,
  ).firstMatch(t);
  if (m == null) {
    if (RegExp(r'falha|m[aá]x', caseSensitive: false).hasMatch(t)) {
      p.duvidas.add('A ficha pede até a falha ou o máximo: informe as repetições');
    }
    return;
  }
  p.unidade = _unidade(m[3]);
  final a = int.parse(m[1]!);
  p.alvo = p.unidade == UnidadeLida.segundos ? _alvoEmSegundos(a, m[3]) : a;
  final b = m[2] == null ? null : int.parse(m[2]!);
  if (b != null && b > a) {
    p.faixaMin = a;
    p.faixaMax = b;
  }
  if (_reTransversal.hasMatch(t) || _reCadaLado.hasMatch(t)) p.cadaLado = true;
}

/// Descanso de uma célula; `duvida` quando o apóstrofo parece ter sumido.
///
/// [comMinutos]: a coluna usa minutos e segundos, então um "120" sem aspas
/// também é 1'20".
({int segundos, bool duvida})? _lerDescansoFoto(String bruto, {bool comMinutos = false}) {
  final t = _consertarDigitos(bruto).replaceAll("''", '"').trim();
  if (RegExp(r'^(sem|n[aã]o|zero|-+|–|—|s/)', caseSensitive: false).hasMatch(t)) return (segundos: 0, duvida: false);
  // 1'20", e também 1"20" e 1 20", quando o OCR troca ou perde o apóstrofo.
  final ms = RegExp(r'''^(\d{1,2})\s*(?:['"]+\s*|\s)(\d{2})\b''').firstMatch(t);
  if (ms != null) return (segundos: int.parse(ms[1]!) * 60 + int.parse(ms[2]!), duvida: false);
  // 120" quase sempre é 1'20": quem quer 2 minutos escreve 2'.
  final colado = RegExp(comMinutos ? r'^(\d)([0-5]\d)\s*"?$' : r'^(\d)([0-5]\d)\s*"').firstMatch(t);
  if (colado != null) return (segundos: int.parse(colado[1]!) * 60 + int.parse(colado[2]!), duvida: true);
  return RegExp(r'\d').hasMatch(t) ? (segundos: _segundos(t), duvida: false) : null;
}

_Partes _partesDaLinha(_LinhaTabela l, _Cabecalho cab, {required bool avisarDescanso, required bool comMinutos}) {
  final p = _Partes(l.nome);
  final series = _consertarDigitos(l.celulas[_Coluna.series] ?? '');
  final reps = l.celulas[_Coluna.reps] ?? '';
  final junto = _reSeriesX.firstMatch('$series ${_consertarDigitos(reps)}');
  if (junto != null) {
    // Coluna única "Séries x Reps" com "3x12".
    final a = _analisar(junto[0]!, aceitaColunas: false);
    p
      ..series = a.series
      ..alvo = a.alvo
      ..faixaMin = a.faixaMin
      ..faixaMax = a.faixaMax
      ..unidade = a.unidade
      ..cadaLado = _reTransversal.hasMatch(reps) || _reCadaLado.hasMatch(reps);
  } else {
    p.series = int.tryParse(RegExp(r'\d+').firstMatch(series)?[0] ?? '');
    _lerCelulaReps(p, reps);
  }
  final carga = RegExp(r'\d{1,4}(?:[.,]\d{1,2})?').firstMatch(_consertarDigitos(l.celulas[_Coluna.carga] ?? ''));
  if (carga != null) p.cargaKg = lerNumero(carga[0]!);
  if (cab.colunas.any((c) => c.coluna == _Coluna.descanso)) {
    final texto = l.celulas[_Coluna.descanso] ?? '';
    final d = _lerDescansoFoto(texto, comMinutos: comMinutos);
    p.descansoS = d?.segundos;
    if (d == null) {
      p.duvidas.add('Descanso não encontrado: usei o padrão');
    } else if (d.duvida && avisarDescanso) {
      p.duvidas.add('Descanso lido como $texto: entendi ${d.segundos ~/ 60} min ${d.segundos % 60} s, aqui e nos iguais');
    }
  }
  if (_reCadaLado.hasMatch(l.nome)) p.cadaLado = true;
  _conferirLimites(p);
  return p;
}

/// Lê a tabela da foto; null se não houver um cabeçalho reconhecido.
LeituraFicha? _lerTabela(List<TrechoTexto> trechos, List<Exercicio> ativos) {
  final linhas = [
    for (final l in _agrupar(trechos))
      (
        palavras: [for (final t in l) ...t.palavras.isEmpty ? [t] : t.palavras]
          ..sort((a, b) => a.esquerda.compareTo(b.esquerda)),
        confianca: l.map((t) => t.confianca).whereType<double>().fold<double?>(null, _menor),
      ),
  ];
  _Cabecalho? cab;
  String? titulo;
  final ignoradas = <String>[];
  final lidos = <(_Lido, int?)>[];
  var variasFichas = false;
  var proximoGrupo = 1;
  var depoisDoCabecalho = false;
  final corpo = <_LinhaTabela>[];
  int? marcador;

  void fecharTabela() {
    final c = cab;
    if (c == null || corpo.isEmpty) return corpo.clear();
    final grupos = _juntarLinhas(corpo, ignoradas);
    // Se outra linha mostra o 1'20" inteiro, não há dúvida; senão, um aviso
    // basta para todas.
    var avisarDescanso = !grupos.any((g) {
      final t = g.valores.celulas[_Coluna.descanso];
      return t != null && RegExp(r"^\d\s*'\s*\d\d").hasMatch(_consertarDigitos(t));
    });
    final comMinutos = grupos.any((g) {
      final t = _consertarDigitos(g.valores.celulas[_Coluna.descanso] ?? '').trim();
      return RegExp(r'''^\d\s*(?:'\s*\d\d|[0-5]\d\s*")''').hasMatch(t);
    });
    var restantes = 0, grupoAtual = 0;
    String? letraAnterior;
    var grupoDaLetra = 0;
    for (final g in grupos) {
      int? grupo;
      var nome = juntarLinhasNome(g.nome.map(_consertarLetras));
      final rotulo = _reRotuloGrupo.firstMatch(nome);
      if (rotulo != null) {
        final letra = rotulo[1]!.toUpperCase();
        if (letra != letraAnterior) grupoDaLetra = proximoGrupo++;
        letraAnterior = letra;
        grupo = grupoDaLetra;
        nome = nome.substring(rotulo.end);
      } else {
        letraAnterior = null;
      }
      if (g.valores.tamanhoGrupo != null) {
        restantes = g.valores.tamanhoGrupo!;
        grupoAtual = proximoGrupo++;
      }
      if (restantes > 0) {
        restantes--;
        grupo ??= grupoAtual;
      }
      nome = _caixa(_limparNome(nome));
      if (!_temLetras(nome)) {
        ignoradas.add(g.valores.original);
        continue;
      }
      final partes = _partesDaLinha(g.valores, c, avisarDescanso: avisarDescanso, comMinutos: comMinutos);
      if (partes.duvidas.any((d) => d.startsWith('Descanso lido'))) avisarDescanso = false;
      final original = [
        g.nome.join('\n'),
        [
          for (final x in [_Coluna.series, _Coluna.reps, _Coluna.carga, _Coluna.descanso]) ?g.valores.celulas[x],
        ].join('  '),
      ];
      lidos.add((_Lido(original, nome, partes, g.valores.confianca, null, linhasNome: g.nome), grupo));
    }
    corpo.clear();
  }

  for (final l in linhas) {
    final texto = l.palavras.map((p) => p.texto).join(' ').trim();
    if (texto.isEmpty) continue;
    final novo = _Cabecalho.de(l.palavras);
    if (novo != null) {
      fecharTabela();
      cab = novo;
      depoisDoCabecalho = true;
      ignoradas.add(texto);
      continue;
    }
    if (depoisDoCabecalho) {
      // Segunda linha do cabeçalho ("Carga / Tempo   Posição").
      final palavras = normalizarTexto(texto).split(' ').where((p) => p.isNotEmpty);
      if (palavras.isNotEmpty && palavras.every((p) => _colunaDe(p) != null)) {
        ignoradas.add(texto);
        continue;
      }
      depoisDoCabecalho = false;
    }
    if (_reTitulo.hasMatch(_consertarLetras(texto))) {
      if (lidos.isNotEmpty || corpo.isNotEmpty) {
        variasFichas = true;
        ignoradas.add(texto);
      } else if (titulo == null) {
        titulo = texto;
      } else {
        ignoradas.add(texto);
      }
      continue;
    }
    if (cab == null || _reMetadado.hasMatch(texto) || _reData.hasMatch(texto)) {
      // Rodapé ("Anotações do treino:"): a tabela acabou.
      if (cab != null && corpo.isNotEmpty) {
        fecharTabela();
        cab = null;
      }
      ignoradas.add(texto);
      continue;
    }
    final celulas = <_Coluna, List<TrechoTexto>>{};
    for (final p in l.palavras.expand((p) => _separarColunas(p, cab!))) {
      (celulas[cab.colunaEm(p)] ??= []).add(p);
    }
    final linha = _LinhaTabela(
      l.palavras.map((p) => p.centro).reduce((a, b) => a + b) / l.palavras.length,
      l.palavras.map((p) => p.altura).reduce((a, b) => a > b ? a : b),
      l.confianca,
      (celulas.remove(_Coluna.nome) ?? const []).map((p) => p.texto).join(' '),
      {for (final c in celulas.entries) c.key: c.value.map((p) => p.texto).join(' ')},
    );
    final g = _reGrupo.firstMatch(linha.nome);
    if (g != null) {
      marcador = g[1]?.toLowerCase() == 'tri' ? 3 : 2;
      linha.nome = linha.nome.replaceRange(g.start, g.end, ' ').replaceAll(RegExp(r'^[\s:\-–()]+|[\s:\-–()]+$'), '');
      if (!linha.temValores && !_temLetras(linha.nome)) continue;
    }
    if (!linha.temValores && _secoes.contains(normalizarTexto(linha.nome))) {
      ignoradas.add(texto);
      continue;
    }
    if (linha.temValores && marcador != null) {
      linha.tamanhoGrupo = marcador;
      marcador = null;
    }
    corpo.add(linha);
  }
  fecharTabela();
  if (lidos.isEmpty) return null;

  final tamanhos = <int, int>{};
  for (final (_, g) in lidos) {
    if (g != null) tamanhos[g] = (tamanhos[g] ?? 0) + 1;
  }
  final renumerar = <int, int>{};
  return LeituraFicha(
    titulo: titulo == null ? null : _limparTitulo(titulo),
    itens: [
      for (final (l, g) in lidos)
        _linhaLida(l, g != null && tamanhos[g]! >= 2 ? (renumerar[g] ??= renumerar.length + 1) : null, ativos),
    ],
    ignoradas: ignoradas,
    variasFichas: variasFichas,
  );
}

/// "TREIN0: FORTALECIMENTO 4" vira "Fortalecimento 4"; "TREINO A" fica.
String _limparTitulo(String bruto) {
  final t = _consertarLetras(bruto).replaceAll(RegExp(r'\s+'), ' ').trim();
  final m = RegExp(r'^(?:treino|ficha)\s*:\s*(.+)$', caseSensitive: false).firstMatch(t);
  return m != null && RegExp('[$_letra]{3,}').hasMatch(m[1]!) ? _caixa(m[1]!) : t;
}

/// Decide a qual exercício pertence cada linha sem números: o corte entre
/// dois exercícios fica no maior espaço vertical entre eles. Sem diferença
/// de espaço, o nome continua o exercício de cima.
List<({_LinhaTabela valores, List<String> nome})> _juntarLinhas(List<_LinhaTabela> corpo, List<String> ignoradas) {
  final comValores = [
    for (var i = 0; i < corpo.length; i++)
      if (corpo[i].temValores) i,
  ];
  if (comValores.isEmpty) {
    ignoradas.addAll(corpo.map((l) => l.original));
    return const [];
  }
  final antes = {for (final i in comValores) i: <String>[]}, depois = {for (final i in comValores) i: <String>[]};
  antes[comValores.first]!.addAll([for (var i = 0; i < comValores.first; i++) corpo[i].nome]);
  for (var k = 0; k + 1 < comValores.length; k++) {
    final a = comValores[k], b = comValores[k + 1];
    final n = b - a - 1;
    if (n == 0) continue;
    final espacos = [for (var i = a; i < b; i++) corpo[i + 1].centro - corpo[i].centro];
    final maior = espacos.reduce((x, y) => x > y ? x : y), menor = espacos.reduce((x, y) => x < y ? x : y);
    var corte = maior >= menor * 1.25 ? espacos.indexOf(maior) : n;
    // O exercício de baixo não pode ficar sem nome.
    if (corte == n && !_temLetras(corpo[b].nome)) corte = n - 1;
    // Palavra cortada no fim da linha: a próxima linha é do mesmo nome.
    while (corte < n && corpo[a + corte].nome.trimRight().endsWith('-')) {
      corte++;
    }
    for (var i = 1; i <= n; i++) {
      (i <= corte ? depois[a]! : antes[b]!).add(corpo[a + i].nome);
    }
  }
  final ultimo = comValores.last;
  var i = ultimo + 1;
  for (; i < corpo.length; i++) {
    final cortada = corpo[i - 1].nome.trimRight().endsWith('-');
    if (!cortada && corpo[i].centro - corpo[i - 1].centro > corpo[i].altura * 2) break;
    depois[ultimo]!.add(corpo[i].nome);
  }
  ignoradas.addAll([for (; i < corpo.length; i++) corpo[i].original]);
  return [
    for (final v in comValores)
      (
        valores: corpo[v],
        nome: [...antes[v]!, corpo[v].nome, ...depois[v]!].map((n) => n.trim()).where((n) => n.isNotEmpty).toList(),
      ),
  ];
}

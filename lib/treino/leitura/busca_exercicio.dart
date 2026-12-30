import '../modelos/exercicio.dart';

/// Busca de exercício por nome aproximado, usada na busca do catálogo e na
/// leitura de ficha impressa (R8). Aguenta acentos, maiúsculas, palavras
/// fora de ordem, abreviações ("desenv.") e erros de OCR ("agachamenlo").

const _acentos = 'áàâãäāăéèêëēíìîïīóòôõöōúùûüūçñ';
const _semAcento = 'aaaaaaaeeeeeiiiiioooooouuuuucn';

/// Palavras que não ajudam a distinguir exercícios.
const _vazias = {'de', 'da', 'do', 'das', 'dos', 'com', 'na', 'no', 'nas', 'nos', 'em', 'e', 'a', 'o', 'para', 'c'};

/// Minúsculas, sem acentos, só letras e números separados por um espaço.
String normalizarTexto(String s) {
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = _acentos.indexOf(ch);
    final c = i >= 0 ? _semAcento[i] : ch;
    b.write(RegExp(r'[a-z0-9]').hasMatch(c) ? c : ' ');
  }
  return b.toString().trim().replaceAll(RegExp(r' +'), ' ');
}

List<String> _palavras(String s) =>
    normalizarTexto(s).split(' ').where((p) => p.isNotEmpty && !_vazias.contains(p)).toList();

int _distancia(String a, String b) {
  if (a == b) return 0;
  var anterior = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final atual = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final custo = a[i - 1] == b[j - 1] ? 0 : 1;
      final m = anterior[j] + 1 < atual[j - 1] + 1 ? anterior[j] + 1 : atual[j - 1] + 1;
      atual[j] = m < anterior[j - 1] + custo ? m : anterior[j - 1] + custo;
    }
    anterior = atual;
  }
  return anterior[b.length];
}

/// Semelhança de duas palavras normalizadas, de 0 a 1.
double semelhancaPalavra(String a, String b) {
  if (a == b) return 1;
  final maior = a.length > b.length ? a.length : b.length;
  var nota = 1 - _distancia(a, b) / maior;
  // Abreviação: "desenv" de "desenvolvimento", "unilat" de "unilateral".
  final menor = a.length < b.length ? a : b;
  if (menor.length >= 4 && (a.startsWith(b) || b.startsWith(a)) && nota < 0.9) nota = 0.9;
  return nota;
}

double _cobertura(List<String> de, List<String> em) {
  var soma = 0.0;
  for (final p in de) {
    var melhor = 0.0;
    for (final q in em) {
      final s = semelhancaPalavra(p, q);
      if (s > melhor) melhor = s;
    }
    soma += melhor;
  }
  return soma / de.length;
}

/// Semelhança entre o texto lido e um nome, de 0 a 1.
double notaNome(String texto, String nome) {
  final a = _palavras(texto), b = _palavras(nome);
  if (a.isEmpty || b.isEmpty) return 0;
  if (a.join(' ') == b.join(' ')) return 1;
  // Conta mais o quanto do texto foi explicado, mas pune o nome com
  // palavras que não aparecem no texto ("Prancha" x "Prancha lateral").
  return 0.6 * _cobertura(a, b) + 0.4 * _cobertura(b, a);
}

class Candidato {
  final Exercicio exercicio;
  final double nota;

  /// Nome ou sinônimo que deu a nota.
  final String porNome;
  const Candidato(this.exercicio, this.nota, this.porNome);
}

/// Melhor nota do exercício entre o nome e os sinônimos.
Candidato avaliarExercicio(String texto, Exercicio e) {
  var melhor = Candidato(e, notaNome(texto, e.nome), e.nome);
  for (final s in e.sinonimos) {
    final n = notaNome(texto, s);
    if (n > melhor.nota) melhor = Candidato(e, n, s);
  }
  return melhor;
}

/// Exercícios mais parecidos com [texto], do melhor para o pior, com nota
/// pelo menos [minimo].
List<Candidato> buscarExercicios(String texto, Iterable<Exercicio> exercicios, {double minimo = 0.5, int maximo = 5}) {
  final lista = [for (final e in exercicios) avaliarExercicio(texto, e)].where((c) => c.nota >= minimo).toList()
    ..sort((a, b) {
      final c = b.nota.compareTo(a.nota);
      return c != 0 ? c : a.exercicio.nome.compareTo(b.exercicio.nome);
    });
  return lista.take(maximo).toList();
}

/// Nota mínima para aceitar o exercício sem pedir revisão (D-026).
const notaConfiavel = 0.8;

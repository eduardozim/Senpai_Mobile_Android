import '../modelos/comum.dart';
import '../modelos/enums.dart';
import '../modelos/exercicio.dart';
import 'busca_exercicio.dart';
import 'leitor_ficha.dart';

/// Cadastro simples de um exercício lido da ficha (D-046): o app sugere um
/// nome curto e a categoria; o kendoca só confirma.

/// Palavras que dão nome a um exercício, com a categoria mais provável.
const _principais = {
  'agachamento': CategoriaExercicio.membrosInferiores,
  'afundo': CategoriaExercicio.membrosInferiores,
  'passada': CategoriaExercicio.membrosInferiores,
  'avanco': CategoriaExercicio.membrosInferiores,
  'leg': CategoriaExercicio.membrosInferiores,
  'stiff': CategoriaExercicio.membrosInferiores,
  'terra': CategoriaExercicio.membrosInferiores,
  'extensora': CategoriaExercicio.membrosInferiores,
  'flexora': CategoriaExercicio.membrosInferiores,
  'abdutora': CategoriaExercicio.membrosInferiores,
  'adutora': CategoriaExercicio.membrosInferiores,
  'panturrilha': CategoriaExercicio.membrosInferiores,
  'gluteo': CategoriaExercicio.membrosInferiores,
  'supino': CategoriaExercicio.ombro,
  'desenvolvimento': CategoriaExercicio.ombro,
  'remada': CategoriaExercicio.ombro,
  'puxada': CategoriaExercicio.ombro,
  'puxador': CategoriaExercicio.ombro,
  'crucifixo': CategoriaExercicio.ombro,
  'elevacao': CategoriaExercicio.ombro,
  'triceps': CategoriaExercicio.ombro,
  'flexao': CategoriaExercicio.ombro,
  'rosca': CategoriaExercicio.antebracoPunho,
  'punho': CategoriaExercicio.antebracoPunho,
  'prancha': CategoriaExercicio.core,
  'abdominal': CategoriaExercicio.core,
  'salto': CategoriaExercicio.pliometria,
  'corrida': CategoriaExercicio.condicionamento,
  'bicicleta': CategoriaExercicio.condicionamento,
  'mobilidade': CategoriaExercicio.mobilidadePrevencao,
  'alongamento': CategoriaExercicio.mobilidadePrevencao,
  'rotacao': CategoriaExercicio.mobilidadePrevencao,
};

/// Nome curto para um nome comprido lido da ficha. Exercícios combinados
/// viram "Agachamento + afundo com desenvolvimento"; os demais são cortados
/// numa palavra inteira.
String nomeCurto(String lido, {int maximo = 40}) {
  final texto = lido.replaceAll(RegExp(r'\bc/\s*', caseSensitive: false), 'com ').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (texto.length <= maximo) return texto;
  final palavras = texto.split(' ');
  final b = StringBuffer();
  var partes = 0;
  var com = false;
  for (final p in palavras) {
    final n = normalizarTexto(p);
    if (n == 'com') com = true;
    if (!_principais.containsKey(n)) continue;
    if (partes > 0) b.write(com ? ' com ' : ' + ');
    b.write(p.toLowerCase());
    partes++;
    com = false;
  }
  final junto = b.toString();
  if (partes >= 2 && junto.length <= LimitesTreino.nomeMax) return junto[0].toUpperCase() + junto.substring(1);
  var corte = palavras.first;
  for (final p in palavras.skip(1)) {
    if (corte.length + 1 + p.length > maximo) break;
    corte = '$corte $p';
  }
  return corte.length > LimitesTreino.nomeMax ? corte.substring(0, LimitesTreino.nomeMax) : corte;
}

/// Exercício pronto para confirmar: nome curto, o texto da ficha como outro
/// nome (a próxima leitura já reconhece) e a categoria mais provável.
Exercicio exercicioDaLinha(LinhaLida l) {
  final lido = juntarLinhasNome(l.linhasNome.isEmpty ? [l.nome] : l.linhasNome);
  final curto = nomeCurto(l.linhasNome.isEmpty || lido.length <= 40 ? l.nome : lido);
  final conhecida = normalizarTexto(l.nome).split(' ').map((p) => _principais[p]).whereType<CategoriaExercicio>().firstOrNull;
  final parecido = l.candidatos.firstOrNull?.exercicio;
  return Exercicio(
    id: novoId(),
    nome: curto,
    categoria: conhecida ?? parecido?.categoria ?? CategoriaExercicio.membrosInferiores,
    tipoMedida: switch (l.unidade) {
      UnidadeLida.segundos => TipoMedida.tempo,
      UnidadeLida.metros => TipoMedida.distancia,
      _ => TipoMedida.repeticoes,
    },
    unilateral: l.cadaLado,
    sinonimos: [
      if (normalizarTexto(l.nome) != normalizarTexto(curto) && l.nome.length <= LimitesTreino.nomeMax) l.nome,
    ],
  );
}

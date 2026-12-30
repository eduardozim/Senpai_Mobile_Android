import '../leitura/busca_exercicio.dart';
import '../modelos/enums.dart';
import '../modelos/exercicio.dart';

/// Carga leve para começar quando a ficha não traz o peso (D-046).
///
/// O foco do Kendo é a velocidade: começa baixo e sobe com a execução rápida.
/// Os valores são só um ponto de partida, a rever por um profissional; o
/// kendoca sempre pode mudar. Null = sem carga ou sem uma base segura.
double? cargaInicialSugerida(Exercicio e, {String textoLido = ''}) {
  if (e.tipoMedida != TipoMedida.repeticoes) return null;
  final forca = switch (e.categoria) {
    CategoriaExercicio.membrosInferiores || CategoriaExercicio.ombro || CategoriaExercicio.antebracoPunho => true,
    _ => false,
  };
  if (!forca) return null;
  final nome = normalizarTexto('${e.nome} $textoLido'), equipamento = normalizarTexto(e.equipamento);
  bool tem(String texto, List<String> termos) => termos.any((t) => RegExp('\\b$t').hasMatch(texto));

  // A barra articulada tem peso diferente em cada academia: sem palpite.
  if (tem('$nome $equipamento', ['articulad', 'barra art\\b'])) return null;
  if (tem(nome, ['leg press'])) return 20;
  // Alavanca longa ou músculo pequeno.
  if (tem(nome, ['elevacao lateral', 'elevacao frontal', 'crucifixo', 'punho'])) return 2;
  if (tem(nome, ['halter'])) return 4;
  final inferior = e.categoria == CategoriaExercicio.membrosInferiores;
  if (tem(nome, ['barra fixa', 'flexao de braco'])) return null;
  if (tem(nome, ['barra'])) return inferior ? 20 : 10;
  if (equipamento.startsWith('peso corporal') || equipamento.isEmpty) return null;
  if (tem(equipamento, ['maquina', 'polia'])) return 10;
  if (tem(equipamento, ['halter', 'kettlebell'])) return 4;
  if (tem(equipamento, ['barra'])) return inferior ? 20 : 10;
  return null;
}

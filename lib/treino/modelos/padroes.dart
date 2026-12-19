import 'enums.dart';

/// Valores iniciais de um item novo, conforme o objetivo e o tipo de medida.
/// O kendoca pode ajustar tudo; são só um ponto de partida (PLANO.md, R3).
class PadraoItem {
  final int series;
  final int alvo;
  final int? faixaMin;
  final int? faixaMax;
  final int descansoS;

  const PadraoItem({
    required this.series,
    required this.alvo,
    this.faixaMin,
    this.faixaMax,
    required this.descansoS,
  });

  static PadraoItem para(ObjetivoItem objetivo, TipoMedida medida) {
    final base = switch (objetivo) {
      ObjetivoItem.forca => const PadraoItem(series: 3, alvo: 8, faixaMin: 8, faixaMax: 12, descansoS: 90),
      ObjetivoItem.velocidade => const PadraoItem(series: 4, alvo: 5, faixaMin: 3, faixaMax: 6, descansoS: 150),
      ObjetivoItem.resistencia => const PadraoItem(series: 3, alvo: 15, faixaMin: 12, faixaMax: 20, descansoS: 45),
      ObjetivoItem.prevencao => const PadraoItem(series: 3, alvo: 12, descansoS: 60),
    };
    // A faixa de repetições só vale para exercícios medidos em repetições.
    return switch (medida) {
      TipoMedida.repeticoes => base,
      TipoMedida.tempo => PadraoItem(
          series: base.series,
          alvo: objetivo == ObjetivoItem.velocidade ? 15 : 30,
          descansoS: base.descansoS,
        ),
      TipoMedida.distancia => PadraoItem(
          series: base.series,
          alvo: objetivo == ObjetivoItem.velocidade ? 20 : 30,
          descansoS: base.descansoS,
        ),
    };
  }
}

/// Objetivo sugerido quando o exercício é adicionado a uma ficha.
ObjetivoItem objetivoSugerido(CategoriaExercicio categoria) => switch (categoria) {
      CategoriaExercicio.pliometria => ObjetivoItem.velocidade,
      CategoriaExercicio.condicionamento => ObjetivoItem.resistencia,
      CategoriaExercicio.core => ObjetivoItem.resistencia,
      CategoriaExercicio.mobilidadePrevencao => ObjetivoItem.prevencao,
      CategoriaExercicio.antebracoPunho => ObjetivoItem.resistencia,
      CategoriaExercicio.membrosInferiores || CategoriaExercicio.ombro => ObjetivoItem.forca,
    };

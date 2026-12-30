/// Tipos fixos do módulo Preparação Física.
///
/// São gravados no banco e no JSON pelo `name`: renomear um valor quebra dados
/// salvos, mas adicionar ou reordenar é seguro.
library;

enum CategoriaExercicio {
  membrosInferiores('Membros inferiores'),
  core('Core'),
  // O nome salvo continua `ombro`; reúne os exercícios de tronco superior.
  ombro('Tronco superior'),
  antebracoPunho('Antebraço e punho'),
  pliometria('Pliometria'),
  condicionamento('Condicionamento'),
  mobilidadePrevencao('Mobilidade e prevenção');

  final String rotulo;
  const CategoriaExercicio(this.rotulo);
}

/// Como o alvo de um exercício é medido.
enum TipoMedida {
  repeticoes('reps'),
  tempo('s'),
  distancia('m');

  /// Unidade exibida ao lado do alvo.
  final String unidade;
  const TipoMedida(this.unidade);
}

/// Objetivo de um item da ficha: decide a regra de progressão.
enum ObjetivoItem {
  forca('Força'),
  velocidade('Velocidade e potência'),
  resistencia('Resistência'),
  prevencao('Prevenção e mobilidade');

  final String rotulo;
  const ObjetivoItem(this.rotulo);
}

/// Necessidade do kendoca que um exercício ou ficha atende.
enum FocoKendo {
  ashisabaki('Ashisabaki'),
  velocidade('Velocidade do datotsu'),
  explosao('Explosão do fumikomi'),
  resistencia('Resistência de shiai'),
  punhoAntebraco('Punho e antebraço (tenouchi)'),
  prevencao('Prevenção de lesões'),
  core('Postura e core');

  final String rotulo;
  const FocoKendo(this.rotulo);
}

/// De onde veio a ficha. `foto` = lida de uma ficha impressa (R8).
enum OrigemFicha { manual, modelo, ia, foto }

enum StatusSessao {
  planejada('Planejada'),
  andamento('Em andamento'),
  concluida('Concluída'),
  parcial('Parcial'),
  pulada('Pulada');

  final String rotulo;
  const StatusSessao(this.rotulo);
}

/// Converte o `name` salvo de volta no enum; null se não existir.
T? enumPorNome<T extends Enum>(List<T> valores, Object? nome) =>
    nome is String ? valores.asNameMap()[nome] : null;

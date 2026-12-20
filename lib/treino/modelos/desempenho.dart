import 'comum.dart';
import 'enums.dart';

/// Testes de desempenho periódicos (PLANO.md, R5; D-024). Gravados pelo
/// `name`: renomear quebra dados salvos.
enum TipoTeste {
  saltoHorizontal(
    'Salto horizontal',
    'cm',
    true,
    'Explosão (fumikomi)',
    'Pés paralelos atrás de uma linha. Salte o mais longe possível para a frente com os dois pés e aterrisse '
        'equilibrado. Meça da linha até o calcanhar mais atrás. Faça 3 tentativas e anote a melhor.',
  ),
  saltoVertical(
    'Salto vertical',
    'cm',
    true,
    'Explosão',
    'De lado para a parede, marque o alcance com o braço estendido e os pés no chão. Salte sem dar passo e '
        'marque o ponto mais alto. Anote a diferença entre as marcas. Faça 3 tentativas e anote a melhor.',
  ),
  hexagono(
    'Hexágono',
    's',
    false,
    'Agilidade (ashisabaki)',
    'Marque no chão um hexágono de 60 cm de lado. No centro, de frente sempre para o mesmo lado, salte com os '
        'dois pés para fora e de volta para dentro em cada lado, no sentido horário. Cronometre 3 voltas '
        'completas. Faça 2 tentativas e anote a melhor.',
  ),
  suburi1min(
    'Suburi em 1 minuto',
    'reps',
    true,
    'Resistência e velocidade',
    'Shomen suburi completo com shinai ou suburito, sempre com o mesmo. Conte só os golpes corretos '
        '(furikaburi completo, parada no men, pés acompanhando) durante 1 minuto.',
  ),
  prancha(
    'Prancha',
    's',
    true,
    'Core',
    'Prancha nos antebraços, corpo alinhado da cabeça aos calcanhares. Cronometre até perder o alinhamento '
        '(quadril caindo ou subindo).',
  );

  final String rotulo;
  final String unidade;

  /// true se um valor maior é melhor (false no hexágono: tempo menor).
  final bool maiorMelhor;
  final String mede;
  final String instrucoes;

  const TipoTeste(this.rotulo, this.unidade, this.maiorMelhor, this.mede, this.instrucoes);

  /// Valor aceito (evita digitação absurda).
  double get maximo => switch (this) {
        TipoTeste.saltoHorizontal => 400,
        TipoTeste.saltoVertical => 150,
        TipoTeste.hexagono => 120,
        TipoTeste.suburi1min => 300,
        TipoTeste.prancha => 1800,
      };

  /// [a] é melhor que [b]?
  bool melhor(double a, double b) => maiorMelhor ? a > b : a < b;
}

/// Resultado de um teste num dia.
class TesteDesempenho {
  final String id;
  final TipoTeste tipo;
  final double valor;

  /// Só a data.
  final DateTime data;
  final String? observacao;

  const TesteDesempenho({
    required this.id,
    required this.tipo,
    required this.valor,
    required this.data,
    this.observacao,
  });

  String? validar() {
    if (id.isEmpty) return 'Id é obrigatório';
    if (valor.isNaN || valor <= 0 || valor > tipo.maximo) {
      return '${tipo.rotulo}: valor deve estar entre 0 e ${tipo.maximo.toStringAsFixed(0)} ${tipo.unidade}';
    }
    if ((observacao?.length ?? 0) > 200) return 'Observação deve ter no máximo 200 caracteres';
    return null;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tipo': tipo.name,
        'valor': valor,
        'data': dataParaJson(data),
        'observacao': observacao,
      };

  static TesteDesempenho? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final tipo = enumPorNome(TipoTeste.values, json['tipo']);
    final valor = doubleDeJson(json['valor']);
    final data = dataDeJson(json['data']);
    if (id is! String || id.isEmpty || tipo == null || valor == null || data == null) return null;
    return TesteDesempenho(
      id: id,
      tipo: tipo,
      valor: valor,
      data: data,
      observacao: json['observacao'] is String ? json['observacao'] as String : null,
    );
  }
}

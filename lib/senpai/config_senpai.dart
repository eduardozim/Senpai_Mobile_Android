/// Ambientes do Senpai-MS (os mesmos do ADR 0007 de lá). A diferença entre
/// eles fica só na configuração, nunca no código (D-030).
enum AmbienteSenpai {
  dev('Desenvolvimento'),
  test('Teste'),
  homologacao('Homologação'),
  prod('Produção');

  final String rotulo;
  const AmbienteSenpai(this.rotulo);

  /// Fora do desenvolvimento e do teste, só HTTPS.
  bool get exigeHttps => this == homologacao || this == prod;

  /// O endereço pode ser trocado no app (ex.: o IP do PC na rede local).
  bool get enderecoEditavel => this == dev || this == test;
}

/// Onde está o Senpai-MS. O app não sabe se é o PC, a AWS ou a Azure: só
/// conhece o endereço base da API.
class ConfigSenpai {
  final AmbienteSenpai ambiente;

  /// Endereço base (ex.: `https://api.senpai.exemplo`); a API fica em
  /// `/api/v1` abaixo dele. null = não configurado.
  final Uri? urlBase;

  const ConfigSenpai(this.ambiente, [this.urlBase]);

  /// Valores do build: `--dart-define=SENPAI_AMBIENTE=prod` e
  /// `--dart-define=SENPAI_URL=https://...`.
  factory ConfigSenpai.doBuild() {
    const nome = String.fromEnvironment('SENPAI_AMBIENTE', defaultValue: 'dev');
    const url = String.fromEnvironment('SENPAI_URL');
    final ambiente = AmbienteSenpai.values.where((a) => a.name == nome).firstOrNull ?? AmbienteSenpai.dev;
    return ConfigSenpai(ambiente, validarUrl(url, ambiente) == null ? Uri.parse(url) : null);
  }

  bool get configurado => urlBase != null;

  ConfigSenpai comUrl(Uri? url) => ConfigSenpai(ambiente, url);

  /// Mensagem do problema no endereço, ou null se ele serve.
  static String? validarUrl(String texto, AmbienteSenpai ambiente) {
    final t = texto.trim();
    if (t.isEmpty) return 'Informe o endereço do servidor';
    final uri = Uri.tryParse(t);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return 'Endereço inválido. Ex.: http://192.168.0.10:8080';
    if (uri.scheme != 'http' && uri.scheme != 'https') return 'Use http:// ou https://';
    if (ambiente.exigeHttps && uri.scheme != 'https') return 'Em ${ambiente.rotulo.toLowerCase()}, só https://';
    if (uri.hasQuery || uri.hasFragment) return 'O endereço não pode ter ? nem #';
    return null;
  }
}

/// Erros da API do Senpai-MS: corpo RFC 9457 com `codigo` estável (ADR 0010
/// de lá), traduzidos para mensagens ao kendoca.
enum TipoErroSenpai {
  naoConfigurado,
  semConexao,
  tempoEsgotado,
  naoAutenticado,
  semPermissao,
  naoEncontrado,
  conflito,
  entradaInvalida,
  limite,
  servidorOcupado,
  consentimentoAusente,
  cancelado,
  servidor,
  respostaInvalida,
}

class ErroSenpai implements Exception {
  final TipoErroSenpai tipo;
  final int? status;
  final String? codigo;
  final String? detalhe;

  /// `Retry-After` de um 503 ou 429.
  final Duration? repetirEm;

  /// Para o suporte (o Senpai-MS devolve `request_id`).
  final String? requestId;

  const ErroSenpai(this.tipo, {this.status, this.codigo, this.detalhe, this.repetirEm, this.requestId});

  /// Monta o erro de uma resposta com status >= 400.
  factory ErroSenpai.daResposta(int status, Map<String, String> cabecalhos, Object? corpo) {
    final problema = corpo is Map<String, dynamic> ? corpo : const <String, dynamic>{};
    final codigo = problema['codigo'] is String ? problema['codigo'] as String : null;
    final segundos = int.tryParse(cabecalhos['retry-after'] ?? '');
    return ErroSenpai(
      _tipo(status, codigo),
      status: status,
      codigo: codigo,
      detalhe: problema['detail'] is String ? problema['detail'] as String : null,
      repetirEm: segundos == null ? null : Duration(seconds: segundos),
      requestId: problema['request_id'] is String ? problema['request_id'] as String : null,
    );
  }

  static TipoErroSenpai _tipo(int status, String? codigo) {
    if (codigo == 'consentimento-ausente' || codigo == 'termo-desatualizado') {
      return TipoErroSenpai.consentimentoAusente;
    }
    return switch (status) {
      401 => TipoErroSenpai.naoAutenticado,
      403 => TipoErroSenpai.semPermissao,
      404 => TipoErroSenpai.naoEncontrado,
      409 || 412 || 428 => TipoErroSenpai.conflito,
      400 || 413 || 415 || 422 => TipoErroSenpai.entradaInvalida,
      429 => TipoErroSenpai.limite,
      503 => TipoErroSenpai.servidorOcupado,
      _ => TipoErroSenpai.servidor,
    };
  }

  static const _mensagens = {
    'credenciais-invalidas': 'E-mail ou senha incorretos.',
    'codigo-mfa-invalido': 'Código de verificação incorreto.',
    'muitas-tentativas': 'Muitas tentativas. Espere um pouco e tente de novo.',
    'email-nao-confirmado': 'Confirme o e-mail da conta pelo link enviado antes de entrar.',
    'conta-suspensa': 'Esta conta está suspensa.',
    'aguardando-responsavel': 'A conta espera a confirmação do responsável.',
    'exclusao-pendente': 'A conta tem exclusão agendada. Use o link do e-mail para cancelar.',
    'mfa-nao-configurado': 'Ative a verificação em duas etapas pelo site do SenpAI antes de entrar pelo app.',
    'outra-conta': 'Este celular guarda os dados de outra conta. Entre com ela ou toque em "Usar outra conta".',
    'confirmacao-antiga': 'Para usar a digital, entre de novo com o código do autenticador.',
    'limite-de-celulares': 'Sua conta já usa a digital em 3 celulares. Remova um deles pelo site do SenpAI.',
    'celular-nao-encontrado': 'Este celular não está mais autorizado a usar a digital. Entre com o código.',
    'assinatura-invalida': 'O servidor não aceitou a digital deste celular. Entre com o código.',
    'desafio-vencido': 'O tempo para usar a digital acabou. Tente de novo ou use o código.',
    'sem-acesso-do-app': 'O servidor está sem o acesso do app ligado.',
    'sessao-expirada': 'Sua sessão expirou. Entre de novo.',
    'nao-autenticado': 'Entre na sua conta SenpAI.',
    'consentimento-ausente': 'É preciso autorizar o envio para a IA.',
    'termo-desatualizado': 'O termo da IA mudou. Leia e autorize de novo.',
    'consentimento-do-responsavel': 'Contas de menores de idade ainda não podem usar a IA nem o backup na nuvem.',
    'limite-ia': 'Você atingiu o limite de uso da IA por hoje.',
    'versao-divergente': 'A nuvem tem uma versão mais nova do que a deste celular.',
    'fila-cheia': 'Você já tem tarefas em andamento. Espere terminarem.',
    'objeto-grande': 'O arquivo é grande demais para o servidor.',
    'documento-invalido': 'O servidor não reconheceu o backup deste celular.',
    'tipo-midia-invalido': 'Formato de foto não aceito.',
    'servidor-ocupado': 'O servidor está ocupado. Tente de novo em instantes.',
    'ia-indisponivel': 'A IA está indisponível agora. Tente mais tarde.',
    'ia-resposta-invalida': 'A IA não conseguiu montar uma resposta válida. Reformule o pedido.',
    'foto-indisponivel': 'A foto não está mais no servidor. Tire ou escolha a foto de novo.',
    'foto-nao-enviada': 'A foto não chegou ao servidor. Tente de novo.',
    'objeto-divergente': 'A foto chegou diferente ao servidor. Tente de novo.',
    'tentativas-esgotadas': 'A IA não respondeu depois de várias tentativas. Tente mais tarde.',
  };

  String get mensagem {
    final porCodigo = _mensagens[codigo];
    if (porCodigo != null) return porCodigo;
    return switch (tipo) {
      TipoErroSenpai.naoConfigurado => 'Configure o servidor SenpAI em Conta SenpAI.',
      TipoErroSenpai.semConexao => 'Sem conexão com o servidor SenpAI.',
      TipoErroSenpai.tempoEsgotado => 'O servidor SenpAI demorou demais para responder.',
      TipoErroSenpai.naoAutenticado => 'Entre na sua conta SenpAI.',
      TipoErroSenpai.semPermissao => 'Sem permissão para esta ação.',
      TipoErroSenpai.naoEncontrado => 'Não encontrado no servidor.',
      TipoErroSenpai.conflito => 'Conflito com o que está no servidor.',
      TipoErroSenpai.entradaInvalida => 'O servidor recusou os dados enviados.',
      TipoErroSenpai.limite => 'Limite de uso atingido. Tente mais tarde.',
      TipoErroSenpai.servidorOcupado => 'O servidor está ocupado. Tente de novo em instantes.',
      TipoErroSenpai.consentimentoAusente => 'É preciso autorizar o envio para a IA.',
      TipoErroSenpai.cancelado => 'Cancelado.',
      TipoErroSenpai.servidor => 'Erro no servidor SenpAI.',
      TipoErroSenpai.respostaInvalida => 'Resposta inesperada do servidor SenpAI.',
    };
  }

  @override
  String toString() => 'ErroSenpai($tipo, $status, $codigo)';
}

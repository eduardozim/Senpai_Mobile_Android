/// Rotas do Senpai-MS usadas pelo app.
///
/// `existente`: já está no OpenAPI do Senpai-MS (`apps/backend/openapi.json`).
/// `proposta`: faz parte da proposta da F4-B
/// (`docs/preparacao-fisica/PROPOSTA_SENPAI_MS.md`) e ainda não existe lá.
/// Um teste confere esta lista com uma cópia das rotas do OpenAPI.
enum SituacaoRota { existente, proposta }

class RotaSenpai {
  final String metodo;
  final String caminho;
  final SituacaoRota situacao;
  const RotaSenpai(this.metodo, this.caminho, this.situacao);

  /// Caminho com os parâmetros trocados: `{tarefa_id}` -> valor.
  String com([Map<String, String> parametros = const {}]) {
    var c = caminho;
    parametros.forEach((k, v) => c = c.replaceAll('{$k}', Uri.encodeComponent(v)));
    return c;
  }

  @override
  String toString() => '$metodo $caminho';
}

abstract final class RotasSenpai {
  static const _e = SituacaoRota.existente, _p = SituacaoRota.proposta;

  // Identidade (existentes; o cliente móvel pede ajustes: token no corpo e
  // Authorization: Bearer, ADR proposto A1).
  static const login = RotaSenpai('POST', '/api/v1/auth/login', _e);
  static const mfaVerificar = RotaSenpai('POST', '/api/v1/auth/mfa/verificar', _e);
  static const logout = RotaSenpai('POST', '/api/v1/auth/logout', _e);
  static const eu = RotaSenpai('GET', '/api/v1/me', _e);

  // Consentimento do próprio usuário, fora de dojo (proposta A2).
  static const consentimentos = RotaSenpai('GET', '/api/v1/me/consentimentos', _p);
  static const consentir = RotaSenpai('POST', '/api/v1/me/consentimentos', _p);
  static const revogarConsentimento = RotaSenpai('DELETE', '/api/v1/me/consentimentos/{consentimento_id}', _p);

  // Tarefas do próprio usuário (proposta A3; as de dojo já existem).
  static const tarefa = RotaSenpai('GET', '/api/v1/me/tarefas/{tarefa_id}', _p);
  static const cancelarTarefa = RotaSenpai('POST', '/api/v1/me/tarefas/{tarefa_id}/cancelar', _p);

  // Preparação física (proposta A2 e A3).
  static const versaoBackup = RotaSenpai('GET', '/api/v1/me/preparacao/backup/versao', _p);
  static const baixarBackup = RotaSenpai('GET', '/api/v1/me/preparacao/backup', _p);
  static const enviarBackup = RotaSenpai('PUT', '/api/v1/me/preparacao/backup', _p);
  static const declararFoto = RotaSenpai('POST', '/api/v1/me/preparacao/fotos', _p);
  static const concluirFoto = RotaSenpai('POST', '/api/v1/me/preparacao/fotos/{foto_id}/concluir', _p);
  static const gerarFicha = RotaSenpai('POST', '/api/v1/me/preparacao/ia/fichas', _p);
  static const lerFicha = RotaSenpai('POST', '/api/v1/me/preparacao/ia/leituras', _p);
  static const usoIa = RotaSenpai('GET', '/api/v1/me/preparacao/ia/uso', _p);

  static const todas = [
    login, mfaVerificar, logout, eu, //
    consentimentos, consentir, revogarConsentimento,
    tarefa, cancelarTarefa,
    versaoBackup, baixarBackup, enviarBackup,
    declararFoto, concluirFoto, gerarFicha, lerFicha, usoIa,
  ];
}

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

  // Identidade. O token no corpo e o Authorization: Bearer do cliente móvel
  // vieram com a A1 (ADR 0011 do Senpai-MS).
  static const login = RotaSenpai('POST', '/api/v1/auth/login', _e);
  static const mfaVerificar = RotaSenpai('POST', '/api/v1/auth/mfa/verificar', _e);
  static const logout = RotaSenpai('POST', '/api/v1/auth/logout', _e);
  static const eu = RotaSenpai('GET', '/api/v1/me', _e);

  // Celular confiável: a digital no lugar do código do MFA (A6, ADR 0011 do
  // Senpai-MS).
  static const registrarCelular = RotaSenpai('POST', '/api/v1/me/celulares', _e);
  static const removerCelular = RotaSenpai('DELETE', '/api/v1/me/celulares/{celular_id}', _e);
  static const desafioCelular = RotaSenpai('POST', '/api/v1/auth/mfa/celular/desafio', _e);
  static const verificarCelular = RotaSenpai('POST', '/api/v1/auth/mfa/celular/verificar', _e);

  // Termos (públicos) e consentimento do próprio usuário, fora de dojo (A2,
  // ADR 0012 do Senpai-MS).
  static const termos = RotaSenpai('GET', '/api/v1/termos', _e);
  static const consentimentos = RotaSenpai('GET', '/api/v1/me/consentimentos', _e);
  static const consentir = RotaSenpai('POST', '/api/v1/me/consentimentos', _e);
  static const revogarConsentimento = RotaSenpai('DELETE', '/api/v1/me/consentimentos/{consentimento_id}', _e);

  // Tarefas de IA do próprio usuário (A3, ADR 0013 do Senpai-MS).
  static const tarefa = RotaSenpai('GET', '/api/v1/me/tarefas/{tarefa_id}', _e);
  static const cancelarTarefa = RotaSenpai('POST', '/api/v1/me/tarefas/{tarefa_id}/cancelar', _e);

  // Preparação física: backup (A2), fotos e IA (A3 + A4, ADR 0013 do
  // Senpai-MS). O uso da IA ainda é proposta.
  static const versaoBackup = RotaSenpai('GET', '/api/v1/me/preparacao/backup/versao', _e);
  static const baixarBackup = RotaSenpai('GET', '/api/v1/me/preparacao/backup', _e);
  static const enviarBackup = RotaSenpai('PUT', '/api/v1/me/preparacao/backup', _e);
  static const declararFoto = RotaSenpai('POST', '/api/v1/me/preparacao/fotos', _e);
  static const concluirFoto = RotaSenpai('POST', '/api/v1/me/preparacao/fotos/{foto_id}/concluir', _e);
  static const gerarFicha = RotaSenpai('POST', '/api/v1/me/preparacao/ia/fichas', _e);
  static const lerFicha = RotaSenpai('POST', '/api/v1/me/preparacao/ia/leituras', _e);
  static const usoIa = RotaSenpai('GET', '/api/v1/me/preparacao/ia/uso', _p);

  // Celular na conta como câmera da luta ao vivo (F08-08f do Senpai-MS).
  static const anunciarCamera = RotaSenpai('PUT', '/api/v1/me/cameras/{camera_id}', _e);
  static const desligarCamera = RotaSenpai('DELETE', '/api/v1/me/cameras/{camera_id}', _e);

  static const todas = [
    login, mfaVerificar, logout, eu, //
    registrarCelular, removerCelular, desafioCelular, verificarCelular,
    termos, consentimentos, consentir, revogarConsentimento,
    tarefa, cancelarTarefa,
    versaoBackup, baixarBackup, enviarBackup,
    declararFoto, concluirFoto, gerarFicha, lerFicha, usoIa,
    anunciarCamera, desligarCamera,
  ];
}

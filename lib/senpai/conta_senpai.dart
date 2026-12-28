import 'dart:async';

import 'celular_confiavel.dart';
import 'cliente_senpai.dart';
import 'cofre.dart';
import 'erros_senpai.dart';
import 'rotas_senpai.dart';

enum EtapaEntrada {
  /// Pedir o código do aplicativo autenticador (TOTP) ou de recuperação.
  verificarMfa,

  /// A conta ainda não tem MFA: o Senpai-MS exige ativá-lo, e isso é feito
  /// pelo site (o QR code fica lá).
  configurarMfaNoSite,
}

class UsuarioSenpai {
  final String email;
  final String? nome;

  /// Vazio quando lido do cofre (só o servidor informa).
  final String id;
  const UsuarioSenpai(this.email, this.nome, {this.id = ''});
}

/// Login no Senpai-MS: e-mail e senha, depois o MFA (obrigatório lá). O
/// token da sessão fica no cofre do aparelho.
class ContaSenpai {
  final ClienteSenpai _cliente;
  final Cofre _cofre;
  ContaSenpai(this._cliente, this._cofre);

  static const chaveToken = 'senpai.sessao';
  static const _chaveEmail = 'senpai.email';
  static const _chaveNome = 'senpai.nome';

  /// Pré-sessão do MFA: só na memória, entre as duas etapas.
  String? _preSessao;

  Future<String?> token() => _cofre.ler(chaveToken);

  Future<bool> conectada() async => await token() != null;

  Future<UsuarioSenpai?> usuario() async {
    final email = await _cofre.ler(_chaveEmail);
    return email == null ? null : UsuarioSenpai(email, await _cofre.ler(_chaveNome));
  }

  /// A senha foi aceita e falta o código.
  bool get esperaCodigo => _preSessao != null;

  void descartarEntrada() => _preSessao = null;

  Future<EtapaEntrada> entrar(String email, String senha) async {
    final r = await _cliente.chamar(RotasSenpai.login, json: {'email': email.trim(), 'senha': senha}, autenticar: false);
    final etapa = r.json['etapa'];
    if (etapa == 'configurar_mfa') return EtapaEntrada.configurarMfaNoSite;
    final pre = r.json['token'];
    if (etapa != 'verificar_mfa') throw const ErroSenpai(TipoErroSenpai.respostaInvalida);
    // Login aceito sem token no corpo: o servidor está sem o modo do app.
    if (pre is! String) throw const ErroSenpai(TipoErroSenpai.respostaInvalida, codigo: 'sem-acesso-do-app');
    _preSessao = pre;
    return EtapaEntrada.verificarMfa;
  }

  Future<UsuarioSenpai> verificarMfa(String codigo) async {
    final pre = _preSessao;
    if (pre == null) throw const ErroSenpai(TipoErroSenpai.naoAutenticado);
    return _concluir(() => _cliente.chamar(RotasSenpai.mfaVerificar,
        json: {'codigo': codigo.replaceAll(' ', '')}, autenticar: false, token: pre));
  }

  /// A digital no lugar do código (D-044).
  Future<UsuarioSenpai> verificarCelular(CelularConfiavel celular) async {
    final pre = _preSessao;
    if (pre == null) throw const ErroSenpai(TipoErroSenpai.naoAutenticado);
    return _concluir(() => celular.entrar(pre));
  }

  Future<UsuarioSenpai> _concluir(Future<RespostaSenpai> Function() verificar) async {
    final RespostaSenpai r;
    try {
      r = await verificar();
    } on ErroSenpai catch (e) {
      // A pré-sessão acabou (5 min ou tentativas demais): só a senha abre outra.
      if (const {'nao-autenticado', 'sessao-expirada', 'muitas-tentativas'}.contains(e.codigo)) _preSessao = null;
      rethrow;
    }
    final token = r.json['token'];
    if (r.json['status'] != 'autenticado' || token is! String) {
      throw const ErroSenpai(TipoErroSenpai.respostaInvalida);
    }
    _preSessao = null;
    // Só guarda a sessão depois de saber de quem ela é.
    final eu = (await _cliente.chamar(RotasSenpai.eu, token: token)).json;
    final id = eu['id'], email = eu['email'];
    if (id is! String || email is! String) throw const ErroSenpai(TipoErroSenpai.respostaInvalida);
    final anterior = await _cofre.ler(chaveToken);
    await _cofre.gravar(chaveToken, token);
    // Confirmou o código com a conta aberta: a sessão antiga não fica sobrando.
    if (anterior != null) _cliente.chamar(RotasSenpai.logout, token: anterior).ignore();
    final nome = eu['nome'] is String ? eu['nome'] as String : null;
    await _cofre.gravar(_chaveEmail, email);
    if (nome != null) await _cofre.gravar(_chaveNome, nome);
    return UsuarioSenpai(email, nome, id: id);
  }

  /// Avisa o servidor de que a sessão continua em uso.
  Future<void> manter() => _cliente.chamar(RotasSenpai.eu);

  /// Encerra a sessão no servidor (se der) e apaga a credencial local.
  Future<void> sair() async {
    try {
      if (await conectada()) await _cliente.chamar(RotasSenpai.logout).timeout(const Duration(seconds: 8));
    } on ErroSenpai {
      // Sem servidor ou sessão já vencida: sai do mesmo jeito.
    } on TimeoutException {
      // Idem.
    } finally {
      await esquecer();
    }
  }

  /// Pergunta ao servidor se a sessão guardada ainda vale e apaga a que
  /// acabou, sem mexer na entrada em andamento. Sem resposta, supõe que vale.
  Future<bool> sessaoVale() async {
    final t = await token();
    if (t == null) return false;
    try {
      await _cliente.chamar(RotasSenpai.eu, token: t);
      return true;
    } on ErroSenpai catch (e) {
      if (e.tipo != TipoErroSenpai.naoAutenticado) return true;
      await _apagarSessao();
      return false;
    }
  }

  Future<void> esquecer() async {
    _preSessao = null;
    await _apagarSessao();
  }

  Future<void> _apagarSessao() async {
    for (final c in [chaveToken, _chaveEmail, _chaveNome]) {
      await _cofre.apagar(c);
    }
  }
}

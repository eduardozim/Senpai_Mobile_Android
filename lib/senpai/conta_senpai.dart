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
  const UsuarioSenpai(this.email, this.nome);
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

  Future<EtapaEntrada> entrar(String email, String senha) async {
    final r = await _cliente.chamar(RotasSenpai.login, json: {'email': email.trim(), 'senha': senha}, autenticar: false);
    final etapa = r.json['etapa'];
    if (etapa == 'configurar_mfa') return EtapaEntrada.configurarMfaNoSite;
    final pre = r.json['token'];
    if (etapa != 'verificar_mfa' || pre is! String) throw const ErroSenpai(TipoErroSenpai.respostaInvalida);
    _preSessao = pre;
    return EtapaEntrada.verificarMfa;
  }

  Future<UsuarioSenpai> verificarMfa(String codigo) async {
    final pre = _preSessao;
    if (pre == null) throw const ErroSenpai(TipoErroSenpai.naoAutenticado);
    final r = await _cliente.chamar(RotasSenpai.mfaVerificar,
        json: {'codigo': codigo.replaceAll(' ', '')}, autenticar: false, token: pre);
    final token = r.json['token'];
    if (r.json['status'] != 'autenticado' || token is! String) {
      throw const ErroSenpai(TipoErroSenpai.respostaInvalida);
    }
    _preSessao = null;
    await _cofre.gravar(chaveToken, token);
    final eu = (await _cliente.chamar(RotasSenpai.eu)).json;
    final email = eu['email'] is String ? eu['email'] as String : '';
    final nome = eu['nome'] is String ? eu['nome'] as String : null;
    await _cofre.gravar(_chaveEmail, email);
    if (nome != null) await _cofre.gravar(_chaveNome, nome);
    return UsuarioSenpai(email, nome);
  }

  /// Encerra a sessão no servidor (se der) e apaga a credencial local.
  Future<void> sair() async {
    try {
      if (await conectada()) await _cliente.chamar(RotasSenpai.logout);
    } on ErroSenpai {
      // Sem servidor ou sessão já vencida: sai do mesmo jeito.
    } finally {
      await esquecer();
    }
  }

  Future<void> esquecer() async {
    _preSessao = null;
    for (final c in [chaveToken, _chaveEmail, _chaveNome]) {
      await _cofre.apagar(c);
    }
  }
}

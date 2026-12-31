import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'celular_confiavel.dart';
import 'cofre.dart';
import 'conta_senpai.dart';
import 'erros_senpai.dart';

enum PassoEntrada { liberado, pedirCodigo }

/// Quem pode ver o app (D-043): senha depois de 15 min sem uso, senha e MFA
/// depois de 1 h. Sem servidor, a senha é conferida neste celular, e a conta
/// fica desconectada até o MFA ser feito.
///
/// Na Preparação Física, de 15 min a 1 h, basta a digital (D-045).
///
/// É uma tranca da tela: os dados do banco local não são cifrados por ela.
class Acesso extends ChangeNotifier {
  final Cofre _cofre;
  final ContaSenpai _conta;
  final CelularConfiavel _celular;
  final ValueNotifier<UsuarioSenpai?> _usuario;
  final Future<void> Function() _carregarConta;
  final DateTime Function() _agora;
  final DerivarSenha _derivar;

  Acesso({
    required Cofre cofre,
    required ContaSenpai conta,
    required CelularConfiavel celular,
    required ValueNotifier<UsuarioSenpai?> usuario,
    required Future<void> Function() carregarConta,
    DateTime Function()? agora,
    DerivarSenha? derivar,
  })  : _cofre = cofre, // ignore: prefer_initializing_formals
        _conta = conta, // ignore: prefer_initializing_formals
        _celular = celular, // ignore: prefer_initializing_formals
        _usuario = usuario, // ignore: prefer_initializing_formals
        _carregarConta = carregarConta, // ignore: prefer_initializing_formals
        _agora = agora ?? DateTime.now,
        _derivar = derivar ?? derivarSenha;

  static const limiteSenha = Duration(minutes: 15);
  static const limiteMfa = Duration(hours: 1);

  /// Teto do treino ou do timer em andamento sem nenhum toque: um treino
  /// esquecido aberto não deixa o app liberado para sempre.
  static const limiteOcupado = Duration(hours: 3);

  static const _tempoServidor = Duration(seconds: 8);
  static const _intervaloGravacao = Duration(seconds: 20);
  static const _intervaloServidor = Duration(minutes: 10);

  static const _chaveDono = 'acesso.dono';
  static const _chaveVerificador = 'acesso.verificador';
  static const _chaveUso = 'acesso.ultimoUso';
  static const _chaveFalhas = 'acesso.falhas';
  static const _chaveTreino = 'acesso.treino';

  /// Conta dona dos dados deste celular: a primeira que entrou.
  ({String id, String email})? _dono;
  DateTime? _ultimoUso;
  DateTime? _gravadoEm;
  DateTime? _servidorEm;
  Future<void>? _carga;
  bool _dentro = false;
  bool _liberado = false;
  final _ocupacoes = <Object, bool>{};

  /// Telas da Preparação Física abertas, e se o app parou nela.
  final _treinos = <Object>{};
  bool _parouNoTreino = false;

  /// O app foi fechado na Preparação Física há menos de 1 h: quem acabou de
  /// entrar volta para ela.
  bool get voltarAoTreino => _voltarAoTreino;
  bool _voltarAoTreino = false;

  String? get emailDono => _dono?.email;
  bool get temDono => _dono != null;

  /// O app foi aberto e o tempo sem uso venceu: a tela de entrada cobre tudo.
  bool get bloqueado => _dentro && !_liberado;

  /// Dentro do app, sem a tela de entrada por cima.
  bool get aberto => _dentro && _liberado;

  Future<void> carregar() => _carga ??= _carregar();

  Future<void> _carregar() async {
    await _carregarConta();
    final dono = _json(await _cofre.ler(_chaveDono));
    if (dono case {'id': final String id, 'email': final String email}) _dono = (id: id, email: email);
    final uso = int.tryParse(await _cofre.ler(_chaveUso) ?? '');
    if (uso != null) _ultimoUso = DateTime.fromMillisecondsSinceEpoch(uso);
    _parouNoTreino = await _cofre.ler(_chaveTreino) != null;
  }

  /// Tempo sem uso. Relógio atrasado de propósito ou uso desconhecido contam
  /// como vencidos.
  Duration get _semUso {
    final uso = _ultimoUso;
    if (uso == null) return limiteMfa;
    final d = _agora().difference(uso);
    return d < const Duration(minutes: -1) ? limiteMfa : d;
  }

  bool get _venceu {
    if (_ocupacoes.containsValue(true)) return false;
    return _semUso >= (_ocupacoes.isEmpty ? limiteSenha : limiteOcupado);
  }

  /// Basta a senha: menos de 1 h sem uso e a conta ainda conectada.
  bool get bastaSenha => _dono != null && _usuario.value != null && _semUso < limiteMfa;

  bool get _bastaDigital => bastaSenha && _parouNoTreino;

  /// O app parou na Preparação Física há menos de 1 h, e a digital está ligada.
  Future<bool> podeSoDigital() async {
    await carregar();
    return _bastaDigital && await _celular.podeEntrar();
  }

  /// Abre só com a digital, conferida neste celular. Devolve false se ela não
  /// basta mais: passou de 1 h, ou a sessão foi encerrada no servidor.
  Future<bool> entrarSoComDigital() async {
    if (!await podeSoDigital()) return false;
    await _celular.confirmar();
    if (!_bastaDigital) return false;
    if (!await _conta.sessaoVale().timeout(_tempoServidor, onTimeout: () => true)) {
      _usuario.value = null;
      return false;
    }
    _liberar();
    return true;
  }

  void entrarNoTreino(Object tela) {
    _treinos.add(tela);
    _marcarTreino();
  }

  void sairDoTreino(Object tela) {
    _treinos.remove(tela);
    _marcarTreino();
  }

  /// Fica no cofre: o Android pode fechar o app em segundo plano.
  void _marcarTreino() {
    if (_parouNoTreino == _treinos.isNotEmpty) return;
    _parouNoTreino = _treinos.isNotEmpty;
    (_parouNoTreino ? _cofre.gravar(_chaveTreino, 'sim') : _cofre.apagar(_chaveTreino)).ignore();
  }

  /// Aberto há menos de 15 min: entra sem pedir nada.
  Future<bool> entrarDireto() async {
    await carregar();
    if (_dono == null || _semUso >= limiteSenha) return false;
    _liberar();
    return true;
  }

  /// Com [exigirCodigo], a senha sozinha não basta e o servidor é preciso.
  Future<PassoEntrada> entrar(String email, String senha, {bool exigirCodigo = false}) async {
    await carregar();
    final dono = _dono;
    final soSenha = bastaSenha && !exigirCodigo;
    if (bastaSenha) email = dono!.email;
    final EtapaEntrada etapa;
    try {
      final pedido = _conta.entrar(email, senha);
      etapa = dono == null ? await pedido : await pedido.timeout(_tempoServidor);
    } on TimeoutException {
      if (exigirCodigo) throw const ErroSenpai(TipoErroSenpai.tempoEsgotado);
      return _entrarSemServidor(email, senha, soSenha, const ErroSenpai(TipoErroSenpai.tempoEsgotado));
    } on ErroSenpai catch (e) {
      if (exigirCodigo || !_foraDoAr.contains(e.tipo)) rethrow;
      return _entrarSemServidor(email, senha, soSenha, e);
    }
    // O servidor pode ter contado 1 h sem uso antes do app (uma entrada sem
    // servidor não chega a ele): com a sessão encerrada, falta o MFA.
    if (soSenha && await _conta.sessaoVale().timeout(_tempoServidor, onTimeout: () => true)) {
      _conta.descartarEntrada();
      await _guardarSenha(senha);
      _liberar();
      return PassoEntrada.liberado;
    }
    if (soSenha) _usuario.value = null;
    if (etapa == EtapaEntrada.configurarMfaNoSite) {
      throw const ErroSenpai(TipoErroSenpai.semPermissao, codigo: 'mfa-nao-configurado');
    }
    return PassoEntrada.pedirCodigo;
  }

  /// Segunda etapa. [senha] é a que acabou de ser aceita em [entrar].
  /// [antesDeAbrir] roda com a sessão pronta e o app ainda fechado.
  Future<void> verificarCodigo(String codigo, String senha, {Future<void> Function()? antesDeAbrir}) async {
    final u = await _conta.verificarMfa(codigo);
    _celular.entrouComCodigo(codigo);
    await _concluir(u, senha, antesDeAbrir);
  }

  /// Segunda etapa com a digital (D-044).
  Future<void> verificarCelular(String senha) async {
    final u = await _conta.verificarCelular(_celular);
    // Uma sessão aberta com a digital não registra celulares.
    _celular.esquecerCodigo();
    await _concluir(u, senha, null);
  }

  Future<void> _concluir(UsuarioSenpai u, String senha, Future<void> Function()? antesDeAbrir) async {
    final dono = _dono;
    if (dono != null && dono.id != u.id) {
      _celular.esquecerCodigo();
      await _conta.sair();
      _usuario.value = null;
      throw const ErroSenpai(TipoErroSenpai.semPermissao, codigo: 'outra-conta');
    }
    _dono = (id: u.id, email: u.email);
    await _cofre.gravar(_chaveDono, jsonEncode({'id': u.id, 'email': u.email}));
    await _guardarSenha(senha);
    _usuario.value = u;
    try {
      await antesDeAbrir?.call();
    } catch (e) {
      // Um extra que falhou não deixa a pessoa do lado de fora.
      debugPrint('Depois do código: ${e.runtimeType}');
    }
    _liberar();
  }

  static const _foraDoAr = {
    TipoErroSenpai.naoConfigurado,
    TipoErroSenpai.semConexao,
    TipoErroSenpai.tempoEsgotado,
    TipoErroSenpai.servidor,
    TipoErroSenpai.servidorOcupado,
    // Wi-Fi com página de login própria, por exemplo.
    TipoErroSenpai.respostaInvalida,
  };

  Future<PassoEntrada> _entrarSemServidor(String email, String senha, bool soSenha, ErroSenpai erro) async {
    final guardada = _json(await _cofre.ler(_chaveVerificador));
    final dono = _dono;
    if (dono == null || guardada == null) throw erro;
    if (email.trim().toLowerCase() != dono.email.toLowerCase()) {
      throw const ErroSenpai(TipoErroSenpai.semPermissao, codigo: 'outra-conta');
    }
    final falhas = _json(await _cofre.ler(_chaveFalhas));
    final quantas = falhas?['quantas'] as int? ?? 0;
    final desde = DateTime.fromMillisecondsSinceEpoch(falhas?['em'] as int? ?? 0);
    if (quantas >= 5) {
      // 1, 2, 4, 8 e depois 15 min entre as tentativas.
      final espera = Duration(minutes: min(15, 1 << min(quantas - 5, 4)));
      final passou = _agora().difference(desde);
      if (!passou.isNegative && passou < espera) {
        throw ErroSenpai(TipoErroSenpai.limite, codigo: 'muitas-tentativas', repetirEm: espera - passou);
      }
    }
    // Conta antes de conferir: fechar o app no meio não zera as tentativas.
    await _cofre.gravar(
        _chaveFalhas, jsonEncode({'quantas': quantas + 1, 'em': _agora().millisecondsSinceEpoch}));
    final esperado = base64Decode(guardada['hash'] as String);
    final obtido = await _derivar(senha, base64Decode(guardada['sal'] as String), guardada['voltas'] as int);
    if (!_iguais(esperado, obtido)) {
      throw const ErroSenpai(TipoErroSenpai.naoAutenticado, codigo: 'credenciais-invalidas');
    }
    await _cofre.apagar(_chaveFalhas);
    if (!soSenha) {
      // O MFA ficou devendo: a conta só volta com ele.
      await _conta.esquecer();
      _usuario.value = null;
    }
    _liberar();
    return PassoEntrada.liberado;
  }

  Future<void> _guardarSenha(String senha) async {
    final sorteio = Random.secure();
    final sal = Uint8List.fromList(List.generate(16, (_) => sorteio.nextInt(256)));
    final hash = await _derivar(senha, sal, voltasPadrao);
    await _cofre.gravar(_chaveVerificador,
        jsonEncode({'sal': base64Encode(sal), 'voltas': voltasPadrao, 'hash': base64Encode(hash)}));
    await _cofre.apagar(_chaveFalhas);
  }

  void _liberar() {
    _dentro = true;
    _liberado = true;
    _gravadoEm = null;
    _voltarAoTreino = _parouNoTreino && _treinos.isEmpty && _semUso < limiteMfa;
    _marcarTreino();
    usar();
    notifyListeners();
  }

  /// Um toque na tela.
  void usar() {
    if (!_dentro || !_liberado) return;
    _ultimoUso = _agora();
    final gravado = _gravadoEm;
    if (gravado == null || _ultimoUso!.difference(gravado).abs() >= _intervaloGravacao) gravarUso();
  }

  void gravarUso() {
    final uso = _ultimoUso;
    if (uso == null || !_liberado) return;
    _gravadoEm = uso;
    _cofre.gravar(_chaveUso, '${uso.millisecondsSinceEpoch}').ignore();
  }

  /// Chamado de tempos em tempos e ao voltar para o app.
  void conferir() {
    if (!_dentro || !_liberado) return;
    if (_venceu) {
      gravarUso();
      _liberado = false;
      notifyListeners();
      return;
    }
    _manterSessao();
  }

  /// O servidor conta 1 h sem pedidos. Um treino só usa o banco local, então
  /// o app avisa de vez em quando que continua em uso.
  void _manterSessao() {
    final agora = _agora();
    final ultimo = _servidorEm;
    if (_usuario.value == null || (ultimo != null && agora.difference(ultimo).abs() < _intervaloServidor)) return;
    _servidorEm = agora;
    _conta.manter().ignore();
  }

  /// Treino, timer ou câmera em andamento: o bloqueio espera. [semLimite] é
  /// da câmera transmitindo, que ninguém toca durante a luta.
  void ocupar(Object quem, {bool semLimite = false}) {
    if (_ocupacoes[quem] == semLimite) return;
    _mudarOcupacao(() => _ocupacoes[quem] = semLimite);
  }

  void desocupar(Object quem) {
    if (_ocupacoes.containsKey(quem)) _mudarOcupacao(() => _ocupacoes.remove(quem));
  }

  /// O tempo ocupado conta como uso, se ainda não tinha vencido.
  void _mudarOcupacao(VoidCallback mudar) {
    final valia = !_venceu;
    mudar();
    if (valia) usar();
  }

  /// Encerra a sessão. Os dados e a dona deste celular continuam.
  Future<void> sair() async {
    _dentro = false;
    _liberado = false;
    _ultimoUso = null;
    _parouNoTreino = false;
    _celular.esquecerCodigo();
    await _cofre.apagar(_chaveUso);
    await _cofre.apagar(_chaveTreino);
    await _conta.sair();
    _usuario.value = null;
    notifyListeners();
  }

  /// Só depois de apagar os dados locais: outra conta pode entrar.
  Future<void> esquecerDono() async {
    await _celular.desligar();
    await _celular.esquecerRecusa();
    await sair();
    _dono = null;
    for (final c in [_chaveDono, _chaveVerificador, _chaveFalhas]) {
      await _cofre.apagar(c);
    }
    notifyListeners();
  }

  static Map<String, dynamic>? _json(String? texto) {
    if (texto == null) return null;
    try {
      final j = jsonDecode(texto);
      return j is Map<String, dynamic> ? j : null;
    } on FormatException {
      return null;
    }
  }

  static bool _iguais(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diferenca = 0;
    for (var i = 0; i < a.length; i++) {
      diferenca |= a[i] ^ b[i];
    }
    return diferenca == 0;
  }

  static const voltasPadrao = 120000;
}

typedef DerivarSenha = Future<List<int>> Function(String senha, List<int> sal, int voltas);

/// PBKDF2-HMAC-SHA256 (um bloco, 32 bytes), fora da thread da tela.
Future<List<int>> derivarSenha(String senha, List<int> sal, int voltas) =>
    Isolate.run(() => pbkdf2(senha, sal, voltas));

@visibleForTesting
List<int> pbkdf2(String senha, List<int> sal, int voltas) {
  final hmac = Hmac(sha256, utf8.encode(senha));
  var u = hmac.convert([...sal, 0, 0, 0, 1]).bytes;
  final saida = Uint8List.fromList(u);
  for (var i = 1; i < voltas; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < saida.length; j++) {
      saida[j] ^= u[j];
    }
  }
  return saida;
}

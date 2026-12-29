import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'chave_celular.dart';
import 'cliente_senpai.dart';
import 'cofre.dart';
import 'erros_senpai.dart';
import 'rotas_senpai.dart';

/// Textos que a chave assina (A6, seção 3.4). O servidor monta os mesmos.
String textoEntrar(String celularId, String desafio) =>
    ['senpai-celular-v1', 'entrar', celularId.toLowerCase(), desafio].join('\n');

String textoRegistrar(String token, String chavePublica) =>
    ['senpai-celular-v1', 'registrar', sha256.convert(utf8.encode(token)).toString(), chavePublica].join('\n');

/// Só para abrir o app neste celular (D-045): não serve para o servidor.
String textoAbrir(String celularId) => ['senpai-celular-v1', 'abrir', celularId.toLowerCase()].join('\n');

/// Celular confiável (D-044, proposta A6): depois de um login com o código do
/// autenticador, a digital vale no lugar dele por 30 dias, só neste celular.
///
/// O servidor decide; aqui ficam só o registro e o que mostrar. [ligado]
/// avisa as telas.
class CelularConfiavel {
  final ClienteSenpai _cliente;
  final Cofre _cofre;
  final ChaveCelular _chave;
  final Future<String?> Function() _token;
  final Future<String> Function() _modelo;
  final DateTime Function() _agora;

  CelularConfiavel(this._cliente, this._cofre, this._chave,
      {required Future<String?> Function() token, required Future<String> Function() modelo, DateTime Function()? agora})
      : _token = token, // ignore: prefer_initializing_formals
        _modelo = modelo, // ignore: prefer_initializing_formals
        _agora = agora ?? DateTime.now;

  static const _chaveRegistro = 'celular.registro';
  static const _chaveRecusa = 'celular.recusou';

  /// O servidor aceita o registro até 10 min depois do código.
  static const _prazoRegistro = Duration(minutes: 9);
  static const _tempoRemover = Duration(seconds: 8);

  final ligado = ValueNotifier(false);

  ({String id, DateTime expira, bool temChave})? _registro;
  DateTime? _codigoEm;
  Future<void>? _carga;

  Future<void> carregar() => _carga ??= _carregar();

  Future<void> _carregar() async {
    try {
      final j = jsonDecode(await _cofre.ler(_chaveRegistro) ?? 'null');
      if (j case {'id': final String id, 'expira': final int expira, 'chave': final bool temChave}) {
        _registro = (id: id, expira: DateTime.fromMillisecondsSinceEpoch(expira), temChave: temChave);
      }
    } on FormatException {
      // Registro ilegível: volta a valer só o código.
    }
    _avisar();
  }

  bool get _vale => _registro != null && _registro!.temChave && _registro!.expira.isAfter(_agora());

  void _avisar() => ligado.value = _vale;

  Future<bool> disponivel() => _chave.disponivel();

  /// Há como pedir a digital agora.
  Future<bool> podeEntrar() async {
    await carregar();
    return _vale && await _chave.disponivel();
  }

  /// Já foi ligado e a chave venceu ou mudou: registra de novo sem perguntar.
  bool get precisaRenovar => _registro != null && !_vale;

  Future<bool> recusou() async => await _cofre.ler(_chaveRecusa) != null;
  Future<void> recusar() => _cofre.gravar(_chaveRecusa, 'sim');

  /// Só o código do autenticador (6 números) autoriza um registro, não o de
  /// recuperação.
  void entrouComCodigo(String codigo) =>
      _codigoEm = RegExp(r'^\d{6}$').hasMatch(codigo.replaceAll(RegExp(r'\s'), '')) ? _agora() : null;

  void esquecerCodigo() => _codigoEm = null;

  bool get podeRegistrar {
    final em = _codigoEm;
    if (em == null) return false;
    final d = _agora().difference(em);
    return !d.isNegative && d < _prazoRegistro;
  }

  /// Cria a chave, pede a digital e registra este celular na conta.
  Future<void> registrar() async {
    await carregar();
    final token = await _token();
    if (token == null) throw const ErroSenpai(TipoErroSenpai.naoAutenticado);
    final anterior = _registro;
    // Criar troca a chave: o registro anterior já não entra.
    if (anterior != null) await _guardar((id: anterior.id, expira: anterior.expira, temChave: false));
    try {
      final publica = await _chave.criar();
      final assinatura = await _chave.assinar(textoRegistrar(token, publica), titulo: 'Usar a digital neste celular');
      final corpo = {
        'nome': _nome(await _modelo()),
        'chave_publica': publica,
        'assinatura': assinatura,
        'substitui_id': ?anterior?.id,
      };
      Future<RespostaSenpai> enviar() => _cliente.chamar(RotasSenpai.registrarCelular, json: corpo);
      RespostaSenpai r;
      try {
        r = await enviar();
      } on ErroSenpai catch (e) {
        if (e.tipo != TipoErroSenpai.semConexao && e.tipo != TipoErroSenpai.tempoEsgotado) rethrow;
        // A resposta pode ter se perdido: a mesma chave devolve o mesmo registro.
        r = await enviar();
      }
      final id = r.json['id'];
      final expira = DateTime.tryParse('${r.json['expira_em']}');
      if (id is! String || expira == null) throw const ErroSenpai(TipoErroSenpai.respostaInvalida);
      await _guardar((id: id, expira: expira, temChave: true));
      await _cofre.apagar(_chaveRecusa);
    } catch (_) {
      await _apagarChave();
      rethrow;
    }
  }

  /// Troca a pré-sessão do login pela sessão, com a digital. Devolve a
  /// resposta do servidor, igual à do código.
  Future<RespostaSenpai> entrar(String preSessao) async {
    await carregar();
    final r = _registro;
    if (r == null) throw const ErroChave(FalhaChave.invalida);
    try {
      final d = await _cliente.chamar(RotasSenpai.desafioCelular,
          json: {'celular_id': r.id}, autenticar: false, token: preSessao);
      final desafio = d.json['desafio'];
      if (desafio is! String) throw const ErroSenpai(TipoErroSenpai.respostaInvalida);
      final assinatura = await _assinar(r, textoEntrar(r.id, desafio), 'Entrar no SenpAI');
      return await _cliente.chamar(RotasSenpai.verificarCelular,
          json: {'celular_id': r.id, 'assinatura': assinatura}, autenticar: false, token: preSessao);
    } on ErroSenpai catch (e) {
      if (e.codigo == 'celular-nao-encontrado') await esquecer();
      rethrow;
    }
  }

  /// Pede a digital sem falar com o servidor. A chave só assina com ela, então
  /// assinar já é a prova.
  Future<void> confirmar() async {
    await carregar();
    final r = _registro;
    if (r == null) throw const ErroChave(FalhaChave.invalida);
    await _assinar(r, textoAbrir(r.id), 'Abrir o SenpAI');
  }

  /// Uma chave que deixou de valer é apagada: o próximo código cria outra.
  Future<String> _assinar(({String id, DateTime expira, bool temChave}) r, String texto, String titulo) async {
    try {
      return await _chave.assinar(texto, titulo: titulo);
    } on ErroChave catch (e) {
      if (e.falha == FalhaChave.invalida) {
        await _guardar((id: r.id, expira: r.expira, temChave: false));
        await _apagarChave();
      }
      rethrow;
    }
  }

  /// Volta a pedir só o código. Sem servidor, o registro de lá vence sozinho:
  /// devolve se ele foi removido.
  Future<bool> desligar() async {
    await carregar();
    final r = _registro;
    if (r == null) return true;
    await esquecer();
    try {
      if (await _token() == null) return false;
      await _cliente.chamar(RotasSenpai.removerCelular, parametros: {'celular_id': r.id}).timeout(_tempoRemover);
      return true;
    } on ErroSenpai catch (e) {
      return e.codigo == 'celular-nao-encontrado';
    } catch (_) {
      return false;
    }
  }

  /// Apaga a chave e o registro deste lado.
  Future<void> esquecer() async {
    await _cofre.apagar(_chaveRegistro);
    _registro = null;
    _avisar();
    await _apagarChave();
  }

  Future<void> esquecerRecusa() => _cofre.apagar(_chaveRecusa);

  Future<void> _guardar(({String id, DateTime expira, bool temChave}) r) async {
    await _cofre.gravar(_chaveRegistro,
        jsonEncode({'id': r.id, 'expira': r.expira.millisecondsSinceEpoch, 'chave': r.temChave}));
    _registro = r;
    _avisar();
  }

  Future<void> _apagarChave() async {
    try {
      await _chave.apagar();
    } catch (e) {
      // Sem o registro, a chave que sobrou não abre nada.
      debugPrint('Chave do celular: ${e.runtimeType}');
    }
  }

  static String _nome(String modelo) {
    final limpo = modelo.replaceAll(RegExp(r'[\x00-\x1f\x7f-\x9f\u2028\u2029]'), ' ').trim();
    if (limpo.isEmpty) return 'Celular Android';
    return String.fromCharCodes(limpo.runes.take(60));
  }
}

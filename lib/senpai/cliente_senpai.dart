import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'config_senpai.dart';
import 'erros_senpai.dart';
import 'rotas_senpai.dart';

/// Identifica o app para o Senpai-MS (o cliente móvel recebe o token no
/// corpo e usa `Authorization: Bearer`, proposta A1).
const clienteSenpai = 'senpai-mobile';

class RespostaSenpai {
  final int status;
  final Map<String, String> cabecalhos;

  /// JSON decodificado, ou null sem corpo.
  final Object? corpo;
  const RespostaSenpai(this.status, this.cabecalhos, this.corpo);

  Map<String, dynamic> get json {
    final c = corpo;
    if (c is Map<String, dynamic>) return c;
    throw const ErroSenpai(TipoErroSenpai.respostaInvalida);
  }
}

/// HTTP para o Senpai-MS: endereço da configuração, token, tempo limite e
/// erros RFC 9457. Não depende de nuvem: o endereço é o único elo (D-030).
class ClienteSenpai {
  final ConfigSenpai Function() _config;
  final http.Client _http;
  final Future<String?> Function() _token;

  /// Chamado num 401 com token: a sessão acabou no servidor.
  final Future<void> Function()? aoPerderSessao;
  final Duration tempoLimite;

  ClienteSenpai({
    required ConfigSenpai Function() config,
    required http.Client cliente,
    required Future<String?> Function() token,
    this.aoPerderSessao,
    this.tempoLimite = const Duration(seconds: 30),
  })  : _config = config, // ignore: prefer_initializing_formals
        _http = cliente,
        _token = token; // ignore: prefer_initializing_formals

  Uri endereco(String caminho) {
    final base = _config().urlBase;
    if (base == null) throw const ErroSenpai(TipoErroSenpai.naoConfigurado);
    // Mantém um caminho base (ex.: https://host/senpai) antes de /api/v1.
    final prefixo = base.path.endsWith('/') ? base.path.substring(0, base.path.length - 1) : base.path;
    final relativo = Uri.parse(caminho);
    return base.replace(path: '$prefixo${relativo.path}', query: relativo.hasQuery ? relativo.query : null);
  }

  Future<RespostaSenpai> chamar(
    RotaSenpai rota, {
    Map<String, String> parametros = const {},
    Object? json,
    Map<String, String> cabecalhos = const {},
    bool autenticar = true,
    String? token,
  }) =>
      enviar(rota.metodo, rota.com(parametros),
          json: json, cabecalhos: cabecalhos, autenticar: autenticar, token: token);

  /// Envia e devolve a resposta (status < 400) ou lança [ErroSenpai].
  /// [bytes] manda o corpo cru (envio de foto) com o tipo [tipoBytes].
  Future<RespostaSenpai> enviar(
    String metodo,
    String caminho, {
    Object? json,
    List<int>? bytes,
    String? tipoBytes,
    Map<String, String> cabecalhos = const {},
    bool autenticar = true,
    String? token,
  }) async {
    final requisicao = http.Request(metodo, endereco(caminho));
    requisicao.headers.addAll({
      'Accept': 'application/json, application/problem+json',
      'X-Senpai-Cliente': clienteSenpai,
      ...cabecalhos,
    });
    final credencial = token ?? (autenticar ? await _token() : null);
    if (credencial != null) requisicao.headers['Authorization'] = 'Bearer $credencial';
    if (bytes != null) {
      requisicao.headers['Content-Type'] = tipoBytes ?? 'application/octet-stream';
      requisicao.bodyBytes = bytes;
    } else if (json != null) {
      requisicao.headers['Content-Type'] = 'application/json';
      requisicao.body = jsonEncode(json);
    }

    final http.Response resposta;
    try {
      resposta = await http.Response.fromStream(await _http.send(requisicao).timeout(tempoLimite));
    } on TimeoutException {
      throw const ErroSenpai(TipoErroSenpai.tempoEsgotado);
    } on SocketException {
      throw const ErroSenpai(TipoErroSenpai.semConexao);
    } on http.ClientException {
      throw const ErroSenpai(TipoErroSenpai.semConexao);
    } on HandshakeException {
      throw const ErroSenpai(TipoErroSenpai.semConexao);
    }

    Object? corpo;
    if (resposta.bodyBytes.isNotEmpty) {
      try {
        corpo = jsonDecode(utf8.decode(resposta.bodyBytes));
      } on FormatException {
        corpo = null;
      }
    }
    if (resposta.statusCode >= 400) {
      final erro = ErroSenpai.daResposta(resposta.statusCode, resposta.headers, corpo);
      if (erro.tipo == TipoErroSenpai.naoAutenticado && credencial != null && token == null) {
        await aoPerderSessao?.call();
      }
      throw erro;
    }
    return RespostaSenpai(resposta.statusCode, resposta.headers, corpo);
  }
}

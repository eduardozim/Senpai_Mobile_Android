import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:senpaimobile/senpai/celular_confiavel.dart';

import 'chave_falsa.dart';

/// Servidor falso que segue o contrato proposto (CONTRATO_SENPAI_MS.md):
/// identidade com MFA e token no corpo, consentimento, tarefas, envio de
/// foto em três passos e backup com If-Match. Só para os testes.
class ServidorFalso {
  static const email = 'kendoca@exemplo.org';
  static const senha = 'senha-forte-123';
  static const codigo = '123456';

  final requisicoes = <http.Request>[];

  /// Sessões válidas (token -> estado).
  final sessoes = <String, String>{};
  bool mfaAtivo = true;
  bool iaDisponivel = true;

  /// Modo do app ligado: sem ele o login não devolve o token no corpo.
  bool acessoDoApp = true;

  final consentimentos = <Map<String, dynamic>>[];

  /// Versão vigente do termo da IA; o POST de consentimento só aceita esta.
  String versaoTermo = '2026-12-21-rascunho';
  bool termosDisponiveis = true;
  final tarefas = <String, Map<String, dynamic>>{};
  final fotos = <String, Map<String, dynamic>>{};

  /// Quantas consultas cada tarefa leva até concluir.
  int consultasAteConcluir = 1;
  final _consultas = <String, int>{};

  /// Resposta que a "IA" devolve.
  Map<String, dynamic> respostaFicha = {};
  Map<String, dynamic> respostaLeitura = {};
  String? falhaIa;

  /// Câmeras anunciadas (id -> último anúncio).
  final cameras = <String, Map<String, dynamic>>{};
  bool cameraEmUso = false;

  /// Recusa os anúncios de câmera com este erro.
  (int, String)? falhaCamera;

  /// Prende os pedidos de câmera até completar (rede lenta).
  Completer<void>? travaCamera;

  /// Sem rede até o servidor.
  bool foraDoAr = false;

  /// Quem o /me diz que entrou.
  String usuarioId = 'u1';

  /// Celulares confiáveis (A6): id -> chave, validade e nome.
  final celulares = <String, ({String chave, DateTime expira, String nome})>{};
  bool aceitaCelular = true;

  /// Perde a resposta do próximo registro, depois de gravar.
  bool perderRegistro = false;
  DateTime Function() agora = DateTime.now;
  final _comCodigoEm = <String, DateTime>{};
  final _desafios = <String, ({String celular, String desafio, DateTime expira})>{};
  final _tentativas = <String, int>{};

  Map<String, dynamic>? backup;
  int _versao = 0;
  int _ids = 0;

  late final cliente = MockClient(_tratar);

  String _id(String p) => '$p-${++_ids}';

  http.Response _json(int status, Object corpo, {Map<String, String> cabecalhos = const {}}) =>
      http.Response(jsonEncode(corpo), status,
          headers: {'content-type': 'application/json; charset=utf-8', ...cabecalhos});

  http.Response _problema(int status, String codigo, {Map<String, String> cabecalhos = const {}}) =>
      http.Response(
          jsonEncode({'type': 'about:blank', 'title': codigo, 'status': status, 'codigo': codigo, 'request_id': 'r1'}),
          status,
          headers: {'content-type': 'application/problem+json', ...cabecalhos});

  String? _token(http.Request r) {
    final a = r.headers['Authorization'];
    return a != null && a.startsWith('Bearer ') ? a.substring(7) : null;
  }

  Future<http.Response> _tratar(http.Request r) async {
    if (foraDoAr) throw http.ClientException('sem rede');
    requisicoes.add(r);
    final caminho = r.url.path;
    final m = r.method;
    final ehJson = (r.headers['Content-Type'] ?? '').startsWith('application/json');
    final corpo = !ehJson || r.body.isEmpty ? null : jsonDecode(r.body);

    if (m == 'POST' && caminho == '/api/v1/auth/login') {
      if (corpo['email'] != email || corpo['senha'] != senha) return _problema(401, 'credenciais-invalidas');
      if (!mfaAtivo) return _json(200, {'etapa': 'configurar_mfa'});
      if (!acessoDoApp) return _json(200, {'etapa': 'verificar_mfa'});
      final pre = _id('pre');
      sessoes[pre] = 'pendente_mfa';
      return _json(200, {'etapa': 'verificar_mfa', 'token': pre});
    }
    if (m == 'POST' && caminho == '/api/v1/auth/mfa/verificar') {
      final t = _token(r);
      if (t == null || sessoes[t] != 'pendente_mfa') return _problema(401, 'nao-autenticado');
      if (corpo['codigo'] != codigo) return _problema(400, 'codigo-mfa-invalido');
      sessoes.remove(t);
      final s = _id('sessao');
      sessoes[s] = 'ativa';
      _comCodigoEm[s] = agora();
      return _json(200, {'status': 'autenticado', 'token': s});
    }
    if (!aceitaCelular && caminho.contains('/celular')) return _problema(404, 'nao-encontrado');
    if (m == 'POST' && caminho.startsWith('/api/v1/auth/mfa/celular/')) {
      final t = _token(r);
      if (t == null || sessoes[t] != 'pendente_mfa') return _problema(401, 'nao-autenticado');
      bool valido(String id) => celulares[id]?.expira.isAfter(agora()) ?? false;
      final id = corpo['celular_id'] as String;
      if (caminho.endsWith('/desafio')) {
        if (!valido(id)) return _problema(404, 'celular-nao-encontrado');
        final d = (celular: id, desafio: _id('desafio'), expira: agora().add(const Duration(minutes: 2)));
        _desafios[t] = d;
        return _json(200, {'desafio': d.desafio, 'expira_em': d.expira.toUtc().toIso8601String()});
      }
      http.Response recusar() {
        final n = _tentativas[t] = (_tentativas[t] ?? 0) + 1;
        if (n < 5) return _problema(401, 'assinatura-invalida');
        sessoes.remove(t);
        return _problema(429, 'muitas-tentativas');
      }

      final d = _desafios.remove(t);
      if (d == null || !d.expira.isAfter(agora())) return _problema(401, 'desafio-vencido');
      if (d.celular != id) return recusar();
      if (!valido(id)) return _problema(404, 'celular-nao-encontrado');
      if (corpo['assinatura'] != ChaveFalsa.assinatura(celulares[id]!.chave, textoEntrar(id, d.desafio))) {
        return recusar();
      }
      sessoes.remove(t);
      final s = _id('sessao');
      sessoes[s] = 'ativa';
      return _json(200, {'status': 'autenticado', 'token': s});
    }
    if (m == 'PUT' && caminho.startsWith('/api/v1/objetos/')) {
      final foto = fotos[caminho.split('/').last];
      if (foto == null) return _problema(403, 'url-invalida');
      foto['bytes'] = r.bodyBytes.length;
      return http.Response('', 204);
    }

    // Pública, como no Senpai-MS.
    if (m == 'GET' && caminho == '/api/v1/termos') {
      if (!termosDisponiveis) return _problema(404, 'nao-encontrado');
      return _json(200, [
        {'chave': 'servico', 'publico': 'titular', 'versao': '2026-12-16-rascunho', 'titulo': 'Serviço', 'texto': 'x'},
        {
          'chave': 'preparacao-ia',
          'publico': 'titular',
          'versao': versaoTermo,
          'titulo': 'Preparação física com IA',
          'texto': 'RASCUNHO. Autorizo o envio do perfil de treino e da foto da ficha para a IA.',
          'rascunho': true,
        },
      ]);
    }
    final t = _token(r);
    if (t == null || sessoes[t] != 'ativa') return _problema(401, 'nao-autenticado');

    if (m == 'GET' && caminho == '/api/v1/me') {
      return _json(200, {'id': usuarioId, 'email': email, 'nome': 'Kendoca', 'mfa_ativo': true});
    }
    if (m == 'POST' && caminho == '/api/v1/auth/logout') {
      sessoes.remove(t);
      return http.Response('', 204);
    }
    if (m == 'POST' && caminho == '/api/v1/me/celulares') {
      final em = _comCodigoEm[t];
      if (em == null || agora().difference(em) > const Duration(minutes: 10)) return _problema(403, 'confirmacao-antiga');
      final chave = corpo['chave_publica'] as String, nome = corpo['nome'] as String;
      if (nome.contains('\n') || corpo['assinatura'] != ChaveFalsa.assinatura(chave, textoRegistrar(t, chave))) {
        return _problema(422, 'entrada-invalida');
      }
      celulares.remove(corpo['substitui_id']);
      celulares.removeWhere((_, c) => !c.expira.isAfter(agora()));
      var id = celulares.entries.where((c) => c.value.chave == chave).firstOrNull?.key;
      if (id == null) {
        if (celulares.length >= 3) return _problema(409, 'limite-de-celulares');
        id = _id('Celular');
        celulares[id] = (chave: chave, expira: agora().add(const Duration(days: 30)), nome: nome);
      }
      if (perderRegistro) {
        perderRegistro = false;
        throw http.ClientException('resposta perdida');
      }
      return _json(201, {
        'id': id,
        'nome': nome,
        'criado_em': agora().toUtc().toIso8601String(),
        'expira_em': celulares[id]!.expira.toUtc().toIso8601String(),
      });
    }
    if (m == 'DELETE' && caminho.startsWith('/api/v1/me/celulares/')) {
      return celulares.remove(caminho.split('/').last) == null
          ? _problema(404, 'celular-nao-encontrado')
          : http.Response('', 204);
    }
    if (caminho.startsWith('/api/v1/me/cameras/')) {
      await travaCamera?.future;
      if (r.headers['X-Senpai-Cliente'] != 'senpai-mobile') return _problema(403, 'so-no-app');
      if (falhaCamera case (final status, final codigo)) return _problema(status, codigo);
      final id = caminho.split('/').last;
      if (m == 'DELETE') {
        cameras.remove(id);
        return http.Response('', 204);
      }
      cameras[id] = corpo as Map<String, dynamic>;
      return _json(200, {'renovar_em_s': 15, 'expira_em': '2026-12-26T12:00:45Z', 'em_uso': cameraEmUso});
    }
    if (m == 'GET' && caminho == '/api/v1/me/consentimentos') return _json(200, consentimentos);
    if (m == 'POST' && caminho == '/api/v1/me/consentimentos') {
      if (corpo['versao_termo'] != versaoTermo) return _problema(409, 'termo-desatualizado');
      final c = {
        'id': _id('consentimento'),
        'finalidade': corpo['finalidade'],
        'versao_termo': corpo['versao_termo'],
        'concedido_em': '2026-12-20T10:00:00Z',
        'revogado_em': null,
      };
      consentimentos.add(c);
      return _json(201, c);
    }
    if (m == 'DELETE' && caminho.startsWith('/api/v1/me/consentimentos/')) {
      final c = consentimentos.where((c) => c['id'] == caminho.split('/').last).firstOrNull;
      if (c == null) return _problema(404, 'nao-encontrado');
      c['revogado_em'] = '2026-12-20T11:00:00Z';
      return http.Response('', 204);
    }
    if (m == 'GET' && caminho == '/api/v1/me/preparacao/ia/uso') {
      return _json(200, {
        'fichas': {'usadas': 1, 'limite': 10},
        'leituras': {'usadas': 0, 'limite': 10},
        'renova_em': '2026-12-21T03:00:00Z',
      });
    }
    if (m == 'POST' && caminho == '/api/v1/me/preparacao/fotos') {
      final id = _id('foto');
      final token = _id('envio');
      fotos[token] = {'id': id, 'sha256': corpo['sha256'], 'tamanho': corpo['tamanho_bytes']};
      return _json(201, {
        'foto': {'id': id, 'situacao': 'aguardando_envio'},
        'envio': {'url': '/api/v1/objetos/$token', 'metodo': 'PUT', 'expira_em': '2026-12-20T10:15:00Z'},
      });
    }
    if (m == 'POST' && caminho.startsWith('/api/v1/me/preparacao/fotos/') && caminho.endsWith('/concluir')) {
      final id = caminho.split('/')[6];
      final foto = fotos.values.where((f) => f['id'] == id).firstOrNull;
      if (foto == null) return _problema(404, 'nao-encontrado');
      if (foto['bytes'] != foto['tamanho']) return _problema(409, 'objeto-divergente');
      return _json(200, {'id': id, 'situacao': 'enviada'});
    }
    if (m == 'POST' && (caminho == '/api/v1/me/preparacao/ia/fichas' || caminho == '/api/v1/me/preparacao/ia/leituras')) {
      if (r.headers['Idempotency-Key'] == null) return _problema(428, 'chave-idempotencia-ausente');
      if (!consentimentos.any((c) => c['finalidade'] == 'preparacao-ia' && c['revogado_em'] == null)) {
        return _problema(403, 'consentimento-ausente');
      }
      if (!iaDisponivel) return _problema(503, 'servidor-ocupado', cabecalhos: {'retry-after': '30'});
      final id = _id('tarefa');
      tarefas[id] = {
        'id': id,
        'tipo': caminho.endsWith('fichas') ? 'ficha' : 'leitura',
        'situacao': 'pendente',
        'pedido': corpo,
      };
      return _json(202, {'id': id, 'situacao': 'pendente'});
    }
    if (m == 'GET' && caminho.startsWith('/api/v1/me/tarefas/')) {
      final tarefa = tarefas[caminho.split('/').last];
      if (tarefa == null) return _problema(404, 'nao-encontrado');
      final n = _consultas[tarefa['id']] = (_consultas[tarefa['id']] ?? 0) + 1;
      if (tarefa['situacao'] == 'cancelada') return _json(200, {'id': tarefa['id'], 'situacao': 'cancelada'});
      if (n < consultasAteConcluir) return _json(200, {'id': tarefa['id'], 'situacao': 'executando'});
      if (falhaIa != null) {
        return _json(200, {'id': tarefa['id'], 'situacao': 'falhou', 'erro': falhaIa});
      }
      return _json(200, {
        'id': tarefa['id'],
        'situacao': 'concluida',
        'resultado': tarefa['tipo'] == 'ficha' ? respostaFicha : respostaLeitura,
      });
    }
    if (m == 'POST' && caminho.startsWith('/api/v1/me/tarefas/') && caminho.endsWith('/cancelar')) {
      tarefas[caminho.split('/')[5]]?['situacao'] = 'cancelada';
      return http.Response('', 204);
    }
    if (caminho == '/api/v1/me/preparacao/backup/versao' && m == 'GET') {
      if (backup == null) return _problema(404, 'nao-encontrado');
      return _json(200, {'versao': '$_versao', 'atualizado_em': '2026-12-20T10:00:00Z'});
    }
    if (caminho == '/api/v1/me/preparacao/backup') {
      if (m == 'GET') {
        if (backup == null) return _problema(404, 'nao-encontrado');
        return _json(200, {'versao': '$_versao', 'atualizado_em': '2026-12-20T10:00:00Z', 'documento': backup});
      }
      if (m == 'PUT') {
        final seNenhum = r.headers['If-None-Match'];
        final seIgual = r.headers['If-Match'];
        if (seNenhum == '*' && backup != null) return _problema(412, 'versao-divergente');
        if (seIgual != null && seIgual != '"$_versao"') return _problema(412, 'versao-divergente');
        if (seNenhum == null && seIgual == null) return _problema(428, 'versao-ausente');
        backup = corpo['documento'] as Map<String, dynamic>;
        _versao++;
        return _json(200, {'versao': '$_versao', 'atualizado_em': '2026-12-20T10:00:00Z'});
      }
    }
    return _problema(404, 'nao-encontrado');
  }

  /// Simula outro celular enviando um backup.
  void outroCelularEnviou(Map<String, dynamic> documento) {
    backup = documento;
    _versao++;
  }
}

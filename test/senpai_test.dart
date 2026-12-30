import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:senpaimobile/pages/treino/conta_senpai_page.dart';
import 'package:senpaimobile/pages/treino/treino_home_page.dart';
import 'package:senpaimobile/pages/welcome_page.dart';
import 'package:senpaimobile/senpai/acesso.dart';
import 'package:senpaimobile/senpai/cliente_senpai.dart';
import 'package:senpaimobile/senpai/cofre.dart';
import 'package:senpaimobile/senpai/config_senpai.dart';
import 'package:senpaimobile/senpai/conta_senpai.dart';
import 'package:senpaimobile/senpai/erros_senpai.dart';
import 'package:senpaimobile/senpai/rotas_senpai.dart';
import 'package:senpaimobile/senpai/senpai_servicos.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/dados/catalogo_inicial.dart';
import 'package:senpaimobile/treino/ia/contrato_ia.dart';
import 'package:senpaimobile/treino/modelos/enums.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/treino/modelos/kendo.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoio/chave_falsa.dart';
import 'apoio/servidor_falso.dart';

final _catalogo = {for (final e in catalogoInicial) e.id: e};

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('configuração', () {
    test('endereço por ambiente: https obrigatório em homologação e prod', () {
      expect(ConfigSenpai.validarUrl('http://192.168.0.10:8080', AmbienteSenpai.dev), isNull);
      expect(ConfigSenpai.validarUrl('http://api.senpai.exemplo', AmbienteSenpai.prod), isNotNull);
      expect(ConfigSenpai.validarUrl('https://api.senpai.exemplo', AmbienteSenpai.prod), isNull);
      expect(ConfigSenpai.validarUrl('ftp://x', AmbienteSenpai.dev), isNotNull);
      expect(ConfigSenpai.validarUrl('192.168.0.10', AmbienteSenpai.dev), isNotNull);
      expect(ConfigSenpai.validarUrl('https://x/?a=1', AmbienteSenpai.dev), isNotNull);
      expect(ConfigSenpai.validarUrl('', AmbienteSenpai.dev), isNotNull);
      expect(AmbienteSenpai.prod.enderecoEditavel, isFalse);
      expect(ConfigSenpai.doBuild().ambiente, AmbienteSenpai.dev);
    });

    test('mantém o caminho base (proxy ou API Gateway)', () {
      final c = ClienteSenpai(
        config: () => ConfigSenpai(AmbienteSenpai.prod, Uri.parse('https://nuvem.exemplo/senpai/')),
        cliente: MockClient((_) async => http.Response('', 204)),
        token: () async => null,
      );
      expect(c.endereco('/api/v1/me').toString(), 'https://nuvem.exemplo/senpai/api/v1/me');
      expect(c.endereco('/api/v1/objetos/abc?x=1').toString(), 'https://nuvem.exemplo/senpai/api/v1/objetos/abc?x=1');
    });

    test('sem servidor configurado, erro claro e nenhuma requisição', () async {
      var chamadas = 0;
      final c = ClienteSenpai(
        config: () => const ConfigSenpai(AmbienteSenpai.dev),
        cliente: MockClient((_) async {
          chamadas++;
          return http.Response('', 204);
        }),
        token: () async => null,
      );
      await expectLater(
          c.chamar(RotasSenpai.eu), throwsA(isA<ErroSenpai>().having((e) => e.tipo, 'tipo', TipoErroSenpai.naoConfigurado)));
      expect(chamadas, 0);
    });
  });

  group('erros RFC 9457', () {
    test('código estável vira mensagem; Retry-After é lido', () {
      final e = ErroSenpai.daResposta(503, {'retry-after': '30'}, {'codigo': 'servidor-ocupado', 'request_id': 'r9'});
      expect(e.tipo, TipoErroSenpai.servidorOcupado);
      expect(e.repetirEm, const Duration(seconds: 30));
      expect(e.requestId, 'r9');
      expect(e.mensagem, contains('ocupado'));
      expect(ErroSenpai.daResposta(401, {}, {'codigo': 'credenciais-invalidas'}).mensagem, contains('senha'));
      expect(ErroSenpai.daResposta(403, {}, {'codigo': 'consentimento-ausente'}).tipo,
          TipoErroSenpai.consentimentoAusente);
      expect(ErroSenpai.daResposta(412, {}, null).tipo, TipoErroSenpai.conflito);
      expect(ErroSenpai.daResposta(500, {}, 'x').mensagem, isNotEmpty);
    });

    test('sem conexão e resposta inválida', () async {
      final c = ClienteSenpai(
        config: () => ConfigSenpai(AmbienteSenpai.dev, Uri.parse('http://pc:8080')),
        cliente: MockClient((_) async => throw const SocketException('sem rede')),
        token: () async => null,
      );
      await expectLater(
          c.chamar(RotasSenpai.eu), throwsA(isA<ErroSenpai>().having((e) => e.tipo, 'tipo', TipoErroSenpai.semConexao)));
    });
  });

  group('conta com MFA', () {
    late ServidorFalso servidor;
    late SenpaiServicos s;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      servidor = ServidorFalso();
      s = SenpaiServicos(
          cofre: CofreMemoria(),
          cliente: servidor.cliente,
          config: ConfigSenpai(AmbienteSenpai.dev, Uri.parse('http://pc:8080')),
          intervaloTarefas: Duration.zero,
          chaveCelular: ChaveFalsa()..temDigital = false);
    });

    test('entra com senha e código; token só no cofre; Bearer nas chamadas', () async {
      expect(await s.conta.entrar(ServidorFalso.email, ServidorFalso.senha), EtapaEntrada.verificarMfa);
      final u = await s.conta.verificarMfa('123 456');
      expect(u.email, ServidorFalso.email);
      expect(await s.conta.conectada(), isTrue);
      final ultima = servidor.requisicoes.last;
      expect(ultima.url.path, '/api/v1/me');
      expect(ultima.headers['Authorization'], startsWith('Bearer sessao-'));
      expect(u.id, 'u1');
      expect(ultima.headers['X-Senpai-Cliente'], clienteSenpai);
      // O login não manda Authorization nem cookie.
      expect(servidor.requisicoes.first.headers.containsKey('Authorization'), isFalse);

      await s.sair();
      expect(await s.conta.conectada(), isFalse);
      expect(servidor.sessoes, isEmpty);
    });

    test('senha errada, código errado e conta sem MFA', () async {
      await expectLater(s.conta.entrar(ServidorFalso.email, 'errada'),
          throwsA(isA<ErroSenpai>().having((e) => e.codigo, 'codigo', 'credenciais-invalidas')));
      await s.conta.entrar(ServidorFalso.email, ServidorFalso.senha);
      await expectLater(s.conta.verificarMfa('000000'),
          throwsA(isA<ErroSenpai>().having((e) => e.codigo, 'codigo', 'codigo-mfa-invalido')));
      expect(await s.conta.conectada(), isFalse);

      servidor.mfaAtivo = false;
      expect(await s.conta.entrar(ServidorFalso.email, ServidorFalso.senha), EtapaEntrada.configurarMfaNoSite);
    });

    test('sessão revogada no servidor: o app esquece a credencial', () async {
      await s.conta.entrar(ServidorFalso.email, ServidorFalso.senha);
      s.usuario.value = await s.conta.verificarMfa(ServidorFalso.codigo);
      servidor.sessoes.clear();
      await expectLater(s.ia.uso(), throwsA(isA<ErroSenpai>()));
      expect(await s.conta.conectada(), isFalse);
      expect(s.usuario.value, isNull);
    });

    test('trocar o servidor sai da conta', () async {
      await s.conta.entrar(ServidorFalso.email, ServidorFalso.senha);
      s.usuario.value = await s.conta.verificarMfa(ServidorFalso.codigo);
      await s.definirUrl('http://outro:8080');
      expect(s.config.urlBase.toString(), 'http://outro:8080');
      expect(await s.conta.conectada(), isFalse);
      expect((await SharedPreferences.getInstance()).getString('senpai.url'), 'http://outro:8080');
    });
  });

  group('contrato da IA', () {
    test('perfil enviado não tem identificação e catálogo omite arquivados', () {
      const perfil = PerfilKendoca(graduacao: '2º dan', restricoes: '  ombro direito  ');
      final p = perfilParaIa(perfil, diasAteShiai: 12);
      expect(p['graduacao'], '2º dan');
      expect(p['restricoes'], 'ombro direito');
      expect(p['dias_ate_shiai'], 12);
      expect(p.keys.any((k) => k.contains('nome') || k.contains('email')), isFalse);

      final arquivado = catalogoInicial.first.copyWith(arquivado: true);
      final c = catalogoParaIa([arquivado, ...catalogoInicial.skip(1)]);
      expect(c.length, catalogoInicial.length - 1);
      expect(c.first.keys, containsAll(['id', 'nome', 'categoria', 'medida', 'unilateral']));
      final pedido = pedidoFicha(pedido: ' treino curto ', foco: FocoKendo.explosao, perfil: p, catalogo: c);
      expect(pedido['versao'], versaoContratoIa);
      expect(pedido['pedido'], 'treino curto');
      expect(pedido['foco'], 'explosao');
    });

    test('ficha gerada é validada: fora do catálogo e fora dos limites saem', () {
      final g = fichaDaResposta({
        'nome': 'Explosão para shiai',
        'explicacao': 'Pliometria antes da força.',
        'avisos': ['Aqueça bem os tornozelos.'],
        'itens': [
          {'exercicio_id': 'cat-salto-caixa', 'objetivo': 'velocidade', 'series': 3, 'alvo': 5, 'descanso_s': 90},
          {'exercicio_id': 'cat-agachamento-bulgaro', 'series': 3, 'alvo': 8, 'faixa_min': 6, 'faixa_max': 8,
            'carga_kg': 12.5, 'descanso_s': 60, 'grupo': 7},
          {'exercicio_id': 'cat-prancha', 'series': 2, 'alvo': 30, 'grupo': 7},
          {'exercicio_id': 'inventado', 'series': 3, 'alvo': 10},
          {'exercicio_id': 'cat-skipping', 'series': 99, 'alvo': 10},
          'lixo',
        ],
      }, _catalogo, agora: DateTime(2026, 12, 20));
      expect(g.ficha.ficha.origem, OrigemFicha.ia);
      expect(g.ficha.ficha.nome, 'Explosão para shiai');
      expect(g.explicacao, contains('Pliometria'));
      expect(g.ficha.itens.map((i) => i.exercicioId), ['cat-salto-caixa', 'cat-agachamento-bulgaro', 'cat-prancha']);
      expect(g.ficha.itens[1].faixaMin, 6);
      expect(g.ficha.itens[1].cargaKg, 12.5);
      // Grupo 7 vira bi-set 1.
      expect(g.ficha.itens[1].grupo, 1);
      expect(g.ficha.itens[2].grupo, 1);
      expect(g.ficha.itens[2].objetivo, ObjetivoItem.resistencia);
      expect(g.avisos, hasLength(3));
      expect(g.avisos.join(' '), contains('fora do catálogo'));
      expect(g.avisos.join(' '), contains('retirado'));
      for (final i in g.ficha.itens) {
        expect(i.validar(), isNull);
        expect(i.fichaId, g.ficha.ficha.id);
      }
    });

    test('ficha sem nada válido é recusada; valores ausentes usam o padrão', () {
      expect(() => fichaDaResposta({'itens': [{'exercicio_id': 'x'}]}, _catalogo), throwsFormatException);
      expect(() => fichaDaResposta({}, _catalogo), throwsFormatException);
      final g = fichaDaResposta({
        'nome': '',
        'itens': [{'exercicio_id': 'cat-remada'}],
      }, _catalogo, foco: FocoKendo.core);
      expect(g.ficha.ficha.nome, 'Treino com IA');
      expect(g.ficha.ficha.foco, FocoKendo.core);
      expect(g.ficha.itens.single.series, greaterThan(0));
    });

    test('mais de 12 itens: os excedentes saem', () {
      final g = fichaDaResposta({
        'itens': [for (var i = 0; i < 15; i++) {'exercicio_id': 'cat-prancha', 'series': 2, 'alvo': 30}],
      }, _catalogo);
      expect(g.ficha.itens, hasLength(maxItensIa));
      expect(g.avisos.single, contains('excedentes'));
    });

    test('leitura da IA vira a mesma revisão do leitor do aparelho', () {
      final l = leituraDaResposta({
        'titulo': 'Treino B',
        'itens': [
          {'texto_original': 'Remada curvada 3x10 20kg', 'nome_lido': 'Remada curvada', 'exercicio_id': 'cat-remada',
            'series': 3, 'alvo': 10, 'carga_kg': 20, 'confianca': 0.95},
          {'texto_original': 'Giro com medicine ball 3x12', 'nome_lido': 'Giro com medicine ball', 'exercicio_id': null,
            'series': 3, 'alvo': 12, 'confianca': 0.5, 'grupo': 4},
          {'texto_original': 'Prancha', 'nome_lido': 'Prancha', 'exercicio_id': 'cat-prancha', 'series': 500,
            'grupo': 4},
        ],
        'ignoradas': ['Academia Exemplo'],
        'varias_fichas': false,
      }, _catalogo);
      expect(l.titulo, 'Treino B');
      expect(l.ignoradas, ['Academia Exemplo']);
      expect(l.itens, hasLength(3));
      expect(l.itens[0].exercicio?.id, 'cat-remada');
      expect(l.itens[0].cargaKg, 20);
      expect(l.itens[0].duvidas, isEmpty);
      expect(l.itens[1].exercicio, isNull);
      expect(l.itens[1].duvidas.join(' '), contains('não reconhecido'));
      expect(l.itens[1].duvidas.join(' '), contains('incerta'));
      expect(l.itens[1].grupo, 1);
      expect(l.itens[2].grupo, 1);
      expect(l.itens[2].series, isNull);
      expect(l.itens[2].duvidas.join(' '), contains('fora do esperado'));
    });
  });

  group('IA pelo servidor', () {
    late ServidorFalso servidor;
    late SenpaiServicos s;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      servidor = ServidorFalso()..consultasAteConcluir = 2;
      s = SenpaiServicos(
          cofre: CofreMemoria(),
          cliente: servidor.cliente,
          config: ConfigSenpai(AmbienteSenpai.dev, Uri.parse('http://pc:8080')),
          intervaloTarefas: Duration.zero,
          chaveCelular: ChaveFalsa()..temDigital = false);
      await s.conta.entrar(ServidorFalso.email, ServidorFalso.senha);
      await s.conta.verificarMfa(ServidorFalso.codigo);
    });

    test('consentimento com versão do termo; sem ele, o servidor recusa', () async {
      expect(await s.ia.temConsentimento(), isFalse);
      await expectLater(s.ia.gerarFicha({'versao': 1}),
          throwsA(isA<ErroSenpai>().having((e) => e.tipo, 'tipo', TipoErroSenpai.consentimentoAusente)));
      await s.ia.consentir();
      expect(servidor.consentimentos.single['versao_termo'], '2026-12-21-rascunho');
      expect(await s.ia.temConsentimento(), isTrue);
      await s.ia.revogarConsentimento();
      expect(await s.ia.temConsentimento(), isFalse);
      final uso = await s.ia.uso();
      expect(uso.fichasLimite, 10);
      expect(uso.renovaEm, isNotNull);
    });

    test('termo vem do servidor, com a versão de lá', () async {
      final t = await s.ia.termo();
      expect((t.versao, t.titulo, t.rascunho), ('2026-12-21-rascunho', 'Preparação física com IA', true));
      expect(t.texto, contains('foto da ficha'));
      // Buscado uma vez por execução; a rota é pública.
      await s.ia.termo();
      final pedidos = servidor.requisicoes.where((q) => q.url.path == '/api/v1/termos').toList();
      expect(pedidos, hasLength(1));
      expect(pedidos.single.headers['Authorization'], isNull);
    });

    test('termo mudou: o consentimento antigo não vale e autorizar usa a versão nova', () async {
      await s.ia.consentir();
      expect(await s.ia.temConsentimento(), isTrue);
      // O servidor publica uma versão nova do termo; o app ainda guarda a antiga.
      servidor.versaoTermo = '2027-01-10-rascunho';
      await expectLater(
          s.ia.consentir(), throwsA(isA<ErroSenpai>().having((e) => e.codigo, 'codigo', 'termo-desatualizado')));
      // Depois do 409, o app já tem o termo novo: o consentimento antigo não conta mais.
      expect((await s.ia.termo()).versao, '2027-01-10-rascunho');
      expect(await s.ia.temConsentimento(), isFalse);
      await s.ia.consentir();
      expect(await s.ia.temConsentimento(), isTrue);
      // Retirar revoga todos os vigentes, de qualquer versão.
      await s.ia.revogarConsentimento();
      expect(servidor.consentimentos.where((c) => c['revogado_em'] == null), isEmpty);
      expect(servidor.consentimentos, hasLength(2));
    });

    test('sem o termo no servidor, não dá para autorizar', () async {
      servidor.termosDisponiveis = false;
      await expectLater(s.ia.temConsentimento(), throwsA(isA<ErroSenpai>()));
      await expectLater(s.ia.consentir(), throwsA(isA<ErroSenpai>()));
      expect(servidor.consentimentos, isEmpty);
    });

    test('termo incompleto na resposta é recusado', () {
      expect(
          TermoIa.daLista([
            {'chave': 'preparacao-ia', 'publico': 'titular', 'versao': '', 'titulo': 'T', 'texto': 'x'}
          ]),
          isNull);
      expect(
          TermoIa.daLista([
            {'chave': 'preparacao-ia', 'publico': 'responsavel', 'versao': 'v', 'titulo': 'T', 'texto': 'x'}
          ]),
          isNull);
      expect(TermoIa.daLista({'chave': 'preparacao-ia'}), isNull);
    });

    test('gerar ficha: tarefa com Idempotency-Key, consulta até concluir', () async {
      await s.ia.consentir();
      servidor.respostaFicha = {'nome': 'X', 'itens': [{'exercicio_id': 'cat-prancha'}]};
      final etapas = <String>[];
      final r = await s.tarefas.executar(RotasSenpai.gerarFicha, {'versao': 1}, aoMudar: etapas.add);
      expect(r['nome'], 'X');
      final post = servidor.requisicoes.firstWhere((q) => q.url.path.endsWith('/ia/fichas'));
      expect(post.headers['Idempotency-Key'], isNotEmpty);
      expect(etapas, isNotEmpty);
      expect(servidor.requisicoes.where((q) => q.url.path.startsWith('/api/v1/me/tarefas/')), hasLength(2));
    });

    test('falha da IA, servidor ocupado e cancelamento', () async {
      await s.ia.consentir();
      servidor.falhaIa = 'ia-indisponivel';
      await expectLater(s.tarefas.executar(RotasSenpai.gerarFicha, {}),
          throwsA(isA<ErroSenpai>().having((e) => e.mensagem, 'mensagem', contains('indisponível'))));

      servidor.iaDisponivel = false;
      await expectLater(s.tarefas.executar(RotasSenpai.gerarFicha, {}),
          throwsA(isA<ErroSenpai>().having((e) => e.repetirEm, 'repetirEm', const Duration(seconds: 30))));

      servidor
        ..iaDisponivel = true
        ..falhaIa = null
        ..consultasAteConcluir = 99;
      final cancelado = ValueNotifier(true);
      await expectLater(s.tarefas.executar(RotasSenpai.gerarFicha, {}, cancelado: cancelado),
          throwsA(isA<ErroSenpai>().having((e) => e.tipo, 'tipo', TipoErroSenpai.cancelado)));
      expect(servidor.tarefas.values.last['situacao'], 'cancelada');
    });

    test('ler foto: declarar, enviar pela URL temporária, concluir e ler', () async {
      await s.ia.consentir();
      servidor
        ..consultasAteConcluir = 1
        ..respostaLeitura = {'itens': [{'nome_lido': 'Prancha', 'exercicio_id': 'cat-prancha', 'series': 3, 'alvo': 30}]};
      final bytes = List<int>.generate(2048, (i) => i % 256);
      final r = await s.ia.lerFoto(bytes, catalogoParaIa(catalogoInicial));
      expect((r['itens'] as List).single['exercicio_id'], 'cat-prancha');
      final caminhos = servidor.requisicoes.map((q) => '${q.method} ${q.url.path}').toList();
      final i = caminhos.indexOf('POST /api/v1/me/preparacao/fotos');
      expect(caminhos[i + 1], startsWith('PUT /api/v1/objetos/'));
      expect(caminhos[i + 2], endsWith('/concluir'));
      expect(caminhos[i + 3], 'POST /api/v1/me/preparacao/ia/leituras');
      // A URL temporária não leva a credencial.
      expect(servidor.requisicoes[i + 1].headers.containsKey('Authorization'), isFalse);
      final declarada = jsonDecode(servidor.requisicoes[i].body);
      expect(declarada['tamanho_bytes'], 2048);
      expect(declarada['sha256'], hasLength(64));
      final pedido = servidor.tarefas.values.last['pedido'] as Map;
      expect(pedido['foto_id'], startsWith('foto-'));
      expect(pedido.containsKey('perfil'), isFalse);
    });
  });

  group('backup na nuvem', () {
    late ServidorFalso servidor;
    late SenpaiServicos s;
    late TreinoServicos t;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      t = TreinoServicos(BancoTreino(NativeDatabase.memory()));
      TreinoServicos.usar(t);
      servidor = ServidorFalso();
      s = SenpaiServicos(
          cofre: CofreMemoria(),
          cliente: servidor.cliente,
          config: ConfigSenpai(AmbienteSenpai.dev, Uri.parse('http://pc:8080')),
          intervaloTarefas: Duration.zero,
          chaveCelular: ChaveFalsa()..temDigital = false);
      await s.conta.entrar(ServidorFalso.email, ServidorFalso.senha);
      await s.conta.verificarMfa(ServidorFalso.codigo);
    });

    tearDown(() => t.banco.close());

    Future<void> criarFicha(String id, String nome) => t.fichas.salvar(FichaCompleta(
          FichaTreino(id: id, nome: nome, criadaEm: DateTime(2026)),
          [ItemFicha(id: '$id-i', fichaId: id, exercicioId: 'cat-prancha', ordem: 0,
              objetivo: ObjetivoItem.resistencia, series: 2, alvo: 30, descansoS: 30)],
        ));

    test('primeiro envio, depois envio com If-Match', () async {
      expect(await s.backup.versaoNaNuvem(), isNull);
      await criarFicha('f1', 'Treino A');
      final v1 = await s.backup.enviar();
      expect(servidor.requisicoes.last.headers['If-None-Match'], '*');
      expect((servidor.backup!['formato']), 'senpai.treino');
      final v2 = await s.backup.enviar();
      expect(servidor.requisicoes.last.headers['If-Match'], '"${v1.versao}"');
      expect(v2.versao, isNot(v1.versao));
      expect(await s.backup.sincronizadoEm(), isNotNull);
    });

    test('outro celular enviou: conflito, e substituir resolve', () async {
      await criarFicha('f1', 'Treino A');
      await s.backup.enviar();
      servidor.outroCelularEnviou(servidor.backup!);
      await expectLater(
          s.backup.enviar(), throwsA(isA<ErroSenpai>().having((e) => e.tipo, 'tipo', TipoErroSenpai.conflito)));
      await s.backup.enviar(substituir: true);
    });

    test('baixar junta com os dados do celular sem apagar nada', () async {
      await criarFicha('f1', 'Treino A');
      await s.backup.enviar();
      final documento = Map<String, dynamic>.from(servidor.backup!);
      await t.fichas.excluir('f1');
      await criarFicha('f2', 'Treino B');
      servidor.outroCelularEnviou(documento);
      final r = await s.backup.baixar();
      expect(r.fichas, 1);
      final nomes = (await t.fichas.listar()).map((f) => f.nome).toSet();
      expect(nomes, {'Treino A', 'Treino B'});
      expect(await s.backup.versaoLocal(), isNotNull);
    });
  });

  group('rotas e o OpenAPI do Senpai-MS', () {
    final copia = jsonDecode(File('contratos/senpai-ms/rotas-openapi.json').readAsStringSync()) as Map<String, dynamic>;
    final rotas = (copia['rotas'] as List).cast<String>().toSet();

    test('as rotas "existentes" estão no OpenAPI copiado', () {
      for (final r in RotasSenpai.todas.where((r) => r.situacao == SituacaoRota.existente)) {
        expect(rotas, contains(r.toString()), reason: '$r não está no OpenAPI do Senpai-MS');
      }
    });

    test('as rotas "propostas" ainda não existem (ao implementar, mude a situação)', () {
      for (final r in RotasSenpai.todas.where((r) => r.situacao == SituacaoRota.proposta)) {
        expect(rotas, isNot(contains(r.toString())), reason: '$r já existe: marque como existente');
      }
    });

    test('caminhos com parâmetros são codificados', () {
      expect(RotasSenpai.tarefa.com({'tarefa_id': 'a/b'}), '/api/v1/me/tarefas/a%2Fb');
    });
  });

  group('tela Conta SenpAI', () {
    late ServidorFalso servidor;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      servidor = ServidorFalso();
      SenpaiServicos.usar(SenpaiServicos(
          cofre: CofreMemoria(),
          cliente: servidor.cliente,
          config: ConfigSenpai(AmbienteSenpai.dev, Uri.parse('http://pc:8080')),
          intervaloTarefas: Duration.zero,
          chaveCelular: ChaveFalsa()..temDigital = false,
          derivar: (senha, sal, voltas) async => pbkdf2(senha, sal, 1)));
    });

    tearDown(() => SenpaiServicos.usar(null));

    testWidgets('entra com MFA, autoriza a IA e sai', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: ContaSenpaiPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CONECTAR'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('email')), ServidorFalso.email);
      await tester.enterText(find.byKey(const Key('senha')), ServidorFalso.senha);
      await tester.tap(find.widgetWithText(FilledButton, 'ENTRAR'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('codigo')), ServidorFalso.codigo);
      await tester.tap(find.text('VERIFICAR'));
      await tester.pumpAndSettle();
      expect(find.text('Kendoca'), findsOneWidget);
      expect(find.text('Não autorizado'), findsOneWidget);

      await tester.ensureVisible(find.byType(Switch).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).last);
      await tester.pumpAndSettle();
      expect(find.text('Preparação física com IA'), findsOneWidget);
      await tester.tap(find.text('AUTORIZO'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Autorizado'), findsOneWidget);
      expect(servidor.consentimentos, hasLength(1));

      await tester.ensureVisible(find.text('SAIR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SAIR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SAIR').last);
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(await SenpaiServicos.instancia.conta.conectada(), isFalse);
    });
  });

  group('Montar com IA pela tela', () {
    late ServidorFalso servidor;
    late TreinoServicos t;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      t = TreinoServicos(BancoTreino(NativeDatabase.memory()));
      TreinoServicos.usar(t);
      servidor = ServidorFalso()
        ..respostaFicha = {
          'nome': 'Explosão IA',
          'explicacao': 'Saltos antes da força.',
          'itens': [
            {'exercicio_id': 'cat-salto-caixa', 'objetivo': 'velocidade', 'series': 3, 'alvo': 5, 'descanso_s': 90},
            {'exercicio_id': 'nao-existe'},
          ],
        };
      final s = SenpaiServicos(
          cofre: CofreMemoria(),
          cliente: servidor.cliente,
          config: ConfigSenpai(AmbienteSenpai.dev, Uri.parse('http://pc:8080')),
          intervaloTarefas: Duration.zero,
          chaveCelular: ChaveFalsa()..temDigital = false);
      SenpaiServicos.usar(s);
    });

    tearDown(() => SenpaiServicos.usar(null));

    testWidgets('pede, autoriza, revisa e salva', (tester) async {
      final s = SenpaiServicos.instancia;
      await tester.runAsync(() async {
        await s.conta.entrar(ServidorFalso.email, ServidorFalso.senha);
        await s.conta.verificarMfa(ServidorFalso.codigo);
      });
      await tester.pumpWidget(const MaterialApp(home: TreinoHomePage(abaInicial: 1)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Nova ficha'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Montar com IA'));
      await tester.pumpAndSettle();

      expect(find.text('Preparação física com IA'), findsOneWidget);
      await tester.tap(find.text('AUTORIZO'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('pedido')), 'treino de explosão');
      await tester.tap(find.text('MONTAR'));
      await tester.pumpAndSettle();

      expect(find.text('Saltos antes da força.'), findsOneWidget);
      expect(find.textContaining('fora do catálogo'), findsOneWidget);
      await tester.tap(find.text('REVISAR'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Salvar'));
      await tester.pumpAndSettle();

      final fichas = await t.fichas.listar();
      expect(fichas.single.nome, 'Explosão IA');
      expect(fichas.single.origem, OrigemFicha.ia);
      final pedido = servidor.tarefas.values.single['pedido'] as Map;
      expect(pedido['pedido'], 'treino de explosão');
      expect(pedido['perfil'], isA<Map>());

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await t.banco.close();
    });
  });
}

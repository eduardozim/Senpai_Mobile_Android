import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:senpaimobile/pages/configuracoes_page.dart';
import 'package:senpaimobile/senpai/anuncio_camera.dart';
import 'package:senpaimobile/senpai/canal_camera.dart';
import 'package:senpaimobile/senpai/cofre.dart';
import 'package:senpaimobile/senpai/config_senpai.dart';
import 'package:senpaimobile/senpai/conta_senpai.dart';
import 'package:senpaimobile/senpai/senpai_servicos.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoio/servidor_falso.dart';

const _id = '11111111-1111-4111-8111-111111111111';

class _Aparelho implements AparelhoCamera {
  @override
  Future<String> id() async => _id;
  @override
  Future<String> modelo() async => 'motorola edge 50 pro';
}

const _pronta = CameraLigada(EstadoCamera.pronta, '192.168.0.30', 8554);
const _pausada = CameraLigada(EstadoCamera.pausada, '192.168.0.30', 8554);

void main() {
  late ServidorFalso servidor;
  late CofreMemoria cofre;
  late SenpaiServicos s;
  late AnuncioCamera camera;

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  SenpaiServicos servicos({http.Client? cliente, Uri? url}) => SenpaiServicos(
        cofre: cofre,
        cliente: cliente ?? servidor.cliente,
        config: ConfigSenpai(AmbienteSenpai.dev, url),
        aparelhoCamera: _Aparelho(),
      );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    servidor = ServidorFalso()..sessoes['t1'] = 'ativa';
    cofre = CofreMemoria()..valores[ContaSenpai.chaveToken] = 't1';
    s = servicos(url: Uri.parse('http://pc:8080'));
    camera = s.camera;
    SenpaiServicos.usar(s);
  });

  tearDown(() => SenpaiServicos.usar(null));

  List<String> pedidos() => [
        for (final r in servidor.requisicoes)
          if (r.url.path.startsWith('/api/v1/me/cameras/')) r.method
      ];

  Future<void> desligar(WidgetTester tester) async {
    await camera.mudar(null);
    await tester.pump();
  }

  testWidgets('anuncia ao ligar, renova no prazo do servidor e apaga ao parar', (tester) async {
    await camera.mudar(_pronta);
    expect(servidor.cameras[_id],
        {'nome': 'motorola edge 50 pro', 'estado': 'pronta', 'ip': '192.168.0.30', 'porta': 8554});
    expect(servidor.requisicoes.last.headers['Authorization'], 'Bearer t1');
    expect(camera.situacao.value, AnuncioCamera.pronta);

    await tester.pump(const Duration(seconds: 14));
    expect(pedidos(), ['PUT']);
    servidor.cameraEmUso = true;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(pedidos(), ['PUT', 'PUT']);
    expect(camera.situacao.value, AnuncioCamera.emUso);

    await desligar(tester);
    expect(pedidos(), ['PUT', 'PUT', 'DELETE']);
    expect(servidor.cameras, isEmpty);
    expect(camera.situacao.value, '');
    await tester.pump(const Duration(minutes: 1));
    expect(pedidos(), hasLength(3));
  });

  testWidgets('pausa, volta e IP novo são anunciados na hora', (tester) async {
    await camera.mudar(_pronta);
    await camera.mudar(_pausada);
    expect(servidor.cameras[_id]!['estado'], 'pausada');
    await camera.mudar(const CameraLigada(EstadoCamera.pronta, '192.168.0.77', 8554));
    expect(servidor.cameras[_id]!['estado'], 'pronta');
    expect(servidor.cameras[_id]!['ip'], '192.168.0.77');
    expect(pedidos(), ['PUT', 'PUT', 'PUT']);
    await desligar(tester);
  });

  testWidgets('parar com um anúncio a caminho: o DELETE sai por último', (tester) async {
    final trava = servidor.travaCamera = Completer<void>();
    unawaited(camera.mudar(_pronta));
    await tester.pump();
    unawaited(camera.mudar(_pausada));
    unawaited(camera.mudar(null));
    await tester.pump();
    expect(pedidos(), ['PUT']);
    trava.complete();
    await tester.pump();
    await tester.pump();
    expect(pedidos(), ['PUT', 'DELETE']);
    expect(servidor.cameras, isEmpty);
    await tester.pump(const Duration(minutes: 1));
    expect(pedidos(), hasLength(2));
  });

  testWidgets('sem conta ou sem servidor: não chama nada e avisa', (tester) async {
    cofre.valores.clear();
    await camera.mudar(_pronta);
    expect(camera.situacao.value, AnuncioCamera.semConta);
    final semServidor = servicos().camera;
    await semServidor.mudar(_pronta);
    expect(semServidor.situacao.value, AnuncioCamera.semConta);
    await desligar(tester);
    await semServidor.mudar(null);
    expect(servidor.requisicoes, isEmpty);
  });

  testWidgets('sessão vencida: pede para entrar e para de tentar', (tester) async {
    servidor.sessoes.clear();
    await camera.mudar(_pronta);
    expect(camera.situacao.value, AnuncioCamera.semConta);
    expect(await s.conta.conectada(), isFalse);
    await tester.pump(const Duration(minutes: 2));
    expect(pedidos(), ['PUT']);
    await desligar(tester);
  });

  testWidgets('erros do servidor: mostra o motivo, insiste e se recupera', (tester) async {
    const casos = {
      (409, 'limite-cameras'): 'A conta já tem 4 celulares ligados',
      (422, 'endereco-recusado'): 'O SenpAI não aceita câmeras desta rede Wi-Fi',
      (403, 'so-no-app'): 'O SenpAI está sem o acesso do app ligado',
      (503, 'gateway-indisponivel'): AnuncioCamera.semConexao,
    };
    for (final MapEntry(key: falha, value: frase) in casos.entries) {
      servidor.falhaCamera = falha;
      await camera.mudar(_pronta);
      expect(camera.situacao.value, frase);
      servidor.falhaCamera = null;
      await tester.pump(const Duration(seconds: 15));
      await tester.pump();
      expect(camera.situacao.value, AnuncioCamera.pronta, reason: '$falha');
      await desligar(tester);
    }
  });

  testWidgets('servidor que não responde: desiste do pedido e tenta de novo', (tester) async {
    final trava = servidor.travaCamera = Completer<void>();
    unawaited(camera.mudar(_pronta));
    await tester.pump(const Duration(seconds: 8));
    await tester.pump();
    expect(camera.situacao.value, AnuncioCamera.semConexao);
    trava.complete();
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(camera.situacao.value, AnuncioCamera.pronta);
    await desligar(tester);
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('sem Wi-Fi não anuncia 0.0.0.0', (tester) async {
    await camera.mudar(_pronta);
    await camera.mudar(const CameraLigada(EstadoCamera.pronta, '0.0.0.0', 8554));
    expect(camera.situacao.value, AnuncioCamera.semConexao);
    expect(pedidos(), ['PUT']);
    await desligar(tester);
  });

  test('nome: limpo, com até 40 caracteres, e vazio volta ao modelo', () async {
    expect(AnuncioCamera.limparNome('  Moto \n do\u0000  Edu\u200b '), 'Moto do Edu');
    expect(AnuncioCamera.limparNome('é' * 50).runes, hasLength(40));
    expect(AnuncioCamera.limparNome('😀' * 50).runes, hasLength(40));
    await camera.definirNome('Fundo do dojo');
    expect(await camera.nome(), 'Fundo do dojo');
    await camera.definirNome('  ');
    expect(await camera.nome(), 'motorola edge 50 pro');
  });

  testWidgets('o aviso da tela nativa chega ao servidor, e a situação volta', (tester) async {
    final chamadas = <MethodCall>[];
    final mensageiro = tester.binding.defaultBinaryMessenger;
    mensageiro.setMockMethodCallHandler(CanalCamera.canal, (c) async {
      chamadas.add(c);
      return null;
    });
    addTearDown(() => mensageiro.setMockMethodCallHandler(CanalCamera.canal, null));
    Future<void> avisar(String estado) async {
      await mensageiro.handlePlatformMessage(
          CanalCamera.canal.name,
          const StandardMethodCodec()
              .encodeMethodCall(MethodCall('cameraMudou', {'estado': estado, 'ip': '192.168.0.30', 'porta': 8554})),
          (_) {});
      await tester.pump();
      await tester.pump();
    }

    // Abrir de novo não pode duplicar os avisos.
    await CanalCamera.abrir();
    await CanalCamera.abrir();
    expect(chamadas.map((c) => c.method), ['openRtspCamera', 'openRtspCamera']);
    chamadas.clear();
    await avisar('pronta');
    expect(servidor.cameras, contains(_id));
    expect(chamadas.map((c) => c.arguments), [AnuncioCamera.conectando, AnuncioCamera.pronta]);
    await avisar('desligada');
    expect(servidor.cameras, isEmpty);
    expect(chamadas.last.arguments, '');
  });

  testWidgets('Configurações: troca o nome do celular', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ConfiguracoesPage()));
    await tester.pumpAndSettle();
    expect(find.text('motorola edge 50 pro'), findsOneWidget);
    await tester.tap(find.text('Nome deste celular'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Câmera do fundo');
    await tester.tap(find.text('SALVAR'));
    await tester.pumpAndSettle();
    expect(find.text('Câmera do fundo'), findsOneWidget);
    expect(await camera.nome(), 'Câmera do fundo');
  });
}

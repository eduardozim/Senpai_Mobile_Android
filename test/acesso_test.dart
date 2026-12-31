import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:senpaimobile/main.dart';
import 'package:senpaimobile/pages/entrada_page.dart';
import 'package:senpaimobile/pages/menu_page.dart';
import 'package:senpaimobile/pages/treino/relogio_page.dart';
import 'package:senpaimobile/pages/welcome_page.dart';
import 'package:senpaimobile/senpai/acesso.dart';
import 'package:senpaimobile/senpai/cofre.dart';
import 'package:senpaimobile/senpai/config_senpai.dart';
import 'package:senpaimobile/senpai/erros_senpai.dart';
import 'package:senpaimobile/senpai/senpai_servicos.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/dados/catalogo_inicial.dart';
import 'package:senpaimobile/treino/modelos/ficha.dart';
import 'package:senpaimobile/pages/treino/agenda_aba.dart';
import 'package:senpaimobile/pages/treino/treino_home_page.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoio/chave_falsa.dart';
import 'apoio/servidor_falso.dart';

const _email = ServidorFalso.email, _senha = ServidorFalso.senha, _codigo = ServidorFalso.codigo;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late ServidorFalso servidor;
  late CofreMemoria cofre;
  late DateTime agora;
  late SenpaiServicos s;

  // Outra instância com o mesmo cofre: o app foi fechado e aberto de novo.
  SenpaiServicos abrir() => SenpaiServicos(
        cofre: cofre,
        cliente: servidor.cliente,
        config: ConfigSenpai(AmbienteSenpai.dev, Uri.parse('http://pc:8080')),
        intervaloTarefas: Duration.zero,
        chaveCelular: ChaveFalsa()..temDigital = false,
        agora: () => agora,
        derivar: (senha, sal, voltas) async => pbkdf2(senha, sal, 1),
      );

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    servidor = ServidorFalso();
    cofre = CofreMemoria();
    agora = DateTime(2026, 12, 27, 10);
    s = abrir();
  });

  void passar(Duration d) => agora = agora.add(d);
  Matcher recusa(String codigo) => throwsA(isA<ErroSenpai>().having((e) => e.codigo, 'codigo', codigo));

  Future<void> primeiroLogin() async {
    expect(await s.acesso.entrar(_email, _senha), PassoEntrada.pedirCodigo);
    await s.acesso.verificarCodigo(_codigo, _senha);
  }

  test('PBKDF2-HMAC-SHA256 confere com os vetores conhecidos', () {
    String hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    expect(hex(pbkdf2('password', 'salt'.codeUnits, 1)),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b');
    expect(hex(pbkdf2('password', 'salt'.codeUnits, 4096)),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a');
  });

  group('tempo sem uso', () {
    test('primeira vez: senha e MFA, e a senha não fica guardada', () async {
      expect(await s.acesso.entrarDireto(), isFalse);
      await primeiroLogin();
      expect(s.acesso.bloqueado, isFalse);
      expect(cofre.valores.values.any((v) => v.contains(_senha)), isFalse);
    });

    test('menos de 15 min, nada; de 15 min a 1 h, senha; depois, senha e MFA', () async {
      await primeiroLogin();
      passar(const Duration(minutes: 14, seconds: 59));
      s.acesso.conferir();
      expect(s.acesso.bloqueado, isFalse);

      passar(const Duration(seconds: 1));
      s.acesso.conferir();
      expect(s.acesso.bloqueado, isTrue);
      expect(s.acesso.bastaSenha, isTrue);
      await expectLater(s.acesso.entrar('', 'errada'), recusa('credenciais-invalidas'));
      expect(s.acesso.bloqueado, isTrue);
      expect(await s.acesso.entrar('', _senha), PassoEntrada.liberado);
      expect(s.acesso.bloqueado, isFalse);

      passar(const Duration(hours: 1));
      s.acesso.conferir();
      // Tocar na tela bloqueada não conta como uso.
      s.acesso.usar();
      expect(s.acesso.bastaSenha, isFalse);
      expect(await s.acesso.entrar(_email, _senha), PassoEntrada.pedirCodigo);
      expect(s.acesso.bloqueado, isTrue);
      await s.acesso.verificarCodigo(_codigo, _senha);
      expect(s.acesso.bloqueado, isFalse);
    });

    test('usar o app adia o bloqueio', () async {
      await primeiroLogin();
      for (var i = 0; i < 10; i++) {
        passar(const Duration(minutes: 10));
        s.acesso
          ..conferir()
          ..usar();
      }
      expect(s.acesso.bloqueado, isFalse);
    });

    test('vale também com o app fechado', () async {
      await primeiroLogin();
      passar(const Duration(minutes: 10));
      s = abrir();
      expect(await s.acesso.entrarDireto(), isTrue);
      passar(const Duration(minutes: 20));
      s = abrir();
      expect(await s.acesso.entrarDireto(), isFalse);
      expect(s.acesso.bastaSenha, isTrue);
      passar(const Duration(hours: 1));
      expect(s.acesso.bastaSenha, isFalse);
    });

    test('relógio atrasado não prolonga o acesso', () async {
      await primeiroLogin();
      passar(const Duration(hours: -5));
      expect(await abrir().acesso.entrarDireto(), isFalse);
    });

    test('sair pede senha e MFA mesmo logo depois', () async {
      await primeiroLogin();
      await s.acesso.sair();
      expect(servidor.sessoes.values.where((e) => e == 'ativa'), isEmpty);
      s = abrir();
      expect(await s.acesso.entrarDireto(), isFalse);
      expect(s.acesso.bastaSenha, isFalse);
    });

    test('em uso, o servidor é avisado a cada 10 min', () async {
      await primeiroLogin();
      s.acesso.conferir();
      await pumpEventQueue();
      final antes = servidor.requisicoes.length;
      passar(const Duration(minutes: 9));
      s.acesso
        ..usar()
        ..conferir();
      await pumpEventQueue();
      expect(servidor.requisicoes.length, antes);
      passar(const Duration(minutes: 1));
      s.acesso.conferir();
      await pumpEventQueue();
      expect(servidor.requisicoes.length, antes + 1);
    });
  });

  group('em andamento', () {
    test('o treino segura o bloqueio, e terminar conta como uso', () async {
      await primeiroLogin();
      s.acesso.ocupar('treino');
      passar(const Duration(minutes: 50));
      s.acesso.conferir();
      expect(s.acesso.bloqueado, isFalse);
      s.acesso.desocupar('treino');
      passar(const Duration(minutes: 14));
      s.acesso.conferir();
      expect(s.acesso.bloqueado, isFalse);
      passar(const Duration(minutes: 1));
      s.acesso.conferir();
      expect(s.acesso.bloqueado, isTrue);
    });

    test('treino esquecido aberto bloqueia em 3 h; câmera transmitindo, não', () async {
      await primeiroLogin();
      s.acesso.ocupar('camera', semLimite: true);
      s.acesso.ocupar('treino');
      passar(const Duration(hours: 5));
      s.acesso.conferir();
      expect(s.acesso.bloqueado, isFalse);
      s.acesso.desocupar('camera');
      passar(const Duration(hours: 3));
      // Repetir o aviso não conta como uso.
      s.acesso
        ..ocupar('treino')
        ..conferir();
      expect(s.acesso.bloqueado, isTrue);
    });
  });

  group('sem servidor', () {
    test('a primeira entrada exige o servidor', () async {
      servidor.foraDoAr = true;
      await expectLater(s.acesso.entrar(_email, _senha),
          throwsA(isA<ErroSenpai>().having((e) => e.tipo, 'tipo', TipoErroSenpai.semConexao)));
      expect(await s.acesso.entrarDireto(), isFalse);
    });

    test('servidor sem o modo do app: a mensagem diz o motivo', () async {
      servidor.acessoDoApp = false;
      await expectLater(
          s.acesso.entrar(_email, _senha),
          throwsA(isA<ErroSenpai>()
              .having((e) => e.mensagem, 'mensagem', 'O servidor está sem o acesso do app ligado.')));
      expect(await s.acesso.entrarDireto(), isFalse);
    });

    test('até 1 h, a senha basta e a conta continua', () async {
      await primeiroLogin();
      passar(const Duration(minutes: 20));
      s.acesso.conferir();
      servidor.foraDoAr = true;
      await expectLater(s.acesso.entrar('', 'errada'), recusa('credenciais-invalidas'));
      expect(await s.acesso.entrar('', _senha), PassoEntrada.liberado);
      expect(s.usuario.value, isNotNull);
    });

    test('sessão encerrada no servidor: pede o MFA em vez de abrir desconectado', () async {
      await primeiroLogin();
      passar(const Duration(minutes: 20));
      servidor.sessoes.clear();
      s = abrir();
      expect(await s.acesso.entrarDireto(), isFalse);
      expect(s.acesso.bastaSenha, isTrue);
      expect(await s.acesso.entrar('', _senha), PassoEntrada.pedirCodigo);
      expect(await s.acesso.entrarDireto(), isFalse);
      expect(s.acesso.bastaSenha, isFalse);
      await s.acesso.verificarCodigo(_codigo, _senha);
      expect(s.usuario.value?.email, _email);
      expect(await s.conta.conectada(), isTrue);
    });

    test('depois de 1 h, abre só o que é local até o MFA', () async {
      await primeiroLogin();
      passar(const Duration(hours: 2));
      s = abrir();
      servidor.foraDoAr = true;
      expect(await s.acesso.entrarDireto(), isFalse);
      await expectLater(s.acesso.entrar('outra@exemplo.org', _senha), recusa('outra-conta'));
      expect(await s.acesso.entrar(_email, _senha), PassoEntrada.liberado);
      expect(s.usuario.value, isNull);
      expect(await s.conta.conectada(), isFalse);

      servidor.foraDoAr = false;
      expect(await s.acesso.entrar(_email, _senha), PassoEntrada.pedirCodigo);
      await s.acesso.verificarCodigo(_codigo, _senha);
      expect(s.usuario.value?.email, _email);
    });

    test('cinco erros fazem esperar, mesmo fechando o app', () async {
      await primeiroLogin();
      passar(const Duration(minutes: 20));
      s.acesso.conferir();
      servidor.foraDoAr = true;
      for (var i = 0; i < 5; i++) {
        await expectLater(s.acesso.entrar('', 'errada$i'), recusa('credenciais-invalidas'));
      }
      s = abrir();
      await expectLater(s.acesso.entrar('', _senha), recusa('muitas-tentativas'));
      passar(const Duration(minutes: 1));
      expect(await s.acesso.entrar('', _senha), PassoEntrada.liberado);
    });

    test('com o servidor no ar, a recusa dele vale', () async {
      await primeiroLogin();
      await s.acesso.sair();
      await expectLater(s.acesso.entrar(_email, 'errada'), recusa('credenciais-invalidas'));
      expect(s.acesso.bloqueado, isFalse);
      expect(await s.acesso.entrarDireto(), isFalse);
    });
  });

  group('outra conta', () {
    test('não entra, e a sessão dela é encerrada', () async {
      await primeiroLogin();
      await s.acesso.sair();
      servidor.usuarioId = 'u2';
      expect(await s.acesso.entrar(_email, _senha), PassoEntrada.pedirCodigo);
      await expectLater(s.acesso.verificarCodigo(_codigo, _senha), recusa('outra-conta'));
      expect(await s.conta.conectada(), isFalse);
      expect(servidor.sessoes.values.where((e) => e == 'ativa'), isEmpty);
      expect(await s.acesso.entrarDireto(), isFalse);
    });

    test('apagar os dados libera o celular para outra conta', () async {
      final banco = BancoTreino(NativeDatabase.memory());
      addTearDown(banco.close);
      TreinoServicos.usar(TreinoServicos(banco));
      SharedPreferences.setMockInitialValues({'senpai.url': 'http://pc:8080', 'tabata.x': 'y'});
      TestWidgetsFlutterBinding.ensureInitialized();
      await primeiroLogin();
      await TreinoServicos.instancia.fichas.salvar(FichaCompleta(
          FichaTreino(id: 'f1', nome: 'Ficha', criadaEm: agora), const []));
      expect(await banco.select(banco.fichas).get(), hasLength(1));

      await s.apagarDadosLocais();
      expect(await banco.select(banco.fichas).get(), isEmpty);
      expect(await banco.select(banco.exercicios).get(), hasLength(catalogoInicial.length));
      expect((await SharedPreferences.getInstance()).getKeys(), {'senpai.url'});
      expect(cofre.valores, isEmpty);
      servidor.usuarioId = 'u2';
      await primeiroLogin();
    });
  });

  group('telas', () {
    setUp(() => SenpaiServicos.usar(s));
    tearDown(() => SenpaiServicos.usar(null));

    Future<void> preencher(WidgetTester tester, {bool codigo = true}) async {
      await tester.enterText(find.byKey(const Key('senha')), _senha);
      await tester.tap(find.widgetWithText(FilledButton, 'ENTRAR'));
      await tester.pumpAndSettle();
      if (!codigo) return;
      await tester.enterText(find.byKey(const Key('codigo')), _codigo);
      await tester.tap(find.text('VERIFICAR'));
      await tester.pumpAndSettle();
    }

    testWidgets('ENTRAR pede a conta, abre o menu e bloqueia sem perder a tela', (tester) async {
      await tester.pumpWidget(const SenpAiApp());
      await tester.tap(find.text('ENTRAR'));
      await tester.pumpAndSettle();
      expect(find.byType(MenuPage), findsNothing);
      await tester.enterText(find.byKey(const Key('email')), _email);
      await preencher(tester);
      expect(find.byType(MenuPage), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Configurações'), 100);
      await tester.tap(find.text('Configurações'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nome deste celular'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Tatame 1');

      passar(const Duration(minutes: 16));
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.byType(EntradaPage), findsOneWidget);
      expect(find.text('Tatame 1'), findsNothing);
      // Não dá para trocar o servidor numa tela bloqueada.
      expect(find.byKey(const Key('url')), findsNothing);

      // "Voltar" não mexe no que está coberto.
      final saidas = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        saidas.add(c.method);
        return null;
      });
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(saidas, contains('SystemNavigator.pop'));

      await preencher(tester, codigo: false);
      expect(find.byType(EntradaPage), findsNothing);
      expect(find.text('Tatame 1'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('aviso de treino tocado abre a Agenda, só depois de entrar', (tester) async {
      final sv = TreinoServicos(BancoTreino(NativeDatabase.memory()));
      TreinoServicos.usar(sv);
      // O mesmo que o toque no aviso faz.
      void tocar() => sv.avisos.abrirAgenda.value = true;
      tocar();
      await tester.pumpWidget(const SenpAiApp());
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
      await tester.tap(find.text('ENTRAR'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('email')), _email);
      await preencher(tester);
      expect(find.byType(TreinoHomePage), findsOneWidget);

      // Já na Preparação Física, volta para a aba Agenda sem abrir outra.
      await tester.tap(find.text('PAINEL'));
      await tester.pumpAndSettle();
      expect(find.byType(AgendaAba), findsNothing);
      tocar();
      await tester.pumpAndSettle();
      expect(find.byType(AgendaAba), findsOneWidget);
      expect(find.byType(TreinoHomePage, skipOffstage: false), findsOneWidget);

      // Bloqueado, espera a senha.
      await tester.pageBack();
      await tester.pumpAndSettle();
      passar(const Duration(minutes: 16));
      await tester.pump(const Duration(seconds: 10));
      tocar();
      await tester.pumpAndSettle();
      expect(find.byType(EntradaPage), findsOneWidget);
      expect(find.byType(TreinoHomePage, skipOffstage: false), findsNothing);
      await preencher(tester, codigo: false);
      expect(find.byType(TreinoHomePage), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await sv.banco.close();
    });

    testWidgets('sair pelo menu volta para o começo e pede tudo de novo', (tester) async {
      await tester.pumpWidget(const SenpAiApp());
      await tester.tap(find.text('ENTRAR'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('email')), _email);
      await preencher(tester);
      await tester.tap(find.byTooltip('Sair'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SAIR'));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
      await tester.tap(find.text('ENTRAR'));
      await tester.pumpAndSettle();
      expect(find.byType(EntradaPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a tela de privacidade do Health Connect abre sem login', (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = PrivacidadeSaudePage.rota;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(const SenpAiApp());
      await tester.pumpAndSettle();
      expect(find.byType(PrivacidadeSaudePage), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });
}

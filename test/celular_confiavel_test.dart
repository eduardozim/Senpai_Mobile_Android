import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:senpaimobile/main.dart';
import 'package:senpaimobile/pages/entrada_page.dart';
import 'package:senpaimobile/pages/menu_page.dart';
import 'package:senpaimobile/pages/tabata_page.dart';
import 'package:senpaimobile/pages/welcome_page.dart';
import 'package:senpaimobile/pages/treino/conta_senpai_page.dart';
import 'package:senpaimobile/pages/treino/treino_home_page.dart';
import 'package:senpaimobile/senpai/acesso.dart';
import 'package:senpaimobile/senpai/celular_confiavel.dart';
import 'package:senpaimobile/senpai/chave_celular.dart';
import 'package:senpaimobile/senpai/cofre.dart';
import 'package:senpaimobile/senpai/config_senpai.dart';
import 'package:senpaimobile/senpai/erros_senpai.dart';
import 'package:senpaimobile/senpai/senpai_servicos.dart';
import 'package:senpaimobile/treino/dados/banco.dart';
import 'package:senpaimobile/treino/treino_servicos.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoio/chave_falsa.dart';
import 'apoio/servidor_falso.dart';

const _email = ServidorFalso.email, _senha = ServidorFalso.senha, _codigo = ServidorFalso.codigo;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late ServidorFalso servidor;
  late CofreMemoria cofre;
  late ChaveFalsa chave;
  late DateTime agora;
  late SenpaiServicos s;

  SenpaiServicos abrir() => SenpaiServicos(
        cofre: cofre,
        cliente: servidor.cliente,
        config: ConfigSenpai(AmbienteSenpai.dev, Uri.parse('http://pc:8080')),
        aparelhoCamera: const AparelhoFalso(),
        chaveCelular: chave,
        agora: () => agora,
        derivar: (senha, sal, voltas) async => pbkdf2(senha, sal, 1),
      );

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    agora = DateTime(2026, 12, 27, 10);
    servidor = ServidorFalso()..agora = () => agora;
    cofre = CofreMemoria();
    chave = ChaveFalsa();
    s = abrir();
  });

  void passar(Duration d) => agora = agora.add(d);
  Matcher recusa(String codigo) => throwsA(isA<ErroSenpai>().having((e) => e.codigo, 'codigo', codigo));
  Matcher falha(FalhaChave f) => throwsA(isA<ErroChave>().having((e) => e.falha, 'falha', f));

  Future<void> comCodigo({bool ligar = true}) async {
    expect(await s.acesso.entrar(_email, _senha), PassoEntrada.pedirCodigo);
    await s.acesso.verificarCodigo(_codigo, _senha, antesDeAbrir: ligar ? s.celular.registrar : null);
  }

  /// Passa de 1 h sem uso e aceita a senha: falta o segundo fator.
  Future<void> ateSegundoFator([Duration espera = const Duration(hours: 2)]) async {
    passar(espera);
    s = abrir();
    expect(await s.acesso.entrarDireto(), isFalse);
    expect(await s.acesso.entrar(_email, _senha), PassoEntrada.pedirCodigo);
  }

  test('os textos assinados são os do vetor combinado com o Senpai-MS', () {
    final v = jsonDecode(File('test/apoio/vetor_celular.json').readAsStringSync()) as Map<String, dynamic>;
    expect(textoEntrar((v['celular_id'] as String).toUpperCase(), v['desafio'] as String), v['texto_entrar']);
    expect(textoRegistrar(v['token'] as String, v['chave_publica'] as String), v['texto_registrar']);
  });

  group('entrar', () {
    test('depois do código, a digital vale no lugar dele', () async {
      await comCodigo();
      expect(s.celular.ligado.value, isTrue);
      expect(servidor.celulares.values.single.nome, 'edge 50 pro');
      await ateSegundoFator();
      expect(await s.celular.podeEntrar(), isTrue);
      await s.acesso.verificarCelular(_senha);
      expect(s.acesso.bloqueado, isFalse);
      expect(s.usuario.value?.email, _email);
      expect(await s.conta.conectada(), isTrue);
    });

    test('30 dias depois, só o código; ele renova sem ocupar outra vaga', () async {
      await comCodigo();
      await ateSegundoFator(const Duration(days: 30));
      expect(await s.celular.podeEntrar(), isFalse);
      expect(s.celular.precisaRenovar, isTrue);
      final antigo = servidor.celulares.keys.single;
      await s.acesso.verificarCodigo(_codigo, _senha, antesDeAbrir: s.celular.registrar);
      expect(servidor.celulares.keys.single, isNot(antigo));
      expect(await s.celular.podeEntrar(), isTrue);
    });

    test('digital nova no Android: a chave cai, e o código liga de novo', () async {
      await comCodigo();
      chave.falha = FalhaChave.invalida;
      await ateSegundoFator();
      await expectLater(s.acesso.verificarCelular(_senha), falha(FalhaChave.invalida));
      expect(chave.publica, isNull);
      expect(await s.celular.podeEntrar(), isFalse);
      s = abrir();
      await s.celular.carregar();
      expect(s.celular.precisaRenovar, isTrue);
      chave.falha = null;
      await comCodigo();
      expect(servidor.celulares, hasLength(1));
      expect(await s.celular.podeEntrar(), isTrue);
    });

    test('digital cancelada ou bloqueada: o código vale no mesmo login', () async {
      await comCodigo();
      await ateSegundoFator();
      for (final f in [FalhaChave.cancelada, FalhaChave.bloqueada]) {
        chave.falha = f;
        await expectLater(s.acesso.verificarCelular(_senha), falha(f));
      }
      expect(await s.celular.podeEntrar(), isTrue);
      await s.acesso.verificarCodigo(_codigo, _senha);
      expect(await s.conta.conectada(), isTrue);
    });

    test('removido pelo site: apaga a chave e pede o código', () async {
      await comCodigo();
      servidor.celulares.clear();
      await ateSegundoFator();
      await expectLater(s.acesso.verificarCelular(_senha), recusa('celular-nao-encontrado'));
      expect(chave.publica, isNull);
      expect(s.celular.ligado.value, isFalse);
      expect(s.celular.precisaRenovar, isFalse);
    });

    test('removido enquanto a pessoa usa a digital', () async {
      await comCodigo();
      await ateSegundoFator();
      chave.durante = () async => servidor.celulares.clear();
      await expectLater(s.acesso.verificarCelular(_senha), recusa('celular-nao-encontrado'));
      expect(s.celular.ligado.value, isFalse);
    });

    test('demorar mais de 2 min não conta como tentativa', () async {
      await comCodigo();
      await ateSegundoFator();
      chave.durante = () async => passar(const Duration(minutes: 3));
      for (var i = 0; i < 6; i++) {
        await expectLater(s.acesso.verificarCelular(_senha), recusa('desafio-vencido'));
      }
      chave.durante = null;
      await s.acesso.verificarCelular(_senha);
    });

    test('cinco assinaturas recusadas voltam para a senha', () async {
      await comCodigo();
      await ateSegundoFator();
      chave.publica = 'outra';
      for (var i = 0; i < 4; i++) {
        await expectLater(s.acesso.verificarCelular(_senha), recusa('assinatura-invalida'));
        expect(s.conta.esperaCodigo, isTrue);
      }
      await expectLater(s.acesso.verificarCelular(_senha), recusa('muitas-tentativas'));
      expect(s.conta.esperaCodigo, isFalse);
    });

    test('sem servidor, a digital não abre nada', () async {
      await comCodigo();
      await ateSegundoFator();
      servidor.foraDoAr = true;
      await expectLater(s.acesso.verificarCelular(_senha),
          throwsA(isA<ErroSenpai>().having((e) => e.tipo, 'tipo', TipoErroSenpai.semConexao)));
      expect(chave.assinados, hasLength(1));
      expect(await s.celular.podeEntrar(), isTrue);
    });
  });

  group('registrar', () {
    test('só até 9 min depois do código do autenticador', () async {
      await comCodigo(ligar: false);
      expect(s.celular.podeRegistrar, isTrue);
      passar(const Duration(minutes: 9));
      expect(s.celular.podeRegistrar, isFalse);
      passar(const Duration(minutes: 2));
      await expectLater(s.celular.registrar(), recusa('confirmacao-antiga'));
      expect(chave.publica, isNull);
    });

    test('código de recuperação e entrada pela digital não autorizam', () async {
      s.celular.entrouComCodigo('ABCD-1234');
      expect(s.celular.podeRegistrar, isFalse);
      s.celular.entrouComCodigo('123 456');
      expect(s.celular.podeRegistrar, isTrue);
      await comCodigo();
      await ateSegundoFator();
      await s.acesso.verificarCelular(_senha);
      expect(s.celular.podeRegistrar, isFalse);
      await expectLater(s.celular.registrar(), recusa('confirmacao-antiga'));
    });

    test('resposta perdida: repete com a mesma chave, sem outro registro', () async {
      servidor.perderRegistro = true;
      await comCodigo();
      expect(servidor.celulares, hasLength(1));
      expect(s.celular.ligado.value, isTrue);
      expect(chave.assinados, hasLength(1));
    });

    test('o quarto celular é recusado, e a entrada continua', () async {
      for (var i = 0; i < 3; i++) {
        servidor.celulares['x$i'] = (chave: 'k$i', expira: agora.add(const Duration(days: 9)), nome: 'x');
      }
      await comCodigo(ligar: false);
      await expectLater(s.celular.registrar(), recusa('limite-de-celulares'));
      expect(s.acesso.bloqueado, isFalse);
      expect(s.celular.ligado.value, isFalse);
    });

    test('confirmar o código com a conta aberta encerra a sessão antiga', () async {
      await comCodigo(ligar: false);
      passar(const Duration(minutes: 12));
      expect(await s.acesso.entrar(_email, _senha, exigirCodigo: true), PassoEntrada.pedirCodigo);
      await s.acesso.verificarCodigo(_codigo, _senha, antesDeAbrir: s.celular.registrar);
      await pumpEventQueue();
      expect(servidor.sessoes.values.where((e) => e == 'ativa'), hasLength(1));
      expect(s.usuario.value?.email, _email);
      servidor.foraDoAr = true;
      await expectLater(s.acesso.entrar(_email, _senha, exigirCodigo: true), throwsA(isA<ErroSenpai>()));
    });
  });

  group('desligar', () {
    test('remove dos dois lados', () async {
      await comCodigo();
      expect(await s.celular.desligar(), isTrue);
      expect(servidor.celulares, isEmpty);
      expect(chave.publica, isNull);
    });

    test('sem servidor, apaga daqui e avisa', () async {
      await comCodigo();
      servidor.foraDoAr = true;
      expect(await s.celular.desligar(), isFalse);
      expect(chave.publica, isNull);
      expect(await s.celular.podeEntrar(), isFalse);
    });

    test('sair mantém a confiança', () async {
      await comCodigo();
      await s.acesso.sair();
      expect(await s.acesso.entrar(_email, _senha), PassoEntrada.pedirCodigo);
      await s.acesso.verificarCelular(_senha);
    });

    test('trocar de conta ou de servidor cancela', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final banco = BancoTreino(NativeDatabase.memory());
      addTearDown(banco.close);
      TreinoServicos.usar(TreinoServicos(banco));
      await comCodigo();
      await s.definirUrl('http://outro:8080');
      expect(servidor.celulares, isEmpty);
      expect(chave.publica, isNull);
      await comCodigo();
      await s.celular.recusar();
      await s.apagarDadosLocais();
      expect(servidor.celulares, isEmpty);
      expect(cofre.valores, isEmpty);
    });
  });

  group('só a digital, na Preparação Física (D-045)', () {
    Future<void> noTreino(Duration semUso, {bool fechar = false}) async {
      await comCodigo();
      s.acesso.entrarNoTreino('treino');
      await pumpEventQueue();
      passar(semUso);
      if (fechar) s = abrir();
      await s.acesso.carregar();
      s.acesso.conferir();
    }

    test('de 15 min até antes de 1 h, abre sem a senha', () async {
      await noTreino(const Duration(minutes: 14, seconds: 59));
      expect(s.acesso.bloqueado, isFalse);
      for (final d in [const Duration(minutes: 15), const Duration(minutes: 59, seconds: 59)]) {
        s.acesso.usar();
        passar(d);
        s.acesso.conferir();
        expect(s.acesso.bloqueado, isTrue);
        expect(await s.acesso.entrarSoComDigital(), isTrue);
        expect(s.acesso.bloqueado, isFalse);
      }
      expect(chave.assinados.last, startsWith('senpai-celular-v1\nabrir\n'));
    });

    test('com 1 h, pede a senha e a digital', () async {
      await noTreino(const Duration(hours: 1));
      expect(await s.acesso.entrarSoComDigital(), isFalse);
      expect(s.acesso.bloqueado, isTrue);
      expect(await s.acesso.entrar(_email, _senha), PassoEntrada.pedirCodigo);
      await s.acesso.verificarCelular(_senha);
      expect(s.acesso.bloqueado, isFalse);
    });

    test('passar de 1 h com o pedido na tela não abre', () async {
      await noTreino(const Duration(minutes: 59));
      chave.durante = () async => passar(const Duration(minutes: 2));
      expect(await s.acesso.entrarSoComDigital(), isFalse);
      expect(s.acesso.bloqueado, isTrue);
    });

    test('fora da Preparação Física, só a senha', () async {
      await comCodigo();
      s.acesso
        ..entrarNoTreino('treino')
        ..sairDoTreino('treino');
      passar(const Duration(minutes: 20));
      s.acesso.conferir();
      expect(await s.acesso.podeSoDigital(), isFalse);
      s = abrir();
      expect(await s.acesso.podeSoDigital(), isFalse);
    });

    test('fechado pelo Android, vale uma vez, se a pessoa não voltar ao módulo', () async {
      await noTreino(const Duration(minutes: 20), fechar: true);
      expect(await s.acesso.entrarDireto(), isFalse);
      expect(await s.acesso.entrarSoComDigital(), isTrue);
      passar(const Duration(minutes: 20));
      s.acesso.conferir();
      expect(await s.acesso.podeSoDigital(), isFalse);
    });

    test('sem servidor também abre, e a conta continua', () async {
      await noTreino(const Duration(minutes: 20));
      servidor.foraDoAr = true;
      expect(await s.acesso.entrarSoComDigital(), isTrue);
      expect(s.usuario.value, isNotNull);
    });

    test('sessão encerrada no servidor: volta para a senha e o segundo fator', () async {
      await noTreino(const Duration(minutes: 20));
      servidor.sessoes.clear();
      expect(await s.acesso.entrarSoComDigital(), isFalse);
      expect(s.acesso.bloqueado, isTrue);
      expect(s.acesso.bastaSenha, isFalse);
    });

    test('desligada ou vencida, só a senha', () async {
      await noTreino(const Duration(minutes: 20));
      await s.celular.desligar();
      expect(await s.acesso.podeSoDigital(), isFalse);
      expect(await s.acesso.entrarSoComDigital(), isFalse);

      await s.acesso.sair();
      await comCodigo();
      for (var i = 0; i < 30 * 48; i++) {
        passar(const Duration(minutes: 30));
        s.acesso.usar();
      }
      passar(const Duration(minutes: 20));
      s.acesso.conferir();
      expect(s.acesso.bastaSenha, isTrue);
      expect(await s.acesso.podeSoDigital(), isFalse);
    });

    test('cancelar ou mudar as digitais não abre', () async {
      await noTreino(const Duration(minutes: 20));
      chave.falha = FalhaChave.cancelada;
      await expectLater(s.acesso.entrarSoComDigital(), falha(FalhaChave.cancelada));
      expect(await s.acesso.podeSoDigital(), isTrue);
      chave.falha = FalhaChave.invalida;
      await expectLater(s.acesso.entrarSoComDigital(), falha(FalhaChave.invalida));
      expect(await s.acesso.podeSoDigital(), isFalse);
      expect(s.acesso.bloqueado, isTrue);
      expect(await s.acesso.entrar('', _senha), PassoEntrada.liberado);
    });

    test('depois de "Sair", não vale', () async {
      await noTreino(const Duration(minutes: 1));
      await s.acesso.sair();
      s = abrir();
      expect(await s.acesso.podeSoDigital(), isFalse);
    });
  });

  group('telas', () {
    var entrou = 0;
    setUp(() {
      entrou = 0;
      SenpaiServicos.usar(s);
    });
    tearDown(() => SenpaiServicos.usar(null));

    Future<void> abrirEntrada(WidgetTester tester) async {
      SenpaiServicos.usar(s = abrir());
      await tester.pumpWidget(MaterialApp(home: EntradaPage(key: UniqueKey(), aoEntrar: () => entrou++)));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('email')), _email);
      await tester.enterText(find.byKey(const Key('senha')), _senha);
      await tester.tap(find.widgetWithText(FilledButton, 'ENTRAR'));
      await tester.pumpAndSettle();
    }

    Future<void> digitarCodigo(WidgetTester tester) async {
      await tester.enterText(find.byKey(const Key('codigo')), _codigo);
      await tester.tap(find.text('VERIFICAR'));
      await tester.pumpAndSettle();
    }

    testWidgets('oferece uma vez, liga e depois entra sem o código', (tester) async {
      await abrirEntrada(tester);
      await digitarCodigo(tester);
      expect(entrou, 0);
      await tester.tap(find.text('USAR A DIGITAL'));
      await tester.pumpAndSettle();
      expect(entrou, 1);
      passar(const Duration(hours: 2));
      await abrirEntrada(tester);
      expect(entrou, 2);

      // Cancelar deixa o código e o botão para tentar de novo.
      passar(const Duration(hours: 2));
      chave.falha = FalhaChave.cancelada;
      await abrirEntrada(tester);
      expect(entrou, 2);
      expect(find.byKey(const Key('codigo')), findsOneWidget);
      chave.falha = null;
      await tester.tap(find.text('USAR A DIGITAL'));
      await tester.pumpAndSettle();
      expect(entrou, 3);
    });

    testWidgets('Preparação Física: a digital é pedida sozinha e volta à tela aberta', (tester) async {
      await comCodigo();
      await tester.pumpWidget(const SenpAiApp());
      // Uma tela qualquer do módulo; o banco não importa aqui.
      s.acesso.entrarNoTreino('treino');
      Future<void> bloquear() async {
        passar(const Duration(minutes: 20));
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
      }

      await bloquear();
      expect(chave.assinados.last, contains('abrir'));
      expect(find.byType(EntradaPage), findsNothing);
      expect(find.byType(WelcomePage), findsOneWidget);

      // Cancelada: fica a senha, e o botão para tentar de novo.
      chave.falha = FalhaChave.cancelada;
      await bloquear();
      expect(find.byKey(const Key('senha')), findsOneWidget);
      expect(find.text('Use a digital ou digite sua senha para continuar.'), findsOneWidget);
      chave.falha = null;
      await tester.tap(find.text('USAR A DIGITAL'));
      await tester.pumpAndSettle();
      expect(find.byType(EntradaPage), findsNothing);

      // Em segundo plano espera a volta ao app.
      final antes = chave.assinados.length;
      for (final e in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        tester.binding.handleAppLifecycleStateChanged(e);
      }
      await bloquear();
      expect(chave.assinados.length, antes);
      for (final e in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(e);
      }
      await tester.pumpAndSettle();
      expect(chave.assinados.length, antes + 1);
      expect(find.byType(EntradaPage), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a página da Preparação Física é que libera a digital', (tester) async {
      final banco = BancoTreino(NativeDatabase.memory());
      addTearDown(banco.close);
      TreinoServicos.usar(TreinoServicos(banco));
      await comCodigo();
      await tester.pumpWidget(const MaterialApp(home: TreinoHomePage()));
      await tester.pump();
      passar(const Duration(minutes: 20));
      expect(await s.acesso.podeSoDigital(), isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(await s.acesso.podeSoDigital(), isFalse);
    });

    // Quanto tempo o app ficou fechado, como se entra e se volta ao módulo.
    for (final (minutos, senha, volta) in [(5, false, true), (20, false, true), (20, true, true), (70, true, false)]) {
      testWidgets('app fechado na Preparação Física por $minutos min${senha ? ', com a senha' : ''}', (tester) async {
        final banco = BancoTreino(NativeDatabase.memory());
        addTearDown(banco.close);
        TreinoServicos.usar(TreinoServicos(banco));
        await comCodigo();
        s.acesso.entrarNoTreino('treino');
        await tester.pump();
        passar(Duration(minutes: minutos));
        SenpaiServicos.usar(s = abrir());
        if (senha) chave.falha = FalhaChave.cancelada;
        await tester.pumpWidget(const SenpAiApp());
        await tester.tap(find.text('ENTRAR'));
        await tester.pumpAndSettle();
        if (senha) {
          if (!volta) chave.falha = null;
          await tester.enterText(find.byKey(const Key('senha')), _senha);
          await tester.tap(find.widgetWithText(FilledButton, 'ENTRAR'));
          await tester.pumpAndSettle();
        }
        expect(find.byType(EntradaPage), findsNothing);
        expect(find.byType(TreinoHomePage), volta ? findsOneWidget : findsNothing);
        if (volta) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
        expect(find.byType(MenuPage), findsOneWidget);
        expect(find.byType(TreinoHomePage), findsNothing);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }

    testWidgets('fora da Preparação Física, a digital não é oferecida', (tester) async {
      await comCodigo();
      final antes = chave.assinados.length;
      await tester.pumpWidget(const SenpAiApp());
      passar(const Duration(minutes: 20));
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.text('Digite sua senha para continuar.'), findsOneWidget);
      expect(find.text('USAR A DIGITAL'), findsNothing);
      expect(chave.assinados.length, antes);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Timer de Treino: o bloqueio espera até 3 h e volta ao sair da página', (tester) async {
      await comCodigo();
      await tester.pumpWidget(const MaterialApp(home: TabataPage()));
      await tester.pumpAndSettle();
      passar(const Duration(hours: 2, minutes: 59));
      s.acesso.conferir();
      expect(s.acesso.bloqueado, isFalse);
      await tester.pumpWidget(const SizedBox());
      passar(const Duration(minutes: 15));
      s.acesso.conferir();
      expect(s.acesso.bloqueado, isTrue);
    });

    testWidgets('AGORA NÃO entra e não pergunta de novo', (tester) async {
      await abrirEntrada(tester);
      await digitarCodigo(tester);
      await tester.tap(find.text('AGORA NÃO'));
      await tester.pumpAndSettle();
      expect(entrou, 1);
      passar(const Duration(hours: 2));
      await abrirEntrada(tester);
      await digitarCodigo(tester);
      expect(entrou, 2);
      expect(servidor.celulares, isEmpty);
    });

    testWidgets('sem digital no aparelho, nada muda', (tester) async {
      chave.temDigital = false;
      await abrirEntrada(tester);
      await digitarCodigo(tester);
      expect(entrou, 1);
    });

    testWidgets('servidor sem as rotas: explica e entra', (tester) async {
      servidor.aceitaCelular = false;
      await abrirEntrada(tester);
      await digitarCodigo(tester);
      await tester.tap(find.text('USAR A DIGITAL'));
      await tester.pumpAndSettle();
      expect(find.textContaining('O servidor ainda não aceita a digital.'), findsOneWidget);
      await tester.tap(find.text('ENTENDI'));
      await tester.pumpAndSettle();
      expect(entrou, 1);
    });

    testWidgets('servidor que deixou de ter as rotas: só o código, sem erro', (tester) async {
      await comCodigo();
      servidor.aceitaCelular = false;
      passar(const Duration(hours: 2));
      await abrirEntrada(tester);
      expect(find.text('USAR A DIGITAL'), findsNothing);
      expect(find.textContaining('Não encontrado'), findsNothing);
      await digitarCodigo(tester);
      expect(entrou, 1);
      expect(s.celular.ligado.value, isTrue);
    });

    testWidgets('cancelar a renovação não insiste: volta a perguntar', (tester) async {
      await comCodigo();
      passar(const Duration(days: 31));
      chave.falha = FalhaChave.cancelada;
      await abrirEntrada(tester);
      await digitarCodigo(tester);
      expect(entrou, 1);
      expect(s.celular.precisaRenovar, isFalse);
      passar(const Duration(hours: 2));
      await abrirEntrada(tester);
      await digitarCodigo(tester);
      expect(find.text('Usar a digital neste celular?'), findsOneWidget);
    });

    testWidgets('Configurações liga com o código e desliga', (tester) async {
      await comCodigo(ligar: false);
      passar(const Duration(minutes: 12));
      await tester.pumpWidget(const MaterialApp(home: ContaSenpaiPage()));
      await tester.pumpAndSettle();
      Finder chaveDaTela() => find.descendant(of: find.byKey(const Key('digital')), matching: find.byType(Switch));
      await tester.ensureVisible(chaveDaTela());
      await tester.tap(chaveDaTela());
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('senha')), _senha);
      await tester.tap(find.widgetWithText(FilledButton, 'ENTRAR'));
      await tester.pumpAndSettle();
      await digitarCodigo(tester);
      expect(tester.widget<Switch>(chaveDaTela()).value, isTrue);
      expect(servidor.celulares, hasLength(1));

      await tester.tap(chaveDaTela());
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(chaveDaTela()).value, isFalse);
      expect(servidor.celulares, isEmpty);
    });
  });

  test('canal: erros do Android viram ErroChave, e sem o canal não há digital', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const canal = MethodChannel('com.senpai.senpaimobile/celular');
    const real = CanalChaveCelular();
    expect(await real.disponivel(), isFalse);
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var codigo = 'bloqueada';
    m.setMockMethodCallHandler(canal, (_) async => throw PlatformException(code: codigo));
    addTearDown(() => m.setMockMethodCallHandler(canal, null));
    await expectLater(real.assinar('x', titulo: 't'), falha(FalhaChave.bloqueada));
    codigo = 'qualquer';
    await expectLater(real.criar(), falha(FalhaChave.falhou));
    expect(await real.disponivel(), isFalse);
  });
}

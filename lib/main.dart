import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pages/entrada_page.dart';
import 'pages/treino/relogio_page.dart';
import 'pages/welcome_page.dart';
import 'senpai/senpai_servicos.dart';
import 'theme/senpai_theme.dart';

void main() {
  runApp(const SenpAiApp());
}

class SenpAiApp extends StatefulWidget {
  const SenpAiApp({super.key});

  @override
  State<SenpAiApp> createState() => _SenpAiAppState();
}

/// Observa o uso do app e, vencido o tempo (D-043), cobre tudo com a tela de
/// entrada. O que estava aberto continua montado por baixo, sem perder nada.
class _SenpAiAppState extends State<SenpAiApp> with WidgetsBindingObserver {
  final _acesso = SenpaiServicos.instancia.acesso;
  final _navegador = GlobalKey<NavigatorState>();
  Timer? _relogio;

  @override
  void initState() {
    super.initState();
    // Antes do MaterialApp: o "voltar" passa primeiro por aqui.
    WidgetsBinding.instance.addObserver(this);
    _acesso.addListener(_mudouAcesso);
    _relogio = Timer.periodic(const Duration(seconds: 10), (_) => _acesso.conferir());
  }

  @override
  void dispose() {
    _relogio?.cancel();
    _acesso.removeListener(_mudouAcesso);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _mudouAcesso() {
    if (_acesso.bloqueado) FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _acesso.conferir();
    } else if (state == AppLifecycleState.paused) {
      _acesso.gravarUso();
    }
  }

  @override
  Future<bool> didPopRoute() async {
    if (!_acesso.bloqueado) return false;
    // Bloqueado, voltar sai do app em vez de mexer nas telas cobertas.
    await SystemNavigator.pop();
    return true;
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) => _acesso.bloqueado;

  @override
  void handleCommitBackGesture() {
    if (_acesso.bloqueado) SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SenpAI Mobile',
      debugShowCheckedModeBanner: false,
      theme: SenpAiTheme.light(),
      navigatorKey: _navegador,
      home: const WelcomePage(),
      // Aberta pelo Health Connect (link de privacidade da tela de permissões),
      // pela rota inicial que a MainActivity passa.
      routes: {PrivacidadeSaudePage.rota: (_) => const PrivacidadeSaudePage()},
      builder: (context, app) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _acesso.usar(),
        child: ListenableBuilder(
          listenable: _acesso,
          child: app,
          builder: (context, app) {
            final bloqueado = _acesso.bloqueado;
            return Stack(
              fit: StackFit.expand,
              children: [
                Offstage(offstage: bloqueado, child: ExcludeFocus(excluding: bloqueado, child: app!)),
                if (bloqueado)
                  // Navegador próprio: os campos e os diálogos precisam de um.
                  HeroControllerScope.none(
                    child: Navigator(
                      onGenerateRoute: (_) => MaterialPageRoute(
                        builder: (_) => EntradaPage(
                          aoEntrar: () {},
                          aoApagar: () => _navegador.currentState?.pushAndRemoveUntil(
                              MaterialPageRoute(builder: (_) => const WelcomePage()), (_) => false),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

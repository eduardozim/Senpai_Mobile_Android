import 'package:flutter/material.dart';
import 'pages/treino/relogio_page.dart';
import 'pages/welcome_page.dart';
import 'theme/senpai_theme.dart';

void main() {
  runApp(const SenpAiApp());
}

class SenpAiApp extends StatelessWidget {
  const SenpAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SenpAI Mobile',
      debugShowCheckedModeBanner: false,
      theme: SenpAiTheme.light(),
      home: const WelcomePage(),
      // Aberta pelo Health Connect (link de privacidade da tela de permissões),
      // pela rota inicial que a MainActivity passa.
      routes: {PrivacidadeSaudePage.rota: (_) => const PrivacidadeSaudePage()},
    );
  }
}

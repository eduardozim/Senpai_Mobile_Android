import 'package:flutter/material.dart';

import '../../senpai/senpai_servicos.dart';
import '../../theme/senpai_theme.dart';
import 'agenda_aba.dart';
import 'dores_page.dart';
import 'eventos_page.dart';
import 'exercicios_aba.dart';
import 'fichas_aba.dart';
import 'painel_aba.dart';
import 'perfil_page.dart';
import 'sugestoes_page.dart';
import 'treino_comum.dart';

enum _AcaoMenu { perfil, kendo, dores }

/// Entrada do módulo Preparação Física: abas Agenda, Fichas, Exercícios e
/// Painel.
///
/// As outras telas do módulo abrem por cima desta: enquanto ela existe, a
/// digital basta para voltar (D-045).
class TreinoHomePage extends StatefulWidget {
  final int abaInicial;
  const TreinoHomePage({super.key, this.abaInicial = 0});

  @override
  State<TreinoHomePage> createState() => _TreinoHomePageState();
}

class _TreinoHomePageState extends State<TreinoHomePage> {
  final _acesso = SenpaiServicos.instancia.acesso;

  @override
  void initState() {
    super.initState();
    _acesso.entrarNoTreino(this);
  }

  @override
  void dispose() {
    _acesso.sairDoTreino(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      initialIndex: widget.abaInicial,
      child: Scaffold(
        backgroundColor: SenpAiColors.fundoClaro,
        appBar: appBarSenpai(
          titulo: 'Preparação Física',
          actions: [
            IconButton(
              icon: const Icon(Icons.trending_up_rounded),
              tooltip: 'Sugestões de progressão',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SugestoesPage())),
            ),
            PopupMenuButton<_AcaoMenu>(
              tooltip: 'Mais opções',
              onSelected: (a) => switch (a) {
                _AcaoMenu.perfil =>
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PerfilPage())),
                _AcaoMenu.kendo =>
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EventosPage())),
                _AcaoMenu.dores =>
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DoresPage())),
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: _AcaoMenu.perfil, child: Text('Perfil do kendoca')),
                PopupMenuItem(value: _AcaoMenu.kendo, child: Text('Agenda de Kendo')),
                PopupMenuItem(value: _AcaoMenu.dores, child: Text('Registro de dor')),
              ],
            ),
          ],
          bottom: const TabBar(
            indicatorColor: SenpAiColors.bambuShinai,
            indicatorWeight: 3,
            labelColor: SenpAiColors.washi,
            unselectedLabelColor: SenpAiColors.textoSecundarioEscuro,
            labelPadding: EdgeInsets.symmetric(horizontal: 4),
            labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1),
            unselectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.6),
            tabs: [
              Tab(text: 'AGENDA'),
              Tab(text: 'FICHAS'),
              Tab(text: 'EXERCÍCIOS'),
              Tab(text: 'PAINEL'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [AgendaAba(), FichasAba(), ExerciciosAba(), PainelAba()],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../senpai/senpai_servicos.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/treino_servicos.dart';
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

  static _TreinoHomePageState? _aberta;

  /// Vai para a aba Agenda se esta tela estiver à frente; senão, false.
  static bool mostrarAgenda() {
    final tela = _aberta;
    if (tela == null || !tela.mounted || !(ModalRoute.of(tela.context)?.isCurrent ?? false)) return false;
    tela._abas.animateTo(0);
    return true;
  }

  @override
  State<TreinoHomePage> createState() => _TreinoHomePageState();
}

class _TreinoHomePageState extends State<TreinoHomePage> with SingleTickerProviderStateMixin {
  final _acesso = SenpaiServicos.instancia.acesso;
  late final _abas = TabController(length: 4, initialIndex: widget.abaInicial, vsync: this);

  @override
  void initState() {
    super.initState();
    _acesso.entrarNoTreino(this);
    TreinoHomePage._aberta = this;
    TreinoServicos.instancia.avisos.pedirPermissao();
  }

  @override
  void dispose() {
    if (TreinoHomePage._aberta == this) TreinoHomePage._aberta = null;
    _acesso.sairDoTreino(this);
    _abas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
        bottom: TabBar(
          controller: _abas,
          indicatorColor: SenpAiColors.bambuShinai,
          indicatorWeight: 3,
          labelColor: SenpAiColors.washi,
          unselectedLabelColor: SenpAiColors.textoSecundarioEscuro,
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1),
          unselectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.6),
          tabs: const [
            Tab(text: 'AGENDA'),
            Tab(text: 'FICHAS'),
            Tab(text: 'EXERCÍCIOS'),
            Tab(text: 'PAINEL'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _abas,
        children: const [AgendaAba(), FichasAba(), ExerciciosAba(), PainelAba()],
      ),
    );
  }
}

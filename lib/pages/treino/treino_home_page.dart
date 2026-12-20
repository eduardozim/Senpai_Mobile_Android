import 'package:flutter/material.dart';

import 'agenda_aba.dart';
import 'dores_page.dart';
import 'exercicios_aba.dart';
import 'fichas_aba.dart';
import 'sugestoes_page.dart';
import 'treino_comum.dart';

/// Entrada do módulo Preparação Física: abas Agenda, Fichas e Exercícios.
class TreinoHomePage extends StatelessWidget {
  final int abaInicial;
  const TreinoHomePage({super.key, this.abaInicial = 0});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: abaInicial,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: tituloAppBar('Preparação Física'),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.trending_up),
              tooltip: 'Sugestões de progressão',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SugestoesPage())),
            ),
            IconButton(
              icon: const Icon(Icons.healing_outlined),
              tooltip: 'Registro de dor',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DoresPage())),
            ),
          ],
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            labelStyle: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
            tabs: [
              Tab(text: 'AGENDA'),
              Tab(text: 'FICHAS'),
              Tab(text: 'EXERCÍCIOS'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [AgendaAba(), FichasAba(), ExerciciosAba()],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../treino/dados/catalogo_inicial.dart';
import '../../treino/dados/modelos_prontos.dart';
import '../../treino/modelos/kendo.dart';
import '../../treino/treino_servicos.dart';
import 'ficha_editor_page.dart';
import 'perfil_page.dart';
import 'treino_comum.dart';

/// Modelos prontos por foco, ajustados ao perfil (equipamento e duração).
class ModelosPage extends StatefulWidget {
  const ModelosPage({super.key});

  @override
  State<ModelosPage> createState() => _ModelosPageState();
}

class _ModelosPageState extends State<ModelosPage> {
  final _kendo = TreinoServicos.instancia.kendo;
  late final _perfil = _kendo.observarPerfil();
  late final Future<bool> _temPerfil = _kendo.temPerfil();
  static final _nomes = {for (final e in catalogoInicial) e.id: e.nome};

  void _usar(ModeloFicha modelo, PerfilKendoca perfil) {
    final ficha = montarFicha(modelo, perfil);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => FichaEditorPage(original: ficha, nova: true)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: tituloAppBar('Modelos'), centerTitle: true),
      body: StreamBuilder<PerfilKendoca>(
        stream: _perfil,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));
          final perfil = snap.data!;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Container(
                color: Colors.grey.shade100,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sessão de ${perfil.duracaoSessaoMin} min: '
                      '${exerciciosPorDuracao(perfil.duracaoSessaoMin)} exercícios. '
                      'Exercícios sem o seu equipamento são trocados ou retirados. '
                      'A ficha abre no editor para você ajustar antes de salvar.',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                    ),
                    FutureBuilder<bool>(
                      future: _temPerfil,
                      builder: (context, tem) => tem.data == false
                          ? Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                style: TextButton.styleFrom(foregroundColor: Colors.black, padding: EdgeInsets.zero),
                                onPressed: () =>
                                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PerfilPage())),
                                child: const Text('PREENCHER PERFIL'),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              for (final m in modelosProntos) _cartao(m, perfil),
            ],
          );
        },
      ),
    );
  }

  Widget _cartao(ModeloFicha m, PerfilKendoca perfil) {
    final previa = montarFicha(m, perfil);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: BoxDecoration(border: Border.all(color: Colors.black26)),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(m.foco.rotulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(m.descricao, style: TextStyle(color: Colors.grey.shade700)),
          const SizedBox(height: 8),
          Text(
            previa.itens.map((i) => _nomes[i.exercicioId] ?? i.exercicioId).join(' · '),
            style: const TextStyle(fontSize: 13),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.black),
              onPressed: previa.itens.isEmpty ? null : () => _usar(m, perfil),
              child: const Text('USAR MODELO', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

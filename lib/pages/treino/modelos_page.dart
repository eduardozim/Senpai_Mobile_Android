import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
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
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(titulo: 'Modelos'),
      body: StreamBuilder<PerfilKendoca>(
        stream: _perfil,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome));
          final perfil = snap.data!;
          return ListView(
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              SenpAiDicaBanner(
                titulo: 'Ajustado ao seu perfil',
                texto: 'Sessão de ${perfil.duracaoSessaoMin} min: '
                    '${exerciciosPorDuracao(perfil.duracaoSessaoMin)} exercícios. '
                    'Exercícios sem o seu equipamento são trocados ou retirados. '
                    'A ficha abre no editor para você ajustar antes de salvar.',
                mostrarHanko: false,
                acao: FutureBuilder<bool>(
                  future: _temPerfil,
                  builder: (context, tem) => tem.data == false
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: SenpAiColors.indigoAizome,
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () =>
                                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PerfilPage())),
                            child: const Text('PREENCHER PERFIL', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        )
                      : const SizedBox.shrink(),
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
    return SenpAiCard(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            m.foco.rotulo,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: SenpAiColors.indigoAizome,
            ),
          ),
          const SizedBox(height: 4),
          Text(m.descricao, style: const TextStyle(color: SenpAiColors.textoSecundario, height: 1.4)),
          const SizedBox(height: 10),
          Text(
            previa.itens.map((i) => _nomes[i.exercicioId] ?? i.exercicioId).join(' · '),
            style: const TextStyle(fontSize: 13, color: SenpAiColors.bambuEscuro, fontWeight: FontWeight.w500),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: SenpAiColors.indigoAizome),
              onPressed: previa.itens.isEmpty ? null : () => _usar(m, perfil),
              child: const Text('USAR MODELO', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/evolucao/estatisticas.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/exercicio.dart';
import '../../treino/treino_servicos.dart';
import 'graficos.dart';
import 'treino_comum.dart';

/// Evolução de um exercício: gráfico por métrica, recordes e últimas sessões.
class EvolucaoExercicioPage extends StatefulWidget {
  final String exercicioId;
  const EvolucaoExercicioPage({super.key, required this.exercicioId});

  @override
  State<EvolucaoExercicioPage> createState() => _EvolucaoExercicioPageState();
}

class _EvolucaoExercicioPageState extends State<EvolucaoExercicioPage> {
  Exercicio? _exercicio;
  List<PontoExercicio> _pontos = const [];
  MetricaExercicio? _metrica;
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final sv = TreinoServicos.instancia;
    final e = await sv.exercicios.obter(widget.exercicioId);
    final historico = await sv.evolucao.historicoExercicio(widget.exercicioId);
    if (!mounted) return;
    final pontos = e == null ? const <PontoExercicio>[] : evolucaoExercicio(e.id, e.tipoMedida, historico);
    setState(() {
      _exercicio = e;
      _pontos = pontos;
      _metrica = metricasDisponiveis(pontos).firstOrNull;
      _carregando = false;
    });
  }

  String _unidade(MetricaExercicio m) => m == MetricaExercicio.melhorSerie ? _exercicio!.tipoMedida.unidade : m.unidade;

  String _valor(double v, MetricaExercicio m) => '${formatarNumero(v)} ${_unidade(m)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(titulo: 'Evolução'),
      body: _carregando
          ? const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome))
          : _exercicio == null
              ? const ListaVazia(icone: Icons.help_outline, mensagem: 'Exercício não encontrado.')
              : _conteudo(_exercicio!),
    );
  }

  Widget _conteudo(Exercicio e) {
    final metrica = _metrica;
    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        SenpAiCard(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                e.nome,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: SenpAiColors.indigoAizome,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_pontos.length} ${_pontos.length == 1 ? 'sessão' : 'sessões'} com séries feitas',
                style: const TextStyle(color: SenpAiColors.textoSecundario, fontFeatures: senpAiTabularFigures),
              ),
            ],
          ),
        ),
        if (metrica == null)
          const Padding(
            padding: EdgeInsets.only(top: 24),
            child: ListaVazia(
              icone: Icons.show_chart,
              mensagem: 'Ainda sem séries feitas deste exercício.\nA evolução aparece depois da primeira sessão.',
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in metricasDisponiveis(_pontos))
                  ChoiceChip(
                    label: Text(m.rotulo),
                    selected: m == metrica,
                    shape: SenpAiRadius.chipShape,
                    showCheckmark: false,
                    backgroundColor: SenpAiColors.superficieClara,
                    selectedColor: SenpAiColors.indigoAizome,
                    side: BorderSide(color: m == metrica ? SenpAiColors.indigoAizome : SenpAiColors.bordaHairline),
                    labelStyle: TextStyle(
                      color: m == metrica ? SenpAiColors.washi : SenpAiColors.textoPrincipal,
                      fontWeight: m == metrica ? FontWeight.w600 : FontWeight.w500,
                    ),
                    onSelected: (_) => setState(() => _metrica = m),
                  ),
              ],
            ),
          ),
          SenpAiCard(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
            child: GraficoLinha(
              pontos: [
                for (final p in _pontos)
                  if (metrica.valor(p) != null) (p.data, metrica.valor(p)!),
              ],
              unidade: _unidade(metrica),
            ),
          ),
          if (metrica == MetricaExercicio.umRm)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                'Estimativa pela fórmula de Epley (carga × (1 + reps ÷ 30)), menos precisa acima de 10 repetições.',
                style: TextStyle(fontSize: 12, color: SenpAiColors.textoSecundario),
              ),
            ),
          const CabecalhoSecao('Recordes'),
          SenpAiCard(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (final (idx, m) in metricasDisponiveis(_pontos).indexed)
                  if (recorde(_pontos, m) case final r?) ...[
                    if (idx > 0) const Divider(height: 1),
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.emoji_events_outlined, color: SenpAiColors.bambuEscuro),
                      title: Text(m.rotulo, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(formatarData(r.data), style: const TextStyle(color: SenpAiColors.textoSecundario)),
                      trailing: Text(
                        _valor(r.valor, m),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: SenpAiColors.indigoAizome,
                          fontFeatures: senpAiTabularFigures,
                        ),
                      ),
                    ),
                  ],
              ],
            ),
          ),
          const CabecalhoSecao('Últimas sessões'),
          for (final p in _pontos.reversed.take(10))
            SenpAiCard(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                dense: true,
                title: Text(
                  formatarData(p.data),
                  style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome),
                ),
                subtitle: Text(
                  [
                    '${p.series} ${p.series == 1 ? 'série' : 'séries'}',
                    'melhor ${p.melhorSerie} ${e.tipoMedida.unidade}',
                    'total ${p.total} ${e.tipoMedida.unidade}',
                    if (p.cargaMax != null) 'até ${formatarNumero(p.cargaMax!)} kg',
                  ].join(' · '),
                  style: const TextStyle(color: SenpAiColors.textoSecundario, fontFeatures: senpAiTabularFigures),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

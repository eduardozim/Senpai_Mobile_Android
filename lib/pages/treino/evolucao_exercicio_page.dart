import 'package:flutter/material.dart';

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
      backgroundColor: Colors.white,
      appBar: AppBar(title: tituloAppBar('Evolução'), centerTitle: true),
      body: _carregando
          ? const Center(child: CircularProgressIndicator(color: Colors.black))
          : _exercicio == null
              ? const ListaVazia(icone: Icons.help_outline, mensagem: 'Exercício não encontrado.')
              : _conteudo(_exercicio!),
    );
  }

  Widget _conteudo(Exercicio e) {
    final metrica = _metrica;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text(e.nome, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '${_pontos.length} ${_pontos.length == 1 ? 'sessão' : 'sessões'} com séries feitas',
            style: TextStyle(color: Colors.grey.shade700),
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in metricasDisponiveis(_pontos))
                  ChoiceChip(
                    label: Text(m.rotulo),
                    selected: m == metrica,
                    shape: bordaReta,
                    showCheckmark: false,
                    selectedColor: Colors.black,
                    labelStyle: TextStyle(color: m == metrica ? Colors.white : Colors.black),
                    onSelected: (_) => setState(() => _metrica = m),
                  ),
              ],
            ),
          ),
          GraficoLinha(
            pontos: [
              for (final p in _pontos)
                if (metrica.valor(p) != null) (p.data, metrica.valor(p)!),
            ],
            unidade: _unidade(metrica),
          ),
          if (metrica == MetricaExercicio.umRm)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                'Estimativa pela fórmula de Epley (carga × (1 + reps ÷ 30)), menos precisa acima de 10 repetições.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ),
          const CabecalhoSecao('Recordes'),
          for (final m in metricasDisponiveis(_pontos))
            if (recorde(_pontos, m) case final r?)
              ListTile(
                dense: true,
                leading: const Icon(Icons.emoji_events_outlined, color: Colors.black),
                title: Text(m.rotulo),
                subtitle: Text(formatarData(r.data)),
                trailing: Text(_valor(r.valor, m), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
          const CabecalhoSecao('Últimas sessões'),
          for (final p in _pontos.reversed.take(10)) ...[
            ListTile(
              dense: true,
              title: Text(formatarData(p.data)),
              subtitle: Text(
                [
                  '${p.series} ${p.series == 1 ? 'série' : 'séries'}',
                  'melhor ${p.melhorSerie} ${e.tipoMedida.unidade}',
                  'total ${p.total} ${e.tipoMedida.unidade}',
                  if (p.cargaMax != null) 'até ${formatarNumero(p.cargaMax!)} kg',
                ].join(' · '),
                style: TextStyle(color: Colors.grey.shade700),
              ),
            ),
            const Divider(height: 1),
          ],
        ],
      ],
    );
  }
}

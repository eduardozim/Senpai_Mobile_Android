import 'package:flutter/material.dart';

import '../../treino/dados/evolucao_repositorio.dart';
import '../../treino/evolucao/desempenho.dart';
import '../../treino/evolucao/estatisticas.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/desempenho.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/treino_servicos.dart';
import 'evolucao_exercicio_page.dart';
import 'graficos.dart';
import 'linha_do_tempo_page.dart';
import 'testes_page.dart';
import 'treino_comum.dart';

/// Painel geral: aderência, semanas seguidas, RPE, sessões por semana,
/// séries por categoria e exercícios com histórico.
class PainelAba extends StatefulWidget {
  /// Dia considerado "hoje" (para testes). Padrão: a data atual.
  final DateTime? hoje;
  const PainelAba({super.key, this.hoje});

  @override
  State<PainelAba> createState() => _PainelAbaState();
}

class _PainelAbaState extends State<PainelAba> {
  late final _stream = TreinoServicos.instancia.evolucao.observar(hoje: widget.hoje);

  @override
  Widget build(BuildContext context) {
    final hoje = soData(widget.hoje ?? DateTime.now());
    return StreamBuilder<DadosEvolucao>(
      stream: _stream,
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));
        final d = snap.data!;
        final testes = _SecaoTestes(
          resumo: resumirTestes(d.testes),
          lembrete: horaDosTestes(d.testes, d.eventos, hoje),
          primeira: d.testes.isEmpty,
        );
        final botaoLinha = Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              shape: bordaReta,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.timeline),
            label: const Text('LINHA DO TEMPO'),
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => LinhaDoTempoPage(hoje: widget.hoje))),
          ),
        );
        if (d.finalizadas.isEmpty) {
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const ListaVazia(
                icone: Icons.insights_outlined,
                mensagem: 'Nenhuma sessão finalizada ainda.\nSua evolução aparece aqui depois do primeiro treino.',
              ),
              if (d.testes.isNotEmpty) botaoLinha,
              testes,
            ],
          );
        }
        final ha30 = DateTime(hoje.year, hoje.month, hoje.day - 29);
        final ha4Semanas = DateTime(hoje.year, hoje.month, hoje.day - 27);
        final aderencia30 = aderencia(d.sessoes, hoje: hoje, desde: ha30);
        final aderenciaTotal = aderencia(d.sessoes, hoje: hoje);
        final rpe = rpeMedio(d.sessoes, desde: ha4Semanas);
        final porCategoria = seriesPorCategoria(d.finalizadas, d.exercicios, desde: ha4Semanas);
        final exercicios = exerciciosComHistorico(d.finalizadas, d.exercicios);

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  _Indicador(
                    titulo: 'Aderência',
                    valor: _porcento(aderencia30),
                    detalhe: '30 dias · total ${_porcento(aderenciaTotal)}',
                  ),
                  const SizedBox(width: 8),
                  _Indicador(
                    titulo: 'Sequência',
                    valor: '${semanasSeguidas(d.sessoes, hoje: hoje)}',
                    detalhe: 'semanas seguidas',
                  ),
                  const SizedBox(width: 8),
                  _Indicador(titulo: 'RPE médio', valor: rpe == null ? '—' : formatarNumero(rpe), detalhe: '4 semanas'),
                ],
              ),
            ),
            botaoLinha,
            const CabecalhoSecao('Sessões por semana'),
            GraficoBarrasSemanas(semanas: sessoesPorSemana(d.sessoes, hoje: hoje)),
            const CabecalhoSecao('Séries por categoria · 4 semanas'),
            if (porCategoria.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text('Nenhuma série nas últimas 4 semanas.', style: TextStyle(color: Colors.grey.shade600)),
              )
            else
              _SeriesPorCategoria(porCategoria),
            testes,
            const CabecalhoSecao('Exercícios'),
            for (final r in exercicios) ...[
              ListTile(
                title: Text(r.exercicio.nome),
                subtitle: Text(
                  '${r.sessoes} ${r.sessoes == 1 ? 'sessão' : 'sessões'} · última ${formatarData(r.ultima, hoje: hoje)}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                trailing: const Icon(Icons.show_chart),
                onTap: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => EvolucaoExercicioPage(exercicioId: r.exercicio.id))),
              ),
              const Divider(height: 1),
            ],
          ],
        );
      },
    );
  }

  static String _porcento(double? v) => v == null ? '—' : '${(v * 100).round()}%';
}

class _Indicador extends StatelessWidget {
  final String titulo;
  final String valor;
  final String detalhe;
  const _Indicador({required this.titulo, required this.valor, required this.detalhe});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: Colors.black26)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo.toUpperCase(), style: TextStyle(fontSize: 10, letterSpacing: 1.2, color: Colors.grey.shade700)),
          const SizedBox(height: 4),
          Text(valor, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          Text(detalhe, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        ],
      ),
    ),
  );
}

class _SeriesPorCategoria extends StatelessWidget {
  final Map<CategoriaExercicio, int> total;
  const _SeriesPorCategoria(this.total);

  @override
  Widget build(BuildContext context) {
    final itens = total.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maior = itens.first.value;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (final MapEntry(key: categoria, value: n) in itens)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(width: 130, child: Text(categoria.rotulo, style: const TextStyle(fontSize: 13))),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: n / maior,
                      minHeight: 10,
                      color: Colors.black,
                      backgroundColor: Colors.black12,
                    ),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      '$n',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Últimos resultados dos testes de desempenho, com variação e lembrete.
class _SecaoTestes extends StatelessWidget {
  final Map<TipoTeste, ResumoTeste> resumo;
  final bool lembrete;
  final bool primeira;
  const _SecaoTestes({required this.resumo, required this.lembrete, required this.primeira});

  @override
  Widget build(BuildContext context) {
    void registrar() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegistrarTestesPage()));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CabecalhoSecao('Testes de desempenho'),
        if (lembrete)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Material(
              color: Colors.black,
              child: ListTile(
                leading: const Icon(Icons.timer_outlined, color: Colors.white),
                title: Text(
                  primeira ? 'Faça sua primeira bateria de testes' : 'Hora de refazer os testes',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'A cada $semanasEntreTestes semanas, para medir a evolução.',
                  style: const TextStyle(color: Colors.white70),
                ),
                onTap: registrar,
              ),
            ),
          ),
        for (final tipo in TipoTeste.values)
          ListTile(
            dense: true,
            title: Text(tipo.rotulo),
            subtitle: Text(tipo.mede, style: TextStyle(color: Colors.grey.shade600)),
            trailing: _valor(resumo[tipo]),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TesteDetalhePage(tipo: tipo))),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.black),
            icon: const Icon(Icons.add),
            label: const Text('REGISTRAR TESTES'),
            onPressed: registrar,
          ),
        ),
      ],
    );
  }

  Widget _valor(ResumoTeste? r) {
    if (r == null) return Text('—', style: TextStyle(color: Colors.grey.shade500));
    final v = r.variacaoUltima;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '${formatarNumero(r.ultimo.valor)} ${r.tipo.unidade}',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        if (v != null)
          Text(
            descreverVariacao(v),
            style: TextStyle(fontSize: 12, color: v < -0.005 ? Colors.red.shade800 : Colors.grey.shade700),
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/dados/evolucao_repositorio.dart';
import '../../treino/evolucao/desempenho.dart';
import '../../treino/evolucao/estatisticas.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/desempenho.dart';
import '../../treino/modelos/kendo.dart';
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
    return Container(
      color: SenpAiColors.fundoClaro,
      child: StreamBuilder<DadosEvolucao>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome));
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
                foregroundColor: SenpAiColors.indigoAizome,
                backgroundColor: SenpAiColors.superficieClara,
                side: const BorderSide(color: SenpAiColors.bordaHairline),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.timeline_rounded, color: SenpAiColors.bambuEscuro),
              label: const Text('LINHA DO TEMPO'),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => LinhaDoTempoPage(hoje: widget.hoje))),
            ),
          );
          final kendo = _SecaoKendo(
            presencas: d.presencas,
            desde: DateTime(hoje.year, hoje.month, hoje.day - 27),
            hoje: hoje,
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
                kendo,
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
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Indicador(
                      titulo: 'Aderência',
                      valor: _porcento(aderencia30),
                      detalhe: '30 dias · total ${_porcento(aderenciaTotal)}',
                    ),
                    const SizedBox(width: 10),
                    _Indicador(
                      titulo: 'Sequência',
                      valor: '${semanasSeguidas(d.sessoes, hoje: hoje)}',
                      detalhe: 'semanas seguidas',
                    ),
                    const SizedBox(width: 10),
                    _Indicador(titulo: 'RPE médio', valor: rpe == null ? '—' : formatarNumero(rpe), detalhe: '4 semanas'),
                  ],
                ),
              ),
              botaoLinha,
              const CabecalhoSecao('Sessões por semana'),
              SenpAiCard(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                child: GraficoBarrasSemanas(semanas: sessoesPorSemana(d.sessoes, hoje: hoje)),
              ),
              const CabecalhoSecao('Séries por categoria · 4 semanas'),
              if (porCategoria.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text('Nenhuma série nas últimas 4 semanas.', style: TextStyle(color: SenpAiColors.textoSecundario)),
                )
              else
                _Barras({for (final e in porCategoria.entries) e.key.rotulo: e.value}),
              kendo,
              testes,
              const CabecalhoSecao('Exercícios'),
              for (final r in exercicios)
                SenpAiCard(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    title: Text(
                      r.exercicio.nome,
                      style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome),
                    ),
                    subtitle: Text(
                      '${r.sessoes} ${r.sessoes == 1 ? 'sessão' : 'sessões'} · última ${formatarData(r.ultima, hoje: hoje)}',
                      style: const TextStyle(color: SenpAiColors.textoSecundario, fontFeatures: senpAiTabularFigures),
                    ),
                    trailing: const Icon(Icons.show_chart_rounded, color: SenpAiColors.bambuEscuro),
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => EvolucaoExercicioPage(exercicioId: r.exercicio.id))),
                  ),
                ),
            ],
          );
        },
      ),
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
        child: SenpAiCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: SenpAiColors.bambuEscuro,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                valor,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: SenpAiColors.indigoAizome,
                  fontFeatures: senpAiTabularFigures,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detalhe,
                style: const TextStyle(fontSize: 11, color: SenpAiColors.textoSecundario, height: 1.25),
              ),
            ],
          ),
        ),
      );
}

/// Keikos das últimas 4 semanas e quantas vezes cada modalidade foi treinada.
/// Só aparece depois da primeira resposta "Fui" ou "Não fui".
class _SecaoKendo extends StatelessWidget {
  final List<PresencaKeiko> presencas;
  final DateTime desde, hoje;
  const _SecaoKendo({required this.presencas, required this.desde, required this.hoje});

  @override
  Widget build(BuildContext context) {
    if (presencas.isEmpty) return const SizedBox.shrink();
    final r = resumoKeikos(presencas, desde: desde, hoje: hoje);
    final feitas = {
      for (final e in r.vezes.entries)
        if (e.value > 0) e.key.rotulo: e.value,
    };
    final semTreino = [for (final e in r.vezes.entries) if (e.value == 0) e.key.rotulo];
    const estilo = TextStyle(color: SenpAiColors.textoSecundario);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CabecalhoSecao('Kendo · 4 semanas'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            switch (r.keikos) { 0 => 'Nenhum keiko feito.', 1 => '1 keiko feito.', final n => '$n keikos feitos.' },
            style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome),
          ),
        ),
        if (feitas.isNotEmpty) _Barras(feitas),
        if (r.keikos > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              feitas.isEmpty
                  ? 'Marque o que treinou em cada keiko, na Agenda, para ver as modalidades aqui.'
                  : semTreino.isEmpty
                      ? 'Todas as modalidades foram treinadas.'
                      : 'Sem treino: ${semTreino.join(', ')}.',
              style: estilo,
            ),
          ),
      ],
    );
  }
}

/// Barras horizontais, da maior para a menor.
class _Barras extends StatelessWidget {
  final Map<String, int> total;
  const _Barras(this.total);

  @override
  Widget build(BuildContext context) {
    final itens = total.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maior = itens.first.value;
    return SenpAiCard(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        children: [
          for (final MapEntry(key: rotulo, value: n) in itens)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 130,
                    child: Text(
                      rotulo,
                      style: const TextStyle(fontSize: 13, color: SenpAiColors.textoPrincipal),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: SenpAiRadius.borderPill,
                      child: LinearProgressIndicator(
                        value: n / maior,
                        minHeight: 9,
                        color: SenpAiColors.indigoAizome,
                        backgroundColor: SenpAiColors.washi,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      '$n',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: SenpAiColors.indigoAizome,
                        fontFeatures: senpAiTabularFigures,
                      ),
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
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Material(
              color: SenpAiColors.indigoAizome,
              borderRadius: SenpAiRadius.borderMd,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: const Icon(Icons.timer_outlined, color: SenpAiColors.bambuShinai),
                title: Text(
                  primeira ? 'Faça sua primeira bateria de testes' : 'Hora de refazer os testes',
                  style: const TextStyle(color: SenpAiColors.washi, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'A cada $semanasEntreTestes semanas, para medir a evolução.',
                  style: const TextStyle(color: SenpAiColors.textoSecundarioEscuro),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, color: SenpAiColors.bambuShinai),
                onTap: registrar,
              ),
            ),
          ),
        SenpAiCard(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              for (var i = 0; i < TipoTeste.values.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                ListTile(
                  dense: true,
                  title: Text(
                    TipoTeste.values[i].rotulo,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome),
                  ),
                  subtitle: Text(TipoTeste.values[i].mede, style: const TextStyle(color: SenpAiColors.textoSecundario)),
                  trailing: _valor(resumo[TipoTeste.values[i]]),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => TesteDetalhePage(tipo: TipoTeste.values[i]))),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: SenpAiColors.indigoAizome),
            icon: const Icon(Icons.add_rounded),
            label: const Text('REGISTRAR TESTES'),
            onPressed: registrar,
          ),
        ),
      ],
    );
  }

  Widget _valor(ResumoTeste? r) {
    if (r == null) return const Text('—', style: TextStyle(color: SenpAiColors.neutro));
    final v = r.variacaoUltima;
    final corVariacao = v == null
        ? SenpAiColors.textoSecundario
        : v < -0.005
            ? SenpAiColors.erro
            : v > 0.005
                ? SenpAiColors.sucesso
                : SenpAiColors.textoSecundario;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '${formatarNumero(r.ultimo.valor)} ${r.tipo.unidade}',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: SenpAiColors.indigoAizome,
            fontFeatures: senpAiTabularFigures,
          ),
        ),
        if (v != null)
          Text(
            descreverVariacao(v),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: corVariacao),
          ),
      ],
    );
  }
}

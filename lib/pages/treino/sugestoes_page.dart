import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/dados/sugestao_repositorio.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/progressao.dart';
import '../../treino/treino_servicos.dart';
import 'treino_comum.dart';

/// Sugestões de progressão: pendentes para aceitar ou recusar, e as
/// respondidas mais recentes.
class SugestoesPage extends StatefulWidget {
  const SugestoesPage({super.key});

  @override
  State<SugestoesPage> createState() => _SugestoesPageState();
}

class _SugestoesPageState extends State<SugestoesPage> {
  final _repo = TreinoServicos.instancia.sugestoes;
  late final _stream = _repo.observar();
  static const _limiteRespondidas = 20;

  Future<void> _aceitar(SugestaoProgressao s) async {
    final res = await _repo.aceitar(s.id);
    if (mounted) avisar(context, res.mensagem);
  }

  Future<void> _recusar(SugestaoProgressao s) async {
    await _repo.recusar(s.id);
    if (mounted) avisar(context, 'Sugestão recusada. A ficha continua igual.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(titulo: 'Sugestões'),
      body: StreamBuilder<List<SugestaoDetalhada>>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome));
          final todas = snap.data!;
          final pendentes = todas.where((d) => d.sugestao.status == StatusSugestao.pendente).toList();
          final respondidas =
              todas.where((d) => d.sugestao.status != StatusSugestao.pendente).take(_limiteRespondidas).toList();
          return ListView(
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              const _Aviso(),
              const CabecalhoSecao('Pendentes'),
              if (pendentes.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: SenpAiCard(
                    color: SenpAiColors.superficieSuave,
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Nenhuma sugestão pendente. Elas aparecem quando você finaliza uma sessão.',
                      style: TextStyle(color: SenpAiColors.textoSecundario),
                    ),
                  ),
                ),
              for (final d in pendentes) _cartao(d),
              if (respondidas.isNotEmpty) ...[
                const CabecalhoSecao('Respondidas'),
                for (final d in respondidas) _respondida(d),
              ],
            ],
          );
        },
      ),
    );
  }

  String _titulo(SugestaoDetalhada d) =>
      d.sugestao.tipo == TipoSugestao.deload ? 'Semana leve' : (d.nomeExercicio ?? 'Exercício removido');

  List<String> _mudancas(SugestaoDetalhada d) {
    final s = d.sugestao;
    if (s.de == null || s.para == null) return const [];
    return descreverMudancas(s.de!, s.para!, d.tipoMedida ?? TipoMedida.repeticoes);
  }

  Widget _cartao(SugestaoDetalhada d) {
    final s = d.sugestao;
    final mudancas = _mudancas(d);
    return SenpAiCard(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _titulo(d),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: SenpAiColors.indigoAizome,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: SenpAiColors.bambuEscuro.withValues(alpha: 0.10),
                  borderRadius: SenpAiRadius.borderPill,
                ),
                child: Text(
                  s.tipo.rotulo.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: SenpAiColors.bambuEscuro,
                  ),
                ),
              ),
            ],
          ),
          if (d.nomeFicha != null) ...[
            const SizedBox(height: 2),
            Text(
              '${d.nomeFicha} · ${formatarData(s.criadaEm)}',
              style: const TextStyle(color: SenpAiColors.textoSecundario, fontSize: 13),
            ),
          ],
          const SizedBox(height: 10),
          for (final m in mudancas)
            Text(
              m,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: SenpAiColors.sucesso,
                fontFeatures: senpAiTabularFigures,
              ),
            ),
          if (mudancas.isNotEmpty) const SizedBox(height: 6),
          Text(s.motivo, style: const TextStyle(color: SenpAiColors.textoPrincipal, height: 1.45)),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => _recusar(s),
                style: TextButton.styleFrom(foregroundColor: SenpAiColors.textoSecundario),
                child: const Text('RECUSAR'),
              ),
              const SizedBox(width: 4),
              TextButton(
                onPressed: () => _aceitar(s),
                style: TextButton.styleFrom(foregroundColor: SenpAiColors.indigoAizome),
                child: const Text('ACEITAR', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _respondida(SugestaoDetalhada d) {
    final s = d.sugestao;
    final (icone, cor) = switch (s.status) {
      StatusSugestao.aceita => (Icons.check_circle_outline_rounded, SenpAiColors.sucesso),
      StatusSugestao.recusada => (Icons.cancel_outlined, SenpAiColors.neutro),
      _ => (Icons.remove_circle_outline, SenpAiColors.neutro),
    };
    final mudancas = _mudancas(d);
    return SenpAiCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: SenpAiColors.superficieSuave,
      child: ListTile(
        dense: true,
        leading: Icon(icone, color: cor),
        title: Text(_titulo(d), style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.textoPrincipal)),
        subtitle: Text(
          [
            s.status.rotulo,
            if (s.respondidaEm != null) formatarData(s.respondidaEm!),
            if (mudancas.isNotEmpty) mudancas.join(', ') else s.tipo.rotulo,
          ].join(' · '),
          style: const TextStyle(color: SenpAiColors.textoSecundario),
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso();

  @override
  Widget build(BuildContext context) => const SenpAiDicaBanner(
        titulo: 'Dica do SenpAI',
        texto: 'Sugestões automáticas, geradas por regras fixas a partir das suas sessões. '
            'Não substituem a orientação de um sensei ou preparador físico. '
            'Com dor, não aumente o treino.',
        mostrarHanko: true,
      );
}

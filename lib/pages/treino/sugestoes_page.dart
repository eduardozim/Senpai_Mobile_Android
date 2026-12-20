import 'package:flutter/material.dart';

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
      backgroundColor: Colors.white,
      appBar: AppBar(title: tituloAppBar('Sugestões'), centerTitle: true),
      body: StreamBuilder<List<SugestaoDetalhada>>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));
          final todas = snap.data!;
          final pendentes = todas.where((d) => d.sugestao.status == StatusSugestao.pendente).toList();
          final respondidas =
              todas.where((d) => d.sugestao.status != StatusSugestao.pendente).take(_limiteRespondidas).toList();
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const _Aviso(),
              const CabecalhoSecao('Pendentes'),
              if (pendentes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    'Nenhuma sugestão pendente. Elas aparecem quando você finaliza uma sessão.',
                    style: TextStyle(color: Colors.grey.shade600),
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
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      decoration: BoxDecoration(border: Border.all(color: Colors.black26)),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(_titulo(d), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              Text(s.tipo.rotulo.toUpperCase(),
                  style: TextStyle(fontSize: 11, letterSpacing: 1.2, color: Colors.grey.shade700)),
            ],
          ),
          if (d.nomeFicha != null)
            Text('${d.nomeFicha} · ${formatarData(s.criadaEm)}', style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 8),
          for (final m in mudancas) Text(m, style: const TextStyle(fontWeight: FontWeight.bold)),
          if (mudancas.isNotEmpty) const SizedBox(height: 6),
          Text(s.motivo),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => _recusar(s),
                style: TextButton.styleFrom(foregroundColor: Colors.grey.shade800),
                child: const Text('RECUSAR'),
              ),
              TextButton(
                onPressed: () => _aceitar(s),
                style: TextButton.styleFrom(foregroundColor: Colors.black),
                child: const Text('ACEITAR', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _respondida(SugestaoDetalhada d) {
    final s = d.sugestao;
    final icone = switch (s.status) {
      StatusSugestao.aceita => Icons.check,
      StatusSugestao.recusada => Icons.close,
      _ => Icons.remove,
    };
    final mudancas = _mudancas(d);
    return ListTile(
      dense: true,
      leading: Icon(icone, color: Colors.black54),
      title: Text(_titulo(d)),
      subtitle: Text(
        [
          s.status.rotulo,
          if (s.respondidaEm != null) formatarData(s.respondidaEm!),
          if (mudancas.isNotEmpty) mudancas.join(', ') else s.tipo.rotulo,
        ].join(' · '),
        style: TextStyle(color: Colors.grey.shade700),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso();

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: Colors.grey.shade100,
        padding: const EdgeInsets.all(16),
        child: Text(
          'Sugestões automáticas, geradas por regras fixas a partir das suas sessões. '
          'Não substituem a orientação de um sensei ou preparador físico. '
          'Com dor, não aumente o treino.',
          style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
        ),
      );
}

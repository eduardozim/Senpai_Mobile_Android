import 'package:flutter/material.dart';

import '../../treino/dados/sessao_repositorio.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/treino_servicos.dart';
import 'sessao_page.dart';
import 'sugestoes_page.dart';
import 'treino_comum.dart';

enum _AcaoSessao { reagendar, pular, excluir }

/// Sessões separadas em atrasadas, hoje, próximas e histórico.
class AgendaAba extends StatefulWidget {
  /// Dia considerado "hoje" (para testes). Padrão: a data atual.
  final DateTime? hoje;
  const AgendaAba({super.key, this.hoje});

  @override
  State<AgendaAba> createState() => _AgendaAbaState();
}

class _AgendaAbaState extends State<AgendaAba> {
  final _stream = TreinoServicos.instancia.sessoes.observarResumos();
  final _pendentes = TreinoServicos.instancia.sugestoes.observarPendentes();
  static const _limiteHistorico = 30;

  bool _pendente(StatusSessao s) => s == StatusSessao.planejada || s == StatusSessao.andamento;

  Future<void> _acao(_AcaoSessao acao, ResumoSessao r) async {
    final repo = TreinoServicos.instancia.sessoes;
    switch (acao) {
      case _AcaoSessao.reagendar:
        final hoje = soData(DateTime.now());
        final d = await showDatePicker(
          context: context,
          initialDate: r.sessao.data,
          firstDate: hoje.subtract(const Duration(days: 365)),
          lastDate: hoje.add(const Duration(days: 365 * 2)),
        );
        if (d != null) await repo.reagendar(r.sessao.id, d);
      case _AcaoSessao.pular:
        await repo.pular(r.sessao.id);
      case _AcaoSessao.excluir:
        final ok = await confirmar(context,
            titulo: 'Excluir sessão?',
            mensagem: 'A sessão de ${formatarData(r.sessao.data)} e as séries registradas serão apagadas.',
            acao: 'EXCLUIR');
        if (ok) await repo.excluir(r.sessao.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hoje = soData(widget.hoje ?? DateTime.now());
    return StreamBuilder<List<ResumoSessao>>(
      stream: _stream,
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));
        final todas = snap.data!;
        if (todas.isEmpty) {
          return const ListaVazia(
            icone: Icons.event_note_outlined,
            mensagem: 'Nenhuma sessão agendada.\nMonte uma ficha na aba Fichas e agende seu treino.',
          );
        }
        final atrasadas = todas.where((r) => _pendente(r.sessao.status) && r.sessao.data.isBefore(hoje)).toList();
        final doDia = todas.where((r) => _pendente(r.sessao.status) && r.sessao.data == hoje).toList();
        final proximas = todas.where((r) => _pendente(r.sessao.status) && r.sessao.data.isAfter(hoje)).toList();
        final historico = todas.where((r) => !_pendente(r.sessao.status)).toList().reversed.take(_limiteHistorico).toList();

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _AvisoSugestoes(stream: _pendentes),
            if (atrasadas.isNotEmpty) ...[
              CabecalhoSecao('Atrasadas (${atrasadas.length})', cor: Colors.red.shade800),
              for (final r in atrasadas) _tile(r, hoje, atrasada: true),
            ],
            const CabecalhoSecao('Hoje'),
            if (doDia.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text('Nenhum treino para hoje.', style: TextStyle(color: Colors.grey.shade600)),
              ),
            for (final r in doDia) _tile(r, hoje),
            if (proximas.isNotEmpty) ...[
              const CabecalhoSecao('Próximas'),
              for (final r in proximas) _tile(r, hoje),
            ],
            if (historico.isNotEmpty) ...[
              const CabecalhoSecao('Histórico'),
              for (final r in historico) _tile(r, hoje),
            ],
          ],
        );
      },
    );
  }

  Widget _tile(ResumoSessao r, DateTime hoje, {bool atrasada = false}) {
    final s = r.sessao;
    final pendente = _pendente(s.status);
    final icone = switch (s.status) {
      StatusSessao.concluida => Icons.check_circle,
      StatusSessao.parcial => Icons.timelapse,
      StatusSessao.pulada => Icons.remove_circle_outline,
      StatusSessao.andamento => Icons.play_circle_outline,
      StatusSessao.planejada => Icons.radio_button_unchecked,
    };
    final detalhes = [
      formatarData(s.data, hoje: hoje),
      if (s.status != StatusSessao.planejada) s.status.rotulo,
      if (r.totalSeries > 0 && s.status != StatusSessao.pulada) '${r.seriesConcluidas}/${r.totalSeries} séries',
      if (s.rpeSessao != null) 'RPE ${s.rpeSessao}',
    ];
    return Column(
      children: [
        ListTile(
          leading: Icon(icone, color: atrasada ? Colors.red.shade800 : Colors.black),
          title: Text(r.nomeFicha),
          subtitle: Text(detalhes.join(' · '), style: TextStyle(color: Colors.grey.shade700)),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => SessaoPage(sessaoId: s.id)),
          ),
          trailing: PopupMenuButton<_AcaoSessao>(
            tooltip: 'Opções da sessão',
            onSelected: (a) => _acao(a, r),
            itemBuilder: (_) => [
              if (s.status != StatusSessao.concluida)
                const PopupMenuItem(value: _AcaoSessao.reagendar, child: Text('Reagendar')),
              if (pendente) const PopupMenuItem(value: _AcaoSessao.pular, child: Text('Pular')),
              const PopupMenuItem(value: _AcaoSessao.excluir, child: Text('Excluir')),
            ],
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }
}

/// Faixa no topo da agenda com o número de sugestões pendentes.
class _AvisoSugestoes extends StatelessWidget {
  final Stream<int> stream;
  const _AvisoSugestoes({required this.stream});

  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
        stream: stream,
        builder: (context, snap) {
          final n = snap.data ?? 0;
          if (n == 0) return const SizedBox.shrink();
          return Material(
            color: Colors.black,
            child: ListTile(
              leading: const Icon(Icons.trending_up, color: Colors.white),
              title: Text(
                n == 1 ? '1 sugestão de progressão' : '$n sugestões de progressão',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              trailing: const Icon(Icons.chevron_right, color: Colors.white),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SugestoesPage())),
            ),
          );
        },
      );
}

import 'package:flutter/material.dart';

import '../../treino/dados/kendo_repositorio.dart';
import '../../treino/dados/sessao_repositorio.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/kendo.dart';
import '../../treino/progressao/regras_kendo.dart';
import '../../treino/treino_servicos.dart';
import 'eventos_page.dart';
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
  late final DateTime _hoje = soData(widget.hoje ?? DateTime.now());
  late final _kendo = TreinoServicos.instancia.kendo.observarAgenda(_hoje);

  @override
  void initState() {
    super.initState();
    // Shiai que entrou na janela desde a última abertura vira sugestão.
    TreinoServicos.instancia.sugestoes.avaliarShiai(hoje: _hoje);
  }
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
    return StreamBuilder<AgendaKendo>(
      stream: _kendo,
      initialData: AgendaKendo.vazia,
      builder: (context, kendo) => _lista(kendo.data!),
    );
  }

  Widget _lista(AgendaKendo kendo) {
    final hoje = _hoje;
    return StreamBuilder<List<ResumoSessao>>(
      stream: _stream,
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));
        final todas = snap.data!;
        if (todas.isEmpty && kendo.compromissos.isEmpty) {
          return const ListaVazia(
            icone: Icons.event_note_outlined,
            mensagem: 'Nenhuma sessão agendada.\nMonte uma ficha na aba Fichas e agende seu treino.',
          );
        }
        final atrasadas = todas.where((r) => _pendente(r.sessao.status) && r.sessao.data.isBefore(hoje)).toList();
        final doDia = todas.where((r) => _pendente(r.sessao.status) && r.sessao.data == hoje).toList();
        final proximas = todas.where((r) => _pendente(r.sessao.status) && r.sessao.data.isAfter(hoje)).toList();
        final historico = todas.where((r) => !_pendente(r.sessao.status)).toList().reversed.take(_limiteHistorico).toList();
        final kendoHoje = kendo.compromissos.where((c) => c.data == hoje).toList();
        // Próximas: sessões e compromissos de Kendo na ordem da data (o
        // compromisso antes da sessão no mesmo dia).
        final futuras = <(DateTime, int, Widget)>[
          for (final c in kendo.compromissos)
            if (c.data.isAfter(hoje)) (c.data, 0, _tileKendo(c, hoje)),
          for (final r in proximas) (r.sessao.data, 1, _tile(r, hoje, aviso: kendo.avisos[r.sessao.id])),
        ]..sort((a, b) {
            final c = a.$1.compareTo(b.$1);
            return c != 0 ? c : a.$2.compareTo(b.$2);
          });

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _AvisoSugestoes(stream: _pendentes),
            if (kendo.proximoShiai case final shiai?) _faixaShiai(shiai, hoje),
            if (atrasadas.isNotEmpty) ...[
              CabecalhoSecao('Atrasadas (${atrasadas.length})', cor: Colors.red.shade800),
              for (final r in atrasadas) _tile(r, hoje, atrasada: true),
            ],
            const CabecalhoSecao('Hoje'),
            for (final c in kendoHoje) _tileKendo(c, hoje),
            if (doDia.isEmpty && kendoHoje.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text('Nenhum treino para hoje.', style: TextStyle(color: Colors.grey.shade600)),
              ),
            for (final r in doDia) _tile(r, hoje, aviso: kendo.avisos[r.sessao.id]),
            if (futuras.isNotEmpty) ...[
              const CabecalhoSecao('Próximas'),
              for (final f in futuras) f.$3,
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

  /// Faixa com a contagem para o próximo shiai (até 30 dias).
  Widget _faixaShiai(EventoKendo shiai, DateTime hoje) {
    final faltam = shiai.data.difference(hoje).inDays;
    if (faltam > 30) return const SizedBox.shrink();
    final quando = faltam == 0 ? 'Shiai hoje' : 'Shiai em $faltam ${faltam == 1 ? 'dia' : 'dias'}';
    final reducao = faltam >= 1 && faltam <= RegrasKendo.diasJanelaShiai;
    return Container(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.black26))),
      child: ListTile(
        leading: const Icon(Icons.emoji_events_outlined, color: Colors.black),
        title: Text('$quando · ${formatarData(shiai.data, hoje: hoje)}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: reducao
            ? Text('Semana de shiai: volume menor e sem progressão.', style: TextStyle(color: Colors.grey.shade700))
            : null,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EventosPage())),
      ),
    );
  }

  Widget _tileKendo(CompromissoKendo c, DateTime hoje) => Column(
        children: [
          ListTile(
            dense: true,
            leading: Icon(iconeKendo(c.tipo), color: Colors.black54),
            title: Text(c.tipo.rotulo + (c.forte && c.tipo != TipoEventoKendo.shiai ? ' forte' : '')),
            subtitle: Text(
              [
                formatarData(c.data, hoje: hoje),
                if (c.recorrente) 'semanal',
                if (c.evento?.observacao != null) c.evento!.observacao!,
              ].join(' · '),
              style: TextStyle(color: Colors.grey.shade600),
            ),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EventosPage())),
          ),
          const Divider(height: 1),
        ],
      );

  Widget _tile(ResumoSessao r, DateTime hoje, {bool atrasada = false, String? aviso}) {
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
          subtitle: aviso == null
              ? Text(detalhes.join(' · '), style: TextStyle(color: Colors.grey.shade700))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(detalhes.join(' · '), style: TextStyle(color: Colors.grey.shade700)),
                    const SizedBox(height: 2),
                    Text(aviso, style: TextStyle(fontSize: 12, color: Colors.red.shade800)),
                  ],
                ),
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

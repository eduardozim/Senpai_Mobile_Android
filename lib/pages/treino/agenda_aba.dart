import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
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
    return Container(
      color: SenpAiColors.fundoClaro,
      child: StreamBuilder<AgendaKendo>(
        stream: _kendo,
        initialData: AgendaKendo.vazia,
        builder: (context, kendo) => _lista(kendo.data!),
      ),
    );
  }

  Widget _lista(AgendaKendo kendo) {
    final hoje = _hoje;
    return StreamBuilder<List<ResumoSessao>>(
      stream: _stream,
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome));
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
        final historico =
            todas.where((r) => !_pendente(r.sessao.status)).toList().reversed.take(_limiteHistorico).toList();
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
          padding: const EdgeInsets.only(top: 8, bottom: 28),
          children: [
            _AvisoSugestoes(stream: _pendentes),
            if (kendo.proximoShiai case final shiai?) _faixaShiai(shiai, hoje),
            if (atrasadas.isNotEmpty) ...[
              CabecalhoSecao('Atrasadas (${atrasadas.length})', cor: SenpAiColors.erro),
              for (final r in atrasadas) _tile(r, hoje, atrasada: true),
            ],
            const CabecalhoSecao('Hoje'),
            for (final c in kendoHoje) _tileKendo(c, hoje),
            if (doDia.isEmpty && kendoHoje.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: SenpAiCard(
                  color: SenpAiColors.superficieSuave,
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Text(
                    'Nenhum treino para hoje.',
                    style: TextStyle(color: SenpAiColors.textoSecundario),
                  ),
                ),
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
    final accent = reducao ? SenpAiColors.atencao : SenpAiColors.bambuEscuro;
    return SenpAiCard(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      color: SenpAiColors.superficieSuave,
      borderColor: accent.withValues(alpha: 0.45),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EventosPage())),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: SenpAiRadius.borderSm,
          ),
          child: Icon(Icons.emoji_events_outlined, color: accent),
        ),
        title: Text(
          '$quando · ${formatarData(shiai.data, hoje: hoje)}',
          style: const TextStyle(fontWeight: FontWeight.w700, color: SenpAiColors.indigoAizome),
        ),
        subtitle: reducao
            ? const Text(
                'Semana de shiai: volume menor e sem progressão.',
                style: TextStyle(color: SenpAiColors.atencao),
              )
            : null,
        trailing: const Icon(Icons.chevron_right_rounded, color: SenpAiColors.bambuEscuro),
      ),
    );
  }

  Widget _tileKendo(CompromissoKendo c, DateTime hoje) => SenpAiCard(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        color: SenpAiColors.superficieSuave,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EventosPage())),
        child: ListTile(
          dense: true,
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: SenpAiColors.bambuEscuro.withValues(alpha: 0.12),
              borderRadius: SenpAiRadius.borderSm,
            ),
            child: Icon(iconeKendo(c.tipo), size: 20, color: SenpAiColors.bambuEscuro),
          ),
          title: Text(
            c.tipo.rotulo + (c.forte && c.tipo != TipoEventoKendo.shiai ? ' forte' : ''),
            style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.textoPrincipal),
          ),
          subtitle: Text(
            [
              formatarData(c.data, hoje: hoje),
              if (c.recorrente) 'semanal',
              if (c.evento?.observacao != null) c.evento!.observacao!,
            ].join(' · '),
            style: const TextStyle(color: SenpAiColors.textoSecundario),
          ),
        ),
      );

  Widget _tile(ResumoSessao r, DateTime hoje, {bool atrasada = false, String? aviso}) {
    final s = r.sessao;
    final pendente = _pendente(s.status);
    final (icone, cor) = switch (s.status) {
      StatusSessao.concluida => (Icons.check_circle_rounded, SenpAiColors.sucesso),
      StatusSessao.parcial => (Icons.timelapse_rounded, SenpAiColors.atencao),
      StatusSessao.pulada => (Icons.remove_circle_outline_rounded, SenpAiColors.neutro),
      StatusSessao.andamento => (Icons.play_circle_outline_rounded, SenpAiColors.processamento),
      StatusSessao.planejada => (
          atrasada ? Icons.warning_amber_rounded : Icons.radio_button_unchecked,
          atrasada ? SenpAiColors.erro : SenpAiColors.indigoAizome,
        ),
    };
    final detalhes = [
      formatarData(s.data, hoje: hoje),
      if (s.status != StatusSessao.planejada) s.status.rotulo,
      if (r.totalSeries > 0 && s.status != StatusSessao.pulada) '${r.seriesConcluidas}/${r.totalSeries} séries',
      if (s.rpeSessao != null) 'RPE ${s.rpeSessao}',
    ];
    return SenpAiCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      borderColor: atrasada ? SenpAiColors.erro.withValues(alpha: 0.45) : SenpAiColors.bordaHairline,
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: cor.withValues(alpha: 0.10),
            borderRadius: SenpAiRadius.borderSm,
          ),
          child: Icon(icone, color: cor),
        ),
        title: Text(
          r.nomeFicha,
          style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome),
        ),
        subtitle: aviso == null
            ? Text(
                detalhes.join(' · '),
                style: const TextStyle(color: SenpAiColors.textoSecundario, fontFeatures: senpAiTabularFigures),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    detalhes.join(' · '),
                    style: const TextStyle(color: SenpAiColors.textoSecundario, fontFeatures: senpAiTabularFigures),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1, right: 4),
                        child: Icon(Icons.warning_amber_rounded, size: 14, color: SenpAiColors.atencao),
                      ),
                      Expanded(
                        child: Text(
                          aviso,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SenpAiColors.atencao,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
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
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
            child: Material(
              color: SenpAiColors.indigoAizome,
              borderRadius: SenpAiRadius.borderMd,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: const Icon(Icons.trending_up_rounded, color: SenpAiColors.bambuShinai),
                title: Text(
                  n == 1 ? '1 sugestão de progressão' : '$n sugestões de progressão',
                  style: const TextStyle(color: SenpAiColors.washi, fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, color: SenpAiColors.bambuShinai),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SugestoesPage())),
              ),
            ),
          );
        },
      );
}

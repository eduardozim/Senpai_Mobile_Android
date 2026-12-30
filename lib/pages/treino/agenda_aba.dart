import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/agenda/fila_treinos.dart';
import '../../treino/dados/kendo_repositorio.dart';
import '../../treino/dados/sessao_repositorio.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/enums.dart';
import '../../treino/modelos/ficha.dart';
import '../../treino/modelos/kendo.dart';
import '../../treino/progressao/regras_kendo.dart';
import '../../treino/treino_servicos.dart';
import 'eventos_page.dart';
import 'modalidades_sheet.dart';
import 'sessao_page.dart';
import 'sugestoes_page.dart';
import 'treino_comum.dart';

enum _AcaoSessao { reagendar, pular, excluir }

enum _AcaoKeiko { modalidades, fui, naoFui }

/// Atrasados, hoje, próximos e histórico. Atrasados e hoje, juntos, mostram no
/// máximo um treino de academia e um de Kendo (D-047).
class AgendaAba extends StatefulWidget {
  /// Dia considerado "hoje" (para testes). Padrão: a data atual.
  final DateTime? hoje;
  const AgendaAba({super.key, this.hoje});

  @override
  State<AgendaAba> createState() => _AgendaAbaState();
}

class _AgendaAbaState extends State<AgendaAba> with WidgetsBindingObserver {
  final _pendentes = TreinoServicos.instancia.sugestoes.observarPendentes();
  late DateTime _hoje;
  late Stream<List<ResumoSessao>> _stream;
  late Stream<AgendaKendo> _kendo;

  /// Última mudança que a fila fez sozinha, até o kendoca fechar o aviso.
  AjusteFila? _ajuste;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _abrirDia();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // O app pode voltar em outro dia sem ter sido fechado.
    if (state == AppLifecycleState.resumed && widget.hoje == null && soData(DateTime.now()) != _hoje) {
      setState(_abrirDia);
    }
  }

  void _abrirDia() {
    _hoje = soData(widget.hoje ?? DateTime.now());
    final hoje = _hoje;
    _stream = _fila(hoje);
    _kendo = TreinoServicos.instancia.kendo.observarAgenda(hoje);
    // Shiai que entrou na janela desde a última abertura vira sugestão.
    TreinoServicos.instancia.sugestoes.avaliarShiai(hoje: hoje);
  }

  /// As sessões, sempre depois de organizar a fila. Quando ela muda, a própria
  /// gravação traz a lista nova.
  Stream<List<ResumoSessao>> _fila(DateTime hoje) async* {
    final repo = TreinoServicos.instancia.sessoes;
    await for (final resumos in repo.observarResumos()) {
      final ajuste = await repo.organizar(hoje);
      if (ajuste == null) {
        yield resumos;
      } else if (mounted) {
        setState(() => _ajuste = ajuste);
      }
    }
  }

  static const _limiteHistorico = 30;

  bool _pendente(StatusSessao s) => s == StatusSessao.planejada || s == StatusSessao.andamento;

  Future<void> _acao(_AcaoSessao acao, ResumoSessao r) async {
    final repo = TreinoServicos.instancia.sessoes;
    switch (acao) {
      case _AcaoSessao.reagendar:
        final hoje = _hoje;
        final d = await showDatePicker(
          context: context,
          initialDate: r.sessao.data.isBefore(hoje) ? hoje : r.sessao.data,
          firstDate: hoje,
          lastDate: hoje.add(const Duration(days: 365 * 2)),
        );
        if (d != null) await repo.reagendar(r.sessao.id, d, hoje: hoje);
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
        final keikoAtrasado = kendo.keikoAtrasado;
        if (todas.isEmpty && kendo.compromissos.isEmpty && keikoAtrasado == null && kendo.historico.isEmpty) {
          return const ListaVazia(
            icone: Icons.event_note_outlined,
            mensagem: 'Nenhuma sessão agendada.\nMonte uma ficha na aba Fichas e agende seu treino.',
          );
        }
        // A fila já deixou um treino por dia; o primeiro pendente é o de agora.
        final pendentes = todas.where((r) => _pendente(r.sessao.status)).toList();
        final primeiro = pendentes.firstOrNull;
        final atual = primeiro != null && !primeiro.sessao.data.isAfter(hoje) ? primeiro : null;
        final atrasada = atual != null && atual.sessao.data.isBefore(hoje);
        final proximas = pendentes.skip(atual == null ? 0 : 1);
        final kendoHoje = kendo.compromissos.where((c) => c.data == hoje).toList();
        // Do mais recente ao mais antigo; no mesmo dia, a academia primeiro.
        final historico = <(DateTime, int, Widget)>[
          for (final (i, r) in todas.reversed.indexed)
            if (!_pendente(r.sessao.status)) (r.sessao.data, i, _tile(r, hoje)),
          for (final k in kendo.historico) (k.data, todas.length, _tileHistoricoKeiko(k.data, k.foi, kendo.presencas, hoje)),
        ]..sort((a, b) {
            final c = b.$1.compareTo(a.$1);
            return c != 0 ? c : a.$2.compareTo(b.$2);
          });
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
            if (_ajuste case final a?) _avisoFila(a, hoje),
            ..._avisosValidade(pendentes, hoje),
            if (atrasada || keikoAtrasado != null) ...[
              const CabecalhoSecao('Atrasados', cor: SenpAiColors.erro),
              if (keikoAtrasado != null) _tileKendo(keikoAtrasado, hoje, atrasado: true, presencas: kendo.presencas),
              if (atrasada) _tile(atual, hoje, atrasada: true),
            ],
            const CabecalhoSecao('Hoje'),
            if (kendoHoje.firstOrNull case final c?)
              _tileKendo(c, hoje, presencas: kendo.presencas, outros: kendoHoje.length - 1),
            if ((atual == null || atrasada) && kendoHoje.isEmpty)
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
            if (atual != null && !atrasada) _tile(atual, hoje, aviso: kendo.avisos[atual.sessao.id]),
            if (futuras.isNotEmpty) ...[
              const CabecalhoSecao('Próximas'),
              for (final f in futuras) f.$3,
            ],
            if (historico.isNotEmpty) ...[
              const CabecalhoSecao('Histórico'),
              for (final h in historico.take(_limiteHistorico)) h.$3,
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

  Widget _aviso(IconData icone, String texto, {Widget? acao}) => SenpAiCard(
        margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
        color: SenpAiColors.superficieSuave,
        borderColor: SenpAiColors.atencao.withValues(alpha: 0.45),
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Row(
          children: [
            Icon(icone, color: SenpAiColors.atencao),
            const SizedBox(width: 12),
            Expanded(child: Text(texto, style: const TextStyle(color: SenpAiColors.textoPrincipal))),
            acao ?? const SizedBox(width: 8),
          ],
        ),
      );

  /// O que a fila mudou sozinha. Fica até ser fechado.
  Widget _avisoFila(AjusteFila a, DateTime hoje) {
    final outros = a.total - 1;
    return _aviso(
      Icons.low_priority_rounded,
      '${a.nomeFicha} passou de ${formatarData(a.de, hoje: hoje)} para '
      '${a.para == hoje ? 'hoje' : formatarData(a.para, hoje: hoje)}.'
      '${outros == 0 ? '' : outros == 1 ? ' Mais 1 treino mudou de dia.' : ' Mais $outros treinos mudaram de dia.'}',
      acao: IconButton(
        icon: const Icon(Icons.close_rounded, color: SenpAiColors.neutro),
        tooltip: 'Fechar aviso',
        onPressed: () => setState(() => _ajuste = null),
      ),
    );
  }

  /// Fichas com treinos na fila que vencem em até 7 dias ou têm treinos
  /// marcados para depois da validade.
  List<Widget> _avisosValidade(List<ResumoSessao> pendentes, DateTime hoje) {
    final fichas = <String, FichaTreino>{for (final r in pendentes) r.ficha.id: r.ficha};
    return [
      for (final f in fichas.values)
        if (f.diasParaVencer(hoje) case final faltam?)
          () {
            final fora = pendentes.where((r) => r.ficha.id == f.id && r.foraDaValidade).toList();
            final fim = formatarDataCompleta(f.fim!);
            if (fora.isNotEmpty) {
              final ultimo = fora.last.sessao.data;
              return _aviso(
                Icons.event_busy_outlined,
                '${f.nome}: validade até $fim, com ${fora.length} '
                '${fora.length == 1 ? 'treino marcado' : 'treinos marcados'} para depois.',
                acao: TextButton(
                  onPressed: () => TreinoServicos.instancia.fichas.estenderValidade(f.id, ultimo),
                  child: Text('ESTENDER ATÉ\n${formatarDataCompleta(ultimo)}', textAlign: TextAlign.center),
                ),
              );
            }
            return faltam > diasAvisoValidade ? null : _aviso(Icons.event_outlined, '${f.nome}: ${textoValidade(f, hoje)!.$1}.');
          }(),
    ].nonNulls.toList();
  }

  /// Grava a resposta. Depois de um "Fui" novo, pergunta o que foi treinado;
  /// antes de apagar modalidades já marcadas, confirma.
  Future<void> _responder(DateTime data, bool? foi, Map<DateTime, PresencaKeiko> presencas) async {
    final atual = presencas[data];
    if (atual?.foi == foi) return;
    if (atual != null && atual.modalidades.isNotEmpty) {
      final ok = await confirmar(context,
          titulo: 'Apagar o que treinou?',
          mensagem: 'As modalidades marcadas no keiko de ${formatarData(data, hoje: _hoje)} serão apagadas.',
          acao: 'APAGAR');
      if (!ok) return;
    }
    await TreinoServicos.instancia.kendo.responderKeiko(data, foi);
    if (foi == true && mounted) await _escolherModalidades(data, presencas);
  }

  Future<void> _escolherModalidades(DateTime data, Map<DateTime, PresencaKeiko> presencas) async {
    final antes = presencas.values.where((p) => p.data.isBefore(data) && p.modalidades.isNotEmpty).toList()
      ..sort((a, b) => a.data.compareTo(b.data));
    final escolhidas = await escolherModalidades(
      context,
      quando: formatarData(data, hoje: _hoje),
      atuais: presencas[data]?.modalidades ?? const {},
      anteriores: antes.lastOrNull?.modalidades ?? const {},
    );
    if (escolhidas != null) {
      await TreinoServicos.instancia.kendo.responderKeiko(data, true, modalidades: escolhidas);
    }
  }

  static String _nomes(Set<ModalidadeKendo> m) => m.map((x) => x.rotulo).join(', ');

  Widget _tileHistoricoKeiko(DateTime data, bool? foi, Map<DateTime, PresencaKeiko> presencas, DateTime hoje) {
    final modalidades = presencas[data]?.modalidades ?? const {};
    final (icone, cor, texto) = switch (foi) {
      true => (Icons.check_circle_rounded, SenpAiColors.sucesso, 'Fui'),
      false => (Icons.remove_circle_outline_rounded, SenpAiColors.neutro, 'Não fui'),
      null => (Icons.help_outline_rounded, SenpAiColors.neutro, 'Sem resposta'),
    };
    return SenpAiCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: cor.withValues(alpha: 0.10), borderRadius: SenpAiRadius.borderSm),
          child: Icon(icone, color: cor),
        ),
        title: const Text('Keiko', style: TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome)),
        subtitle: Text(
          '${formatarData(data, hoje: hoje)} · $texto${modalidades.isEmpty ? '' : '\n${_nomes(modalidades)}'}',
          style: const TextStyle(color: SenpAiColors.textoSecundario),
        ),
        onTap: foi == true ? () => _escolherModalidades(data, presencas) : null,
        trailing: PopupMenuButton<_AcaoKeiko>(
          tooltip: 'Opções do keiko',
          onSelected: (a) => switch (a) {
            _AcaoKeiko.modalidades => _escolherModalidades(data, presencas),
            _AcaoKeiko.fui => _responder(data, true, presencas),
            _AcaoKeiko.naoFui => _responder(data, false, presencas),
          },
          itemBuilder: (_) => [
            if (foi == true) const PopupMenuItem(value: _AcaoKeiko.modalidades, child: Text('O que treinei')),
            if (foi != true) const PopupMenuItem(value: _AcaoKeiko.fui, child: Text('Fui')),
            if (foi != false) const PopupMenuItem(value: _AcaoKeiko.naoFui, child: Text('Não fui')),
          ],
        ),
      ),
    );
  }

  /// [atrasado]: keiko passado sem resposta. [outros]: compromissos do mesmo
  /// dia que não aparecem aqui.
  Widget _tileKendo(
    CompromissoKendo c,
    DateTime hoje, {
    bool atrasado = false,
    Map<DateTime, PresencaKeiko> presencas = const {},
    int outros = 0,
  }) {
    final presenca = presencas[c.data]?.foi;
    final modalidades = presencas[c.data]?.modalidades ?? const {};
    final responde = c.tipo == TipoEventoKendo.keiko && !c.data.isAfter(hoje);
    return SenpAiCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: SenpAiColors.superficieSuave,
      borderColor: atrasado ? SenpAiColors.erro.withValues(alpha: 0.45) : SenpAiColors.bordaHairline,
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EventosPage())),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _linhaKendo(c, hoje, outros),
          if (responde)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Você foi ao keiko?', style: TextStyle(color: SenpAiColors.textoSecundario)),
                  ),
                  for (final (foi, texto) in const [(true, 'Fui'), (false, 'Não fui')])
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: Text(texto),
                        selected: presenca == foi,
                        shape: SenpAiRadius.chipShape,
                        showCheckmark: false,
                        backgroundColor: SenpAiColors.superficieClara,
                        selectedColor: SenpAiColors.indigoAizome,
                        labelStyle: TextStyle(
                          color: presenca == foi ? SenpAiColors.washi : SenpAiColors.textoPrincipal,
                          fontWeight: FontWeight.w600,
                        ),
                        // Tocar de novo na resposta marcada apaga a resposta.
                        onSelected: (marcar) => _responder(c.data, marcar ? foi : null, presencas),
                      ),
                    ),
                ],
              ),
            ),
          if (responde && presenca == true)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      modalidades.isEmpty ? 'Treino não informado' : _nomes(modalidades),
                      style: TextStyle(
                        color: modalidades.isEmpty ? SenpAiColors.textoSecundario : SenpAiColors.textoPrincipal,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _escolherModalidades(c.data, presencas),
                    child: const Text('O que treinei', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _linhaKendo(CompromissoKendo c, DateTime hoje, int outros) => ListTile(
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
              if (outros > 0) 'mais $outros na Agenda de Kendo',
            ].join(' · '),
            style: const TextStyle(color: SenpAiColors.textoSecundario),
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
      if (pendente && s.faltas.isNotEmpty) 'adiado de ${formatarData(s.faltas.last, hoje: hoje)}',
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

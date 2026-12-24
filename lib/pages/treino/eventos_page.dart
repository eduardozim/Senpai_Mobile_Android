import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/kendo.dart';
import '../../treino/progressao/regras_kendo.dart';
import '../../treino/treino_servicos.dart';
import 'perfil_page.dart';
import 'treino_comum.dart';

IconData iconeKendo(TipoEventoKendo tipo) => switch (tipo) {
      TipoEventoKendo.shiai => Icons.emoji_events_outlined,
      TipoEventoKendo.exame => Icons.workspace_premium_outlined,
      TipoEventoKendo.seminario => Icons.groups_outlined,
      TipoEventoKendo.keiko => Icons.sports_martial_arts,
    };

/// Agenda de Kendo: keiko semanal (do perfil) e eventos avulsos.
class EventosPage extends StatefulWidget {
  /// Dia considerado "hoje" (para testes). Padrão: a data atual.
  final DateTime? hoje;
  const EventosPage({super.key, this.hoje});

  @override
  State<EventosPage> createState() => _EventosPageState();
}

class _EventosPageState extends State<EventosPage> {
  final _kendo = TreinoServicos.instancia.kendo;
  late final _eventos = _kendo.observarEventos();
  late final _perfil = _kendo.observarPerfil();

  Future<void> _editar([EventoKendo? atual]) async {
    final evento = await showDialog<EventoKendo>(
      context: context,
      builder: (_) => _DialogoEvento(atual: atual, hoje: soData(widget.hoje ?? DateTime.now())),
    );
    if (evento == null) return;
    await _kendo.salvarEvento(evento);
    if (evento.tipo == TipoEventoKendo.shiai) {
      final s = await TreinoServicos.instancia.sugestoes.avaliarShiai(hoje: widget.hoje);
      if (s != null && mounted) avisar(context, 'Shiai próximo: veja a sugestão de semana de shiai.');
    }
  }

  Future<void> _excluir(EventoKendo e) async {
    final ok = await confirmar(context,
        titulo: 'Excluir evento?',
        mensagem: '${e.tipo.rotulo} de ${formatarData(e.data)} será apagado.',
        acao: 'EXCLUIR');
    if (ok) await _kendo.excluirEvento(e.id);
  }

  @override
  Widget build(BuildContext context) {
    final hoje = soData(widget.hoje ?? DateTime.now());
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(titulo: 'Agenda de Kendo'),
      floatingActionButton: FloatingActionButton(
        backgroundColor: SenpAiColors.indigoAizome,
        foregroundColor: SenpAiColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        tooltip: 'Novo evento',
        onPressed: _editar,
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          const CabecalhoSecao('Keiko semanal'),
          StreamBuilder<PerfilKendoca>(
            stream: _perfil,
            builder: (context, snap) {
              final p = snap.data;
              final dias = (p?.diasKeiko.toList() ?? <int>[])..sort();
              final texto = dias.isEmpty
                  ? 'Nenhum dia de keiko no perfil.'
                  : dias
                      .map((d) => '${diaSemanaCurto(d)}${p!.diasKeikoForte.contains(d) ? ' (forte)' : ''}')
                      .join(', ');
              return SenpAiCard(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: SenpAiColors.bambuEscuro.withValues(alpha: 0.12),
                      borderRadius: SenpAiRadius.borderSm,
                    ),
                    child: const Icon(Icons.sports_martial_arts, color: SenpAiColors.bambuEscuro),
                  ),
                  title: Text(texto, style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome)),
                  subtitle: const Text('Definido no perfil', style: TextStyle(color: SenpAiColors.textoSecundario)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: SenpAiColors.bambuEscuro),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PerfilPage())),
                ),
              );
            },
          ),
          StreamBuilder<List<EventoKendo>>(
            stream: _eventos,
            builder: (context, snap) {
              final todos = snap.data ?? const <EventoKendo>[];
              final proximos = todos.where((e) => !e.data.isBefore(hoje)).toList();
              final passados = todos.where((e) => e.data.isBefore(hoje)).toList().reversed.take(20).toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CabecalhoSecao('Próximos eventos'),
                  if (proximos.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: SenpAiCard(
                        color: SenpAiColors.superficieSuave,
                        padding: EdgeInsets.all(14),
                        child: Text(
                          'Nenhum evento. Toque em + para cadastrar um shiai, exame ou keiko extra.',
                          style: TextStyle(color: SenpAiColors.textoSecundario),
                        ),
                      ),
                    ),
                  for (final e in proximos) _tile(e, hoje),
                  if (passados.isNotEmpty) ...[
                    const CabecalhoSecao('Anteriores'),
                    for (final e in passados) _tile(e, hoje),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _tile(EventoKendo e, DateTime hoje) {
    final faltam = e.data.difference(hoje).inDays;
    final emJanela = e.tipo == TipoEventoKendo.shiai && faltam >= 1 && faltam <= RegrasKendo.diasJanelaShiai;
    final accent = emJanela ? SenpAiColors.atencao : SenpAiColors.indigoAizome;
    return SenpAiCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      borderColor: emJanela ? SenpAiColors.atencao.withValues(alpha: 0.45) : SenpAiColors.bordaHairline,
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.10),
            borderRadius: SenpAiRadius.borderSm,
          ),
          child: Icon(iconeKendo(e.tipo), color: accent),
        ),
        title: Text(e.tipo.rotulo, style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome)),
        subtitle: Text(
          [
            formatarData(e.data, hoje: hoje),
            if (faltam == 0) 'hoje' else if (faltam > 0) 'em $faltam ${faltam == 1 ? 'dia' : 'dias'}',
            if (e.tipo != TipoEventoKendo.shiai) e.intensidade.rotulo,
            if (emJanela) 'semana de shiai',
            if (e.observacao != null) e.observacao!,
          ].join(' · '),
          style: const TextStyle(color: SenpAiColors.textoSecundario),
        ),
        onTap: () => _editar(e),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: SenpAiColors.neutro),
          tooltip: 'Excluir',
          onPressed: () => _excluir(e),
        ),
      ),
    );
  }
}

class _DialogoEvento extends StatefulWidget {
  final EventoKendo? atual;
  final DateTime hoje;
  const _DialogoEvento({this.atual, required this.hoje});

  @override
  State<_DialogoEvento> createState() => _DialogoEventoState();
}

class _DialogoEventoState extends State<_DialogoEvento> {
  late TipoEventoKendo _tipo = widget.atual?.tipo ?? TipoEventoKendo.shiai;
  late DateTime _data = widget.atual?.data ?? widget.hoje;
  late IntensidadeKendo _intensidade = widget.atual?.intensidade ?? IntensidadeKendo.normal;
  late final _obs = TextEditingController(text: widget.atual?.observacao);

  @override
  void dispose() {
    _obs.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(widget.hoje.year - 1),
      lastDate: DateTime(widget.hoje.year + 2, 12, 31),
    );
    if (d != null) setState(() => _data = soData(d));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: SenpAiRadius.dialogShape,
        backgroundColor: SenpAiColors.superficieClara,
        title: Text(
          widget.atual == null ? 'Novo evento' : 'Editar evento',
          style: const TextStyle(color: SenpAiColors.indigoAizome, fontWeight: FontWeight.w600),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final t in TipoEventoKendo.values)
                    ChoiceChip(
                      label: Text(t.rotulo),
                      selected: _tipo == t,
                      shape: SenpAiRadius.chipShape,
                      showCheckmark: false,
                      backgroundColor: SenpAiColors.superficieClara,
                      selectedColor: SenpAiColors.indigoAizome,
                      side: BorderSide(color: _tipo == t ? SenpAiColors.indigoAizome : SenpAiColors.bordaHairline),
                      labelStyle: TextStyle(color: _tipo == t ? SenpAiColors.washi : SenpAiColors.textoPrincipal),
                      onSelected: (_) => setState(() => _tipo = t),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  shape: bordaReta,
                  foregroundColor: SenpAiColors.indigoAizome,
                  side: const BorderSide(color: SenpAiColors.bordaHairline),
                ),
                icon: const Icon(Icons.event, color: SenpAiColors.bambuEscuro),
                label: Text(formatarData(_data, hoje: widget.hoje)),
                onPressed: _escolherData,
              ),
              if (_tipo != TipoEventoKendo.shiai) ...[
                const SizedBox(height: 12),
                const Text('Intensidade', style: TextStyle(fontWeight: FontWeight.w700, color: SenpAiColors.indigoAizome)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final i in IntensidadeKendo.values)
                      ChoiceChip(
                        label: Text(i.rotulo),
                        selected: _intensidade == i,
                        shape: SenpAiRadius.chipShape,
                        showCheckmark: false,
                        backgroundColor: SenpAiColors.superficieClara,
                        selectedColor: SenpAiColors.indigoAizome,
                        side: BorderSide(
                          color: _intensidade == i ? SenpAiColors.indigoAizome : SenpAiColors.bordaHairline,
                        ),
                        labelStyle: TextStyle(
                          color: _intensidade == i ? SenpAiColors.washi : SenpAiColors.textoPrincipal,
                        ),
                        onSelected: (_) => setState(() => _intensidade = i),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _obs,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Observação (opcional)',
                  border: bordaCampo,
                  enabledBorder: bordaCampo,
                  focusedBorder: bordaCampoFoco,
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('CANCELAR')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(EventoKendo(
              id: widget.atual?.id ?? novoId(),
              tipo: _tipo,
              data: _data,
              intensidade: _tipo == TipoEventoKendo.shiai ? IntensidadeKendo.forte : _intensidade,
              observacao: _obs.text,
            )),
            child: const Text('SALVAR', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      );
}

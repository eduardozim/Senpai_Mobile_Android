import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/ficha.dart';
import '../../treino/treino_servicos.dart';
import 'treino_comum.dart';

/// Agenda uma ficha num dia, ou em dias da semana por algumas semanas ou até o
/// fim da validade.
class AgendarPage extends StatefulWidget {
  final FichaTreino ficha;

  /// Data inicial sugerida (padrão: hoje). Usada também nos testes.
  final DateTime? dataInicial;

  const AgendarPage({super.key, required this.ficha, this.dataInicial});

  @override
  State<AgendarPage> createState() => _AgendarPageState();
}

class _AgendarPageState extends State<AgendarPage> {
  late DateTime _data = () {
    final d = soData(widget.dataInicial ?? DateTime.now()), inicio = widget.ficha.inicio;
    return inicio != null && inicio.isAfter(d) ? inicio : d;
  }();
  bool _repetir = false;
  late final Set<int> _dias =
      widget.ficha.diasSemana.isEmpty ? {_data.weekday} : {...widget.ficha.diasSemana};

  /// Semanas de repetição; [_ateOFim] = até o fim da validade.
  late int _semanas = _temFim ? _ateOFim : 4;
  static const _ateOFim = 0;
  static const _maxSemanas = 52;

  bool get _temFim => widget.ficha.fim != null && !widget.ficha.fim!.isBefore(_data);

  List<DateTime> get _datas {
    if (!_repetir) return [_data];
    if (_semanas != _ateOFim) return datasRepeticao(_data, _dias, _semanas);
    return [
      for (final d in datasRepeticao(_data, _dias, _maxSemanas))
        if (!d.isAfter(widget.ficha.fim!)) d,
    ];
  }

  Future<void> _escolherData() async {
    final hoje = soData(DateTime.now());
    final d = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: hoje.subtract(const Duration(days: 365)),
      lastDate: hoje.add(const Duration(days: 365 * 2)),
    );
    if (d == null) return;
    setState(() {
      _data = soData(d);
      if (_semanas == _ateOFim && !_temFim) _semanas = 4;
    });
  }

  Future<void> _agendar() async {
    final datas = _datas;
    if (datas.isEmpty) {
      avisar(context, 'Escolha pelo menos um dia da semana.');
      return;
    }
    try {
      await TreinoServicos.instancia.sessoes.agendarVarias(
        fichaId: widget.ficha.id,
        datas: datas,
        diasSemana: _repetir ? {..._dias} : null,
      );
    } on StateError catch (e) {
      if (mounted) avisar(context, e.message);
      return;
    }
    if (!mounted) return;
    avisar(context, datas.length == 1 ? 'Sessão agendada.' : '${datas.length} sessões agendadas.');
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final datas = _datas;
    return Scaffold(
      backgroundColor: SenpAiColors.fundoClaro,
      appBar: appBarSenpai(titulo: 'Agendar'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SenpAiCard(
            padding: const EdgeInsets.all(16),
            child: Text(
              widget.ficha.nome,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: SenpAiColors.indigoAizome,
              ),
            ),
          ),
          const CabecalhoSecao('Data'),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              shape: bordaReta,
              foregroundColor: SenpAiColors.indigoAizome,
              backgroundColor: SenpAiColors.superficieClara,
              side: const BorderSide(color: SenpAiColors.bordaHairline),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.all(16),
            ),
            icon: const Icon(Icons.calendar_today_outlined, color: SenpAiColors.bambuEscuro),
            label: Text(formatarData(_data), style: const TextStyle(fontWeight: FontWeight.w600)),
            onPressed: _escolherData,
          ),
          const SizedBox(height: 8),
          SenpAiCard(
            child: SwitchListTile(
              title: const Text('Repetir semanalmente', style: TextStyle(fontWeight: FontWeight.w600)),
              value: _repetir,
              activeTrackColor: SenpAiColors.indigoAizome,
              onChanged: (v) => setState(() => _repetir = v),
            ),
          ),
          if (_repetir) ...[
            const CabecalhoSecao('Dias da semana'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var d = 1; d <= 7; d++)
                  FilterChip(
                    label: Text(diaSemanaCurto(d)),
                    selected: _dias.contains(d),
                    shape: SenpAiRadius.chipShape,
                    showCheckmark: false,
                    backgroundColor: SenpAiColors.superficieClara,
                    selectedColor: SenpAiColors.indigoAizome,
                    side: BorderSide(color: _dias.contains(d) ? SenpAiColors.indigoAizome : SenpAiColors.bordaHairline),
                    labelStyle: TextStyle(
                      color: _dias.contains(d) ? SenpAiColors.washi : SenpAiColors.textoPrincipal,
                      fontWeight: _dias.contains(d) ? FontWeight.w600 : FontWeight.w500,
                    ),
                    onSelected: (v) => setState(() => v ? _dias.add(d) : _dias.remove(d)),
                  ),
              ],
            ),
            const CabecalhoSecao('Por quantas semanas'),
            DropdownButtonFormField<int>(
              // Refaz o campo quando a data escolhida tira a opção da validade.
              key: ValueKey(_temFim),
              initialValue: _semanas,
              decoration: const InputDecoration(
                filled: true,
                fillColor: SenpAiColors.superficieClara,
                border: bordaCampo,
                enabledBorder: bordaCampo,
                focusedBorder: bordaCampoFoco,
              ),
              items: [
                if (_temFim)
                  DropdownMenuItem(
                    value: _ateOFim,
                    child: Text('Até o fim da validade (${formatarDataCompleta(widget.ficha.fim!)})'),
                  ),
                for (final n in [1, 2, 3, 4, 6, 8, 12])
                  DropdownMenuItem(value: n, child: Text(n == 1 ? '1 semana' : '$n semanas')),
              ],
              onChanged: (v) => setState(() => _semanas = v!),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            datas.isEmpty
                ? 'Nenhuma data no período.'
                : datas.length == 1
                    ? 'Será criada 1 sessão em ${formatarData(datas.first)}.'
                    : 'Serão criadas ${datas.length} sessões, de ${formatarData(datas.first)} a ${formatarData(datas.last)}.',
            style: const TextStyle(color: SenpAiColors.textoSecundario),
          ),
          if (widget.ficha.fim case final fim? when datas.any((d) => d.isAfter(fim)))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'A validade da ficha termina em ${formatarDataCompleta(fim)}.',
                style: const TextStyle(color: SenpAiColors.atencao, fontWeight: FontWeight.w600),
              ),
            ),
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Fica um treino por dia: se o dia já tiver outro, a fila passa para o próximo dia de treino.',
              style: TextStyle(color: SenpAiColors.textoSecundario, fontSize: 13),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: SenpAiColors.indigoAizome,
              foregroundColor: SenpAiColors.washi,
              shape: SenpAiRadius.pillShape,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            icon: const Icon(Icons.event_available_rounded, color: SenpAiColors.bambuShinai),
            label: const Text('AGENDAR', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.4)),
            onPressed: _agendar,
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/modelos/ficha.dart';
import '../../treino/treino_servicos.dart';
import 'treino_comum.dart';

/// Agenda uma ficha num dia, ou em dias da semana por algumas semanas.
class AgendarPage extends StatefulWidget {
  final FichaTreino ficha;

  /// Data inicial sugerida (padrão: hoje). Usada também nos testes.
  final DateTime? dataInicial;

  const AgendarPage({super.key, required this.ficha, this.dataInicial});

  @override
  State<AgendarPage> createState() => _AgendarPageState();
}

class _AgendarPageState extends State<AgendarPage> {
  late DateTime _data = soData(widget.dataInicial ?? DateTime.now());
  bool _repetir = false;
  late final Set<int> _dias = {_data.weekday};
  int _semanas = 4;

  List<DateTime> get _datas => _repetir ? datasRepeticao(_data, _dias, _semanas) : [_data];

  Future<void> _escolherData() async {
    final hoje = soData(DateTime.now());
    final d = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: hoje.subtract(const Duration(days: 365)),
      lastDate: hoje.add(const Duration(days: 365 * 2)),
    );
    if (d != null) setState(() => _data = soData(d));
  }

  Future<void> _agendar() async {
    final datas = _datas;
    if (datas.isEmpty) {
      avisar(context, 'Escolha pelo menos um dia da semana.');
      return;
    }
    try {
      await TreinoServicos.instancia.sessoes.agendarVarias(fichaId: widget.ficha.id, datas: datas);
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
              initialValue: _semanas,
              decoration: const InputDecoration(
                filled: true,
                fillColor: SenpAiColors.superficieClara,
                border: bordaCampo,
                enabledBorder: bordaCampo,
                focusedBorder: bordaCampoFoco,
              ),
              items: [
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

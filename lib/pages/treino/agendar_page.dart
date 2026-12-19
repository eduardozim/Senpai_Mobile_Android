import 'package:flutter/material.dart';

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
      backgroundColor: Colors.white,
      appBar: AppBar(title: tituloAppBar('Agendar'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.ficha.nome, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const CabecalhoSecao('Data'),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              shape: bordaReta,
              foregroundColor: Colors.black,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.all(16),
            ),
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(formatarData(_data)),
            onPressed: _escolherData,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Repetir semanalmente'),
            value: _repetir,
            activeTrackColor: Colors.black,
            onChanged: (v) => setState(() => _repetir = v),
          ),
          if (_repetir) ...[
            const CabecalhoSecao('Dias da semana'),
            Wrap(
              spacing: 6,
              children: [
                for (var d = 1; d <= 7; d++)
                  FilterChip(
                    label: Text(diaSemanaCurto(d)),
                    selected: _dias.contains(d),
                    shape: bordaReta,
                    showCheckmark: false,
                    selectedColor: Colors.black,
                    labelStyle: TextStyle(color: _dias.contains(d) ? Colors.white : Colors.black),
                    onSelected: (v) => setState(() => v ? _dias.add(d) : _dias.remove(d)),
                  ),
              ],
            ),
            const CabecalhoSecao('Por quantas semanas'),
            DropdownButtonFormField<int>(
              initialValue: _semanas,
              decoration: const InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.zero)),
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
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(shape: bordaReta, padding: const EdgeInsets.symmetric(vertical: 16)),
            icon: const Icon(Icons.event_available),
            label: const Text('AGENDAR'),
            onPressed: _agendar,
          ),
        ],
      ),
    );
  }
}

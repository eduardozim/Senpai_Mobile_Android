import 'package:flutter/material.dart';

import '../../treino/evolucao/linha_do_tempo.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/treino_servicos.dart';
import 'treino_comum.dart';

const _meses = [
  'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', //
  'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
];

IconData _icone(TipoMarco t) => switch (t) {
      TipoMarco.kendo => Icons.emoji_events_outlined,
      TipoMarco.recorde => Icons.trending_up,
      TipoMarco.testes => Icons.timer_outlined,
      TipoMarco.sugestao => Icons.check_circle_outline,
      TipoMarco.constancia => Icons.local_fire_department_outlined,
      TipoMarco.dor => Icons.healing_outlined,
    };

/// Linha do tempo: recordes, progressões aceitas, shiai, testes, dores e
/// marcos de constância, agrupados por mês.
class LinhaDoTempoPage extends StatefulWidget {
  /// Dia considerado "hoje" (para testes). Padrão: a data atual.
  final DateTime? hoje;
  const LinhaDoTempoPage({super.key, this.hoje});

  @override
  State<LinhaDoTempoPage> createState() => _LinhaDoTempoPageState();
}

class _LinhaDoTempoPageState extends State<LinhaDoTempoPage> {
  late final DateTime _hoje = soData(widget.hoje ?? DateTime.now());
  late final _marcos = TreinoServicos.instancia.evolucao.linhaDoTempo(_hoje);

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(title: tituloAppBar('Linha do tempo'), centerTitle: true),
        body: FutureBuilder<List<Marco>>(
          future: _marcos,
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: Colors.black));
            final marcos = snap.data!;
            if (marcos.isEmpty) {
              return const ListaVazia(
                icone: Icons.timeline,
                mensagem: 'Nada por aqui ainda.\nRecordes, progressões, shiai e testes aparecem conforme você treina.',
              );
            }
            final itens = <Widget>[];
            (int, int)? mes;
            for (final m in marcos) {
              final atual = (m.data.year, m.data.month);
              if (atual != mes) {
                mes = atual;
                itens.add(CabecalhoSecao('${_meses[m.data.month - 1]} de ${m.data.year}'));
              }
              itens.add(ListTile(
                leading: Icon(_icone(m.tipo), color: m.tipo == TipoMarco.dor ? Colors.red.shade800 : Colors.black),
                title: Text(m.titulo),
                subtitle: Text(
                  [formatarData(m.data, hoje: _hoje), if (m.detalhe != null) m.detalhe!].join('\n'),
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                isThreeLine: m.detalhe != null,
              ));
              itens.add(const Divider(height: 1));
            }
            return ListView(padding: const EdgeInsets.only(bottom: 24), children: itens);
          },
        ),
      );
}

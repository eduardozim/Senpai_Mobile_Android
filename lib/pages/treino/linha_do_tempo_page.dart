import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/evolucao/linha_do_tempo.dart';
import '../../treino/modelos/comum.dart';
import '../../treino/modelos/datas.dart';
import '../../treino/treino_servicos.dart';
import 'treino_comum.dart';

const _meses = [
  'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', //
  'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
];

(IconData, Color) _estiloMarco(TipoMarco t) => switch (t) {
      TipoMarco.kendo => (Icons.emoji_events_outlined, SenpAiColors.bambuEscuro),
      TipoMarco.recorde => (Icons.trending_up_rounded, SenpAiColors.sucesso),
      TipoMarco.testes => (Icons.timer_outlined, SenpAiColors.informacao),
      TipoMarco.sugestao => (Icons.check_circle_outline_rounded, SenpAiColors.indigoAizome),
      TipoMarco.constancia => (Icons.local_fire_department_outlined, SenpAiColors.bambuEscuro),
      TipoMarco.dor => (Icons.healing_outlined, SenpAiColors.hanko),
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
        backgroundColor: SenpAiColors.fundoClaro,
        appBar: appBarSenpai(titulo: 'Linha do tempo'),
        body: FutureBuilder<List<Marco>>(
          future: _marcos,
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: SenpAiColors.indigoAizome));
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
              final (icone, cor) = _estiloMarco(m.tipo);
              itens.add(
                SenpAiCard(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  borderColor: m.tipo == TipoMarco.dor
                      ? SenpAiColors.hanko.withValues(alpha: 0.4)
                      : SenpAiColors.bordaHairline,
                  child: ListTile(
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: cor.withValues(alpha: 0.10),
                        borderRadius: SenpAiRadius.borderSm,
                      ),
                      child: Icon(icone, color: cor, size: 20),
                    ),
                    title: Text(
                      m.titulo,
                      style: const TextStyle(fontWeight: FontWeight.w600, color: SenpAiColors.indigoAizome),
                    ),
                    subtitle: Text(
                      [formatarData(m.data, hoje: _hoje), if (m.detalhe != null) m.detalhe!].join('\n'),
                      style: const TextStyle(color: SenpAiColors.textoSecundario),
                    ),
                    isThreeLine: m.detalhe != null,
                  ),
                ),
              );
            }
            return ListView(padding: const EdgeInsets.only(bottom: 28), children: itens);
          },
        ),
      );
}

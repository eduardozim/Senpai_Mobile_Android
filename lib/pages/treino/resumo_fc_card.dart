import 'package:flutter/material.dart';

import '../../theme/senpai_brand_widgets.dart';
import '../../theme/senpai_theme.dart';
import '../../treino/modelos/wearable.dart';

/// Resumo da FC da sessão: média, máxima, calorias e tempo em cada zona.
class ResumoFcCard extends StatelessWidget {
  final ResumoFc resumo;
  final VoidCallback? onAtualizar;
  const ResumoFcCard({super.key, required this.resumo, this.onAtualizar});

  @override
  Widget build(BuildContext context) {
    final zonas = resumo.segundosPorZona;
    final total = zonas.fold<int>(0, (s, v) => s + v);
    return SenpAiCard(
      margin: const EdgeInsets.only(top: 10),
      color: SenpAiColors.superficieSuave,
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.favorite_rounded, size: 18, color: SenpAiColors.hanko),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  [
                    'Média ${resumo.fcMedia} bpm',
                    'Máx. ${resumo.fcMaxima} bpm',
                    if (resumo.caloriasAtivas != null) '${resumo.caloriasAtivas!.round()} kcal',
                  ].join(' · '),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: SenpAiColors.indigoAizome,
                    fontFeatures: senpAiTabularFigures,
                  ),
                ),
              ),
              if (onAtualizar != null)
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, size: 20, color: SenpAiColors.indigoAizome),
                  tooltip: 'Ler de novo do relógio',
                  visualDensity: VisualDensity.compact,
                  onPressed: onAtualizar,
                ),
            ],
          ),
          if (total > 0) ...[
            for (var z = ZonasFc.total - 1; z >= 0; z--)
              if (zonas[z] > 0) _LinhaZona(zona: z, segundos: zonas[z], total: total),
          ] else if (resumo.fcReferencia == null)
            const Padding(
              padding: EdgeInsets.only(top: 4, right: 8),
              child: Text(
                'Informe a FC máxima em "Relógio e saúde" para ver o tempo em cada zona.',
                style: TextStyle(fontSize: 12, color: SenpAiColors.textoSecundario),
              ),
            ),
        ],
      ),
    );
  }
}

class _LinhaZona extends StatelessWidget {
  final int zona, segundos, total;
  const _LinhaZona({required this.zona, required this.segundos, required this.total});

  Color get _cor => switch (zona) {
        0 => SenpAiColors.neutro,
        1 => SenpAiColors.informacao,
        2 => SenpAiColors.sucesso,
        3 => SenpAiColors.bambuEscuro,
        4 => SenpAiColors.indigoAizome,
        _ => SenpAiColors.hanko,
      };

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, right: 8),
        child: Row(
          children: [
            SizedBox(
              width: 68,
              child: Text(ZonasFc.nomes[zona], style: const TextStyle(fontSize: 12, color: SenpAiColors.textoPrincipal)),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: SenpAiRadius.borderPill,
                child: LinearProgressIndicator(
                  value: segundos / total,
                  minHeight: 8,
                  color: _cor,
                  backgroundColor: SenpAiColors.bordaHairline.withValues(alpha: 0.45),
                ),
              ),
            ),
            SizedBox(
              width: 56,
              child: Text(
                duracaoCurta(segundos),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 12,
                  color: SenpAiColors.textoSecundario,
                  fontFeatures: senpAiTabularFigures,
                ),
              ),
            ),
          ],
        ),
      );
}

/// 45 s, 12 min, 1 h 05.
String duracaoCurta(int segundos) {
  if (segundos < 60) return '$segundos s';
  final minutos = (segundos / 60).round();
  if (minutos < 60) return '$minutos min';
  return '${minutos ~/ 60} h ${(minutos % 60).toString().padLeft(2, '0')}';
}

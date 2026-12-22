import 'package:flutter/material.dart';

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
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 10),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.favorite_border, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  [
                    'Média ${resumo.fcMedia} bpm',
                    'Máx. ${resumo.fcMaxima} bpm',
                    if (resumo.caloriasAtivas != null) '${resumo.caloriasAtivas!.round()} kcal',
                  ].join(' · '),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              if (onAtualizar != null)
                IconButton(
                  icon: const Icon(Icons.refresh, size: 20),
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
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 8),
              child: Text(
                'Informe a FC máxima em "Relógio e saúde" para ver o tempo em cada zona.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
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

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, right: 8),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              child: Text(ZonasFc.nomes[zona], style: const TextStyle(fontSize: 12)),
            ),
            Expanded(
              child: LinearProgressIndicator(
                value: segundos / total,
                minHeight: 8,
                color: Color.lerp(Colors.grey.shade400, Colors.black, zona / (ZonasFc.total - 1)),
                backgroundColor: Colors.black12,
              ),
            ),
            SizedBox(
              width: 56,
              child: Text(duracaoCurta(segundos), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12)),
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

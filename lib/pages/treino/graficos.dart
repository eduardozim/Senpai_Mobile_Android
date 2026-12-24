import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../theme/senpai_theme.dart';
import '../../treino/modelos/datas.dart';

const _estiloEixo = TextStyle(
  fontSize: 10,
  color: SenpAiColors.textoSecundario,
  fontFeatures: senpAiTabularFigures,
);

String _diaMes(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

AxisTitles get _semTitulos => const AxisTitles(sideTitles: SideTitles(showTitles: false));

/// Rótulos do eixo x a cada [passo] posições (e sempre o último).
AxisTitles _titulosX(List<DateTime> datas, int passo) => AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 22,
        interval: 1,
        getTitlesWidget: (v, meta) {
          final i = v.round();
          if (v != i || i < 0 || i >= datas.length) return const SizedBox.shrink();
          final ultimo = i == datas.length - 1;
          // Esconde fora do passo e quando o rótulo ficaria colado no último.
          if (!ultimo && (i % passo != 0 || datas.length - 1 - i < (passo + 1) ~/ 2)) {
            return const SizedBox.shrink();
          }
          return SideTitleWidget(meta: meta, child: Text(_diaMes(datas[i]), style: _estiloEixo));
        },
      ),
    );

AxisTitles _titulosY({bool inteiro = false}) => AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 38,
        getTitlesWidget: (v, meta) {
          if (v == meta.max && v != meta.min) return const SizedBox.shrink();
          final texto = inteiro ? '${v.round()}' : formatarNumero(v);
          return SideTitleWidget(meta: meta, child: Text(texto, style: _estiloEixo));
        },
      ),
    );

FlGridData get _grade => FlGridData(
      drawVerticalLine: false,
      getDrawingHorizontalLine: (_) => const FlLine(color: SenpAiColors.bordaHairline, strokeWidth: 0.8),
    );

FlBorderData get _borda => FlBorderData(
      show: true,
      border: const Border(
        bottom: BorderSide(color: SenpAiColors.bordaHairline, width: 1.2),
        left: BorderSide(color: SenpAiColors.bordaHairline, width: 1.2),
      ),
    );

/// Linha em Índigo Aizome com área suave em Bambu Shinai e um ponto por data.
class GraficoLinha extends StatelessWidget {
  final List<(DateTime, double)> pontos;
  final String unidade;
  final double altura;

  const GraficoLinha({super.key, required this.pontos, this.unidade = '', this.altura = 200});

  @override
  Widget build(BuildContext context) {
    final datas = [for (final p in pontos) p.$1];
    final valores = [for (final p in pontos) p.$2];
    final menor = valores.reduce(min), maior = valores.reduce(max);
    final folga = maior == menor ? max(1.0, maior * 0.1) : (maior - menor) * 0.15;
    return SizedBox(
      height: altura,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 20, 4),
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: max(1, pontos.length - 1).toDouble(),
            minY: max(0, menor - folga),
            maxY: maior + folga,
            gridData: _grade,
            borderData: _borda,
            titlesData: FlTitlesData(
              topTitles: _semTitulos,
              rightTitles: _semTitulos,
              leftTitles: _titulosY(),
              bottomTitles: _titulosX(datas, max(1, (pontos.length / 4).ceil())),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => SenpAiColors.indigoAizome,
                getTooltipItems: (spots) => [
                  for (final s in spots)
                    LineTooltipItem(
                      '${_diaMes(datas[s.x.round()])}\n${formatarNumero(s.y)}${unidade.isEmpty ? '' : ' $unidade'}',
                      const TextStyle(
                        color: SenpAiColors.washi,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: senpAiTabularFigures,
                      ),
                    ),
                ],
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [for (var i = 0; i < valores.length; i++) FlSpot(i.toDouble(), valores[i])],
                color: SenpAiColors.bambuEscuro,
                barWidth: 2.5,
                isCurved: true,
                preventCurveOverShooting: true,
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      SenpAiColors.bambuShinai.withValues(alpha: 0.30),
                      SenpAiColors.bambuShinai.withValues(alpha: 0.0),
                    ],
                  ),
                ),
                dotData: FlDotData(
                  getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                    radius: 3.5,
                    color: SenpAiColors.indigoAizome,
                    strokeWidth: 1.5,
                    strokeColor: SenpAiColors.superficieClara,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barras em Índigo Aizome por semana (data = segunda-feira).
class GraficoBarrasSemanas extends StatelessWidget {
  final List<(DateTime, int)> semanas;
  final double altura;

  const GraficoBarrasSemanas({super.key, required this.semanas, this.altura = 180});

  @override
  Widget build(BuildContext context) {
    final maior = semanas.map((s) => s.$2).fold(0, max);
    final datas = [for (final s in semanas) s.$1];
    return SizedBox(
      height: altura,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 16, 4),
        child: BarChart(
          BarChartData(
            minY: 0,
            maxY: max(3, maior + 1).toDouble(),
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: 1,
              getDrawingHorizontalLine: (_) => const FlLine(color: SenpAiColors.bordaHairline, strokeWidth: 0.8),
            ),
            borderData: _borda,
            titlesData: FlTitlesData(
              topTitles: _semTitulos,
              rightTitles: _semTitulos,
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  interval: 1,
                  getTitlesWidget: (v, meta) => v == meta.max
                      ? const SizedBox.shrink()
                      : SideTitleWidget(meta: meta, child: Text('${v.round()}', style: _estiloEixo)),
                ),
              ),
              bottomTitles: _titulosX(datas, 3),
            ),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => SenpAiColors.indigoAizome,
                getTooltipItem: (grupo, _, barra, _) => BarTooltipItem(
                  'Semana de ${_diaMes(datas[grupo.x])}\n${barra.toY.round()} sessões',
                  const TextStyle(
                    color: SenpAiColors.washi,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFeatures: senpAiTabularFigures,
                  ),
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < semanas.length; i++)
                BarChartGroupData(x: i, barRods: [
                  BarChartRodData(
                    toY: semanas[i].$2.toDouble(),
                    color: i == semanas.length - 1 ? SenpAiColors.bambuEscuro : SenpAiColors.indigoAizome,
                    width: 14,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                  ),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}

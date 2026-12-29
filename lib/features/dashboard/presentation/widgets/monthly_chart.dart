import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

/// Gráfica de barras del saldo mensual (ingresos menos egresos).
///
/// Usa `BarChart` de `fl_chart` con `ValueKey('monthly-chart')`, envuelta en
/// `RepaintBoundary`. Representa saldos positivos sobre el eje cero y saldos
/// negativos por debajo, con etiquetas cortas (`nov 26`) sin solapamiento.
class MonthlyChart extends StatelessWidget {
  const MonthlyChart({super.key, required this.data});

  final List<MonthlyBalance> data;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const SizedBox(
        height: 160,
        child: Center(
          child: Text(
            'Sin movimientos para el periodo seleccionado.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final rawMax = data.fold<double>(0, (acc, item) => math.max(acc, item.balance));
    final rawMin = data.fold<double>(0, (acc, item) => math.min(acc, item.balance));
    final span = math.max(rawMax - rawMin, 10.0);
    final maxY = rawMax > 0 ? rawMax + span * 0.2 : 0.0;
    final minY = rawMin < 0 ? rawMin - span * 0.2 : 0.0;
    final adjustedMaxY = (maxY == 0 && minY == 0) ? 10.0 : maxY;

    return RepaintBoundary(
      child: SizedBox(
        height: 220,
        child: BarChart(
          key: const ValueKey('monthly-chart'),
          BarChartData(
            minY: minY,
            maxY: adjustedMaxY,
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (value) => FlLine(
                color: value == 0
                    ? scheme.outline
                    : scheme.outlineVariant,
                strokeWidth: value == 0 ? 1.4 : 0.8,
              ),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 48,
                  getTitlesWidget: (value, meta) => Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text(
                      value.toStringAsFixed(0),
                      style: TextStyle(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index < 0 || index >= data.length) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        data[index].label,
                        style: TextStyle(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < data.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      fromY: 0,
                      toY: data[i].balance,
                      color: data[i].balance >= 0
                          ? scheme.primary
                          : scheme.error,
                      width: data.length > 6 ? 12 : 20,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

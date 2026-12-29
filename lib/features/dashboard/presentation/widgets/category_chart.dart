import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

/// Gráfica circular de gastos por categoría.
///
/// Usa `PieChart` de `fl_chart` con `ValueKey('category-chart')`, envuelta en
/// `RepaintBoundary` para aislar su repintado, y muestra un estado vacío claro
/// cuando [data] no tiene gastos.
class CategoryChart extends StatelessWidget {
  const CategoryChart({super.key, required this.data});

  final List<CategoryTotal> data;

  static const List<Color> _palette = <Color>[
    Color(0xFF7A1F2B),
    Color(0xFFB25B3C),
    Color(0xFF2E7D6B),
    Color(0xFF315C8C),
    Color(0xFF8A6A1F),
    Color(0xFF6B4C7A),
    Color(0xFF4F6B2E),
  ];

  @override
  Widget build(BuildContext context) {
    final total = data.fold<double>(0, (sum, item) => sum + item.amount);
    if (data.isEmpty || total <= 0) {
      return const SizedBox(
        height: 160,
        child: Center(
          child: Text(
            'Sin gastos para el filtro seleccionado.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 200,
            child: PieChart(
              key: const ValueKey('category-chart'),
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 36,
                sections: [
                  for (var i = 0; i < data.length; i++)
                    PieChartSectionData(
                      value: data[i].amount,
                      color: _palette[i % _palette.length],
                      radius: 52,
                      showTitle: data[i].amount / total >= 0.08,
                      title: '${(data[i].amount / total * 100).round()}%',
                      titleStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < data.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: _palette[i % _palette.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      data[i].category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${MoneyFormat.soles(data[i].amount)} '
                    '(${(data[i].amount / total * 100).round()}%)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

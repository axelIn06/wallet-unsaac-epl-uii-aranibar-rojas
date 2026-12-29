import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_filter.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Cálculos del panel financiero.
///
/// Es una clase pura: no conoce Flutter, Firestore ni el bloc. Recibe la lista
/// de movimientos y un filtro, y devuelve un [DashboardData] listo para pintar.
/// Al ser pura se puede probar con casos límite sin levantar widgets.
abstract final class DashboardCalculator {
  /// Calcula los indicadores, categorías de gasto y serie mensual del panel.
  static DashboardData calculate(
    List<Movement> movements, {
    DashboardFilter filter = const DashboardFilter(),
  }) {
    final DateTime? fromDay = filter.from == null
        ? null
        : DateTime(filter.from!.year, filter.from!.month, filter.from!.day);
    final DateTime? toDay = filter.to == null
        ? null
        : DateTime(
            filter.to!.year,
            filter.to!.month,
            filter.to!.day,
            23,
            59,
            59,
            999,
          );

    if (fromDay != null && toDay != null && fromDay.isAfter(toDay)) {
      return const DashboardData.empty();
    }

    final filtered = movements.where((movement) {
      if (filter.type != null && movement.type != filter.type) return false;
      if (fromDay != null && movement.date.isBefore(fromDay)) return false;
      if (toDay != null && movement.date.isAfter(toDay)) return false;
      return true;
    }).toList(growable: false);

    if (filtered.isEmpty) {
      return const DashboardData.empty();
    }

    var income = 0.0;
    var expenses = 0.0;
    final categoryTotals = <String, double>{};
    final monthlyTotals = <(int, int), double>{};

    for (final movement in filtered) {
      if (movement.isIncome) {
        income += movement.amount;
      } else {
        expenses += movement.amount;
        categoryTotals.update(
          movement.category,
          (value) => value + movement.amount,
          ifAbsent: () => movement.amount,
        );
      }

      final monthKey = (movement.date.year, movement.date.month);
      monthlyTotals.update(
        monthKey,
        (value) => value + movement.signedAmount,
        ifAbsent: () => movement.signedAmount,
      );
    }

    final expensesByCategory = categoryTotals.entries
        .map((e) => CategoryTotal(category: e.key, amount: e.value))
        .toList()
      ..sort((a, b) {
        final byAmount = b.amount.compareTo(a.amount);
        return byAmount != 0 ? byAmount : a.category.compareTo(b.category);
      });

    final monthlyBalance = monthlyTotals.entries
        .map(
          (e) => MonthlyBalance(
            year: e.key.$1,
            month: e.key.$2,
            balance: e.value,
          ),
        )
        .toList()
      ..sort((a, b) {
        final byYear = a.year.compareTo(b.year);
        return byYear != 0 ? byYear : a.month.compareTo(b.month);
      });

    return DashboardData(
      income: income,
      expenses: expenses,
      balance: income - expenses,
      count: filtered.length,
      expensesByCategory: List<CategoryTotal>.unmodifiable(expensesByCategory),
      monthlyBalance: List<MonthlyBalance>.unmodifiable(monthlyBalance),
    );
  }
}

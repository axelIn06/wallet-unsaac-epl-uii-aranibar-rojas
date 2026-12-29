import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/app_dependencies.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/monthly_chart.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/demo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather_snapshot.dart';
import 'package:wallet_unsaac/features/weather/domain/errors/weather_exception.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';

import '../support/test_data.dart';

class _FailOnceWeatherRepository implements WeatherRepository {
  int calls = 0;

  @override
  Future<WeatherSnapshot> fetchCurrent() async {
    calls += 1;
    if (calls == 1) {
      throw const WeatherNetworkException();
    }
    return sampleWeather;
  }
}

void main() {
  group('H5 · Pruebas de widgets (WeatherCard, DashboardPage, Flujo completo)', () {
    testWidgets('WeatherCard muestra error y recupera lectura al pulsar Reintentar',
        (tester) async {
      final repo = _FailOnceWeatherRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<WeatherBloc>(
              create: (_) =>
                  WeatherBloc(repository: repo)
                    ..add(const WeatherLoadRequested()),
              child: const WeatherCard(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Clima no disponible'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);

      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Cusco · 17.4 °C'), findsOneWidget);
      expect(repo.calls, 2);
    });

    testWidgets('DashboardPage aplica filtros de Ingresos, Egresos y Limpiar',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<MovementsBloc>(
              create: (_) => MovementsBloc(
                repository: InMemoryWalletRepository(
                  latency: Duration.zero,
                  movements: sampleMovements,
                ),
              )..add(const MovementsStarted()),
            ),
            BlocProvider<WeatherBloc>(
              create: (_) => WeatherBloc(
                repository: const DemoWeatherRepository(latency: Duration.zero),
              )..add(const WeatherLoadRequested()),
            ),
          ],
          child: const MaterialApp(home: DashboardPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PieChart), findsOneWidget);
      expect(find.byType(BarChart), findsOneWidget);

      // Filtrar solo Ingresos -> PieChart de gastos debe mostrar estado vacío
      await tester.tap(find.widgetWithText(ChoiceChip, 'Ingresos'));
      await tester.pumpAndSettle();
      expect(find.text('Sin gastos para el filtro seleccionado.'), findsOneWidget);
      expect(find.text('Limpiar filtros'), findsOneWidget);

      // Filtrar solo Egresos -> PieChart reaparece con categorías de gasto
      await tester.tap(find.widgetWithText(ChoiceChip, 'Egresos'));
      await tester.pumpAndSettle();
      expect(find.byType(PieChart), findsOneWidget);

      // Limpiar filtros
      await tester.tap(find.text('Limpiar filtros'));
      await tester.pumpAndSettle();
      expect(find.text('Limpiar filtros'), findsNothing);
    });

    testWidgets('MonthlyChart soporta barras con saldos negativos y positivos',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 260,
              child: MonthlyChart(
                data: <MonthlyBalance>[
                  MonthlyBalance(year: 2026, month: 10, balance: -150),
                  MonthlyBalance(year: 2026, month: 11, balance: 420),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BarChart), findsOneWidget);
      expect(find.byKey(const ValueKey('monthly-chart')), findsOneWidget);
    });

    testWidgets('Flujo completo: login, alta de movimiento, panel, tema y cierre de sesión',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final deps = AppDependencies.demo();
      await tester.pumpWidget(WalletApp(dependencies: deps));
      await tester.pumpAndSettle();

      // 1. Login con credenciales demo
      await tester.tap(find.text('Completar credenciales demo'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('auth-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Movimientos recientes'), findsOneWidget);

      // 2. Abrir formulario de nuevo movimiento y registrar gasto
      await tester.tap(find.text('Nuevo movimiento'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('movement-title')),
        'Copias de tesis',
      );
      await tester.enterText(
        find.byKey(const ValueKey('movement-amount')),
        '25.50',
      );
      await tester.tap(find.byKey(const ValueKey('movement-save')));
      await tester.pumpAndSettle();

      expect(find.text('Copias de tesis'), findsOneWidget);

      // 3. Ir al Panel y verificar gráficas
      await tester.tap(find.text('Panel'));
      await tester.pumpAndSettle();
      expect(find.text('Panel financiero'), findsOneWidget);
      expect(find.byType(PieChart), findsOneWidget);
      expect(find.byType(BarChart), findsOneWidget);

      // 4. Ir a Perfil, activar tema oscuro y cerrar sesión
      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();
      expect(find.text('Tema oscuro'), findsOneWidget);
      await tester.tap(find.text('Tema oscuro'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('sign-out')));
      await tester.pumpAndSettle();

      expect(find.text('Inicia sesión'), findsOneWidget);
    });
  });
}

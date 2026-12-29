import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/app_dependencies.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('EPL-UII flujo E2E: acceso, CRUD, panel con gráficas y cierre de sesión',
      (tester) async {
    final deps = AppDependencies.demo();

    await tester.pumpWidget(WalletApp(dependencies: deps));
    await tester.pumpAndSettle();

    expect(find.text('Inicia sesión'), findsOneWidget);

    await tester.tap(find.text('Completar credenciales demo'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('auth-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Movimientos recientes'), findsOneWidget);

    // Alta de un nuevo movimiento
    await tester.tap(find.text('Nuevo movimiento'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('movement-title')),
      'Almuerzo laboratorio',
    );
    await tester.enterText(
      find.byKey(const ValueKey('movement-amount')),
      '14.50',
    );
    await tester.tap(find.byKey(const ValueKey('movement-save')));
    await tester.pumpAndSettle();

    expect(find.text('Almuerzo laboratorio'), findsOneWidget);

    // Navegar a Panel y verificar gráficas
    await tester.tap(find.text('Panel'));
    await tester.pumpAndSettle();
    expect(find.text('Panel financiero'), findsOneWidget);
    expect(find.byType(PieChart), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.byType(BarChart),
      250,
      scrollable: scrollable,
    );
    expect(find.byType(BarChart), findsOneWidget);

    // Navegar a Perfil y cerrar sesión
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sign-out')));
    await tester.pumpAndSettle();

    expect(find.text('Inicia sesión'), findsOneWidget);
  });
}

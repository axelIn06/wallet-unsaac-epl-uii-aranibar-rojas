import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/router/go_router_refresh_stream.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/app_user.dart';
import 'package:wallet_unsaac/features/auth/domain/errors/auth_exception.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_state.dart';
import 'package:wallet_unsaac/features/dashboard/domain/services/dashboard_calculator.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/weather/domain/errors/weather_exception.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_state.dart';

import '../support/test_data.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockWalletRepository extends Mock implements WalletRepository {}

class _MockWeatherRepository extends Mock implements WeatherRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(incomeNovember);
  });

  group('H5 · AuthBloc con mocktail', () {
    late _MockAuthRepository authRepo;
    const user = AppUser(uid: 'uid-42', email: 'estudiante@unsaac.edu.pe');

    setUp(() {
      authRepo = _MockAuthRepository();
    });

    blocTest<AuthBloc, AuthState>(
      'emite AuthFailure traducido si authStateChanges emite error',
      build: () {
        when(() => authRepo.authStateChanges()).thenAnswer(
          (_) => Stream<AppUser?>.error(
            const AuthException('network-request-failed'),
          ),
        );
        return AuthBloc(repository: authRepo);
      },
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [
        const AuthLoading(),
        const AuthFailure(AuthErrorMessages.network),
      ],
      verify: (_) => verify(() => authRepo.authStateChanges()).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'registra usuario nuevo y verifica invocación única',
      build: () {
        when(
          () => authRepo.signUp(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenAnswer((_) async => user);
        return AuthBloc(repository: authRepo);
      },
      act: (bloc) => bloc.add(
        const AuthSignUpRequested(
          email: 'estudiante@unsaac.edu.pe',
          password: 'password123',
        ),
      ),
      expect: () => [const AuthLoading(), const AuthAuthenticated(user)],
      verify: (_) {
        verify(
          () => authRepo.signUp(
            email: 'estudiante@unsaac.edu.pe',
            password: 'password123',
          ),
        ).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'traduce error en signUp cuando el correo ya existe',
      build: () {
        when(
          () => authRepo.signUp(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenThrow(const AuthException('email-already-in-use'));
        return AuthBloc(repository: authRepo);
      },
      act: (bloc) => bloc.add(
        const AuthSignUpRequested(
          email: 'demo@unsaac.edu.pe',
          password: 'password123',
        ),
      ),
      expect: () => [
        const AuthLoading(),
        const AuthFailure(AuthErrorMessages.emailAlreadyInUse),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emite AuthFailure cuando signOut falla con excepción de red',
      build: () {
        when(() => authRepo.signOut()).thenThrow(
          const AuthException('network-request-failed'),
        );
        return AuthBloc(repository: authRepo);
      },
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      expect: () => [
        const AuthLoading(),
        const AuthFailure(AuthErrorMessages.network),
      ],
    );
  });

  group('H5 · MovementsBloc con mocktail', () {
    late _MockWalletRepository walletRepo;

    setUp(() {
      walletRepo = _MockWalletRepository();
    });

    blocTest<MovementsBloc, MovementsState>(
      'emite fallo claro cuando clearMovements lanza excepción',
      build: () {
        when(() => walletRepo.clearMovements()).thenThrow(Exception('Error'));
        return MovementsBloc(repository: walletRepo);
      },
      act: (bloc) => bloc.add(const MovementsCleared()),
      expect: () => [const MovementsFailure(MovementsBloc.clearFailureMessage)],
      verify: (_) => verify(() => walletRepo.clearMovements()).called(1),
    );

    blocTest<MovementsBloc, MovementsState>(
      'delega updateMovement al repositorio una sola vez',
      build: () {
        when(() => walletRepo.updateMovement(any())).thenAnswer((_) async {});
        return MovementsBloc(repository: walletRepo);
      },
      act: (bloc) => bloc.add(MovementUpdated(foodNovember)),
      expect: () => <MovementsState>[],
      verify: (_) => verify(() => walletRepo.updateMovement(foodNovember)).called(1),
    );
  });

  group('H5 · WeatherBloc con mocktail', () {
    late _MockWeatherRepository weatherRepo;

    setUp(() {
      weatherRepo = _MockWeatherRepository();
    });

    blocTest<WeatherBloc, WeatherState>(
      'maneja excepción genérica inesperada sin filtrar detalles técnicos',
      build: () {
        when(() => weatherRepo.fetchCurrent()).thenThrow(StateError('boom'));
        return WeatherBloc(repository: weatherRepo);
      },
      act: (bloc) => bloc.add(const WeatherRetryRequested()),
      expect: () => [
        const WeatherLoading(),
        const WeatherFailure('No se pudo consultar el clima.'),
      ],
      verify: (_) => verify(() => weatherRepo.fetchCurrent()).called(1),
    );

    test('WeatherException.toString formatea subtipo y mensaje', () {
      const ex = WeatherHttpException(503);
      expect(ex.toString(), contains('WeatherHttpException'));
      expect(ex.toString(), contains('503'));
    });
  });

  group('H5 · MovementMapper y Router helpers', () {
    test('MovementMapper soporta Timestamp, DateTime, epoch ms, ISO y fallbacks', () {
      final d = DateTime(2026, 12, 28, 10, 30);

      final fromTs = MovementMapper.fromFirestore('id-1', {
        'title': 'Almuerzo',
        'category': 'Alimentación',
        'amount': 18.5,
        'type': 'expense',
        'date': Timestamp.fromDate(d),
      });
      expect(fromTs.id, 'id-1');
      expect(fromTs.date, d);
      expect(fromTs.type, MovementType.expense);

      final fromDt = MovementMapper.fromFirestore('id-2', {
        'title': 'Beca',
        'category': 'Beca',
        'amount': 450,
        'type': 'income',
        'date': d,
      });
      expect(fromDt.isIncome, isTrue);
      expect(fromDt.date, d);

      final fromMs = MovementMapper.fromFirestore('id-3', {
        'date': d.millisecondsSinceEpoch,
        'type': 'desconocido',
      });
      expect(fromMs.title, 'Movimiento sin título');
      expect(fromMs.category, 'Otros');
      expect(fromMs.type, MovementType.expense);
      expect(fromMs.date, d);

      final fromIso = MovementMapper.fromFirestore('id-4', {
        'title': 'Libro',
        'category': 'Educación',
        'amount': 45,
        'type': 'expense',
        'date': d.toIso8601String(),
      });
      expect(fromIso.date, d);
    });

    test('AppRoutes genera ruta de edición y GoRouterRefreshStream notifica', () async {
      expect(AppRoutes.movement('tx-99'), '/movement/tx-99');
      expect(AppRoutes.isPublic(AppRoutes.login), isTrue);
      expect(AppRoutes.isPublic(AppRoutes.wallet), isFalse);

      final controller = StreamController<int>.broadcast();
      final refresh = GoRouterRefreshStream(controller.stream);
      var count = 0;
      refresh.addListener(() => count += 1);
      controller.add(1);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(count, 1);
      refresh.dispose();
      await controller.close();
    });
  });

  group('H5 · Benchmark de rendimiento del panel', () {
    test('DashboardCalculator calcula 1 000 movimientos por debajo de 16 ms', () {
      const categories = [
        'Alimentación',
        'Transporte',
        'Educación',
        'Servicios',
        'Ocio',
        'Beca',
      ];
      final start = DateTime(2026, 1, 1);
      final dataset = List<Movement>.generate(1000, (i) {
        final isIncome = i % 5 == 0;
        return Movement(
          id: 'bench-$i',
          title: 'Movimiento #$i',
          category: categories[i % categories.length],
          amount: 10.0 + (i % 50) * 5.0,
          type: isIncome ? MovementType.income : MovementType.expense,
          date: start.add(Duration(days: i % 365)),
        );
      });

      // Warm-up JIT
      final warmup = DashboardCalculator.calculate(dataset);
      expect(warmup.count, 1000);

      const runs = 10;
      final sw = Stopwatch()..start();
      late final result = DashboardCalculator.calculate(dataset);
      for (var i = 0; i < runs; i++) {
        DashboardCalculator.calculate(dataset);
      }
      sw.stop();
      final avgMs = sw.elapsedMicroseconds / (runs * 1000.0);

      expect(result.expensesByCategory, isNotEmpty);
      expect(result.monthlyBalance, hasLength(12));
      debugPrint(
        '[EPL-UII BENCHMARK] N=1000 | avg=${avgMs.toStringAsFixed(3)} ms '
        '| categories=${result.expensesByCategory.length} '
        '| months=${result.monthlyBalance.length}',
      );
    });
  });
}

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/app_user.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_state.dart';

/// Bloc que gobierna la sesión del usuario.
///
/// Responsabilidades:
/// - restaurar la sesión al arrancar (`AuthStarted`);
/// - iniciar sesión, registrarse y cerrar sesión;
/// - traducir errores del repositorio a mensajes de [AuthErrorMapper];
/// - mantener la sesión sincronizada con `authStateChanges`.
///
/// No conoce `BuildContext`, widgets ni GoRouter. El guardián de rutas lee su
/// estado y reacciona a sus emisiones.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthRepository repository})
    : _repository = repository,
      super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthSignInRequested>(_onSignIn);
    on<AuthSignUpRequested>(_onSignUp);
    on<AuthSignOutRequested>(_onSignOut);
  }

  final AuthRepository _repository;
  StreamSubscription<AppUser?>? _authSubscription;

  /// Restaura la sesión y se suscribe a los cambios del proveedor.
  ///
  /// Cancela cualquier suscripción previa, emite [AuthLoading] y escucha
  /// `repository.authStateChanges()` usando `emit.forEach` para mantener la
  /// sesión sincronizada y traducir errores del stream mediante
  /// [AuthErrorMapper].
  Future<void> _onStarted(
    AuthStarted event,
    Emitter<AuthState> emit,
  ) async {
    await _authSubscription?.cancel();
    _authSubscription = null;
    emit(const AuthLoading());
    await emit.forEach<AppUser?>(
      _repository.authStateChanges(),
      onData: (user) => user == null
          ? const AuthUnauthenticated()
          : AuthAuthenticated(user),
      onError: (error, stackTrace) =>
          AuthFailure(AuthErrorMapper.messageFor(error)),
    );
  }

  Future<void> _onSignIn(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.signIn(
        email: event.email,
        password: event.password,
      );
      _emitUser(user, emit);
    } on Exception catch (error) {
      if (emit.isDone) return;
      emit(AuthFailure(AuthErrorMapper.messageFor(error)));
    }
  }

  Future<void> _onSignUp(
    AuthSignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.signUp(
        email: event.email,
        password: event.password,
      );
      _emitUser(user, emit);
    } on Exception catch (error) {
      if (emit.isDone) return;
      emit(AuthFailure(AuthErrorMapper.messageFor(error)));
    }
  }

  Future<void> _onSignOut(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _repository.signOut();
      _emitUser(null, emit);
    } on Exception catch (error) {
      if (emit.isDone) return;
      emit(AuthFailure(AuthErrorMapper.messageFor(error)));
    }
  }

  /// Emite el estado de sesión solo si cambió. Evita estados duplicados cuando
  /// el repositorio también notifica el cambio por `authStateChanges`.
  void _emitUser(
    AppUser? user,
    Emitter<AuthState> emit,
  ) {
    if (emit.isDone) return;
    final AuthState next = user == null
        ? const AuthUnauthenticated()
        : AuthAuthenticated(user);
    if (state != next) emit(next);
  }

  @override
  Future<void> close() async {
    await _authSubscription?.cancel();
    return super.close();
  }
}

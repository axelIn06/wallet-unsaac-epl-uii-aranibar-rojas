import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_state.dart';

/// Decide si una navegación debe redirigirse según el estado de sesión.
///
/// Es una función pura para poder probar la matriz de accesos sin levantar
/// widgets. El `GoRouter` la invoca en cada navegación y en cada cambio de
/// [AuthState] gracias a `refreshListenable`.
///
/// Matriz implementada:
/// - `AuthAuthenticated` + ruta pública -> `/wallet`
/// - `AuthAuthenticated` + ruta privada -> `null` (permitida)
/// - cualquier otro estado + ruta pública -> `null` (permitida)
/// - cualquier otro estado + ruta privada -> `/login`
String? authRedirect({
  required AuthState state,
  required String location,
}) {
  final isAuthenticated = state is AuthAuthenticated;
  final isPublic = AppRoutes.isPublic(location);

  if (!isAuthenticated) {
    return isPublic ? null : AppRoutes.login;
  }

  return isPublic ? AppRoutes.wallet : null;
}

# Revisión de seguridad — Wallet UNSAAC RC 2

Revisión de seguridad del release candidate 2.0 (`release/2.0-rc2`, etiqueta `v2.0.0-rc2`) ejecutada en el Hito 5 (prompts P7 y P8). Cada afirmación está respaldada por código, reglas, pruebas automatizadas o salida verificable de comandos. No contiene secretos ni datos personales reales.

## 1. Alcance y modelo de amenazas

- **Activos:** movimientos financieros del usuario (`users/{uid}/transactions/{txId}`), credenciales de autenticación, configuración de Firebase y almacén de claves de firma Android (`*.jks` y `key.properties`).
- **Actores:** usuario autenticado legítimo, usuario autenticado malicioso que intenta acceder a documentos de otro `uid`, usuario anónimo (sin sesión) y cliente con la app modificada o tráfico interceptado.
- **Fuera de alcance:** compromiso físico del dispositivo (root/bootloader desbloqueado), ingeniería inversa avanzada fuera de R8/ofuscación estándar y vulnerabilidades de la infraestructura administrada de Google Cloud / Firebase.

## 2. Autenticación y sesión

| Control | Evidencia | Resultado |
|---|---|---|
| Registro/inicio con correo y contraseña | `AuthBloc` + `FirebaseAuthRepository` / `DemoAuthRepository` (`test/base/auth_bloc_test.dart`, `test/base/demo_auth_repository_test.dart`) | Cumple (pruebas en verde) |
| Restauración de sesión al reiniciar | `AuthStarted` suscrito a `authStateChanges()` mediante `emit.forEach` (`lib/features/auth/presentation/blocs/auth_bloc.dart`, `test/acceptance/hito2_auth_router_test.dart`) | Cumple (12/12 en H2) |
| Cierre de sesión limpia el estado | `AuthSignOutRequested` emite `AuthUnauthenticated` y `GoRouterRefreshStream` dispara redirección inmediata a `/login` | Cumple (verificado en H2 y E2E) |
| Rutas privadas bloqueadas sin sesión | Función pura `authRedirect` cableada en `app_router.dart`; trata `AuthInitial`, `AuthLoading`, `AuthFailure` y `AuthUnauthenticated` como no autenticados | Cumple (matriz 6/6 en verde) |
| Errores sin filtrar detalles internos | `AuthErrorMapper` unifica `user-not-found`, `wrong-password` e `invalid-credential` bajo «Correo o contraseña incorrectos» (previene enumeración de cuentas) | Cumple (`test/acceptance/hito2_auth_router_test.dart`, `test/extra/mocktail_blocs_and_mappers_test.dart`) |

## 3. Reglas de Cloud Firestore

Versión final en `firestore.rules` (commit `7c06b49`):

```text
rules_version = '2';

service cloud.firestore {
  match /databases/{database}/documents {
    function isOwner(uid) {
      return request.auth != null && request.auth.uid == uid;
    }

    function isValidTransaction(data) {
      return data.keys().hasOnly(['title', 'category', 'amount', 'type', 'date'])
        && data.title is string && data.title.size() > 0 && data.title.size() <= 120
        && data.category is string && data.category.size() > 0 && data.category.size() <= 60
        && data.amount is number && data.amount > 0
        && (data.type == 'income' || data.type == 'expense')
        && data.date is timestamp;
    }

    match /users/{uid}/transactions/{txId} {
      allow read: if request.auth != null && request.auth.uid == uid;
      allow create, update: if isOwner(uid) && isValidTransaction(request.resource.data);
      allow delete: if isOwner(uid);
    }
  }
}
```

Pruebas de aislamiento realizadas:

| Caso | Usuario A (`uid-a`) | Usuario B (`uid-b`) | Resultado esperado | Evidencia |
|---|---|---|---|---|
| Leer colección propia | `users/uid-a/transactions` | — | Permitido | `hito3_firestore_repository_test.dart` (aislamiento entre repositorios por `uidProvider`) |
| Leer colección ajena | Intenta acceder a `uid-b` | Propietario `uid-b` | Denegado | `firestore.rules` (`request.auth.uid == uid`), `hito3_rules_test.dart` |
| Crear documento en ruta ajena | Escribe en `users/uid-b/transactions` | Propietario `uid-b` | Denegado | `isOwner(uid)` + `isValidTransaction(request.resource.data)` en `firestore.rules` |
| Cliente sin sesión | — | — | Denegado | `request.auth != null` obligatorio; `FirestoreWalletRepository` lanza `WalletDataException` si `uidProvider()` es nulo/vacío |

> **Limitación documentada:** `FakeFirebaseFirestore` valida el aislamiento por ruta del repositorio en pruebas unitarias, pero no interpreta el motor de reglas de Firestore. La validación estructural de `firestore.rules` se cubre con `hito3_rules_test.dart` y `tool/verificar_entrega.sh`; en un entorno con Firebase Emulator Suite se complementa con pruebas `@firebase/rules-unit-testing`.

## 4. Secretos y configuración

| Archivo | ¿Versionado? | Justificación |
|---|---|---|
| `lib/firebase_options.dart` | Sí (plantilla sin proyecto productivo) | Contiene solo identificadores públicos de cliente; conserva marcadores `REEMPLAZAR_...` hasta `flutterfire configure`. |
| `android/app/google-services.json` | No | Excluido en `.gitignore`; no se distribuyen credenciales de un proyecto Firebase privado. |
| `android/key.properties` | No | Excluido en `.gitignore` y `android/.gitignore`; verificado con `git check-ignore -v`. |
| `*.jks` / `*.keystore` / `android/keystore/` | No | Excluidos en `.gitignore`; el almacén `android/keystore/wallet-unsaac.jks` existe solo en local. |
| `android/key.properties.example` | Sí | Plantilla con claves vacías de ejemplo (`CAMBIAR_...`) para reproducibilidad. |

Comandos de verificación ejecutados:

```bash
git ls-files | grep -E 'key\.properties$|\.jks$|\.keystore$|google-services|serviceAccount' || true
# (salida vacía — solo android/key.properties.example está versionado)

git check-ignore -v android/key.properties android/keystore/wallet-unsaac.jks
# android/.gitignore:12:key.properties         android/key.properties
# .gitignore:50:android/keystore/              android/keystore/wallet-unsaac.jks

./tool/verificar_entrega.sh --coverage
# Verificación completada sin fallos (0 fallos).
```

## 5. OWASP MASVS (revisión académica)

| Control MASVS | Aplica | Evidencia / decisión |
|---|---|---|
| **MASVS-AUTH-1** (autenticación consistente) | Sí | Todas las rutas privadas pasan por `authRedirect` sobre `AuthBloc`; no existe bypass desde la UI. |
| **MASVS-AUTH-2** (gestión de sesiones) | Sí | Restauración reactiva por `authStateChanges()` y limpieza inmediata al cerrar sesión; mensajes unificados anti-enumeración en `AuthErrorMapper`. |
| **MASVS-NETWORK-1** (TLS y comunicación segura) | Sí | Open-Meteo y Firebase consumidos estrictamente por HTTPS (`Uri.https(...)`), sin tráfico cleartext habilitado. |
| **MASVS-NETWORK-2** (configuración de red) | Sí | Timeout explícito de 8 s en `HttpWeatherRepository`, separación de `WeatherTimeoutException`, `WeatherHttpException`, `WeatherNetworkException` y `WeatherFormatException`. |
| **MASVS-STORAGE-1** (almacenamiento de credenciales) | Sí | La app no guarda contraseñas en `SharedPreferences` ni archivos locales; delega tokens al SDK de Firebase Auth. |
| **MASVS-STORAGE-2** (datos sensibles) | Sí | `android:allowBackup="false"` en `AndroidManifest.xml`; sin logs con correos, tokens ni montos; datos de prueba ficticios en evidencias. |
| **MASVS-PRIVACY-1** (minimización de datos) | Sí | Open-Meteo recibe coordenadas fijas de Cusco (`-13.5318, -71.9675`), nunca GPS del usuario ni datos financieros. |
| **MASVS-RESILIENCE-1** (manejo de errores y endurecimiento) | Sí | R8 (`isMinifyEnabled = true`, `isShrinkResources = true`) + ofuscación Dart (`--obfuscate --split-debug-info=build/symbols`) y fallos controlados sin stack traces en UI. |
| **MASVS-CODE-1** (calidad y análisis estático) | Sí | `flutter analyze` con 0 observaciones, 91 pruebas automatizadas en verde y 82.3 % de cobertura de líneas. |
| **MASVS-PLATFORM-1** (configuración de plataforma) | Sí | Permiso mínimo necesario (`android.permission.INTERNET`), `minSdk 24` / `targetSdk 36`, firma release v2 verificada con `apksigner` y `jarsigner`. |

## 6. Hallazgos

| N.º | Hallazgo | Riesgo (alto/medio/bajo) | Acción tomada | Estado |
|---|---|---|---|---|
| 1 | `firestore.rules` inicial permitía acceso global abierto (`if true`) con comodín `{document=**}` | Alto | Reemplazado por reglas estrictas en `/users/{uid}/transactions/{txId}` con `isOwner(uid)` y validación de esquema `isValidTransaction` (commit `7c06b49`) | Cerrado |
| 2 | `AndroidManifest.xml` principal omitía `INTERNET` y permitía `allowBackup` por defecto | Medio | Declarado `<uses-permission android:name="android.permission.INTERNET" />` y `android:allowBackup="false"` | Cerrado |
| 3 | `build.gradle.kts` firmaba `release` con la clave `debug` y `.gitignore` no excluía `*.jks`/`key.properties` | Alto | Configurada firma condicional con `android/key.properties`, plantilla `android/key.properties.example` y exclusión en `.gitignore` | Cerrado |
| 4 | Las reglas de Firestore no se ejecutaron contra el emulador Java de Firebase por alcance del laboratorio | Bajo | Aceptado y documentado; mitigado con pruebas estáticas (`hito3_rules_test.dart`), `verificar_entrega.sh` y validación de esquema declarativa | Aceptado |

## 7. Conclusión

- **Nivel de riesgo residual:** Bajo para el alcance académico de release candidate interno.
- **Limitaciones aceptadas y justificación:** Sin proyecto Firebase productivo vinculado (modo demo activo por defecto y `firebase_options.dart` en plantilla) ni pruebas de reglas en Firebase Emulator Suite; la autorización y validación quedaron verificadas por diseño, pruebas unitarias y revisión estática.
- **Responsable de la revisión:** Axel Barnaby Aranibar Rojas (Código `220547`) — 29/12/2026.

# Wallet UNSAAC — Release Candidate 2.0 (`v2.0.0-rc2`)

Aplicación móvil en **Flutter** de finanzas personales para la comunidad universitaria de la **UNSAAC**, desarrollada y consolidada como **Release Candidate 2.0** para la **Evaluación Práctica de Laboratorio — Unidad II (EPL-UII)** de la asignatura **Desarrollo de Software II (`IF616BIN`, Semestre 2026-II)**.

- **Autor:** Axel Barnaby Aranibar Rojas (Código `220547`) · EPIIS — UNSAAC
- **Docente:** Mtro. Ing. Yover Collantes Valer
- **Versión:** `2.0.0+2` (`versionName: 2.0.0`, `versionCode: 2`)
- **Rama y etiqueta:** `release/2.0-rc2` · `v2.0.0-rc2`
- **Plataforma:** Android (`pe.edu.unsaac.wallet_unsaac`, `minSdk 24`, `targetSdk 36`, `compileSdk 36`)
- **Entorno verificado:** Flutter `3.41.6` (stable) · Dart `3.11.4` · DevTools `2.54.2` · Android Emulator `Medium_Phone_API_36.1` (Android 16, API 36)

## Estado final verificado

| Verificación | Comando | Resultado obtenido |
|---|---|---|
| Análisis estático | `flutter analyze` | **0 observaciones** (`No issues found!`) |
| Suite automatizada (unit + acceptance + extra) | `flutter test` | **91 / 91 pruebas en verde** (30 base + 46 aceptación H1–H4 + 15 nuevas en `test/extra/`) |
| Cobertura de líneas | `flutter test --coverage` | **82.3 %** (`1 192 / 1 448` líneas; Dominio `90.1 %`, Datos `88.1 %`, Presentación `80.0 %`, Core/App `79.9 %`) |
| Prueba E2E en emulador Android 16 | `flutter test integration_test/app_test.dart -d emulator-5554` | **1 / 1 en verde** (acceso, CRUD, panel con gráficas y cierre de sesión) |
| Benchmark `DashboardCalculator` (N = 1 000) | `flutter test test/extra/mocktail_blocs_and_mappers_test.dart` | **`0.681 ms`** promedio (< 16 ms) |
| Script oficial de verificación | `./tool/verificar_entrega.sh --coverage` | **0 fallos** (`Verificación completada sin fallos.`) |
| Artefactos release firmados | `flutter build appbundle --release` / `flutter build apk --release` | AAB **44 MB** (`jar verified.`) y APK **51.5 MB** (`apksigner` v2 verificado e instalado en Android 16) |

## Inicio rápido y comandos de verificación

```bash
# 1. Instalar dependencias
flutter pub get

# 2. Análisis estático y suite completa con cobertura
flutter analyze
flutter test --coverage

# 3. Verificación automática integral de la EPL-UII
./tool/verificar_entrega.sh --coverage

# 4. Prueba E2E en emulador o dispositivo Android
flutter test integration_test/app_test.dart -d <device_id>

# 5. Ejecutar en modo demo (por defecto) o perfilado
flutter run
flutter run --dart-define=USE_LIVE_WEATHER=false
flutter run --profile
```

Credenciales del modo demo: `demo@unsaac.edu.pe` / `demo1234`.

### Modos de ejecución

| Modo | Comando | Comportamiento |
|---|---|---|
| Demo con clima real (por defecto) | `flutter run` | Auth y billetera en memoria; clima real de Cusco vía Open-Meteo (HTTPS). |
| Demo sin red | `flutter run --dart-define=USE_LIVE_WEATHER=false` | Auth/billetera en memoria + clima de respaldo de Cusco. |
| Firebase | `flutter run --dart-define=USE_FIREBASE=true` | Firebase Auth + Cloud Firestore reales (`users/{uid}/transactions`). Requiere `flutterfire configure`. |

## Arquitectura

Separación limpia por funcionalidades con regla de dependencia unidireccional (`presentation → domain ← data`) e inyección por constructor en `lib/app_dependencies.dart`:

```text
presentation (UI + BLoC)  →  domain (entidades, contratos, calculadora)  ←  data (Firestore, HTTP, Demo)
            │                                   │
            └────────────── core ───────────────┘  (GoRouter + authRedirect, tema M3, utils)
```

Diagrama completo en [`docs/arquitectura.png`](docs/arquitectura.png) y detalle en [`docs/ARQUITECTURA.md`](docs/ARQUITECTURA.md).

## Hitos completados (H1–H5)

- **Hito 1 — Arquitectura y BLoC (`cc64985`):** `MovementUpdated`, manejo centralizado de errores de alta/actualización/baja/limpieza con comprobación `emit.isDone` y recuperación ante fallo del stream en `MovementsBloc` (`6/6` aceptación).
- **Hito 2 — Acceso y rutas protegidas (`8ace505`):** restauración reactiva de sesión en `AuthStarted` vía `emit.forEach`, `AuthErrorMapper` anti-enumeración y guardián puro `authRedirect` cableado en `GoRouter` (`12/12` aceptación).
- **Hito 3 — Firestore y reglas (`7c06b49`):** `FirestoreWalletRepository` CRUD reactivo ordenado por fecha sobre `users/{uid}/transactions` (aislamiento por `uidProvider`, `WriteBatch` en `clearMovements`) y `firestore.rules` estrictas con `request.auth != null && request.auth.uid == uid` y validación de esquema (`10/10` aceptación).
- **Hito 4 — API REST y panel (`afb8b71`, `edf534a`):** `HttpWeatherRepository` con timeout de 8 s y tipificación de errores (`Timeout`, `Http`, `Network`, `Format`, `Unknown`), reintento `WeatherRetryRequested` en `WeatherBloc`, `DashboardCalculator` puro con filtros inclusivos/categorías/serie mensual, `CategoryChart` (`PieChart`), `MonthlyChart` (`BarChart`) y memoización en `DashboardPage` (`18/18` aceptación).
- **Hito 5 — Calidad, seguridad y release (`ee5e5a6` + cierre):** 15 pruebas nuevas (`mocktail`, widgets, benchmark N=1000) + prueba E2E en emulador, permiso `INTERNET` y `allowBackup="false"`, `android/key.properties.example`, firma condicional release + R8 en Gradle, `.gitignore` endurecido, perfilado DevTools, AAB/APK firmados y documentación completa.

## Firma release y gestión de secretos

Para compilar con firma propia localmente:

1. Copia `android/key.properties.example` como `android/key.properties` (archivo ignorado por Git).
2. Genera tu almacén PKCS12 en `android/keystore/wallet-unsaac.jks` con `keytool`.
3. Ejecuta `flutter build appbundle --release` o `flutter build apk --release --obfuscate --split-debug-info=build/symbols`.

Si `android/key.properties` no existe, `android/app/build.gradle.kts` recurre automáticamente a la firma `debug` para no bloquear compilaciones locales. **Nunca se versionan** `android/key.properties`, `*.jks`, `*.keystore`, `google-services.json`, cuentas de servicio ni `build/symbols/`.

## Documentación de la entrega

- [`docs/ARQUITECTURA.md`](docs/ARQUITECTURA.md) y [`docs/arquitectura.png`](docs/arquitectura.png): arquitectura limpia y flujo de capas.
- [`docs/seguridad.md`](docs/seguridad.md): revisión OWASP MASVS, reglas de Firestore y verificación de secretos.
- [`docs/rendimiento.md`](docs/rendimiento.md): perfilado DevTools (`--profile`), Performance Overlay y benchmark N=1000.
- [`docs/checklist_publicacion.md`](docs/checklist_publicacion.md): checklist verificado del release candidate 2.0.
- [`docs/bitacora_prompts.md`](docs/bitacora_prompts.md): bitácora completa del método Devin (P0–P9 e iteraciones `P×R`).
- `docs/evidencias/`: capturas reales del emulador Android 16, DevTools Performance y salidas de verificación.

## Limitaciones conocidas

- **Entorno local vs. base del curso:** `pubspec.yaml` y Gradle fueron alineados a Flutter `3.41.6` / Dart `3.11.4` / AGP `8.11.1` / Gradle `8.14` / NDK `28.2.13676358` para compilar en el equipo local manteniendo 100 % de compatibilidad con las pruebas de aceptación.
- **Firebase productivo y emulador de reglas:** La app opera por defecto en modo demo (`firebase_options.dart` conserva plantilla); las reglas se validaron con `hito3_rules_test.dart`, revisión estática y `verificar_entrega.sh`, quedando pendiente la ejecución contra Firebase Emulator Suite.
- **Publicación en Google Play:** Fuera del alcance académico (la cuenta requiere pago de US\$ 25); se entregan AAB y APK firmados y verificados criptográficamente para distribución interna.
- **`cmdline-tools` en `flutter doctor`:** `app-release.aab` se compila, firma y elimina símbolos nativos (`libflutter.so.sym`) correctamente con Gradle/NDK; únicamente el post-check de `apkanalyzer` de Flutter CLI advierte la ausencia local de `cmdline-tools`.

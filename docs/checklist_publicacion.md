# Checklist de publicación — Wallet UNSAAC RC 2

Checklist verificado del release candidate 2.0 (`release/2.0-rc2`, etiqueta `v2.0.0-rc2`) para distribución interna académica. Cada elemento marcado `[x]` cuenta con evidencia verificable en el repositorio o en `docs/evidencias/`. **Alcance:** pruebas internas / artefacto firmado; **sin publicación pública en Google Play**.

## 1. Versión y configuración

- [x] `pubspec.yaml` declara `version: 2.0.0+2` (`versionName = 2.0.0`, `versionCode = 2`), mayor que la entrega previa (`1.0.0+1`).
- [x] `applicationId` es `pe.edu.unsaac.wallet_unsaac` (`android/app/build.gradle.kts`, verificado con `aapt2 dump badging`).
- [x] `minSdk` (`24`), `targetSdk` (`36`) y `compileSdk` (`36`) están verificados con `aapt2 dump badging` y documentados en la sección 7.3 del informe.
- [x] El permiso `android.permission.INTERNET` está declarado en `android/app/src/main/AndroidManifest.xml` (junto con `android:label="Wallet UNSAAC"` y `android:allowBackup="false"`).
- [x] La app funciona en el emulador Android 16 (`Medium_Phone_API_36.1`, API 36) en modo `--profile`, pasa `integration_test/app_test.dart` y compila artefactos `release` firmados (`app-release.aab` y `app-release.apk`).

## 2. Firma y AAB

- [x] `android/key.properties.example` documenta `storePassword`, `keyPassword`, `keyAlias` y `storeFile` sin valores reales.
- [x] `android/key.properties` y el almacén `android/keystore/wallet-unsaac.jks` existen **solo** en el equipo local; excluidos de Git (`git check-ignore -v`).
- [x] `android/app/build.gradle.kts` configura `signingConfigs.create("release")` condicional y lo aplica a `buildTypes.release` cuando `android/key.properties` existe (con respaldo `debug` si no existe) más R8 (`isMinifyEnabled = true`, `isShrinkResources = true`).
- [x] `.gitignore` excluye `key.properties`, `android/key.properties`, `android/keystore/`, `*.jks`, `*.keystore`, `*.p12`, `google-services.json`, `serviceAccountKey.json`, `.env` y `build/symbols/`.
- [x] Se generó el AAB firmado en `build/app/outputs/bundle/release/app-release.aab` (44 MB) y el APK firmado en `build/app/outputs/flutter-apk/app-release.apk` (51.5 MB, ofuscado con `--obfuscate --split-debug-info=build/symbols`).
- [x] El AAB se verificó criptográficamente con `jarsigner -verify -certs` (`jar verified.`) y el APK con `apksigner verify --verbose --print-certs` (APK Signature Scheme v2, RSA 2048 bits, SHA-256 `917d4c2e...15cffca`), además de instalarse y lanzarse en Android 16 (`adb install -r`).

## 3. Firebase y seguridad

- [x] Reglas estrictas implementadas en `firestore.rules` (`users/{uid}/transactions/{txId}`, `request.auth != null && request.auth.uid == uid` y validación de esquema `isValidTransaction`), verificadas con `test/acceptance/hito3_rules_test.dart` y aislamiento por `uid` en `hito3_firestore_repository_test.dart`.
- [x] No existen reglas globales `allow read, write: if true` ni comodines `{document=**}`.
- [x] No existen `google-services.json`, cuentas de servicio, contraseñas ni claves privadas en el repositorio (`git ls-files` y `./tool/verificar_entrega.sh`).
- [x] `lib/firebase_options.dart` conserva plantilla con marcadores; las claves de cliente Firebase se documentan como identificadores públicos y la autorización reside en Auth y `firestore.rules`.
- [x] El cierre de sesión limpia el estado en `AuthBloc` y `authRedirect` redirige inmediatamente a `/login` (verificado en H2 y E2E).
- [x] `flutter analyze` termina con 0 observaciones.

## 4. Contenido de tienda (alcance académico — pista interna opcional)

- [x] Nombre de la app (`Wallet UNSAAC`), descripción corta y descripción completa redactadas para ficha académica interna (sin publicación pública).
- [ ] Ícono adaptativo personalizado y gráfico promocional de 1024×500 (fuera de alcance obligatorio de la EPL-UII; se usa el ícono base del proyecto).
- [x] Clasificación de contenido y público objetivo definidos (finanzas personales universitarias, mayores de 13 años, sin anuncios ni compras).
- [x] Matriz de seguridad de datos y privacidad documentada en `docs/seguridad.md` y sección 7.4 del informe.
- [x] Capturas de pantalla reales en Android 16 (API 36) guardadas en `docs/evidencias/`.
- [ ] Subida a pista de prueba interna en Google Play Console (no ejecutada porque la cuenta de desarrollador requiere pago de US\$ 25; se entrega AAB y APK firmados y verificados localmente, conforme a la guía EPL-UII).

## 5. Evidencias para el informe

| Evidencia | Archivo o captura | Estado |
|---|---|---|
| `flutter analyze` | `docs/evidencias/h1_pruebas.png`, `docs/evidencias/verificar_entrega.txt` | Verificado (0 issues) |
| `flutter test` | `docs/evidencias/h1_pruebas.png` .. `h4_pruebas.png`, `docs/evidencias/e2e_emulator.png` | Verificado (91/91 unit/widget + 1/1 E2E) |
| Cobertura | `docs/evidencias/b2_cobertura_capas.png`, `coverage/lcov.info` | Verificado (82.3 % · 1192/1448) |
| Reglas probadas | `docs/evidencias/h3_reglas.png`, `firestore.rules` | Verificado (10/10 en H3) |
| AAB / APK firmado | `docs/evidencias/b4_aab_verificacion.png`, `verificacion_aab.txt`, `verificacion_apk.txt` | Verificado (`jar verified`, `apksigner` v2) |
| Instalación en dispositivo | `docs/evidencias/11_release_instalada.png`, `release_launch.txt` | Verificado en Android 16 (`emulator-5554`) |
| Rendimiento (DevTools) | `docs/evidencias/09_performance_overlay.png`, `10_devtools_performance.png` | Verificado en modo `--profile` |
| Revisión de seguridad | `docs/seguridad.md`, `docs/evidencias/verificar_entrega.png` | Verificado (0 fallos, 0 secretos) |

## 6. Cierre

- [x] `README.md` actualizado con estado final, comandos, resultados reales y limitaciones.
- [x] `docs/seguridad.md`, `docs/rendimiento.md` y `docs/bitacora_prompts.md` completos.
- [x] Tag anotado `v2.0.0-rc2` creado en la rama `release/2.0-rc2` y publicado en GitHub.
- [x] Informe final `EPL-UII_Informe_AranibarRojas_220547.docx` y `.pdf` generados con la plantilla común.
- [x] Guion de defensa individual de 5 minutos y respuestas preparadas en el Anexo D.

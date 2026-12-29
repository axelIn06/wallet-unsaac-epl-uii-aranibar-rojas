# Informe breve de rendimiento — Wallet UNSAAC RC 2

Perfilado real del release candidate 2.0 (`release/2.0-rc2`, etiqueta `v2.0.0-rc2`) ejecutado en modo `--profile` y compilación `release` sobre emulador Android 16 (API 36), complementado con un benchmark determinista de `DashboardCalculator` sobre 1 000 movimientos.

## 1. Entorno de medición

| Elemento | Valor |
|---|---|
| Dispositivo / emulador | Android Emulator `Medium_Phone_API_36.1` (`sdk gphone64 arm64`, 1080×2400 @ 420 dpi, renderizador GPU software `swiftshader_indirect`) |
| Versión de Android | Android 16 (API 36) |
| Flutter / Dart / DevTools | Flutter 3.41.6 (stable) · Dart 3.11.4 · DevTools 2.54.2 · Motor Impeller |
| Modo (debug / profile / release) | `flutter run --profile` (perfilado DevTools + Performance Overlay) y `app-release.apk` (arranque en frío `am start -W`) |
| Fecha de medición | 29/12/2026 |

## 2. Escenarios observados

| Escenario | Acción del usuario | Métrica observada | Captura |
|---|---|---|---|
| Arranque en frío (release) | Lanzamiento `adb shell am start -W -n pe.edu.unsaac.wallet_unsaac/.MainActivity` | `LaunchState: COLD · TotalTime: 8 587 ms` (emulador con `swiftshader_indirect`) | `docs/evidencias/11_release_instalada.png` |
| Carga de la billetera | Inicio de sesión demo → vista `WalletHomePage` con 10 movimientos | Hilo UI: p50 = `0.43 ms`, promedio = `1.7 ms/frame` (Performance Overlay) | `docs/evidencias/02_billetera_inicio.png` |
| Alta/edición de movimiento | Apertura de `MovementFormPage` y guardado reactivo vía `MovementsBloc` | Hilo UI < `5.84 ms` (p90 en 291 frames); actualización sin `setState` redundante | `docs/evidencias/03_nuevo_movimiento.png` |
| Navegación al panel | Cambio de pestaña en `StatefulShellRoute.indexedStack` hacia `DashboardPage` | `UI avg 1.7 ms/frame` (Performance Overlay); `p90 = 5.84 ms` | `docs/evidencias/09_performance_overlay.png` |
| Gráficas (`PieChart` + `BarChart`) | Renderizado con 10 movimientos demo + benchmark de cálculo con 1 000 movimientos | Benchmark `DashboardCalculator(N=1000)`: **`0.681 ms`** promedio (< 16 ms); en emulador software GPU: `Raster avg 11.1 ms/frame` (p50 `14.56 ms`, picos de warmup `64.9 ms`) | `docs/evidencias/04_panel_clima_pie.png`, `05_panel_barras.png`, `10_devtools_performance.png` |
| Clima REST + reintento | Consulta HTTPS a Open-Meteo (`Cusco · 15.7 °C · Llovizna`) + prueba de error/reintento | Timeout configurado a `8 s`; carga asíncrona en `WeatherBloc` sin bloquear el hilo UI | `docs/evidencias/04_panel_clima_pie.png` |
| Memoria tras navegación | Snapshot en Dart VM Service (`getMemoryUsage`) y `dumpsys meminfo` | Dart Heap + External: **`14.5 MB`** (capacidad `17.5 MB`); Proceso Android `TOTAL PSS`: **`174.7 MB`** (`RSS 241.8 MB`), sin fugas tras cambiar pestañas y tema | `docs/evidencias/10_devtools_performance.png` |

## 3. Hallazgos y correcciones

| N.º | Hallazgo | Evidencia | Cambio aplicado | Antes / después |
|---|---|---|---|---|
| 1 | Recálculo completo de `DashboardCalculator.calculate(...)` en cada `build` de `DashboardPage` (incluso ante cambios ajenos como el tema oscuro o la tarjeta de clima) | Inspección de `dashboard_page.dart` y medición en `DevTools` | Se implementó memoización por identidad de referencia (`_lastMovements` y `_lastFilter`) en `_DashboardPageState._resolveDashboardData(...)` (commit `edf534a`) | Recalcula solo cuando cambia la lista emitida por `MovementsBloc` o el `DashboardFilter`; `UI avg = 1.7 ms/frame` y `p50 = 0.43 ms` |
| 2 | `PieChart` y `BarChart` con listas largas podían recalcular agregaciones dentro de los widgets de presentación | Revisión de `category_chart.dart` y `monthly_chart.dart` | Toda agregación (totales, orden descendente por categoría y serie mensual ascendente) se concentró en `DashboardCalculator` en la capa de dominio, pasando listas ya ordenadas a `fl_chart` | Benchmark determinista de 1 000 movimientos en **`0.681 ms`** (`test/extra/mocktail_blocs_and_mappers_test.dart`) |
| 3 | Picos de rasterización (> 16.67 ms) en DevTools Performance (`115` frames lentos en emulador, `27 FPS average`) | `docs/evidencias/10_devtools_performance.png` y `getVMTimeline` (`UI p90 = 5.84 ms` vs `Raster p90 = 48.73 ms`) | Diagnosticado como limitación del renderizador GPU por software (`-gpu swiftshader_indirect` con Impeller en emulador); se mantuvo R8 + tree-shaking de íconos (`99.6 %` de reducción en `MaterialIcons-Regular.otf`) en release | Hilo UI estable en `1.7 ms/frame` (muy debajo de `16.67 ms`); optimización de tamaño de artefacto a `44 MB` AAB / `51.5 MB` APK |

Revisión de buenas prácticas verificadas:

- **Ámbito de `BlocBuilder`:** `WeatherCard` usa su propio `BlocBuilder<WeatherBloc, WeatherState>`, aislado del `BlocBuilder<MovementsBloc, MovementsState>` del panel, evitando reconstruir las gráficas cuando el clima recarga.
- **Uso de `const` y widgets ligeros:** encabezados, separadores, íconos y estados vacíos declarados `const`.
- **Listas eficientes:** `WalletHomePage` renderiza movimientos bajo `ListView` / tarjetas ligeras y `DashboardPage` usa `ListView` con padding y secciones memoizadas.
- **Tamaño de compilación:** `MaterialIcons-Regular.otf` reducido de `1.64 MB` a `5.7 KB` (`99.6 %` por tree-shaking), R8 (`isMinifyEnabled = true`, `isShrinkResources = true`) y filtro ABI (`armeabi-v7a`, `arm64-v8a`, `x86_64`) eliminando bibliotecas nativas `x86` innecesarias.

## 4. Pruebas de rendimiento

Comandos ejecutados:

```bash
flutter analyze
# No issues found! (1.4 s)

flutter test --coverage
# 91/91 pruebas en verde (5 s) · cobertura 82.3 % (1192/1448 líneas)
# [EPL-UII BENCHMARK] N=1000 | avg=0.681 ms | categories=6 | months=12

flutter run --profile -d emulator-5554
# Performance Overlay: UI avg 1.7 ms/frame, Raster avg 11.1 ms/frame
# Dart VM Service: Heap+External 14.5 MB · TOTAL PSS 174.7 MB
```

Archivo de benchmark: `test/extra/mocktail_blocs_and_mappers_test.dart` (`H5 · Benchmark de rendimiento del panel`).

## 5. Conclusión

- **Principal cuello de botella:** La rasterización GPU en el emulador con `swiftshader_indirect` bajo Impeller (`Raster p90 = 48.73 ms`), no la lógica Dart ni la construcción de widgets (`UI p50 = 0.43 ms`, `avg = 1.7 ms/frame`).
- **Impacto de las correcciones:** La memoización en `DashboardPage`, el aislamiento de `BlocBuilder` entre `WeatherBloc` y `MovementsBloc`, y la ejecución de `DashboardCalculator` en `0.681 ms` para 1 000 movimientos aseguran holgura suficiente para mantener 60 FPS en un dispositivo físico con aceleración GPU por hardware.
- **Limitaciones de la medición:** Las métricas de frames y arranque en frío se recolectaron en emulador Android 16 con GPU por software; en una siguiente iteración se recomienda replicar el perfilado en un dispositivo Android físico de gama media.

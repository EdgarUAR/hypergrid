# Etapa 5 — Reporte de pruebas y verificación, versión 1.0

Fecha: 14 de diciembre de 2026.  
Estado: **entregada para revisión y validación táctil del usuario en Pixel 8**; cierre de Etapa 5 y autorización para Etapa 6 (Despliegue APK *release*) pendientes de aprobación explícita.

---

## 1. Resumen de verificaciones ejecutadas

| Verificación | Comando / Medio | Resultado real observado |
|---|---|---|
| Análisis estático | `flutter analyze` | `No issues found!` (0 errores, 0 advertencias, 0 avisos). |
| Suite automatizada completa | `flutter test -r expanded` | **21/21 pruebas aprobadas** (`combat_engine_test.dart`, `game_simulation_test.dart`, `storage_and_ui_test.dart`). |
| Compilación AOT *profile* Android | `flutter build apk --profile --target-platform android-arm64` | Exitosa: `build\app\outputs\flutter-apk\app-profile.apk` (`33,2 MB`, 51,7 s). |
| Instalación en dispositivo físico | `adb install -r build\app\outputs\flutter-apk\app-profile.apk` | `Success` en **Pixel 8** (`android-arm64`, `1080×2400`, Android 17 / API 37). |
| Arranque en frío y estabilidad | `adb shell am start -W` + `adb logcat -d -s flutter:E AndroidRuntime:E` | `Status: ok`, `LaunchState: COLD`, `TotalTime: 826 ms`, **0 errores de ejecución**. |

---

## 2. Defecto detectado y corregido durante Etapa 5

| ID | Hallazgo | Causa y corrección aplicada | Evidencia de regresión |
|---|---|---|---|
| `BUG-01` | Desbordamiento horizontal de `42 px` en el modal de pausa/resultados (`game_result_overlays.dart`). | `_StatRow` colocaba la etiqueta `'Spell Cards capturadas'` y el valor en un `Row` sin `Expanded`. Se envolvió la etiqueta en `Expanded(overflow: TextOverflow.ellipsis)` y el modal en `SingleChildScrollView`. | Prueba `CP-08` falló antes de la corrección y pasó después (`19/19` pruebas en verde). |
| `BUG-02` | Lagueos perceptibles en modo **Difícil** (hasta 800 proyectiles activos) reportados por el usuario en Pixel 8. | `BulletRendererComponent` dibujaba múltiples `drawCircle`/`drawPath` y trigonometría `atan2` por bala cada cuadro, además de recargar WAV desde disco en los SFX. Se reemplazó por un **atlas GPU offscreen (`drawRawAtlas` en 2 llamadas)** con brillo pre-horneado y sin trigonometría por cuadro, SFX pre-cargados en `SoundPool` (`PlayerMode.lowLatency`) y sincronización HUD a `0,08 s`. | Prueba de atlas con 800 balas enemigas + 30 del jugador aprobada (`21/21` pruebas), APK *profile* reinstalado en Pixel 8 (`0` errores en `logcat`). |
| `BUG-03` | El *soundtrack* de fondo se detenía tras un tiempo jugando en Android (reportado por el usuario en Pixel 8). | En `audioplayers 6.8.1`, los reproductores SFX heredaban `AndroidAudioFocus.gain` y robaban el foco de audio al reproductor BGM al disparar SFX en combate; además faltaba respaldo ante cortes de bucle en `MediaPlayer`. Se configuró `AndroidAudioFocus.none` en los 8 reproductores `SoundPool` SFX, `AndroidAudioFocus.gain` exclusivo en BGM, precarga con `AudioCache.loadAll` y respaldo `onPlayerComplete`. | Prueba de ciclo BGM/pausa/SFX aprobada (`21/21` pruebas), reinstalado en Pixel 8 (`0` errores en `logcat`); pendiente confirmación auditiva del usuario en partida prolongada. |

---

## 3. Matriz de cobertura de escenarios de prueba (`CP-01` a `CP-12`)

| ID | Escenario | Automatizada (`flutter test`) | Dispositivo físico (Pixel 8) | Estado actual |
|---|---|---|---|---|
| `CP-01` | Arrastre relativo, límites de arena y disparo automático (`RF-05`, `RF-06`, `RN-01`) | Aprobada (límites y escala de arrastre) | Pendiente validación táctil del usuario | Verificada en lógica; lista para prueba manual |
| `CP-02` | Modo *focus* (*toggle*), reducción al 45 % y disparo concentrado (`RF-07`, `RN-05`) | Aprobada (lógica + `HypergridGame`) | Pendiente validación táctil del usuario | Verificada en lógica; lista para prueba manual |
| `CP-03` | *Hitbox* pequeña y *graze* único por proyectil (`RF-12`, `RF-15`, `RN-02`, `RN-03`) | Aprobada | Pendiente observación en partida | Verificada en lógica |
| `CP-04` | Pérdida de 3 vidas, invulnerabilidad, *Game Over* y guardado (`RF-13`, `RF-17`, `RN-04`) | Aprobada (simulación completa) | Pendiente observación en partida | Verificada en simulación |
| `CP-05` | Bomba (*Spell Bomb*), limpieza de balas, bloqueo en 0 y anulación de bono (`RF-08`, `RF-14`, `RN-06`) | Aprobada (lógica + `HypergridGame`) | Pendiente validación multitouch del usuario | Verificada en simulación; lista para prueba manual |
| `CP-06` | Oleadas → jefe → 6 fases en orden (`1..6`) → victoria y desbloqueo (`RF-03`, `RF-09`–`RF-11`, `RN-07`) | Aprobada (Escenario 1 → desbloqueo 2; Escenario 6 → `finalVictory`; las 36 fases emiten proyectiles) | Pendiente recorrido manual | Verificada en simulación |
| `CP-07` | Escalado por dificultad Fácil/Normal/Difícil y capacidad `300 / 500 / 800` (`RF-02`, `RN-08`, `D-02`) | Aprobada (lógica + UI menú) | Pendiente selección manual | Verificada en pruebas |
| `CP-08` | Pausa manual y pausa automática al pasar a segundo plano en Android (`RF-04`, `RN-10`) | Aprobada (simulación de ciclo `paused → resumed`) | Pendiente prueba con botón Home en Pixel 8 | Verificada en widget test; lista para prueba manual |
| `CP-09` | Persistencia local de récords, progreso, ajustes y recuperación ante JSON corrupto (`RF-19`, `RF-20`, `RNF-06`, `RN-09`) | Aprobada | Pendiente cierre/reapertura manual en teléfono | Verificada en pruebas |
| `CP-10` | Audio local (SFX y música) con volumen y *cooldown* sin saturación (`RF-18`, `RNF-07`) | Degradación segura en test sin canal nativo | Pendiente escucha directa en altavoz/audífonos del Pixel 8 | Lista para prueba manual |
| `CP-11` | Estrés de rendimiento y *BulletPool* en Difícil (`RNF-01`, `RNF-02`, `D-02`) | Aprobada (600 frames en *Apoteosis Hypergrid* Difícil: >300 y <=800 balas activas, costo lógico `< 2,0 ms/frame`) | App instalada en modo *profile* (`Skia Vulkan`, 0 errores) | Verificada en lógica y arranque *profile*; pendiente percepción visual de fluidez en partida |
| `CP-12` | Legibilidad neón *Cyber-Danmaku*, orientación *portrait* y `SafeArea` (`RF-16`, `RNF-03`–`RNF-05`) | Verificado `portraitUp` y renderizado de pantallas | Arranque `1080×2400` verificado sin errores; pendiente inspección visual directa | Lista para inspección manual |

---

## 4. Guía rápida de validación manual en tu Pixel 8 (2 minutos)

La compilación *profile* de **Hypergrid** ya está instalada en tu **Pixel 8**. Antes de cerrar la Etapa 5 y pasar al APK *release* (Etapa 6), te recomiendo probar brevemente en el teléfono:

1. Abrir **Hypergrid** y confirmar música de menú, contraste visual y cambio de dificultad (**Fácil / Normal / Difícil**).
2. Entrar al **Sector 01**, arrastrar con un dedo (verificar disparo automático y límites de arena) y tocar **FOCUS** (confirmar movimiento lento y anillo de *graze* visible) y **BOMB** con otro dedo sin soltar el arrastre.
3. Salir momentáneamente a la pantalla de inicio de Android y volver a la app: confirmar que aparece **PAUSA** automáticamente y se puede **REANUDAR**.
4. Ajustar sensibilidad/volumen en **Ajustes**, cerrar por completo la app y volver a abrirla para confirmar que los cambios persisten.

---

## 5. Criterios de salida de Etapa 5

- [x] Suite automatizada ampliada y aprobada al 100 % (**21/21** pruebas) + `flutter analyze` sin incidencias.
- [x] Defectos `BUG-01` (overflow modal), `BUG-02` (rendimiento en Difícil con atlas `drawRawAtlas`) y `BUG-03` (foco de audio BGM vs SFX en Android) corregidos y verificados en compilación *profile*.
- [x] Compilación *profile* ARM64 reinstalada y arrancada en el Pixel 8 físico sin errores en `logcat`.
- [ ] **Revalidación jugable del usuario en su Pixel 8 (modo Difícil y soundtrack) y aprobación explícita para cerrar Etapa 5 y autorizar Etapa 6 (Despliegue: APK *release*).**

### Siguiente paso
Prueba **Hypergrid** en tu Pixel 8. Si notas algún detalle de balance, controles, tamaño de botones o audio que quieras ajustar, dímelo y lo corregimos antes del APK *release*. Si todo se siente bien, confírmame explícitamente (por ejemplo: **«Apruebo etapa 5 y autorizo etapa 6: despliegue»**).

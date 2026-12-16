# Seguimiento del proyecto — Hypergrid

Última actualización: 15 de diciembre de 2026.

## Situación actual

- Proyecto: **Hypergrid** — videojuego móvil 2D *bullet hell* (estilo Touhou) con **Flutter + Dart + Flame** para **Android**.
- Etapa actual: **7. Mantenimiento (activa y continua — guía v1.0 documentada)**.
- Etapas 1 (Planificación), 2 (Análisis de requisitos, con `P-01`–`P-06`), 3 (Diseño, con `D-02` por dificultad), 4 (Implementación v1.0), 5 (Pruebas v1.0, con `BUG-01`–`BUG-03` resueltos) y 6 (Despliegue APK *release* v1.0.0 en Pixel 8) aprobadas y cerradas.
- La Etapa 7 permanece abierta de forma continua según las reglas del proyecto (`AGENTS.md`): no se marca como cerrada definitivamente.

## Fuentes

- Instrucciones permanentes para agentes: `../AGENTS.md`.
- Prompt inicial del proyecto: `../prompt_inicial.txt`.
- Guía de proyecto y comandos: `../README.md`.
- Entregable aprobado de Etapa 1: `etapa-1-planificacion.md`.
- Entregable aprobado de Etapa 2: `etapa-2-analisis-requisitos.md`.
- Entregable aprobado de Etapa 3: `etapa-3-diseno.md`.
- Entregable aprobado de Etapa 4: `etapa-4-implementacion.md`.
- Entregable aprobado de Etapa 5: `etapa-5-pruebas.md`.
- Entregable aprobado de Etapa 6: `etapa-6-despliegue.md`.
- Guía operativa de Etapa 7 (continua): `etapa-7-mantenimiento.md`.

## Estado de las siete etapas

| Etapa | Situación | Aprobación de cierre |
|---|---|---|
| 1. Planificación | Versión 1.0 aprobada; cerrada | Aprobada el 14 de diciembre de 2026 |
| 2. Análisis de requisitos | Versión 1.0 aprobada (`P-01` a `P-06` incluidos); cerrada | Aprobada el 14 de diciembre de 2026 |
| 3. Diseño (GDD ligero + arquitectura) | Versión 1.0 aprobada (`D-01`–`D-07`, `D-02` por dificultad); cerrada | Aprobada el 14 de diciembre de 2026 |
| 4. Implementación (hitos jugables) | Versión 1.0 aprobada; cerrada | Aprobada el 14 de diciembre de 2026 |
| 5. Pruebas (lógica y Android/FPS) | Versión 1.0 aprobada (`21/21` pruebas, `BUG-01`–`BUG-03` resueltos y verificados en Pixel 8); cerrada | Aprobada el 15 de diciembre de 2026 |
| 6. Despliegue (APK Android) | Versión 1.0 aprobada (`app-release.apk` `47,03 MB` verificado en Pixel 8); cerrada | Aprobada el 15 de diciembre de 2026 |
| 7. Mantenimiento | **Activa (continua)** — guía v1.0 documentada en `etapa-7-mantenimiento.md` | Continua (no aplica cierre definitivo) |

## Decisiones y autorizaciones registradas

| Referencia | Decisión o hecho | Alcance |
|---|---|---|
| 14 de diciembre de 2026 (Opción B) | Usuario autoriza eliminar los archivos del proyecto web anterior (Django) y reutilizar la carpeta exclusivamente para su juego móvil. | Limpieza completada. |
| 14 de diciembre de 2026 (R1–R12) | Flujo de 7 etapas para videojuegos; **Hypergrid**; estilo neón geométrico *Cyber-Danmaku*; 6 escenarios con oleadas + 6 jefes × 6 fases; todas las mecánicas Touhou; Android vertical; arrastre relativo + disparo automático + botones *focus* (*toggle*) y bomba; Flutter + Flame; audio y persistencia local. | Alcance aprobado de versión 1. |
| 14 de diciembre de 2026 (Etapas 1–4) | Aprobaciones explícitas de Planificación v1.0, Análisis v1.0 (`P-01`–`P-06`), Diseño v1.0 (`D-01`–`D-07`, ajustando `D-02` a `300 / 500 / 800` por dificultad) e Implementación v1.0. | Etapas 1, 2, 3 y 4 cerradas. |
| 15 de diciembre de 2026 (aprobación Etapa 5) | Usuario indica «apruebo la etapa 5». | Cierra Etapa 5 (Pruebas v1.0) y autoriza Etapa 6 (Despliegue). |
| 15 de diciembre de 2026 (aprobación Etapa 6) | Usuario indica «apruebo la etapa 6». | Cierra Etapa 6 (Despliegue v1.0) y abre **Etapa 7: Mantenimiento** de forma continua (sin publicación en tiendas ni cambio de alcance). |
| 15 de diciembre de 2026 (`MNT-03`–`MNT-05`) | Usuario aprueba ajustes de mantenimiento: barra única de vida del jefe con rellenado animado (Opción 2, actualiza `RF-16`), botón/menú de pausa con submenú de ajustes y reanudación inmediata, y sustitución de botones FOCUS/BOMB por gestos multitouch (Opción 2: 2.º dedo mantenido = FOCUS, doble toque 2.º dedo = BOMBA; actualiza `R7`/`RF-07`/`RF-08`). | Aplicados en código, pruebas, `AGENTS.md`, `README.md` y APK *release* en Pixel 8. |
| 15 de diciembre de 2026 (`MNT-06`) | Usuario aprueba renovación visual completa (**Alcance A: *Crimson Shrine Danmaku***) inspirada en su ilustración de referencia: fondo limpio generado para el menú (`assets/images/menu_shrine_bg.jpg`), botones del menú en español (`INICIAR`, `ESCENARIOS`, `PUNTAJES`, `AJUSTES`, `SALIR`), y nombres místicos para los 6 escenarios, 6 jefes y 36 fases (reemplaza estilo visual `R11`). | Aplicados en tema, pantallas/HUD, Flame (`drawRawAtlas` intacto), pruebas, `AGENTS.md`, `README.md` y APK *release* en Pixel 8. |
| 15 de diciembre de 2026 (`MNT-07`) | Usuario aprueba renovación de combate (*Crimson Shrine Gameplay*): **Fondo B** (6 fondos distintos por acto con velo oscuro ~47 %/~58 % para legibilidad de balas), **sprites ilustrados** de protagonista (*miko*) y 6 jefes únicos con *mahoujin* giratorio, **HUD flotante minimalista en español** con barra de puntas de diamante (sin `/6`) y botón de pausa integrado, y **Opción 2: sistema de Poder (`1.00 / 4.00`)** con ítems magnéticos que escalan disparos (*ofudas* dorados + cristales celestes). | Implementados en Flame/Flutter (`drawRawAtlas` 8 columnas), pruebas `27/27`, `AGENTS.md`, `README.md` y APK *release* en Pixel 8. |
| 15 de diciembre de 2026 (`MNT-08`) | Usuario reporta puntos ciegos inferiores (p. ej. *Atracción del Eclipse*) y aprueba las 4 recomendaciones: decaimiento progresivo en `curlingSpiral`, oscilación acotada + 85 % vertical en `crossGrid`, simetría impar en `aimedFan` dirigido y auditoría automática sobre las 36 fases (ajustando Acto 2 Fase 5 y Acto 4 Fase 2). | Aplicados en `BulletPool`, `PatternRunner`, `stage_2.dart`, `stage_4.dart`, auditoría `28/28` y APK *release* en Pixel 8. |
| 15 de diciembre de 2026 (`MNT-09`) | Usuario aprueba trasladar el selector de dificultad a un submenú dedicado tras pulsar `INICIAR` usando **Opción A** (pantalla completa `ELIGE TU DIFICULTAD` con tarjetas grandes) e **Inicio 2** (arranca campaña desde el Acto I; `ESCENARIOS` conserva selección directa de actos desbloqueados). | Creada `DifficultySelectScreen`, despejado `MainMenuScreen`, pruebas `28/28`, `README.md` y APK *release* en Pixel 8. |

## Evidencia disponible

- Análisis estático (`flutter analyze`): `No issues found!` (`12,4 s`).
- Pruebas automatizadas (`flutter test`): **21/21 aprobadas** (`combat_engine_test.dart`, `game_simulation_test.dart`, `storage_and_ui_test.dart`).
- Compilación APK *release* (`flutter build apk --release`): `build\app\outputs\flutter-apk\app-release.apk`, `49 309 373` bytes (`47,03 MB`), SHA-256 `3788CFD52710BAD6030F195E3EFACF8908DED9C11EBB9F92224B758B52153968`, firma local académica (`signingConfigs.getByName("debug")`, sin `keystore` ni secretos en repositorio).
- Despliegue en **Pixel 8 (`3C271FDJH00169`, `android-arm64`, Android 17 / API 37)**: `adb install -r` → `Success`, `versionName=1.0.0`, `versionCode=1`, `minSdk=24`, `targetSdk=36`, arranque en frío `553 ms` (`PID 4062`), **0 errores** en `logcat`.
- Documentación de las siete etapas completa (`etapa-1-planificacion.md` a `etapa-7-mantenimiento.md`).
- Mejora de mantenimiento `MNT-01` (15 de diciembre de 2026): pistas musicales ampliadas a composiciones multi-sección en `tool/generate_audio.dart` (`bgm_menu.wav`: `33,1 s`; `bgm_stage.wav`: `40,56 s`; `bgm_boss.wav`: `37,4 s`; `bgm_final_boss.wav`: `40,98 s`; `6,51 MB` total de audio) y precarga asíncrona en `AudioService`. `flutter analyze` limpio, `21/21` pruebas aprobadas, APK *release* recompilado (`54 835 973` bytes / `52,3 MB`, SHA-256 `08A728F3E98706482E39C88F0CC481F38E3B8660381EA6DF23AB3624688843A1`), instalado (`Success`) y verificado activo (`PID 6308`, **0 errores** en `logcat`) en el Pixel 8.
- Mejora de mantenimiento `MNT-02` (15 de diciembre de 2026): 6 soundtracks independientes para cada jefe (`bgm_boss_1.wav` a `bgm_boss_6.wav`, `36,0–40,48 s` cada uno, total 8 pistas BGM) con cadencia dominante de enlace y empalme *wrap-around crossfade* continuo sin salto en `tool/generate_audio.dart`; precarga por escenario en `AudioService`/`HypergridGame`. `flutter analyze` limpio, `22/22` pruebas aprobadas (incluyendo verificación de continuidad de bucle en los 8 WAV), APK *release* recompilado (`61 508 967` bytes / `58,66 MB`, SHA-256 `545BC1F3B9BEE5375EB7CF0FFC13C489A758A5B5BD2828F668BC3951A4A41846`), instalado (`Success`), arranque en frío `1309 ms` (`PID 28107`, **0 errores** en `logcat`) en el Pixel 8.
- Mejora de mantenimiento `MNT-03` (15 de diciembre de 2026): botón de pausa Opción A (`46×46` neón multitouch en esquina superior derecha), menú de pausa con resumen (sin revelar total de fases), ajustes rápidos en vivo (Música, SFX, Sensibilidad) y cuenta regresiva `3·2·1` (`1,5 s`) al reanudar; barra única de vida del jefe Opción 2 (ajuste aprobado en `RF-16`) que muestra solo la fase actual y se rellena animadamente `0 % → 100 %` en `0,90 s` al pasar a la siguiente fase sin mostrar `/6`. `flutter analyze` limpio, `23/23` pruebas aprobadas, APK *release* recompilado (`61 525 359` bytes / `58,68 MB`, SHA-256 `1DF9735C694828F91ED4DE5F31D9270971E3C5C0A6D36A21C9310AA9696D713C`), instalado (`Success`), arranque en frío `885 ms` (`PID 31119`, **0 errores** en `logcat`) en el Pixel 8.
- Mejora de mantenimiento `MNT-04` (15 de diciembre de 2026): se eliminó la cuenta regresiva al reanudar desde pausa (reanudación inmediata) y se movieron los ajustes rápidos (Música, SFX, Sensibilidad) a un submenú `AJUSTES` dentro de la pausa (`GameModalOverlay`). `flutter analyze` limpio, `23/23` pruebas aprobadas (`CP-08` actualizado), APK *release* recompilado (`61 525 359` bytes / `58,68 MB`, SHA-256 `FFC333EDA76CDD95E97DD6676D0BA9BF73CF10060424EE590CF22CB1837FA3DD`), instalado (`Success`) y verificado activo (`PID 1123`, **0 errores** en `logcat`) en el Pixel 8.
- Mejora de mantenimiento `MNT-05` (15 de diciembre de 2026): eliminación de botones inferiores FOCUS y BOMB y sustitución por gestos multitouch Opción 2 (1 dedo: mover/disparar, 2.º dedo mantenido: FOCUS con insignia superior, doble toque rápido del 2.º dedo `<= 320 ms`: BOMBA); corrección preventiva de *scroll* en `MainMenuScreen` para pantallas compactas. `flutter analyze` limpio, `24/24` pruebas aprobadas, APK *release* recompilado (`61 525 359` bytes / `58,68 MB`, SHA-256 `194DBF1326A830706508F7F363158DE6970EF41416D689E072B4F25C83D7230C`), instalado (`Success`) y verificado activo (`PID 8716`, **0 errores** en `logcat`) en el Pixel 8.
- Mejora de mantenimiento `MNT-06` (15 de diciembre de 2026): renovación visual completa **Crimson Shrine Danmaku (Alcance A)** con ilustración nocturna limpia (`assets/images/menu_shrine_bg.jpg`), marco dorado *kōshi*, *mahoujin* rotatorio, pétalos/*ofuda*/cursor Yin-Yang llameante, menú en español con `SALIR`, paleta laca/oro/carmesí en todas las pantallas/HUD/modales, visuales místicos en Flame (conservando `drawRawAtlas` a 60 FPS) y nombres místicos para los 6 actos, 6 jefes (`KAGURA-01`, `HOTARU-IX`, `SUISEI-3`, `BENI-V`, `TSUKUYOMI-0`, `HYPERGRID-Ω`) y 36 fases. `flutter analyze` (`No issues found!`), `24/24` pruebas aprobadas, APK *release* recompilado (`62 708 787` bytes / `59,8 MB`, SHA-256 `163C41425915F268F4D3623BFD938B0488302052CFE2398CEF5998F3F91E11CE`), instalado (`Success`), arranque en frío `1118 ms` y verificado activo (`PID 6989`, 0 errores Flutter/AndroidRuntime) en el Pixel 8.
- Mejora de mantenimiento `MNT-07` (15 de diciembre de 2026): renovación visual y mecánica del combate con **Fondo B** (`assets/images/stages/stage_1..6_bg.jpg`, `720×1280` con velo oscuro protector ~47 %/~58 %), 6 *sprites* de jefes en PNG transparente (`assets/images/sprites/boss_1..6.png`, extraídos por *chroma-key*) y *sprite* cel-shaded de la protagonista (`assets/images/sprites/player_miko.png`, renderizado en PNG `320×320` ante límite temporal de cuota del generador), *mahoujin* multicapa rotatorio, hadas/espíritus enemigos, atlas GPU `drawRawAtlas` ampliado a 8 columnas (ofudas dorados + cristales celestes), **HUD flotante minimalista en español** con barra única de puntas de diamante (`JEFE`, `PUNTAJE`, `VIDAS`, `BOMBAS`, `PODER`, `GRAZE`, `SPELL CARD`, `FOCUS`) y **sistema de Poder (`1.00 / 4.00`)** (`PowerItemPool` + `PowerItemRendererComponent`) con atracción magnética y escala de disparos (`3 → 5 → 7 → 9`). `flutter analyze` (`No issues found!`), `27/27` pruebas aprobadas, APK *release* recompilado (`64 282 966` bytes / `61,31 MB`, SHA-256 `F1E0D24F132180CC60DF6148CC3838EB14CDE30400FD793C2EFE90375BD6200E`), instalado (`Success`), arranque en frío `551 ms` y proceso activo (`PID 12525`, 0 errores Flutter/AndroidRuntime) en el Pixel 8.
- Mejora de mantenimiento `MNT-08` (15 de diciembre de 2026): eliminación de puntos ciegos en la franja inferior mediante decaimiento exponencial de `angularVel` en `curlingSpiral` (`BulletPool`), oscilación acotada y cobertura vertical 85 % en `crossGrid` + simetría impar en `aimedFan` (`PatternRunner`), ajuste ligero en Acto 2 Fase 5 (`Flama Errante III`) y Acto 4 Fase 2 (`Espejo Maldito «Reflejo Carmesí»`), y nueva prueba automática de cobertura inferior sobre las **36 fases × Fácil/Normal × 3 puntos (`216` verificaciones)** en `test/combat_engine_test.dart`. `flutter analyze` (`No issues found!`), `28/28` pruebas aprobadas, APK *release* recompilado (`64 282 966` bytes / `61,31 MB`, SHA-256 `CDA146B73E25CA5810A03AD26B4DDFA797F7750DA25DF2EBE94763C91E9FEF88`), instalado (`Success`), arranque en frío `976 ms` y proceso activo (`PID 17371`, 0 errores Flutter/AndroidRuntime) en el Pixel 8.
- Mejora de mantenimiento `MNT-09` (15 de diciembre de 2026): menú principal despejado (`MainMenuScreen` sin recuadro de dificultad) y nueva pantalla dedicada `DifficultySelectScreen` (Opción A: tarjetas grandes *FÁCIL / NORMAL / DIFÍCIL* con capacidad de balas y jefes derrotados) lanzando campaña desde el **Acto I** (Inicio 2). `flutter analyze` (`No issues found!`), `28/28` pruebas aprobadas (`test/storage_and_ui_test.dart` actualizado), APK *release* recompilado (`64 266 634` bytes / `61,29 MB`, SHA-256 `950A308F92F7200A396498F665E23533EC0AB4C9320EE39CD638736240CA4C1D`), instalado (`Success`), arranque en frío `616 ms` y proceso activo (`PID 20471`, 0 errores Flutter/AndroidRuntime) en el Pixel 8.

## Cierre de Etapa 6 y estado de Etapa 7

- [x] Etapa 6 (Despliegue v1.0) aprobada el 15 de diciembre de 2026.
- [x] Guía operativa de Etapa 7 (`etapa-7-mantenimiento.md`) redactada (mapa de archivos, protocolo de defectos/regresiones, reglas preventivas de `BUG-01`–`BUG-03`, seguridad y backlog futuro).
- [ ] Etapa 7 permanece abierta de forma continua para futuros ajustes de balance, parches o mejoras que solicite el usuario.

## Siguiente paso

**Hypergrid versión 1.0** completó su ciclo de desarrollo, pruebas y despliegue en tu Pixel 8 con las siete etapas documentadas. Cuando quieras ajustar dificultad/patrones, corregir algún detalle futuro o implementar alguna mejora del backlog en `etapa-7-mantenimiento.md`, solo indícamelo.

## Historial de avances

| Fecha | Cambio | Estado resultante |
|---|---|---|
| 14 de diciembre de 2026 | Limpieza anterior (Opción B), plantilla y aprobación de Etapas 1–4 (Flutter + Flame, 6 escenarios, 36 fases, audio y persistencia). | Etapas 1–4 cerradas. |
| 14 de diciembre de 2026 | Etapa 5: 21/21 pruebas, corrección de `BUG-01` (overflow), `BUG-02` (atlas GPU `drawRawAtlas`) y `BUG-03` (`AudioFocus` BGM/`SoundPool`), verificado en Pixel 8. | Etapa 5 verificada. |
| 15 de diciembre de 2026 | Aprobación de Etapa 5; compilación APK *release* (`47,03 MB`), instalación y arranque en frío (`553 ms`, 0 errores) en Pixel 8 y entrega de `etapa-6-despliegue.md`. | Etapa 6 entregada para revisión. |
| 15 de diciembre de 2026 | Usuario aprobó Etapa 6; se cerró Etapa 6 y se documentó la guía continua de Etapa 7 (`etapa-7-mantenimiento.md`). | Etapas 1–6 cerradas; Etapa 7 activa (continua). |
| 15 de diciembre de 2026 | Mantenimiento `MNT-01`: soundtrack BGM ampliado a composiciones polifónicas multi-sección (`33,1–40,98 s` por pista) y precarga asíncrona; 21/21 pruebas, APK *release* (`52,3 MB`) instalado y verificado sin errores en Pixel 8. | Etapa 7 continua actualizada en el dispositivo objetivo. |
| 15 de diciembre de 2026 | Mantenimiento `MNT-02`: 6 soundtracks independientes por jefe (`bgm_boss_1`..`6`) + tono de enlace y empalme continuo sin salto; 22/22 pruebas, APK *release* (`58,66 MB`) instalado y verificado sin errores en Pixel 8. | Etapa 7 continua actualizada en el dispositivo objetivo. |
| 15 de diciembre de 2026 | Mantenimiento `MNT-03`: botón pausa Opción A (`46×46` multitouch), menú con ajustes rápidos y cuenta regresiva `3·2·1`, y barra única de jefe Opción 2 con rellenado animado `0 % → 100 %`; 23/23 pruebas, APK *release* (`58,68 MB`) verificado en Pixel 8. | Etapa 7 continua actualizada en el dispositivo objetivo. |
| 15 de diciembre de 2026 | Mantenimiento `MNT-04`: reanudación inmediata sin cuenta regresiva y ajustes rápidos trasladados al submenú `AJUSTES` en pausa; 23/23 pruebas, APK *release* (`58,68 MB`) verificado sin errores en Pixel 8. | Etapa 7 continua actualizada en el dispositivo objetivo. |
| 15 de diciembre de 2026 | Mantenimiento `MNT-05`: sustitución de botones FOCUS/BOMB por gestos multitouch Opción 2 (2.º dedo mantenido = FOCUS, doble toque 2.º dedo = BOMBA); 24/24 pruebas, APK *release* (`58,68 MB`) verificado en Pixel 8. | Etapa 7 continua actualizada en el dispositivo objetivo. |
| 15 de diciembre de 2026 | Mantenimiento `MNT-06`: renovación visual completa *Crimson Shrine Danmaku* (Alcance A), fondo ilustrado limpio, menú español con `SALIR`, y 6 escenarios/jefes místicos; 24/24 pruebas, APK *release* (`59,8 MB`) verificado en Pixel 8. | Etapa 7 continua actualizada en el dispositivo objetivo. |
| 15 de diciembre de 2026 | Mantenimiento `MNT-07`: 6 fondos por acto con velo de legibilidad, 7 sprites (*miko* + 6 jefes), *mahoujin*, HUD flotante en español y sistema de Poder (`1.00 / 4.00`); 27/27 pruebas, APK *release* (`61,31 MB`) verificado en Pixel 8. | Etapa 7 continua actualizada en el dispositivo objetivo. |
| 15 de diciembre de 2026 | Mantenimiento `MNT-08`: corrección de puntos ciegos inferiores en `curlingSpiral`, `crossGrid` y abanicos dirigidos + auditoría automática de 36 fases; 28/28 pruebas, APK *release* (`61,31 MB`) verificado en Pixel 8. | Etapa 7 continua actualizada en el dispositivo objetivo. |
| 15 de diciembre de 2026 | Mantenimiento `MNT-09`: pantalla dedicada `ELIGE TU DIFICULTAD` tras `INICIAR` (Opción A + Inicio 2 desde Acto I) y menú principal limpio; 28/28 pruebas, APK *release* (`61,29 MB`) verificado en Pixel 8. | Etapa 7 continua actualizada en el dispositivo objetivo. |

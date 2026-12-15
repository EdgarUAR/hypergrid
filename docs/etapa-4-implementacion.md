# Etapa 4 — Implementación, versión 1.0

Fecha: 14 de diciembre de 2026.  
Estado: **entregada para revisión del usuario**; cierre de Etapa 4 y autorización para iniciar Etapa 5 (Pruebas) pendientes de aprobación explícita.

---

## 1. Resultado entregado

Se construyó la aplicación móvil **Hypergrid** en **Flutter `3.50.3` / Dart `3.14.3` + Flame `1.38.2`** orientada a **Android** en formato **vertical (*portrait*)**, cubriendo los hitos `H4` (*vertical slice*), `H5` (6 escenarios y 36 fases) y `H6` (pantallas, HUD multitouch, audio sintetizado y persistencia local).

### Componentes implementados

| Capa / Carpeta | Archivos principales | Responsabilidad |
|---|---|---|
| Arranque y tema (`lib/main.dart`, `lib/app/`) | `main.dart`, `hypergrid_app.dart`, `theme.dart` | Bloqueo `portraitUp` (`RNF-05`), inicialización de servicios y tema oscuro *Cyber-Danmaku*. |
| Dominio puro (`lib/domain/models/`) | `difficulty.dart`, `save_data.dart`, `stage_models.dart` | Dificultades **Fácil / Normal / Difícil** con capacidad de proyectiles escalada (`300 / 500 / 800`, ajuste `D-02`), persistencia JSON versionada y modelos declarativos de escenarios/jefes. |
| Motor de combate (`lib/domain/engine/`) | `arena_constants.dart`, `bullet_pool.dart`, `collision_system.dart`, `score_system.dart`, `pattern_runner.dart` | *Object pooling* pre-asignado sin instanciaciones por cuadro, colisiones círculo-círculo (`hitbox < nave < graze`), *graze* único, combo/bono de *Spell Card* y motor declarativo con 11 primitivas de emisión. |
| Contenido (`lib/domain/content/`) | `stage_1.dart` .. `stage_6.dart`, `stages_catalog.dart` | Los **6 escenarios** con oleadas previas y **6 jefes × 6 fases = 36 fases** (18 normales + 18 *Spell Cards* con nombres y temporizadores de 35–45 s). |
| Motor Flame (`lib/game/`) | `hypergrid_game.dart`, `hud_snapshot.dart`, `components/*` | Arena lógica fija `360 × 640` (`D-01`), fondo retícula neón, nave *Vector-01* con *hitbox* y anillo *graze*, gestor de oleadas, jefes geométricos con aura de *Spell Card*, renderizado en lote de balas sin *blur* costoso y pool de 150 partículas/ondas. |
| Pantallas y HUD (`lib/ui/`) | `main_menu_screen.dart`, `stage_select_screen.dart`, `high_scores_screen.dart`, `settings_screen.dart`, `game_screen.dart`, `game_hud_overlay.dart`, `game_result_overlays.dart` | Menú principal, selector de 6 escenarios y dificultad, puntajes máximos, ajustes, barra segmentada de 6 fases, multitouch por `pointerId` con botones **FOCUS** (*toggle*) y **BOMB**, pausa automática al pasar a segundo plano en Android (`RN-10`) y pantallas de cierre. |
| Servicios y audio (`lib/services/`, `tool/`, `assets/audio/`) | `storage_service.dart`, `audio_service.dart`, `tool/generate_audio.dart` | Guardado local en `shared_preferences` (`hypergrid_save_v1`) con recuperación ante JSON corrupto, y 12 archivos WAV *synthwave/chiptune* sintetizados localmente (~1,3 MB total) con *cooldown* por SFX. |

### Dependencias instaladas (`pubspec.yaml`)
- `flame: ^1.38.2`
- `audioplayers: ^6.8.1`
- `shared_preferences: ^2.5.6`
- `material_ui: ^1.1.0` (paquete estándar de UI en Flutter `3.50.3`)

---

## 2. Evidencia de verificación en construcción (14 de diciembre de 2026)

| Verificación ejecutada | Resultado real observado |
|---|---|
| `dart run tool/generate_audio.dart` | Generó 12 archivos WAV locales en `assets/audio/` (4 pistas BGM + 8 SFX; ~1,3 MB en total). |
| `flutter analyze` | `No issues found!` (0 errores, 0 advertencias, 0 avisos). |
| `flutter test -r expanded` | **13 pruebas aprobadas, 0 fallos** (`test/combat_engine_test.dart` y `test/storage_and_ui_test.dart`). |
| `flutter build apk --debug` | Compilación Android exitosa: `build\app\outputs\flutter-apk\app-debug.apk` (336,2 s en primera compilación, incluyendo preparación automática de Android SDK Platform 35 y CMake 3.22.1). |

### Cobertura verificada en las 13 pruebas automatizadas
- **`CP-01` / `CP-02`:** límites de arena (`RN-01`) y reducción de arrastre al 45 % en modo *focus* (`RN-05`).
- **`CP-03` / `CP-04`:** jerarquía `hitbox < visual < graze` (`RN-02`), *graze* único por proyectil (`RN-03`) y prioridad de impacto + invulnerabilidad (`RN-04`).
- **`CP-05`:** bono por captura limpia de *Spell Card* y anulación al usar bomba (`RN-06`).
- **`CP-06`:** integridad del catálogo completo (6 escenarios, 6 jefes × 6 fases = 36 fases, 18 *Spell Cards*, temporizadores 35–45 s) y emisión verificada en las 36 fases mediante `PatternRunner`.
- **`CP-07` / `D-02`:** escalado de capacidad del *pool* de proyectiles enemigos (`300 / 500 / 800`) y densidad progresiva (`Fácil < Normal < Difícil`).
- **`CP-09`:** guardado y recarga de progreso, desbloqueo `1 → 2`, preservación de récords ante puntajes menores (`RN-09`), persistencia de ajustes (`RF-20`) y recuperación segura ante JSON corrupto (`RNF-06`).
- **`CP-11` (nivel lógica):** reutilización de ranuras en `BulletPool` sin desbordar capacidad.
- **UI principal:** renderizado de `HYPERGRID`, cambio de dificultad reflejando capacidad `300 / 500 / 800` y navegación a *Seleccionar Escenario*.

---

## 3. Límites de esta entrega y pendientes para Etapa 5 (Pruebas)

Esta entrega acredita que el proyecto compila para Android, supera el análisis estático sin incidencias y pasa la suite inicial de 13 pruebas. **No constituye todavía verificación real en dispositivo físico**, que corresponde formalmente a la **Etapa 5 (Pruebas)** tras tu autorización:

- Ejecutar la app en tu **Pixel 8** y probar en vivo:
  - Controles táctiles, arrastre relativo y multitouch con **FOCUS** y **BOMB** (`CP-01`, `CP-02`, `CP-05`).
  - Perfilado real de **FPS y fluidez** con patrones densos en Fácil, Normal y Difícil (`CP-11`, `RNF-01`).
  - Pausa automática al enviar la app a segundo plano en Android (`CP-08`, `RN-10`).
  - Reproducción real de música y SFX sin saturación en Android (`CP-10`, `RNF-07`).
  - Legibilidad visual neón, bloqueo *portrait* y `SafeArea` (`CP-12`).
- Ampliar pruebas automatizadas de transición de fases/Game Over/victoria si se requiere antes del cierre de Etapa 5.
- Compilación de **APK *release*** e instalación definitiva en Etapa 6 (Despliegue).

---

## 4. Criterios de salida de Etapa 4 y revisión del usuario

- [x] Proyecto Flutter + Flame creado para Android con Git inicializado (`D-07`).
- [x] Dominio, *object pooling* escalado por dificultad (`D-02`), 6 escenarios con oleadas y 6 jefes × 6 fases implementados.
- [x] Pantallas Flutter, HUD segmentado, controles multitouch, audio local y persistencia JSON integrados.
- [x] `flutter analyze` limpio, 13 pruebas `flutter test` en verde y `flutter build apk --debug` exitoso.
- [ ] **Aprobación explícita de Etapa 4 y autorización para iniciar Etapa 5 (Pruebas en Android y ampliación de verificación).**

### Siguiente paso
Revisa esta entrega de Etapa 4. Si deseas realizar algún ajuste de construcción o ya quieres que instalemos y probemos en tu **Pixel 8** ejecutando el plan de pruebas de **Etapa 5**, confírmame explícitamente (por ejemplo: **«Apruebo etapa 4 y autorizo etapa 5: pruebas»**).

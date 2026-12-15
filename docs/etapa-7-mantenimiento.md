# Etapa 7 — Guía de mantenimiento continuo, versión 1.0

Fecha: 15 de diciembre de 2026.  
Estado: **Etapa activa (continua)**. Conforme a la metodología del proyecto, el mantenimiento no se cierra de forma definitiva: este documento sirve como guía operativa viva para balancear, corregir defectos y evolucionar **Hypergrid** tras la entrega de la versión 1.0 (`APK release` verificada en Pixel 8).

---

## 1. Alcance y naturaleza continua

Una vez cerradas y aprobadas las Etapas 1 a 6, la Etapa 7 cubre:
- **Mantenimiento correctivo:** atención de defectos detectados durante partidas prolongadas o en otros dispositivos Android.
- **Mantenimiento adaptativo y preventivo:** actualización controlada de Flutter, Flame, Gradle y plugins Android manteniendo las protecciones de rendimiento y audio probadas en v1.0.
- **Mantenimiento perfectivo (balance):** ajuste fino de densidad, velocidad de proyectiles, vida de jefes, duración de fases y recompensas sin alterar los contratos aprobados.
- **Evolución futura (fuera del alcance v1.0):** cualquier nueva funcionalidad (por ejemplo, modos extra o logros) debe evaluarse primero respecto al alcance antes de implementarse.

---

## 2. Mapa de ajuste de balance, contenido y arquitectura

Para realizar ajustes localizados sin introducir regresiones:

| Área a mantener | Archivos exactos | Qué se ajusta y precauciones |
|---|---|---|
| Dificultad y capacidad `D-02` | `lib/domain/models/difficulty.dart` | Escalas de densidad (`0.65× / 1.00× / 1.35×`), velocidad, cadencia, vida, multiplicador de puntaje y capacidad del *pool* enemigo (`300 / 500 / 800`). Mantener coherencia entre `densityScale` y `enemyBulletPoolCapacity`. |
| Constantes de combate y arena | `lib/domain/engine/arena_constants.dart` | Dimensiones lógicas `360 × 640`, radios (`hitbox 3.2 < visual 12.0 < graze 22.0`), factor *focus* (`0.45`), vidas/bombas iniciales (`3/3`) e invulnerabilidad (`2.0 s` / `1.5 s`). Conservar siempre `RN-02` (`hitbox < visual < graze`). |
| Escenarios, oleadas y 36 fases | `lib/domain/content/stage_1.dart` .. `stage_6.dart`, `lib/domain/content/stages_catalog.dart`, `lib/domain/engine/pattern_runner.dart` | Tiempos de oleada, HP/duración de fases, *Spell Cards* y primitivas declarativas (`EmitterSpec`). Mantener exactamente 6 fases por jefe en secuencia (`RN-07`). |
| Puntuación, *graze* y bonos | `lib/domain/engine/score_system.dart` | Puntos por *graze*, bajas, limpieza con bomba, decaimiento del combo (`4.0 s`) y bono de captura limpia de *Spell Card*. |
| Audio local y *cooldowns* | `tool/generate_audio.dart`, `lib/services/audio_service.dart` | Síntesis reproducible de los 12 WAV en `assets/audio/` y *cooldowns* SFX (`110 / 85 / 75 ms` para disparo/impacto/*graze*). **Regla preventiva (`BUG-03`):** conservar `AndroidAudioFocus.none` en los reproductores `SoundPool` de SFX, `AndroidAudioFocus.gain` exclusivo en BGM y el respaldo `onPlayerComplete`. |
| Renderizado GPU de proyectiles | `lib/game/components/bullet_renderer_component.dart` | Atlas offscreen (`448 × 128`) pre-horneado al cargar y dibujado en lote con `canvas.drawRawAtlas`. **Regla preventiva (`BUG-02`):** no dibujar `MaskFilter.blur` o `Path` dinámicos por cada bala dentro de `render()`. |
| Persistencia local JSON | `lib/domain/models/save_data.dart`, `lib/services/storage_service.dart` | Esquema `hypergrid_save_v1` (`schemaVersion = 1`). Al agregar campos nuevos en el futuro, mantener valores por defecto seguros si faltan claves en guardados previos (`RNF-06`). |

---

## 3. Protocolo de corrección de defectos y verificación obligatoria

Todo defecto detectado en uso real debe seguir este ciclo reproducible:

1. **Registrar:** documentar el hallazgo con identificador `BUG-XX` (síntoma, escenario/dificultad, dispositivo y pasos para reproducir).
2. **Asegurar regresión antes o junto al cambio:** agregar o ampliar una prueba en `test/` que cubra la condición fallida.
3. **Corregir de forma localizada:** mantener la separación por capas (`domain`, `game`, `ui`, `services`).
4. **Verificar en este orden exacto:**
   ```powershell
   flutter analyze
   flutter test -r expanded
   flutter build apk --release
   adb install -r build\app\outputs\flutter-apk\app-release.apk
   adb logcat -c
   adb shell am start -W -n com.hypergrid.hypergrid/.MainActivity
   adb logcat -d -s flutter:E AndroidRuntime:E
   ```
5. **Registrar en seguimiento:** anotar cambios, resultado real de pruebas y commit en `docs/avance.md`.

### Lecciones aprendidas en v1.0 (referencia de prevención)
- **`BUG-01` (Overflow modal):** toda fila etiqueta-valor en diálogos móviles debe usar `Expanded` y contenedor desplazable (`SingleChildScrollView`).
- **`BUG-02` (Lagueos en Difícil con 800 balas):** evitar llamadas vectoriales/trigonométricas por proyectil; mantener el atlas GPU `drawRawAtlas` + `BulletPool` pre-asignado.
- **`BUG-03` (Corte del soundtrack):** en Android (`audioplayers`), los efectos frecuentes deben usar `SoundPool` (`PlayerMode.lowLatency`) pre-cargado y `AndroidAudioFocus.none` para nunca robar foco al BGM.

---

## 4. Actualizaciones técnicas y seguridad

- **Dependencias (`pubspec.yaml`):** antes de actualizar `flame`, `audioplayers` o `shared_preferences` (o el SDK de Flutter/Gradle), ejecutar la suite completa (`21+` pruebas) y validar audio y 60 FPS en dispositivo físico.
- **Seguridad y firma Android:** nunca guardar archivos `.jks`, `keystore`, contraseñas ni `key.properties` con credenciales dentro del repositorio. La configuración actual en `android/app/build.gradle.kts` utiliza la firma local académica (`debug`); si en el futuro se publica en una tienda, configurar la firma desde variables/archivos locales excluidos explícitamente en `.gitignore`.

---

## 5. Mejoras futuras sugeridas (backlog posterior a v1.0)

Las siguientes ideas quedan como propuestas para futuras versiones (no forman parte de la v1.0 cerrada):

1. **Modo *Boss Rush*:** enfrentamiento directo consecutivo contra los 6 jefes sin oleadas previas.
2. **Práctica de *Spell Cards*:** selector individual de cualquiera de las 18 *Spell Cards* desbloqueadas para entrenar patrones.
3. **Ícono y pantalla *splash* personalizados:** reemplazar el ícono genérico de Flutter en `android/app/src/main/res/` con emblema *Cyber-Danmaku*.
4. **Audio diferenciado por sector:** pistas BGM propias para cada uno de los 6 sectores ampliando `tool/generate_audio.dart`.
5. **Logros locales y vibración opcional:** insignias *1CC* (completar campaña sin morir) o captura total de *Spell Cards*, más háptica sutil configurable en Ajustes.

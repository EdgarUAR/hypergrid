# Etapa 3 — Diseño (GDD ligero + Arquitectura técnica), versión 1.0

Fecha: 14 de diciembre de 2026.  
Estado: **aprobada (con ajuste en `D-02` según dificultad)**; Etapa 4 (Implementación) en curso.

---

## 1. Dirección visual y lenguaje *Cyber-Danmaku*

### Arena lógica fija
- El juego utiliza un espacio lógico vertical fijo de **`360 × 640` unidades** (proporción `9:16`), escalado mediante la cámara de Flame para adaptarse a cualquier densidad y proporción de pantalla Android (incluido el Pixel 8) sin alterar velocidades, radios de *hitbox* ni geometría de patrones (`D-01`).
- Los controles y elementos del HUD respetan `SafeArea` (muesca superior y barra inferior de gestos de Android).

### Jerarquía visual de alto contraste (`RNF-04`)
Para garantizar lectura instantánea de cientos de proyectiles en pantalla móvil:
1. **Fondo (contraste mínimo):** azul-negro profundo (`#060913`) con retícula animada *Hypergrid* al 10–15 % de opacidad en el color del escenario actual.
2. **Disparos del jugador (bajo protagonismo):** haces cian/blanco con opacidad `0.35–0.45` para nunca ocultar proyectiles enemigos.
3. **Proyectiles enemigos (máxima prioridad):** **núcleo blanco puro (`#FFFFFF`)** rodeado por borde/halo neón saturado según forma y color. Para mantener 60 FPS en Android, se evita `MaskFilter.blur` por bala y se usan capas geométricas simples o imágenes pre-horneadas en memoria al arrancar (`D-02`).
4. **Hitbox del jugador:** núcleo brillante rojo/blanco (`r = 3.2`) visible en tenue durante movimiento normal y resaltado con anillo giratorio de *graze* al activar **focus**.
5. **Auras de jefe y *Spell Cards*:** polígonos rotatorios luminosos detrás del jefe y destello de transición al iniciar cada *Spell Card*.

### Formas de proyectiles (`BulletShape`)
Seis geometrías ligeras: `orb` (círculo), `needle` (aguja orientada al vector velocidad), `diamond` (rombo), `ring` (aro hueco), `shard` (triángulo) y `beamPulse` (pulso alargado/láser segmentado).

---

## 2. Mecánicas y parámetros base (GDD ligero)

### Nave del jugador (*Vector-01*)
- **Posición inicial:** `(180, 520)`.
- **Jerarquía de radios (`RN-02`):** `hitboxRadius = 3.2`, `visualRadius = 12.0`, `grazeRadius = 22.0`.
- **Arrastre relativo (`RF-05`, `RN-01`):** el desplazamiento táctil se escala por la sensibilidad configurada (`0.60` a `1.80`, defecto `1.15`) y se recorta (*clamp*) dentro de `[14, 346] × [28, 616]`.
- **Modo *focus* (*toggle*, `RF-07`, `RN-05`):**
  - Reduce la velocidad de desplazamiento por arrastre al **45 %** (`0.45×`).
  - Cambia el disparo automático (cadencia base cada `0.09 s`) de **abanico de 3 haces** (cobertura amplia para oleadas) a **haz concentrado frontal** (mayor daño concentrado sobre un jefe).
  - Resalta la *hitbox* y dibuja el anillo de *graze*.
- **Vidas e invulnerabilidad (`RF-13`, `P-02`, `RN-04`):**
  - Inicio por intento: **3 vidas** y **3 bombas**.
  - Al recibir impacto en `hitboxRadius`: `-1` vida, onda de limpieza local (`r = 120`), invulnerabilidad de **2.0 s** con parpadeo visual, y recarga de bombas hasta un mínimo de `3` si estaban por debajo.
  - Al llegar a `0` vidas: *Game Over* con opción de reintentar escenario o salir al menú.
- **Bomba (*Spell Bomb — "Grid Purge"*, `RF-14`, `RN-06`):**
  - Requiere `bombas >= 1` y ninguna bomba activa.
  - Invulnerabilidad de **1.5 s**, onda expansiva neón que elimina todas las balas enemigas activas (otorgando `+250` puntos por bala limpiada), inflige daño de área a enemigos/jefe y anula el bono de captura limpia si había una *Spell Card* activa.
- **Graze, combo y puntaje (`RF-15`, `RN-03`):**
  - Cada proyectil enemigo guarda `grazed = false`. Al entrar en `grazeRadius` sin golpear `hitboxRadius`, se marca `grazed = true`, suma `+1` *graze*, incrementa el multiplicador de combo (de `1.0×` hasta `4.0×`, decae tras `4.0 s` sin *graze* ni bajas) y suma `+150 × multiplicador` puntos.
  - **Bono de captura de *Spell Card* (`P-03`, `P-04`):** superar una *Spell Card* antes de agotarse el temporizador sin perder vida ni usar bomba otorga un bono base escalado por escenario y dificultad.

### Escalado por dificultad (`RF-02`, `RN-08`)

| Parámetro | Fácil | Normal | Difícil |
|---|---|---|---|
| Densidad de proyectiles | `0.65×` | `1.00×` | `1.35×` |
| Velocidad de proyectiles | `0.80×` | `1.00×` | `1.20×` |
| Cadencia de emisores | `0.80×` | `1.00×` | `1.20×` |
| Vida de enemigos y jefes | `0.80×` | `1.00×` | `1.20×` |
| Multiplicador de puntuación | `0.75×` | `1.00×` | `1.50×` |

---

## 3. Diseño de los 6 escenarios, oleadas y 6 jefes × 6 fases (36 fases)

Cada escenario combina **oleadas previas (~35–50 s)** con un **jefe de 6 fases** alternando `Normal 1 → Spell Card 1 → Normal 2 → Spell Card 2 → Normal 3 → Spell Card Final` (`P-03`), con temporizadores de `35–45 s` por fase (`P-04`).

### Escenario 1 — Sector Cian: *Acceso Perimetral* (`#00F0FF`)
- **Oleadas:** drones en línea, escuadrones en V y torretas de abanico (~35 s).
- **Jefe 1 — AXIOM-01 (Centinela del Borde):** hexágono giratorio.
  1. *Normal 1 (35 s):* anillos concéntricos alternados + ráfagas apuntadas.
  2. *Spell Card 1 — «Malla Perimetral» (40 s):* doble espiral contrarrotante con anillos lentos.
  3. *Normal 2 (35 s):* abanicos de 5 agujas dirigidos mientras el jefe patrulla lateralmente.
  4. *Spell Card 2 — «Retícula Ortogonal» (40 s):* paredes de diamantes en ejes cruzados con huecos rítmicos.
  5. *Normal 3 (35 s):* ráfagas en flor sinusoidal + orbes rápidos.
  6. *Spell Card Final — «Protocolo de Contención» (45 s):* triple espiral acelerada + anillos expansivos de cierre.

### Escenario 2 — Sector Ámbar: *Línea de Pulso* (`#FFB000`)
- **Oleadas:** enjambres diagonales, emisores de anillo y drones sincronizados (~40 s).
- **Jefe 2 — VECTOR-IX (Tejedor Cinético):** octaedro con 2 satélites orbitales.
  1. *Normal 1 (35 s):* abanicos escalonados de agujas desde dos emisores laterales.
  2. *Spell Card 1 — «Órbita de Resonancia» (40 s):* satélites orbitales disparando espirales entrelazadas.
  3. *Normal 2 (35 s):* lluvia diagonal cruzada + ráfaga central dirigida.
  4. *Spell Card 2 — «Péndulo de Frecuencia» (40 s):* abanicos oscilantes en onda senoidal (cortina ondulante).
  5. *Normal 3 (35 s):* anillos de velocidad dual (rápidos y lentos superpuestos).
  6. *Spell Card Final — «Sobrecarga Vectorial» (45 s):* espirales contrarrotantes de satélites + agujas apuntadas precisas.

### Escenario 3 — Sector Esmeralda: *Nexo Fractal* (`#00FF88`)
- **Oleadas:** torretas fijas en retícula, drones espiral y cazadores de flanco (~45 s).
- **Jefe 3 — KRYPTOS-3 (Arquitecto Fractal):** triángulo fractal anidado.
  1. *Normal 1 (35 s):* ráfagas triangulares (3 vértices) con rotación progresiva.
  2. *Spell Card 1 — «Prisma en Cascada» (40 s):* proyectiles con estallido secundario (*splitBurst*) tras retardo breve.
  3. *Normal 2 (35 s):* cortinas verticales alternas con disparos apuntados.
  4. *Spell Card 2 — «Laberinto de Esmeralda» (40 s):* anillos poligonales (triángulos/cuadrados de balas en expansión).
  5. *Normal 3 (35 s):* doble hélice de diamantes + anillos lentos de presión.
  6. *Spell Card Final — «Teorema del Cristal» (45 s):* polígonos rotatorios concéntricos + pulsos de láser segmentados.

### Escenario 4 — Sector Magenta: *Cámara de Refracción* (`#FF2A85`)
- **Oleadas:** emisores de rebote, escuadrones en arco y torretas pesadas (~45 s).
- **Jefe 4 — PRISMA-V (Espejo de Fase):** estrella de 8 puntas con anillos luminosos.
  1. *Normal 1 (35 s):* proyectiles con rebote simple en bordes laterales de la arena.
  2. *Spell Card 1 — «Reflejo Carmesí» (40 s):* doble abanico simétrico con rebote formando celosía.
  3. *Normal 2 (35 s):* espirales rápidas + ráfagas dirigidas de precisión.
  4. *Spell Card 2 — «Caleidoscopio Neón» (40 s):* emisión de 8 brazos con inversión periódica de sentido de giro.
  5. *Normal 3 (35 s):* anillos fragmentados con aceleración progresiva.
  6. *Spell Card Final — «Fractura Espectral» (45 s):* malla de rebotes + flor giratoria de alta densidad con carriles para *focus*.

### Escenario 5 — Sector Violeta: *Horizonte de Eventos* (`#9D4EDD`)
- **Oleadas:** drones orbitales, anillos combinados y francotiradores de agujas (~45 s).
- **Jefe 5 — SINGULAR-0 (Guardián del Vacío):** doble anillo gravitacional con núcleo pulsante.
  1. *Normal 1 (35 s):* espirales curvas (aceleración angular suave) + ráfagas de agujas.
  2. *Spell Card 1 — «Atracción Orbital» (40 s):* proyectiles de trayectoria curva abriéndose en abanico.
  3. *Normal 2 (35 s):* ondas radiales densas con brechas móviles.
  4. *Spell Card 2 — «Eclipse de Datos» (40 s):* haces `beamPulse` rotatorios combinados con lluvia de orbes lentos.
  5. *Normal 3 (35 s):* ráfagas alternas de velocidad dual (pared rápida + malla lenta).
  6. *Spell Card Final — «Colapso del Horizonte» (45 s):* espiral curva cuádruple + anillos de expansión sincronizados.

### Escenario 6 — Núcleo Hypergrid: *Matriz Suprema* (`#FF3355` + destellos prismáticos)
- **Oleadas:** desafío integrador con tipos de enemigos de los sectores 1–5 (~50 s).
- **Jefe 6 (Final) — HYPERGRID-Ω (Núcleo Soberano):** mandala hipergeométrico multicapa.
  1. *Normal 1 (40 s):* combinación de abanicos apuntados + espirales alternas.
  2. *Spell Card 1 — «Sinfonía de la Retícula» (45 s):* cuadrícula rotatoria de diamantes y agujas con pasillos precisos.
  3. *Normal 2 (40 s):* polígonos expansivos + rebotes laterales controlados.
  4. *Spell Card 2 — «Tormenta de Cuatro Vectores» (45 s):* cuatro satélites en esquinas del jefe con espirales cruzadas.
  5. *Normal 3 (40 s):* oleadas de pulsos láser + anillos en aceleración escalonada.
  6. *Spell Card Final — «Apoteosis Hypergrid» (45 s):* patrón climático multicapa con espiral prismática reversible, anillos de presión e incremento de intensidad en el último 30 % de vida.

---

## 4. Motor modular de patrones y *Object Pooling* (`D-02`, `D-03`)

Para cumplir `RNF-01` (60 FPS con 300+ proyectiles), `RNF-02` (baja presión al GC) y `R-01` (36 fases mantenibles):

- **`BulletPool` pre-asignado por dificultad (`D-02`):**
  - La capacidad máxima de proyectiles enemigos en pantalla y del *pool* pre-asignado se ajusta según la dificultad seleccionada al iniciar cada partida: **Fácil = 300**, **Normal = 500**, **Difícil = 800** ranuras enemigas, además de **120 disparos del jugador** y **150 partículas**.
  - Cada ranura (`BulletSlot`) usa campos numéricos mutables (`x, y, vx, vy, accel, angularVel, radius, shape, colorArgb, bouncesLeft, splitTimer, grazed, active`), evitando instanciación de objetos por *frame*.
- **Renderizado en lote (`BulletRendererComponent`):**
  - En lugar de montar cientos de `PositionComponent` individuales en el árbol de Flame, un único componente actualiza y dibuja todas las balas activas del *pool* directamente sobre el `Canvas` (usando objetos `Paint` reutilizados).
- **Emisores declarativos (`EmitterSpec`):**
  - Primitivas soportadas: `ring`, `spiral`, `aimedFan`, `oscillatingFan`, `polygon`, `crossGrid`, `wallBounce`, `curlingSpiral`, `beamLine`, `satelliteSpiral`, `splitBurst`.
  - Cada `BossPhaseDef` declara sus metadatos (`name`, `isSpellCard`, `hp`, `durationSec`, `motion`) y de 1 a 3 `EmitterSpec` simultáneos.
  - `PatternRunner` es lógica pura en Dart: recibe `dt`, posición del jefe/jugador y `DifficultyProfile`, y emite balas en el `BulletPool`, lo que permite probar las 36 fases con `flutter test` sin interfaz gráfica.

---

## 5. Arquitectura por capas y estructura de carpetas (`RNF-08`)

```text
lib/
├── main.dart                    # Arranque, bloqueo portraitUp, inyección de servicios
├── app/
│   ├── hypergrid_app.dart       # MaterialApp, tema Cyber-Danmaku, rutas
│   └── theme.dart               # Paleta neón y estilos tipográficos
├── domain/                      # Lógica pura Dart (sin dependencia de widgets Flutter)
│   ├── models/                  # Difficulty, SettingsData, SaveData, StageDef, BossPhaseDef, EmitterSpec
│   ├── engine/                  # BulletPool, CollisionSystem, PatternRunner, ScoreSystem, CombatState
│   └── content/                 # stage_1.dart .. stage_6.dart y stages_catalog.dart
├── game/                        # Capa Flame (simulación visual y entrada táctil)
│   ├── hypergrid_game.dart      # FlameGame, cámara 360x640, ciclo de vida, ValueNotifiers de HUD
│   └── components/              # GridBackground, Player, EnemyManager, Boss, BulletRenderer, Particles, SpellAura
├── ui/                          # Pantallas y overlays Flutter
│   ├── screens/                 # MainMenuScreen, StageSelectScreen, HighScoresScreen, SettingsScreen, GameScreen
│   └── overlays/                # GameHudOverlay, PauseOverlay, StageClearOverlay, GameOverOverlay, VictoryOverlay
└── services/
    ├── storage_service.dart     # Persistencia local JSON versionada sobre shared_preferences
    └── audio_service.dart       # Música y SFX con cooldown y control de volumen
```

### Flujo de estado y rendimiento UI (`D-04`)
- La simulación a 60 FPS ocurre íntegramente en Flame (`HypergridGame.update(dt)`).
- El HUD en Flutter escucha un `ValueNotifier<HudSnapshot>` actualizado solo cuando cambian métricas visibles (puntaje, vida de jefe, temporizador, vidas, bombas, *graze*, estado *focus*) o con cadencia acotada, evitando reconstrucciones costosas de widgets cada cuadro.
- Al recibir eventos de ciclo de vida de Android (`WidgetsBindingObserver` → `paused`/`inactive`), `GameScreen` pausa inmediatamente el motor Flame y muestra `PauseOverlay` (`RN-10`).

---

## 6. Diseño de pantallas, HUD y ergonomía táctil Android

### Mapa de navegación
- `MainMenuScreen` → **Jugar (Campaña)**, **Seleccionar Escenario**, **Puntajes Máximos**, **Ajustes**.
- `StageSelectScreen` → selector de dificultad (**Fácil / Normal / Difícil**) + tarjetas de los 6 escenarios (indicando desbloqueo, nombre del jefe y mejor puntaje en la dificultad seleccionada).
- `GameScreen` → aloja `GameWidget<HypergridGame>` con overlays `GameHudOverlay`, `PauseOverlay`, `StageClearOverlay`, `GameOverOverlay` y `VictoryOverlay`.

### Distribución en pantalla vertical (`360 × 640` + `SafeArea`)

```text
┌────────────────────────────────────┐  <- SafeArea superior
│ [■■■■■■] AXIOM-01      40s  [ || ] │  <- Barra de 6 fases, reloj, Pausa
│ ♥♥♥  ✦✦✦     SCORE 00142500  x2.4  │  <- Vidas, Bombas, Puntaje y Combo
│    «Malla Perimetral»    GRZ 48    │  <- Banner Spell Card y Graze
├────────────────────────────────────┤
│                                    │
│          (JEFE + AURA)             │
│         *  o   *   o  *            │
│       Área libre de combate        │  <- Arrastre relativo en toda el área
│       y disparo automático         │     (el dedo no tapa la nave)
│              (▲)                   │
│                                    │
│ [ FOCUS ]                [ BOMB ]  │  <- Botones en esquinas inferiores
│ (Toggle)                  ( x3 )   │     con soporte multitouch
└────────────────────────────────────┘  <- SafeArea inferior
```

- **Multitouch (`RNF-03`, `D-04`):** el área de arrastre usa seguimiento por `pointerId` activo; los botones **FOCUS** y **BOMB** ocupan únicamente sus recuadros inferiores compactos con `HitTestBehavior.opaque`, permitiendo pulsar bomba o alternar *focus* con un segundo dedo sin interrumpir el movimiento de la nave.

---

## 7. Modelo de datos local y diseño de audio

### Persistencia local (`D-06`, `RF-19`, `RF-20`, `RNF-06`)
Clave única `hypergrid_save_v1` en `shared_preferences` almacenando un JSON versionado:

```json
{
  "schemaVersion": 1,
  "unlockedStageMax": 1,
  "defeatedBosses": {
    "easy": [],
    "normal": [],
    "hard": []
  },
  "highScores": {
    "stage_1_normal": 0
  },
  "settings": {
    "touchSensitivity": 1.15,
    "musicVolume": 0.70,
    "sfxVolume": 0.85
  }
}
```

- **Recuperación segura:** si la clave no existe, el JSON está dañado o faltan campos, `StorageService` devuelve un `SaveData.defaults()` válido sin lanzar excepciones fatales.
- **Validación de rangos:** sensibilidad acotada a `[0.60, 1.80]`, volúmenes a `[0.0, 1.0]`, `unlockedStageMax` a `[1, 6]`.

### Diseño de audio sintetizado local (`P-05`, `RF-18`, `RNF-07`)
- **Pistas musicales (bucles *synthwave/chiptune* livianos en `assets/audio/`):** `bgm_menu`, `bgm_stage`, `bgm_boss` y `bgm_final_boss`.
- **Efectos de sonido (SFX):** `sfx_shot`, `sfx_hit`, `sfx_graze`, `sfx_bomb`, `sfx_player_hit`, `sfx_spell`, `sfx_phase_clear` y `sfx_victory`.
- **Control de saturación:** `AudioService` aplica *cooldown* mínimo por efecto (`45 ms` para disparo, `35 ms` para *graze*, `40 ms` para impacto) para evitar cortes o saturación en Android.
- **Generación reproducible:** en Etapa 4 se generarán los archivos WAV/OGG locales mediante un pequeño generador reproducible (100 % libres de derechos, sin depender de descargas externas).

---

## 8. Decisiones técnicas de diseño propuestas (`D-01` a `D-07`)

| ID | Decisión técnica propuesta | Propósito |
|---|---|---|
| `D-01` | Arena lógica fija `360 × 640` en `CameraComponent.withFixedResolution` + bloqueo `portraitUp` + `SafeArea`. | Comportamiento idéntico de patrones y *hitbox* en cualquier teléfono Android. |
| `D-02` | *Object pooling* pre-asignado según la dificultad elegida (enemigos: Fácil `300`, Normal `500`, Difícil `800`; jugador `120`; partículas `150`) + renderizado en lote sin `MaskFilter.blur` por bala. | Ajustar densidad/capacidad de proyectiles a la dificultad elegida y sostener 60 FPS con baja presión al GC (`RNF-01`, `RNF-02`). |
| `D-03` | Motor declarativo de patrones (`EmitterSpec` + `BossPhaseDef`) en `lib/domain/` separado de Flutter/Flame. | Escalar limpiamente a 6 escenarios y 36 fases y validar lógica con `flutter test`. |
| `D-04` | HUD reactivo vía `ValueNotifier<HudSnapshot>` y seguimiento de `pointerId` para multitouch limpio con botones **FOCUS** y **BOMB**. | Evitar sobrecarga de reconstrucción en Flutter y garantizar ergonomía táctil (`RNF-03`). |
| `D-05` | Paquetes previstos para Etapa 4: `flame`, `flame_audio` (o `audioplayers` según compatibilidad verificada con Flutter `3.50.3`) y `shared_preferences`. | Cumplir stack acordado con dependencias mínimas y maduras. |
| `D-06` | Persistencia en JSON versionado (`hypergrid_save_v1`) con respaldo a valores por defecto ante corrupción. | Cumplir `RF-19`, `RF-20` y `RNF-06` de forma simple y verificable. |
| `D-07` | Inicializar repositorio Git local (`git init`) al comenzar Etapa 4 para versionar cada hito jugable (`H4`, `H5`, `H6`). | Control de versiones seguro y trazable durante la construcción. |

---

## 9. Criterios de salida de Etapa 3 y revisión del usuario

Para cerrar la Etapa 3 se preparó:
- [x] Dirección visual *Cyber-Danmaku*, arena lógica `360 × 640` y jerarquía de contraste documentadas.
- [x] Parámetros base de mecánicas (radios, *focus*, bombas, *graze*/combo y escalado en 3 dificultades) definidos.
- [x] Fichas completas de los **6 escenarios** (oleadas) y **6 jefes × 6 fases = 36 fases** con nombres de *Spell Cards*.
- [x] Arquitectura por capas Flutter + Flame, motor modular de patrones, *object pooling*, HUD/multitouch, persistencia JSON y diseño de audio definidos.
- [x] Decisiones técnicas `D-01` a `D-07` presentadas explícitamente para confirmación.
- [ ] **Aprobación explícita de Etapa 3 (`D-01` a `D-07`) y autorización para iniciar Etapa 4 (Implementación por hitos jugables).**

### Siguiente paso
Revisa este diseño. Si deseas ajustar algún jefe, mecánica o decisión técnica (`D-01` a `D-07`), indícamelo. Cuando estés listo para comenzar a construir el proyecto Flutter + Flame, confírmame explícitamente (por ejemplo: **«Apruebo diseño versión 1.0 y autorizo etapa 4: implementación»**).

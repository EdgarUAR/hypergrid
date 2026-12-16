# Hypergrid

Videojuego móvil 2D del género *bullet hell* (*danmaku* estilo Touhou) desarrollado con **Flutter, Dart y Flame** para **Android**, como proyecto de la materia *Programación de Ambientes Móviles*.

## Características principales (versión 1.0 + mantenimiento)

- **Estética *Crimson Shrine Danmaku*:** santuario nocturno carmesí, laca oscura y oro antiguo de inspiración Touhou; menú principal ilustrado con capas animadas en Flutter (*mahoujin*, cursor Yin-Yang llameante, pétalos y *ofuda*) en español (`INICIAR`, `ARCADE`, `ESCENARIOS`, `PUNTAJES`, `AJUSTES`, `SALIR`), **6 fondos ilustrados distintos** por acto con velo oscuro de contraste (~47 % / ~58 %) para legibilidad total, **sprites ilustrados** para la protagonista (*miko*), los **7 tipos de enemigos comunes** (`enemy_*.png`) y los **6 jefes**, más secuencia animada de ***Spell Card* (*Cut-in* + *Mahoujin* expansivo)** y HUD flotante minimalista en español sobre pantalla vertical (`360 × 640` lógico).
- **6 escenarios con oleadas extendidas (`65–80 s` + mini-jefe intermedio) y 6 jefes × 6 fases (36 fases / 18 *Spell Cards*):**
  1. Acto I · Torii (*Santuario del Umbral*) — **KAGURA-01** (*Guardiana del Torii*)
  2. Acto II · Linterna (*Sendero de Linternas*) — **HOTARU-IX** (*Tejedora de Llamas*)
  3. Acto III · Bambú (*Bosque de Bambú Espectral*) — **SUISEI-3** (*Oráculo de Jade*)
  4. Acto IV · Espejo (*Pabellón del Espejo*) — **BENI-V** (*Dama del Reflejo*)
  5. Acto V · Eclipse (*Escalera del Eclipse*) — **TSUKUYOMI-0** (*Centinela del Vacío*)
  6. Acto VI · Luna Roja (*Altar de la Luna Carmesí*) — **HYPERGRID-Ω** (*Soberana de la Retícula*)
- **6 personajes jugables (selector tras elegir dificultad o escenario):** **Rei** (*Ofudas + Cristales guiados* / *Sello Fantasma*), **Kuroha** (*Estrellas + Láser Estelar* / *Chispa Maestra*), **Sakuya-Hime** (*Dagas Lunares en abanico* / *Reloj Lunar*), **Homura** (*Esferas Ígneas explosivas* / *Pilar del Fénix*), **Suiren** (*Hojas de Jade danzantes* / *Tormenta de Bambú*) y **Yomi** (*Rayos Gemelos perforantes* / *Eclipse Total*), cada uno con su sprite PNG transparente, patrón de disparo único y efecto visual/mecánico de bomba propio.
- **Mecánicas estilo Touhou:** *hitbox* pequeña visible, modo **focus** por gesto multitouch, barra única de fase con rellenado animado al cambiar de fase, vidas, bombas exclusivas por personaje, **Poder (`1.00 / 4.00`)** con ítems coleccionables que escalan los disparos, *graze*, combo/puntuación y 4 dificultades (**Fácil / Normal / Difícil / Lunático**) que escalan densidad, velocidad, balas de venganza en oleadas (*Lunático*) y capacidad del *pool* de proyectiles (`300 / 500 / 800 / 1100`).
- **Controles Android y acabado móvil:** arrastre relativo y disparo automático con 1 dedo, mantener un **2.º dedo** para modo **FOCUS**, **doble toque rápido con el 2.º dedo** para activar **BOMBA** (pantalla inferior libre de botones), guía rápida **`CÓMO JUGAR`** en el selector de dificultad y en `AJUSTES`, botón de **PAUSA** en esquina superior derecha, vibración háptica y *screen shake* breves (desactivables en `AJUSTES`), monitor opcional de **FPS + balas**, e ícono y *splash screen* propios de Android (*Yin-Yang* dorado sobre laca oscura).
- **Modos de juego (`Campaña`, `Práctica de Spell Cards` y `Arcade 1CC`):** en Campaña avanzas por escenario desbloqueado con **diálogos previos a cada jefe** (`6 personajes × 6 jefes`, 3 líneas con botón `SALTAR` y opción para desactivarlos en `AJUSTES`); en `ESCENARIOS` (`ACTOS | SPELL CARDS`) puedes practicar directamente cualquiera de las **18 *Spell Cards*** de los actos ya desbloqueados (`1 vida`, `0 bombas`, `Poder 3.00`); y en **Modo Arcade** (sin diálogos) recorres los 6 actos de corrido (`I → VI`) con las 4 dificultades seleccionables, conservando vidas, bombas, Poder y puntaje acumulado, ganando vidas extra (`1UP`, máx. 5) por metas de puntaje (`150,000 / 400,000 / 800,000`) o acto limpio, **sin créditos** (*hardcore* 1CC) y con **Top 5 local** por dificultad y personaje en `PUNTAJES`.
- **Audio y persistencia local (*offline*):** 13 pistas musicales estilo **Touhou / ZUN** (menú, 6 soundtracks temáticos por escenario y 1 tema independiente por jefe en menor armónica/melódica con trompeta *ZUNpet*, piano barroco en semicorcheas, bajo eléctrico en octavas y bucle continuo sin salto) y **10 SFX en 44.1 kHz** sintetizados localmente en `assets/audio/` (incluyendo «pichuun», `sfx_powerup.wav` y `sfx_enemy_death.wav`), más guardado JSON versionado (`hypergrid_save_v1`) de récords (Campaña y Top 5 Arcade), progreso y ajustes.

## Estructura del proyecto

- `lib/app/`: arranque, tema *Crimson Shrine* y aplicación raíz.
- `lib/domain/`: lógica pura Dart (modelos, `BulletPool`, colisiones, puntuación, `PatternRunner` y catálogo de 6 escenarios místicos).
- `lib/game/`: motor Flame (`HypergridGame`), renderizado en lote de balas (`drawRawAtlas`), partículas, fondo del santuario nocturno, espíritu jugador, oleadas y jefes con *mahoujin*.
- `lib/ui/`: biblioteca compartida *Crimson Shrine UI* (`widgets/shrine_chrome.dart` con marco *kōshi*, *mahoujin*, pétalos animados, medallones y paneles laca/oro), menú principal ilustrado (`INICIAR`, `ARCADE`, `ESCENARIOS`, `PUNTAJES`, `AJUSTES`, `SALIR`), pantallas renovadas de selección de dificultad, **6 personajes**, **ESCENARIOS** (`ACTOS | SPELL CARDS` con vistas previas de cada santuario), **PUNTAJES** (`CAMPAÑA | ARCADE`), **AJUSTES**, guía **CÓMO JUGAR**, pantalla de juego, HUD y overlays (`BossDialogueOverlay` y `GameModalOverlay`).
- `assets/images/`: ilustración limpia del menú (`menu_shrine_bg.jpg`), 6 fondos de acto (`stages/stage_1..6_bg.jpg`) y 19 sprites PNG transparentes (`sprites/player_*.png`, `sprites/boss_1..6.png`, `sprites/enemy_*.png`).
- `lib/services/`: persistencia local (`StorageService`) y audio con limitación de frecuencia (`AudioService`).
- `tool/generate_audio.dart` y `tool/audio/`: generador DSP reproducible de los 10 SFX (44.1 kHz), 13 BGM (22.05 kHz) y 14 archivos MIDI en `tools/audio/midi/` (incluyendo `boss_theme_base.mid` a 172 BPM y carpeta `tools/audio/soundfonts/` para uso opcional con `FluidSynth`).
- `docs/`: documentación de las etapas del proyecto y bitácora en `docs/avance.md`.

## Comandos principales

```powershell
# Analizar código estático
flutter analyze

# Ejecutar suite de pruebas unitarias y de widgets
flutter test

# Regenerar los archivos de audio locales (opcional)
dart run tool/generate_audio.dart

# Compilar APK debug para Android
flutter build apk --debug

# Compilar APK release para Android
flutter build apk --release

# Ejecutar en dispositivo Android conectado
flutter run
```

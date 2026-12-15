# Hypergrid

Videojuego móvil 2D del género *bullet hell* (*danmaku* estilo Touhou) desarrollado con **Flutter, Dart y Flame** para **Android**, como proyecto de la materia *Programación de Ambientes Móviles*.

## Características principales (versión 1.0)

- **Estética *Cyber-Danmaku*:** neón geométrico de alto contraste sobre fondo oscuro con retícula animada y proyectiles con núcleo blanco de alta legibilidad en pantalla vertical (`360 × 640` lógico).
- **6 escenarios y 6 jefes × 6 fases (36 fases / 18 *Spell Cards*):**
  1. Sector 01 · Cian (*Acceso Perimetral*) — **AXIOM-01**
  2. Sector 02 · Ámbar (*Línea de Pulso*) — **VECTOR-IX**
  3. Sector 03 · Esmeralda (*Nexo Fractal*) — **KRYPTOS-3**
  4. Sector 04 · Magenta (*Cámara de Refracción*) — **PRISMA-V**
  5. Sector 05 · Violeta (*Horizonte de Eventos*) — **SINGULAR-0**
  6. Sector 06 · Núcleo (*Matriz Suprema*) — **HYPERGRID-Ω**
- **Mecánicas estilo Touhou:** *hitbox* pequeña visible, modo **focus** (*toggle*), barras segmentadas por fase, vidas, bombas (*Grid Purge*), *graze*, combo/puntuación y 3 dificultades (**Fácil / Normal / Difícil**) que escalan densidad, velocidad y capacidad del *pool* de proyectiles (`300 / 500 / 800`).
- **Controles Android (gestos multitouch):** arrastre relativo y disparo automático con 1 dedo, mantener un **2.º dedo** para modo **FOCUS**, **doble toque rápido con el 2.º dedo** para activar **BOMBA** (pantalla inferior libre de botones), botón de **PAUSA** en esquina superior derecha y pausa automática al pasar a segundo plano.
- **Audio y persistencia local (*offline*):** 8 pistas musicales (menú, escenario y 1 tema independiente por cada uno de los 6 jefes con bucle continuo sin salto) y 8 SFX sintetizados localmente en `assets/audio/`, más guardado JSON versionado (`hypergrid_save_v1`) de récords, progreso y ajustes.

## Estructura del proyecto

- `lib/app/`: arranque, tema neón y aplicación raíz.
- `lib/domain/`: lógica pura Dart (modelos, `BulletPool`, colisiones, puntuación, `PatternRunner` y catálogo de 6 escenarios).
- `lib/game/`: motor Flame (`HypergridGame`), renderizado en lote de balas, partículas, fondo retícula, nave, oleadas y jefes.
- `lib/ui/`: menú principal, selector de escenario/dificultad, puntajes máximos, ajustes, pantalla de juego, HUD y overlays.
- `lib/services/`: persistencia local (`StorageService`) y audio con limitación de frecuencia (`AudioService`).
- `tool/generate_audio.dart`: generador reproducible de los archivos WAV locales en `assets/audio/`.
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

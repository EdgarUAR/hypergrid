# Etapa 1 — Planificación, versión 1.0

Fecha: 14 de diciembre de 2026.  
Estado: **entregada para revisión del usuario**; cierre y paso a Etapa 2 pendientes de aprobación explícita. No se ha creado proyecto Flutter ni código del juego.

---

## 1. Acta del proyecto

### Propósito y contexto
Desarrollar **Hypergrid**, un videojuego móvil 2D del género *bullet hell* (*danmaku* estilo Touhou), construido exclusivamente con **Flutter, Dart y el motor 2D Flame** para **Android**, como proyecto de la materia *Programación de Ambientes Móviles*. Además del producto jugable, la documentación de etapas servirá como evidencia clara del proceso de ingeniería guiado con agentes.

### Objetivo general
Construir e instalar en el dispositivo Android del desarrollador un juego *bullet hell* vertical, fluido y completo (6 escenarios con oleadas y 6 jefes de 6 fases cada uno), con controles táctiles ergonómicos, estética neón geométrica de alto contraste, audio y persistencia local.

### Objetivos verificables
1. Ofrecer jugabilidad estable con objetivo de **60 FPS** en el teléfono Android objetivo incluso en patrones densos de proyectiles.
2. Implementar los **6 escenarios** con oleadas de enemigos menores previas a cada jefe y **6 jefes con 6 fases cada uno** (36 fases de jefe en total, incluyendo *Spell Cards*).
3. Integrar todas las mecánicas estilo Touhou acordadas: *hitbox* pequeña visible, modo *focus* (*toggle*), barra de vida por fase, vidas, bombas, *graze*, puntuación/combo y 3 dificultades (Fácil, Normal, Difícil).
4. Proporcionar control táctil cómodo en orientación vertical: arrastre relativo con disparo automático al tocar y botones dedicados para *focus* y bomba.
5. Incluir efectos de sonido (SFX), música y guardado local persistente de puntajes máximos, progreso y ajustes sin conexión a internet.
6. Generar un APK *release* e instalarlo y verificarlo en el teléfono Android objetivo.

### Interesados
- **Estudiante / propietario del proyecto:** define preferencias de diseño, valida cada etapa y realiza las pruebas reales de jugabilidad en su dispositivo Android.
- **Docente de *Programación de Ambientes Móviles*:** evalúa la aplicación en Flutter/Dart y la evidencia del proceso de instrucciones y decisiones con agentes.

---

## 2. Alcance y exclusiones (versión 1)

### Incluido en versión 1
- **Identidad y estilo visual:** **Hypergrid**, estética **neón geométrica de alto contraste (*Cyber-Danmaku*)** sobre fondo oscuro con retícula animada, balas luminosas con núcleo blanco y borde de color por tipo, *hitbox* visible y auras geométricas en *Spell Cards*.
- **Plataforma y operación:** Android en formato **vertical (*portrait*)**, 100 % local (*offline*).
- **Estructura de campaña/escenarios:** 6 escenarios (*stages*), cada uno con oleadas de enemigos menores seguidas por un jefe de 6 fases (patrones normales + *Spell Cards*).
- **Mecánicas de combate:**
  - *Hitbox* pequeña visible y modo **focus** activable/desactivable por toque (*toggle*) para movimiento lento de precisión y disparo concentrado.
  - Barras de vida por fase / *Spell Card* con transición clara entre fases.
  - Sistema de **vidas** y **bombas** (*spell bomb* que limpia proyectiles en pantalla, daña enemigos/jefes y otorga invulnerabilidad breve).
  - Sistema de **graze** (bonificación por esquivar balas muy cerca de la *hitbox*) y puntuación con combo/multiplicador.
  - Selector de **dificultad** (Fácil, Normal, Difícil) que escala densidad, velocidad o cadencia de proyectiles.
- **Controles táctiles en Android:** arrastre relativo del dedo en el área de juego, disparo automático mientras se mantiene el toque, botón dedicado para alternar modo **focus**, botón dedicado para **bomba** y acceso a pausa.
- **Audio:** efectos de sonido (disparo, impacto, *graze*, bomba, cambio de fase, derrota) y música de fondo.
- **Persistencia local:** puntajes máximos por escenario/jefe y dificultad, progreso (jefes/escenarios derrotados) y ajustes (sensibilidad táctil y volumen de SFX/música).
- **Tecnología base:** Flutter + Dart + motor 2D **Flame** (`GameWidget`).

### Excluido de versión 1
- Multijugador en línea, marcadores globales en la nube o cuentas de usuario en servidor.
- Compras dentro de la app, anuncios o analíticas externas.
- Editor de niveles o creador de patrones dentro del juego.
- Empaquetado oficial para iOS o escritorio Windows (aunque Flutter sea multiplataforma, v1 se valida y despliega en Android).
- Arte ilustrado complejo o *spritesheets* extensos dibujados a mano (se prioriza renderizado vectorial/Canvas de Flame).

### Criterios de éxito y condiciones de fallo
- **Éxito:** juego instalable en el teléfono Android objetivo, jugable de principio a fin en sus 6 escenarios/jefes con controles precisos, audio funcional, persistencia confirmada tras cerrar la app y rendimiento fluido cercano a 60 FPS.
- **Fallo:** caídas severas de rendimiento en patrones densos que impidan esquivar, proyectiles o *hitbox* difíciles de distinguir en móvil, interferencia entre arrastre y botones, pérdida de puntajes/progreso al reiniciar la app, o recorte no autorizado del alcance acordado.

---

## 3. Factibilidad preliminar

### Factibilidad técnica (verificación de solo lectura — 14 de diciembre de 2026)
Se realizó una comprobación local sin instalar paquetes ni modificar archivos del entorno (`flutter doctor -v`):

| Elemento | Estado verificado | Detalle observado |
|---|---|---|
| Sistema operativo | Disponible | Windows 11 (24H2) |
| Flutter SDK | Disponible | Flutter `3.50.3` (canal `stable`, `C:\flutter`) |
| Dart SDK | Disponible | Dart `3.14.3` (DevTools `2.61.0`) |
| Toolchain Android | Disponible | Android SDK `36.0.0`, plataforma `android-37.0`, Android Studio con OpenJDK `25.0.4.1` y licencias aceptadas |
| Dispositivo físico Android | Conectado | Pixel 8 (`android-arm64`, Android 17 / API 37) reconocido por Flutter |
| Visual Studio (Windows desktop) | No instalado | No bloquea el proyecto (objetivo exclusivo: Android) |
| `git` | Disponible (instalado) | Git `2.56.1.windows.2` verificado en `C:\Program Files\Git\cmd\git.exe` (configuración global lista; esta sesión aún no heredó el `PATH` actualizado, se refrescará al reiniciar el entorno) |

**Conclusión técnica:** la base local para compilar, depurar y perfilar en un dispositivo físico Android está lista. Las versiones exactas de paquetes (`flame`, paquete de audio y persistencia local) se seleccionarán en la Etapa 3 y se fijarán al iniciar la Etapa 4.

### Factibilidad operativa
Alta. El juego funciona 100 % de manera local en el teléfono Android sin depender de servidores externos, bases de datos remotas ni publicación en Play Store (instalación directa de APK en el dispositivo).

### Factibilidad económica
Alta. El costo directo de licencias y herramientas es de \$0 (Flutter, Dart, Flame y Android SDK son gratuitos). El arte neón geométrico se genera en código/Canvas sin compra de *assets*; el audio se resolverá con recursos libres de derechos (CC0/verificados) o audio sintetizado localmente.

---

## 4. Registro de riesgos y mitigación

| ID | Riesgo | Impacto | Probabilidad | Mitigación prevista |
|---|---|---|---|---|
| `R-01` | **Escala de contenido (6 escenarios + 36 fases de jefe):** programar cada fase por separado puede volver lento y frágil el desarrollo. | Alto | Alta | Diseñar en Etapa 3 un **motor modular de patrones/emisores parametrizable por datos** (anillos, espirales, abanicos, apuntados, paredes, láseres y modificadores por dificultad) que permita componer 36 fases variadas con código limpio y reutilizable. |
| `R-02` | **Rendimiento en Android (< 60 FPS con cientos de balas):** creación constante de objetos o filtros *blur* pesados provocan *jank* y pausas del recolector de basura. | Alto | Media | Implementar *object pooling* para proyectiles y partículas, colisiones matemáticas círculo-círculo, evitar `MaskFilter.blur` por cada bala individual (usar capas simples o *sprites* pre-renderizados en memoria) y perfilar en el Pixel 8 desde el primer hito jugable. |
| `R-03` | **Ergonomía táctil (arrastre + botones):** conflicto de gestos al pulsar bomba o *focus* mientras se arrastra la nave, o que el dedo tape la *hitbox*. | Alto | Media | Usar arrastre relativo (sin obligar a poner el dedo sobre la nave), botón de *focus* tipo interruptor (*toggle*), multitouch limpio para activar bomba sin cortar el arrastre y ajuste de sensibilidad en configuración. |
| `R-04` | **Latencia o saturación de audio en Android:** disparos automáticos y *graze* rápido pueden saturar canales de audio. | Medio | Media | Usar *cooldowns* breves (limitación de frecuencia por SFX), *pooling* de sonidos cortos y validar reproducción real en el Pixel 8. |
| `R-05` | **Disponibilidad y licencia de música/SFX:** usar pistas sin licencia clara o demasiado pesadas para el APK. | Medio | Baja | Definir en Etapa 3 el origen del audio (síntesis procedural a WAV/OGG locales o banco libre CC0 documentado) antes de iniciar Etapa 4. |
| `R-06` | **Falta de control de versiones Git:** mitigado tras instalación local. | Bajo | Mitigado | Git `2.56.1.windows.2` instalado con configuración global lista; solo resta inicializar el repositorio cuando se decida o al iniciar Etapa 4 (y refrescar el `PATH` de la sesión). |

---

## 5. Recursos, restricciones y supuestos abiertos

### Recursos previstos
- Equipo de desarrollo Windows 11 con Flutter `3.50.3`, Dart `3.14.3` y Android Studio/SDK ya instalados.
- Dispositivo físico Android (**Pixel 8**, `android-arm64`) para pruebas reales de controles, audio y rendimiento.
- Paquetes del ecosistema Flutter/Dart por confirmar en Etapa 3 (motor `flame`, librería de audio y almacenamiento local).

### Restricciones confirmadas
- Uso obligatorio de **Flutter y Dart**.
- Sin creación de proyecto Flutter, instalación de paquetes ni código antes de aprobar las Etapas 1, 2 y 3.
- Orientación vertical (*portrait*) y operación local (*offline*).

### Datos y decisiones abiertas (no asumidos como cerrados)
- **Fecha límite escolar:** no indicada todavía; por ello el cronograma se expresa por hitos ordenados sin fechas inventadas.
- **Versión mínima de Android (`minSdk`):** el dispositivo verificado usa Android 17 (API 37); en Etapa 2/3 se propondrá un `minSdk` estándar compatible (por ejemplo, el valor por defecto de Flutter/Android moderno) si el juego también se probará en otros teléfonos.
- **Progresión y reintentos:** queda por precisar en Etapa 2 si los 6 escenarios se juegan en modo campaña continua + selección de escenario desbloqueado, cuántas vidas/bombas iniciales habrá y si existirán continuaciones (*continues*).
- **Origen de música y SFX:** queda por definir en Etapa 2/3 (audio sintetizado/generado localmente vs. pistas libres CC0).

---

## 6. Plan por hitos

| Hito | Etapa asociada | Entregable principal | Criterio de verificación |
|---|---|---|---|
| `H1` | Etapa 1 — Planificación | `docs/etapa-1-planificacion.md` | Revisión y aprobación explícita del usuario. |
| `H2` | Etapa 2 — Análisis de requisitos | `docs/etapa-2-analisis-requisitos.md` (`RF`, `RNF`, `RN`, flujos y reglas de combate) | Requisitos completos, consistentes y aprobados por el usuario. |
| `H3` | Etapa 3 — Diseño (GDD ligero + arquitectura) | `docs/etapa-3-diseno.md` (diseño de los 6 escenarios/jefes y patrones, HUD/pantallas, arquitectura Flutter+Flame y persistencia) | Arquitectura y diseño de patrones revisados y aprobados antes de codificar. |
| `H4` | Etapa 4A — *Vertical Slice* jugable | Proyecto Flutter+Flame, arena neón, jugador, arrastre relativo, *focus* toggle, *pool* de balas, colisiones/*graze*, bomba y 1 jefe piloto | Compila y corre fluido en Pixel 8; `flutter analyze` y pruebas base en verde. |
| `H5` | Etapa 4B — Contenido completo | Oleadas de enemigos + **6 escenarios y 6 jefes × 6 fases** con escalado en 3 dificultades | Los 6 escenarios y 36 fases son jugables de inicio a fin sin bloqueos. |
| `H6` | Etapa 4C — Pulido e integración | Menús, selector de escenario/dificultad, HUD completo, SFX, música y persistencia local | Progreso, puntajes y ajustes persisten al reiniciar la app; audio estable. |
| `H7` | Etapa 5 — Pruebas | Suite de pruebas unitarias (`flutter test`) + reporte de pruebas de jugabilidad, controles y FPS en Android | Evidencia real de pruebas unitarias, casos `CP` y perfilado en dispositivo físico. |
| `H8` | Etapa 6 — Despliegue | APK *release* compilado e instalado en el teléfono Android objetivo | Instalación limpia y recorrido verificado en versión *release*. |
| `H9` | Etapa 7 — Mantenimiento | Guía de balanceo, ajuste de patrones y registro de mejoras futuras | Documento de mantenimiento disponible (etapa continua). |

---

## 7. Criterios de salida de Etapa 1 y revisión del usuario

Para cerrar la Etapa 1 se verificó:
- [x] Propósito, objetivos verificables e interesados documentados.
- [x] Alcance de versión 1, exclusiones y criterios de éxito/fallo definidos conforme a las decisiones del usuario.
- [x] Factibilidad técnica comprobada con evidencia real del entorno local (sin modificar instalaciones ni crear proyecto).
- [x] Riesgos principales identificados (escala de 36 fases, rendimiento a 60 FPS en Android, ergonomía táctil, audio y Git) con medidas de mitigación.
- [x] Plan por hitos estructurado sin inventar fechas ni costos.
- [ ] **Aprobación explícita del usuario para cerrar Etapa 1 y autorizar Etapa 2.**

### Siguiente paso
Revisa este documento de planificación. Si deseas ajustar alcance, riesgos o algún hito, indícamelo y lo actualizamos. Si estás de acuerdo, puedes aprobar explícitamente para avanzar a la siguiente etapa (por ejemplo: **«Apruebo planificación versión 1.0 y autorizo etapa 2: análisis de requisitos»**).

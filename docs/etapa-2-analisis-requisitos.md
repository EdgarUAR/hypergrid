# Etapa 2 — Análisis de requisitos, versión 1.0

Fecha: 14 de diciembre de 2026.  
Estado: **entregada para revisión del usuario**; cierre de Etapa 2, confirmación de propuestas `P-01` a `P-06` y paso a Etapa 3 pendientes de aprobación explícita. No se ha creado proyecto Flutter ni código del juego.

---

## 1. Propósito, alcance y actor

Este documento formaliza qué debe hacer **Hypergrid** (requisitos funcionales `RF`), bajo qué estándares de calidad y rendimiento móvil (requisitos no funcionales `RNF`), qué reglas de combate rigen las partidas (`RN`), los flujos principales de uso (`CU`) y los escenarios de verificación previstos (`CP`).

- **Actor único:** Jugador local en dispositivo Android (operación 100 % *offline*, sin cuentas de servidor ni multijugador).
- **Base aprobada:** Decisiones `R1` a `R12` y alcance de versión 1 aprobados en `docs/etapa-1-planificacion.md`.
- **Precisiones propuestas:** Los puntos `P-01` a `P-06` (sección 7) se presentan como propuestas explícitas; no se consideran cerrados hasta que el usuario los confirme o ajuste.

---

## 2. Requisitos funcionales (`RF`)

### Navegación y modos de juego

| ID | Requisito | Criterio de aceptación |
|---|---|---|
| `RF-01` | Menú principal | Permite iniciar partida, abrir selector de escenario/dificultad, consultar puntajes máximos y abrir ajustes. |
| `RF-02` | Selector de dificultad | Permite elegir entre **Fácil**, **Normal** y **Difícil** antes de iniciar; la elección afecta los parámetros de proyectiles y el registro de puntajes. |
| `RF-03` | Progresión de 6 escenarios | Ofrece 6 escenarios jugables en secuencia y acceso a escenarios desbloqueados conforme el jugador derrota jefes (detalle en `P-01`). |
| `RF-04` | Pausa y control de partida | Permite pausar, reanudar, reiniciar el escenario actual o volver al menú principal sin congelar la app ni corromper el estado de combate. |

### Controles y movimiento del jugador

| ID | Requisito | Criterio de aceptación |
|---|---|---|
| `RF-05` | Arrastre relativo en arena vertical | Desplazar el dedo en el área de juego mueve la nave en proporción relativa al movimiento del dedo (sin teletransportarla bajo el dedo), respetando los límites de la pantalla vertical. |
| `RF-06` | Disparo automático al tocar | Mientras el jugador mantiene el dedo presionado en el área de juego, la nave dispara de forma continua; al levantar el dedo deja de disparar. |
| `RF-07` | Modo *focus* (*toggle*) | Tocar el botón dedicado alterna entre modo normal y modo *focus*. En *focus*, la velocidad de desplazamiento se reduce, la *hitbox* se resalta visualmente y el patrón de disparo se concentra. |
| `RF-08` | Botón dedicado de bomba | Tocar el botón de bomba activa una *Spell Bomb* si hay bombas disponibles, incluso mientras otro dedo continúa arrastrando la nave (multitouch). |

### Combate, oleadas y jefes

| ID | Requisito | Criterio de aceptación |
|---|---|---|
| `RF-09` | Oleadas previas al jefe | Cada uno de los 6 escenarios presenta oleadas secuenciales de enemigos menores con patrones de movimiento y disparo antes de la entrada del jefe. |
| `RF-10` | Seis jefes con seis fases cada uno | Cada escenario culmina con un jefe único compuesto por **6 fases** progresivas (patrones normales y *Spell Cards*, ver `P-03`), con identidad visual neón geométrica y patrones diferenciados. |
| `RF-11` | Transición entre fases de jefe | Al agotarse la vida de la fase actual (o su temporizador, ver `P-04`), se limpian los proyectiles enemigos en pantalla, se registra la bonificación correspondiente y comienza la fase siguiente hasta derrotar al jefe tras la fase 6. |
| `RF-12` | Colisiones de combate | Detecta impactos entre proyectiles enemigos y la *hitbox* pequeña del jugador, así como impactos entre disparos del jugador y enemigos o jefes, descontando vida correctamente. |
| `RF-13` | Sistema de vidas | Al recibir un impacto válido en la *hitbox*, se descuenta una vida, se limpia la zona inmediata de proyectiles, se otorga invulnerabilidad breve y, si las vidas llegan a cero, termina la partida (*Game Over*). |
| `RF-14` | Efecto de bomba (*Spell Bomb*) | Consumir una bomba limpia los proyectiles enemigos activos en pantalla (otorgando puntos por proyectil eliminado), inflige daño a enemigos/jefe y otorga invulnerabilidad breve al jugador. |
| `RF-15` | Mecánica de *graze* y puntuación/combo | Cuando un proyectil enemigo entra en el halo de *graze* sin impactar la *hitbox*, se incrementa el contador de *graze*, se actualiza el combo/multiplicador y se suman puntos con retroalimentación visual y sonora. |

### Interfaz (HUD), cierre, audio y persistencia local

| ID | Requisito | Criterio de aceptación |
|---|---|---|
| `RF-16` | HUD en tiempo real | Muestra claramente barra de vida del jefe segmentada por fase, nombre/temporizador de *Spell Card* activa, vidas, bombas, puntuación, *graze*/combo, estado de *focus* y botones de *focus*, bomba y pausa sin obstruir el combate. |
| `RF-17` | Pantallas de resultado | Muestra pantalla de victoria de escenario (resumen de puntaje, *graze*, bonos y botón al siguiente escenario), victoria final tras el Jefe 6, y pantalla de *Game Over* con opciones de reintentar o salir al menú. |
| `RF-18` | Audio (SFX y música) | Reproduce música de fondo y efectos de sonido (disparo, impacto, *graze*, bomba, daño, cambio de fase, derrota) respetando los volúmenes configurados. |
| `RF-19` | Persistencia local de puntajes y progreso | Guarda localmente en el teléfono los puntajes máximos por escenario/jefe y dificultad, así como los escenarios/jefes derrotados; los datos permanecen tras cerrar y abrir la app. |
| `RF-20` | Persistencia local de ajustes | Guarda localmente la sensibilidad del arrastre táctil, el volumen de música y el volumen de SFX, aplicándolos inmediatamente y conservándolos entre sesiones. |

---

## 3. Requisitos no funcionales (`RNF`)

| ID | Categoría | Requisito | Criterio de verificación previsto |
|---|---|---|---|
| `RNF-01` | Rendimiento (FPS) | Mantener fluidez con objetivo de **60 FPS** (tiempo de cuadro medio <= 16,6 ms) en el teléfono Android objetivo incluso con **300+ proyectiles activos** simultáneos. | Perfilado en modo *profile/release* en el Pixel 8 durante pruebas de estrés de patrones densos. |
| `RNF-02` | Memoria y *pooling* | Reutilizar instancias de proyectiles y partículas mediante *object pooling* para minimizar presión al recolector de basura (*GC*) y evitar tirones durante combates largos. | Pruebas unitarias del *pool* y observación de estabilidad de *frame times* en dispositivo físico. |
| `RNF-03` | Respuesta táctil y ergonomía | Arrastre sin retardo perceptible, multitouch funcional entre movimiento y botones, y respeto a `SafeArea` (muesca/cámara y barra de gestos de Android). | Pruebas prácticas de control con una y dos manos en el Pixel 8. |
| `RNF-04` | Legibilidad visual (*Cyber-Danmaku*) | Alto contraste en estética neón geométrica: fondo oscuro con retícula sutil, balas enemigas con núcleo brillante + borde de color, disparos del jugador semitransparentes y *hitbox* claramente distinguible. | Revisión visual directa en pantalla del teléfono durante patrones densos. |
| `RNF-05` | Operación local y orientación | Ejecución 100 % *offline* sin permisos de red innecesarios y bloqueo permanente en orientación **vertical (*portrait*)**. | Verificación en dispositivo sin conexión y pruebas de rotación física del teléfono. |
| `RNF-06` | Integridad de persistencia | Ninguna pérdida de récords, progreso o ajustes al cerrar la app; si no existen datos previos o el almacenamiento está corrupto, se inicializan valores seguros por defecto sin crasheo. | Pruebas unitarias de serialización/recuperación y reinicio completo en Android. |
| `RNF-07` | Estabilidad de audio | Los SFX repetitivos (disparo continuo y *graze* rápido) aplican limitación de frecuencia (*cooldown*) para evitar saturación, retrasos o bloqueos en Android. | Prueba en dispositivo físico con audio activo durante oleadas y patrones densos. |
| `RNF-08` | Mantenibilidad y modularidad | Separación clara entre UI/overlays Flutter, motor Flame, lógica pura de combate/patrones y servicios; los 6 jefes × 6 fases se componen con emisores/patrones parametrizables. | Revisión de arquitectura en Etapa 3, `flutter analyze` limpio y pruebas unitarias de lógica/patrones. |

---

## 4. Reglas de combate y negocio (`RN`)

| ID | Regla | Descripción precisa |
|---|---|---|
| `RN-01` | Límites de arena | La posición del jugador siempre se recorta (*clamp*) dentro de los márgenes jugables de la arena; la nave nunca se pierde fuera de pantalla. |
| `RN-02` | Jerarquía de radios | Se cumple siempre `radio_hitbox < radio_visual_nave < radio_graze` para mantener la sensación fiel de *danmaku* estilo Touhou. |
| `RN-03` | *Graze* único por proyectil | Un proyectil enemigo puede activar *graze* como máximo una vez en toda su vida útil, evitando puntuación infinita por permanecer junto a la misma bala. |
| `RN-04` | Prioridad de impacto e invulnerabilidad | Si un proyectil golpea la *hitbox* estando el jugador vulnerable, aplica daño (no *graze*). Durante el periodo de invulnerabilidad temporal, los proyectiles enemigos no quitan vida adicional. |
| `RN-05` | Comportamiento de *focus* (*toggle*) | Tocar el botón alterna el estado `isFocused`. En `true`, la sensibilidad de desplazamiento se reduce a una fracción fija (p. ej. 45 %), el disparo se enfoca al frente y el núcleo de *hitbox* brilla con mayor claridad. |
| `RN-06` | Condiciones y efecto de bomba | Solo puede activarse con `bombas >= 1` y sin otra bomba en curso. Consume 1 bomba, limpia balas enemigas activas convirtiéndolas en puntos, inflige daño y anula el bono de captura limpia de la *Spell Card* en curso. |
| `RN-07` | Secuencia estricta de fases de jefe | Cada jefe progresa obligatoriamente en orden `Fase 1 → 2 → 3 → 4 → 5 → 6` sin saltos ni retrocesos; solo al completar la Fase 6 el jefe se marca como derrotado. |
| `RN-08` | Escalado por dificultad | Fácil, Normal y Difícil mantienen las 6 fases de cada jefe, pero ajustan parámetros de densidad, velocidad y cadencia de proyectiles, además del multiplicador de puntuación. |
| `RN-09` | Actualización de récord local | Un puntaje actualiza el puntaje máximo guardado únicamente para la clave `(escenario, dificultad)` correspondiente cuando supera estrictamente al récord previo. |
| `RN-10` | Pausa automática por ciclo de vida Android | Si el sistema envía la aplicación a segundo plano o llega una interrupción mientras hay una partida activa, la simulación se pausa automáticamente y espera reanudación manual del jugador. |

---

## 5. Flujos principales de usuario (`CU`)

| ID | Caso de uso | Flujo principal y alternativas clave | Requisitos asociados |
|---|---|---|---|
| `CU-01` | Configurar ajustes y dificultad | El jugador abre Ajustes, ajusta sensibilidad táctil y volúmenes de música/SFX (se guardan localmente) y elige dificultad antes de jugar. | `RF-01`, `RF-02`, `RF-20`, `RNF-06` |
| `CU-02` | Jugar oleadas de escenario | El jugador inicia un escenario desbloqueado, mueve la nave por arrastre relativo con disparo automático y elimina oleadas de enemigos menores hasta activar la alerta de jefe. | `RF-03`, `RF-05`, `RF-06`, `RF-09`, `RN-01` |
| `CU-03` | Enfrentar jefe (6 fases) | Aparece el jefe con barra de vida de 6 segmentos; el jugador supera las 6 fases alternando patrones normales y *Spell Cards* hasta derrotarlo. Si vence el tiempo de una fase (`P-04`), avanza sin bono de captura. | `RF-10`, `RF-11`, `RF-16`, `RN-07` |
| `CU-04` | Esquivar con *focus* y *graze* | Ante un patrón denso, el jugador toca el botón de *focus* para moverse con precisión, pasa cerca de proyectiles generando *graze* y combo, y vuelve a tocar *focus* para recuperar velocidad normal. | `RF-07`, `RF-12`, `RF-15`, `RN-02`, `RN-03`, `RN-05` |
| `CU-05` | Activar bomba en emergencia | Rodeado de proyectiles, el jugador pulsa el botón de bomba sin soltar el arrastre; se limpian las balas, recibe invulnerabilidad breve y continúa el combate. Si tenía 0 bombas, el botón no consume ni produce efecto. | `RF-08`, `RF-14`, `RN-06`, `RNF-03` |
| `CU-06` | Pausar, perder vidas y reintentar | El jugador pausa manualmente (o sale temporalmente de la app en Android) y reanuda; si pierde todas sus vidas, aparece *Game Over* con opción de reintentar escenario o regresar al menú. | `RF-04`, `RF-13`, `RF-17`, `RN-04`, `RN-10` |
| `CU-07` | Registrar victoria, progreso y récords | Al derrotar al jefe, se calcula el puntaje final, se desbloquea el siguiente escenario (o se muestra victoria final tras el Jefe 6), se actualizan récords locales y se consultan tras reiniciar la app. | `RF-03`, `RF-17`, `RF-19`, `RN-09`, `RNF-06` |

---

## 6. Escenarios de prueba previstos (`CP`) y trazabilidad inicial

Estos escenarios guiarán las pruebas unitarias (Etapa 4–5) y las pruebas reales en el dispositivo Android (Etapa 5):

| ID | Escenario de verificación | Cobertura (`RF` / `RNF` / `RN`) | Tipo previsto |
|---|---|---|---|
| `CP-01` | Arrastre relativo dentro de límites de arena y disparo automático al tocar/soltar | `RF-05`, `RF-06`, `RN-01` | Unitaria + Android |
| `CP-02` | Activación y desactivación de *focus* (*toggle*), reducción de velocidad y disparo concentrado | `RF-07`, `RN-05` | Unitaria + Android |
| `CP-03` | Colisión precisa con *hitbox* pequeña y *graze* único por proyectil | `RF-12`, `RF-15`, `RN-02`, `RN-03` | Unitaria |
| `CP-04` | Daño al jugador, descuento de vida, invulnerabilidad temporal y transición a *Game Over* | `RF-13`, `RF-17`, `RN-04` | Unitaria + Android |
| `CP-05` | Bomba con multitouch, limpieza de balas, bloqueo con 0 bombas y anulación de bono *Spell Card* | `RF-08`, `RF-14`, `RN-06`, `RNF-03` | Unitaria + Android |
| `CP-06` | Ciclo completo de escenario: oleadas → jefe → 6 fases en orden → victoria y desbloqueo | `RF-03`, `RF-09`, `RF-10`, `RF-11`, `RN-07` | Unitaria + integración |
| `CP-07` | Escalado efectivo de patrones y puntaje entre Fácil, Normal y Difícil | `RF-02`, `RN-08` | Unitaria |
| `CP-08` | Pausa manual y pausa automática al enviar la app a segundo plano en Android | `RF-04`, `RN-10` | Android |
| `CP-09` | Persistencia de récords por `(escenario, dificultad)`, progreso y ajustes tras reinicio; recuperación ante datos vacíos/corruptos | `RF-19`, `RF-20`, `RNF-06`, `RN-09` | Unitaria + Android |
| `CP-10` | Reproducción de música y SFX con control de volumen y *cooldown* sin saturación | `RF-18`, `RNF-07` | Android |
| `CP-11` | Estrés de rendimiento con 300+ proyectiles activos y reutilización de *pool* a ~60 FPS en Pixel 8 | `RNF-01`, `RNF-02` | Perfilado Android + unitaria |
| `CP-12` | Legibilidad visual neón geométrica, bloqueo en *portrait* y respeto de `SafeArea` en HUD | `RF-16`, `RNF-03`, `RNF-04`, `RNF-05` | Android |

---

## 7. Propuestas de precisión pendientes de confirmación (`P-01` a `P-06`)

Las siguientes decisiones completan los detalles abiertos de la Etapa 1 y **no se asumen aprobadas hasta tu confirmación**:

| ID | Tema | Propuesta recomendada |
|---|---|---|
| `P-01` | Progresión y desbloqueo de escenarios | Al inicio está desbloqueado el **Escenario 1**; derrotar a cada jefe desbloquea el siguiente (1 → 6). Se puede jugar de corrido (modo campaña) o elegir cualquier escenario desbloqueado desde el selector. |
| `P-02` | Vidas, bombas e invulnerabilidad | Cada intento inicia con **3 vidas** y **3 bombas** (al perder una vida, si las bombas bajaron de 3 se restablecen a 3, estilo Touhou). Invulnerabilidad: **2,0 s** tras recibir daño y **1,5 s** al activar bomba. Al llegar a 0 vidas es *Game Over* con reinicio del escenario (sin *continues* infinitos). |
| `P-03` | Distribución de las 6 fases por jefe | Cada jefe alterna **3 fases normales y 3 *Spell Cards***: Normal 1 → *Spell Card* 1 → Normal 2 → *Spell Card* 2 → Normal 3 → *Spell Card* final. Superar una *Spell Card* sin recibir daño ni usar bomba otorga bono de captura. |
| `P-04` | Temporizador de fase de jefe | Cada fase tiene límite de tiempo (35–45 s según fase). Si se agota el tiempo, la fase termina y pasa a la siguiente sin bono de captura, evitando estancamientos. |
| `P-05` | Origen del audio (SFX y música) | Generar SFX y pistas musicales *synthwave/chiptune* de forma **sintetizada/procedural local** (archivos de audio livianos creados para el proyecto, 100 % libres de derechos y coherentes con *Cyber-Danmaku*). |
| `P-06` | Compatibilidad Android (`minSdk`) | Usar `minSdk` estándar moderno de Flutter (Android 7.0 / API 24 o superior según plantilla Flutter `3.50.3`) y validar físicamente en el Pixel 8 (Android 17). |

---

## 8. Criterios de salida de Etapa 2 y revisión del usuario

Para cerrar la Etapa 2 se preparó:
- [x] Catálogo consolidado de 20 requisitos funcionales (`RF-01` a `RF-20`) con criterios de aceptación.
- [x] Catálogo de 8 requisitos no funcionales (`RNF-01` a `RNF-08`) orientados a Android, 60 FPS, ergonomía y legibilidad.
- [x] Catálogo de 10 reglas de combate y negocio (`RN-01` a `RN-10`).
- [x] 7 flujos principales de usuario (`CU-01` a `CU-07`) y 12 escenarios de prueba (`CP-01` a `CP-12`) trazados.
- [x] 6 propuestas de precisión (`P-01` a `P-06`) separadas explícitamente de los acuerdos previos.
- [ ] **Confirmación de `P-01` a `P-06` y aprobación explícita del usuario para cerrar Etapa 2 y autorizar Etapa 3 (Diseño).**

### Siguiente paso
Revisa el análisis y las propuestas `P-01` a `P-06`. Puedes indicar si ajustamos alguna propuesta o confirmar directamente para avanzar (por ejemplo: **«Acepto P-01 a P-06, apruebo etapa 2 y autorizo etapa 3: diseño»**).

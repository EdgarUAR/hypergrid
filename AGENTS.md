# Instrucciones del proyecto — Hypergrid

## Contexto y fuentes

**Hypergrid** es un videojuego móvil 2D del género *bullet hell* (*danmaku* estilo Touhou), desarrollado con **Flutter, Dart y Flame** para **Android**, como proyecto exclusivo de la materia *Programación de Ambientes Móviles*.

Antes de trabajar:

1. Leer `docs/avance.md` para identificar la etapa actual, las decisiones aceptadas, las autorizaciones registradas y los pendientes.
2. Consultar los documentos aprobados de etapas anteriores conforme existan (`docs/etapa-1-planificacion.md`, `docs/etapa-2-analisis-requisitos.md`, `docs/etapa-3-diseno.md`, entre otros).
3. Distinguir siempre qué decisiones están aceptadas y qué propuestas siguen pendientes. La existencia de un borrador no equivale a su aprobación.

## Arquitectura y alcance acordados (versión 1)

- **Stack obligatorio:** Flutter y Dart, utilizando el motor 2D **Flame** (`GameWidget`) sobre Flutter.
- **Plataforma y formato:** Android en orientación **vertical (*portrait*)**, operación local (*offline*).
- **Estilo visual:** *Crimson Shrine Danmaku* (santuario nocturno carmesí y oro antiguo de inspiración Touhou, con 6 fondos ilustrados por acto con velo oscuro de contraste, *sprites* de protagonista *miko* y 6 jefes con *mahoujin*, HUD flotante en español, laca oscura y renderizado vectorial/atlas GPU `drawRawAtlas` en Flame para priorizar la legibilidad de proyectiles y *hitbox*).
- **Estructura del juego:** 6 escenarios (*stages*) con oleadas de enemigos menores previas a cada jefe y **6 jefes** con **6 fases cada uno** (incluyendo *Spell Cards* y patrones progresivos).
- **Mecánicas acordadas:**
  - *Hitbox* pequeña visible y modo **focus** (movimiento lento de precisión).
  - Fases de jefe / *Spell Cards* con barra única de vida con rellenado animado por fase.
  - Sistema de **vidas**, **bombas** (*spell bomb* que limpia proyectiles en pantalla) y **Poder (`1.00–4.00`)** con ítems coleccionables de atracción magnética que escalan los disparos (*ofudas* + cristales celestes).
  - Mecánica de **graze** (roce cercano de proyectiles) y sistema de puntuación/combo.
  - Selector de **dificultad** (Fácil, Normal, Difícil y **Lunático**, esta última con `1100` balas y balas de venganza en oleadas).
  - **Audio:** efectos de sonido (SFX) y música.
  - **Persistencia local:** puntajes máximos por escenario/jefe y dificultad, progreso (jefes derrotados) y ajustes (sensibilidad táctil y volumen).
- **Controles en Android:** arrastre relativo con un dedo y disparo automático mientras se mantiene el toque; gestos multitouch en pantalla (Opción 2, `MNT-05`): mantener un 2.º dedo para modo **focus** y doble toque rápido con el 2.º dedo para activar **bomba** (sin botones inferiores), más botón de **pausa** en esquina superior derecha.
- **Diseño técnico esperado:**
  - Separar presentación/overlays Flutter, motor/escenas Flame, lógica de combate/patrones/reglas y servicios de persistencia/audio.
  - Diseñar emisores y patrones de proyectiles de forma modular y parametrizable para escalar de manera sostenible los 6 jefes × 6 fases.
  - Priorizar rendimiento fluido en Android (objetivo 60 FPS, reutilización/*pooling* de proyectiles y baja presión al recolector de basura).
- **Límites:** no añadir multijugador en línea, microtransacciones ni servicios externos en versión 1 sin cambio de alcance acordado. No fijar versiones de SDK/paquetes, assets externos ni decisiones pendientes como aceptadas sin verificación o confirmación.

## Trabajo mediante siete etapas (adaptadas a videojuegos)

Orden formal:

1. **Planificación:** alcance, decisiones técnicas, riesgos (rendimiento y escala de contenido) y plan por hitos.
2. **Análisis de requisitos:** requisitos funcionales, no funcionales (60 FPS, respuesta táctil, persistencia), reglas de combate y flujos de usuario.
3. **Diseño (GDD ligero + arquitectura técnica):** diseño de mecánicas, jefes/patrones, estilo visual, pantallas/HUD, arquitectura Flutter + Flame y modelo de datos local.
4. **Implementación (por hitos jugables):** construcción progresiva (*vertical slice* jugable → oleadas y jefes → HUD, audio y persistencia).
5. **Pruebas:** pruebas unitarias de lógica/colisiones y pruebas reales de jugabilidad, controles y rendimiento (FPS) en Android.
6. **Despliegue:** generación de APK *release* e instalación/verificación en el teléfono Android objetivo.
7. **Mantenimiento:** balance de dificultad y patrones, corrección de defectos y mejoras futuras.

Reglas de control entre etapas:

- Trabajar únicamente dentro de la etapa autorizada y su alcance. Dentro de una etapa aprobada, avanzar en sus tareas reversibles sin pedir permiso por cada archivo.
- Al terminar cada etapa, presentar entregables concretos, evidencia y pendientes para revisión del usuario.
- Esperar **aprobación explícita** antes de iniciar la etapa siguiente. Aceptar una decisión aislada o una tecnología no aprueba un entregable completo ni etapas posteriores.
- Registrar cada decisión y aprobación en `docs/avance.md`; no inventar fechas ni aprobaciones.
- Si una propuesta cambia requisitos o alcance ya aceptados, explicar su impacto y pedir confirmación antes de aplicarla.
- Si se detecta un defecto de una etapa anterior, documentar el impacto y corregirlo; pedir nueva aprobación solo si cambia el alcance o decisiones ya aceptadas.
- **No crear el proyecto Flutter (`flutter create`), instalar paquetes ni escribir código del juego** mientras no estén aprobadas las etapas 1, 2 y 3 (autorización de Etapa 4).
- La reestructuración de esta plantilla y del seguimiento no inicia la implementación.

## Documentación y evidencia para la materia

- La documentación busca ser clara, útil y fácil de mostrar como evidencia del proceso guiado con agentes; evitar burocracia innecesaria sin perder rigor técnico.
- Mantener identificadores consistentes (`RF`, `RNF`, `RN`, `CP`) al redactar requisitos, reglas y pruebas.
- Documentar supuestos, riesgos y decisiones abiertas con transparencia, sin presentar estimaciones como hechos comprobados.
- No declarar una etapa terminada solo por crear un archivo; revisar criterios de salida y esperar aprobación.
- Mantenimiento es continuo: puede documentarse su guía, pero no cerrarse de forma definitiva.

## Verificación y seguridad

- Ejecutar verificaciones proporcionales al cambio cuando exista código (`flutter analyze`, `flutter test`, pruebas de rendimiento/perfilado en Android) y registrar resultados reales.
- Distinguir pruebas propuestas, ejecutadas, fallidas y pendientes; nunca afirmar éxito sin evidencia.
- No guardar secretos, llaves de firma (`keystore`), contraseñas ni credenciales reales en documentos, código o repositorio.
- No ejecutar borrados destructivos ni publicar en tiendas o repositorios públicos sin autorización explícita.

## Continuidad y comunicación

- Mantener actualizado `docs/avance.md` con etapa actual, cambios realizados, decisiones, evidencia y siguiente paso.
- Al retomar una sesión, revisar `docs/avance.md` y los archivos actuales antes de repetir trabajo o depender solo del historial del chat.
- Al cerrar una actividad, indicar de forma concisa qué cambió, cómo se verificó y qué sigue.
- Comunicarse en español, de forma breve y clara. Conservar precisión técnica en documentación y código.

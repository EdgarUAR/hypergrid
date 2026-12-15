# Etapa 6 — Despliegue en Android, versión 1.0

Fecha: 15 de diciembre de 2026.  
Estado: **entregada para revisión del usuario**; cierre de Etapa 6 y autorización para Etapa 7 (Mantenimiento) pendientes de aprobación explícita.

---

## 1. Ficha del artefacto generado (APK *release*)

| Atributo | Valor verificado |
|---|---|
| Archivo generado | `build\app\outputs\flutter-apk\app-release.apk` (excluido de Git vía `.gitignore`) |
| `applicationId` | `com.hypergrid.hypergrid` |
| Versión (`versionName` / `versionCode`) | `1.0.0` / `1` |
| Compatibilidad SDK (`minSdk` / `targetSdk`) | `minSdk = 24` (Android 7.0) / `targetSdk = 36` |
| Tamaño exacto | `49 309 373` bytes (`47,03 MB`) |
| Hash SHA-256 | `3788CFD52710BAD6030F195E3EFACF8908DED9C11EBB9F92224B758B52153968` |
| Esquema de firma | Firma local por defecto en `android/app/build.gradle.kts` (`signingConfigs.getByName("debug")`) |

> **Nota de seguridad y alcance de entrega:** De acuerdo con las reglas del proyecto, no se generaron ni almacenaron llaves de firma privadas (`keystore`), contraseñas ni secretos en el repositorio. La firma local actual permite instalación y uso directo en el teléfono Android objetivo para la entrega académica; una eventual publicación futura en Google Play requeriría un `keystore` privado fuera del repositorio.

---

## 2. Evidencia de verificación en compilación y dispositivo físico

| Verificación | Comando / Medio | Resultado real observado |
|---|---|---|
| Análisis estático previo | `flutter analyze` | `No issues found!` (`12,4 s`). |
| Suite automatizada previa | `flutter test` | **21/21 pruebas aprobadas**, 0 fallos. |
| Compilación APK *release* | `flutter build apk --release` | Exitosa (`122,8 s`, `49 309 373` bytes / `47,03 MB`, SHA-256 `3788CFD5...52153968`). |
| Dispositivo objetivo | `adb devices -l` | **Pixel 8** (`3C271FDJH00169`, `android-arm64`, Android 17 / API 37). |
| Instalación en dispositivo | `adb install -r build\app\outputs\flutter-apk\app-release.apk` | `Success` (reemplazó la compilación *profile* previa). |
| Metadatos instalados | `adb shell dumpsys package com.hypergrid.hypergrid` | `versionCode=1`, `minSdk=24`, `targetSdk=36`, `versionName=1.0.0`. |
| Arranque en frío (*release*) | `adb shell am start -W -n com.hypergrid.hypergrid/.MainActivity` | `Status: ok`, `LaunchState: COLD`, `TotalTime: 553 ms`, `WaitTime: 555 ms`, proceso activo (`PID 4062`). |
| Registro de errores tras arranque | `adb logcat -d -s flutter:E AndroidRuntime:E` (tras 3 s de espera) | **0 errores** reportados por Flutter ni AndroidRuntime. |

---

## 3. Instrucciones de reinstalación en Android

1. **Desde computadora con `adb` y depuración USB activa:**
   ```powershell
   adb install -r build\app\outputs\flutter-apk\app-release.apk
   ```
2. **Instalación manual directa en otro teléfono Android (`minSdk >= 24`):**
   - Copiar `build\app\outputs\flutter-apk\app-release.apk` al almacenamiento del teléfono.
   - Abrir el archivo desde el gestor de archivos de Android y habilitar *«Instalar aplicaciones desconocidas»* para ese gestor si el sistema lo solicita.

---

## 4. Criterios de salida de Etapa 6 y revisión del usuario

- [x] Verificaciones previas (`flutter analyze` y `21/21` pruebas en `flutter test`) aprobadas antes de empaquetar.
- [x] APK *release* compilado (`47,03 MB`, SHA-256 verificado) sin guardar `keystore` ni credenciales en el repositorio.
- [x] Instalación limpia y arranque en frío verificados en el **Pixel 8** físico (`553 ms`, 0 errores en `logcat`).
- [ ] **Confirmación del usuario tras probar la versión *release* en su Pixel 8 y aprobación explícita para cerrar Etapa 6 y pasar a Etapa 7 (Mantenimiento).**

### Siguiente paso
Abre **Hypergrid** (ya instalado en versión *release* en tu Pixel 8) para confirmar que todo funciona igual o mejor que en la versión *profile*. Si quieres cerrar esta etapa y dejar documentada la guía de mantenimiento y mejoras futuras, confírmame explícitamente (por ejemplo: **«Apruebo etapa 6 y autorizo etapa 7: mantenimiento»**).

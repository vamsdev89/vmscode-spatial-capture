# Spatial Capture

App para iPhone y iPad que escanea objetos en 3D con el LiDAR y los guarda en colecciones: ropa, calzado, fruta, personas o lo que quieras.

## Qué hace hoy

- Crea colecciones con nombre, notas y color de fondo.
- Escanea con guía en pantalla (Object Capture de Apple) y crea el modelo 3D en el propio dispositivo.
- Importa modelos USDZ hechos con otras apps.
- Muestra cada objeto en 3D y en tu espacio con realidad aumentada, y permite compartirlo.

Todo se queda en el dispositivo; no hay servidor ni cuentas. La mejora de modelos con IA queda para una fase posterior.

## Requisitos

- Mac con Xcode 16 o posterior para desarrollar. Para solo instalarla no hace falta (ver abajo).
- iOS 17 o posterior. Para escanear, un iPhone Pro (12 Pro en adelante) o un iPad Pro con LiDAR y chip A14 o posterior.
- En otros equipos y en el simulador la app funciona, pero solo importa USDZ.

## Ejecutar

1. Abre `SpatialCapture.xcodeproj`.
2. En el target `SpatialCapture`, pestaña *Signing & Capabilities*, elige tu equipo (sirve un Apple ID gratuito).
3. Conecta el iPhone, selecciónalo como destino y ejecuta con `Cmd + R`.

## Instalar con TestFlight (sin Mac)

El flujo *TestFlight* de GitHub Actions compila, firma y envía la app. Se configura una sola vez:

1. Inscríbete en el [Apple Developer Program](https://developer.apple.com/programs/).
2. En [Identifiers](https://developer.apple.com/account/resources/identifiers/list), registra el App ID `com.vmscode.spatialcapture`.
3. En [App Store Connect](https://appstoreconnect.apple.com/apps), crea la app con ese identificador.
4. En *Usuarios y acceso > Integraciones*, crea una clave de API de equipo con rol **Admin**. Descarga el archivo `.p8`: solo se puede una vez.
5. En GitHub, *Settings > Secrets and variables > Actions*, agrega:

| Tipo | Nombre | Valor |
| --- | --- | --- |
| Secret | `ASC_KEY_ID` | Id de la clave |
| Secret | `ASC_ISSUER_ID` | Issuer ID |
| Secret | `ASC_KEY_P8` | Contenido completo del archivo `.p8` |
| Variable | `APPLE_TEAM_ID` | Team ID de tu cuenta |

Después, en *Actions > TestFlight*, pulsa *Run workflow* (aparece cuando el flujo está en `main`). Cuando Apple termine de procesar la versión, agrégate como probador interno en App Store Connect e instálala desde la app TestFlight del iPhone.

El repositorio es público: nunca subas el archivo `.p8`.

## Cómo está organizado

| Carpeta | Contenido |
| --- | --- |
| `Models` | Entidades de SwiftData: `ScanCollection` y `ScannedObject` |
| `Services` | Archivos en disco, cola de creación de modelos, escena y miniaturas |
| `Capture` | Escaneo guiado con LiDAR |
| `Views` | Pantallas en SwiftUI |
| `Fixtures` | Modelos de muestra para las pruebas |

Las fotos originales de cada escaneo se conservan para poder rehacer o mejorar el modelo. Ocupan bastante, no entran en la copia de iCloud y se pueden borrar desde el menú del objeto.

Al escanear personas, pide su permiso: el modelo es un dato personal. Object Capture está pensado para objetos quietos, así que la persona debe quedarse inmóvil.

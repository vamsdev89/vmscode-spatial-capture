# Spatial Capture

App para iPhone y iPad que escanea objetos en 3D con el LiDAR y los guarda en colecciones: ropa, calzado, fruta, personas o lo que quieras.

## Qué hace hoy

- Crea colecciones con nombre, notas y color de fondo.
- Escanea con guía en pantalla (Object Capture de Apple) y crea el modelo 3D en el propio dispositivo.
- Importa modelos USDZ hechos con otras apps.
- Muestra cada objeto en 3D y en tu espacio con realidad aumentada, y permite compartirlo.

Todo se queda en el dispositivo; no hay servidor ni cuentas. La mejora de modelos con IA queda para una fase posterior.

## Requisitos

- Mac con Xcode 16 o posterior.
- iOS 17 o posterior. Para escanear, un iPhone Pro (12 Pro en adelante) o un iPad Pro con LiDAR y chip A14 o posterior.
- En otros equipos y en el simulador la app funciona, pero solo importa USDZ.

## Ejecutar

1. Abre `SpatialCapture.xcodeproj`.
2. En el target `SpatialCapture`, pestaña *Signing & Capabilities*, elige tu equipo (sirve un Apple ID gratuito).
3. Conecta el iPhone, selecciónalo como destino y ejecuta con `Cmd + R`.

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

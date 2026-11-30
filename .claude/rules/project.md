# Reglas específicas de Maktub Barbell Club

Este archivo contiene las reglas propias de este proyecto. Las reglas generales están en los demás archivos de `.claude/rules/`.

## Idioma

- La documentación se escribe en español.
- El código existente en español se queda como está: no lo migres al inglés salvo que se pida.

## Documentación

- `docs/diseno.md` es la fuente de verdad. Lee la sección relevante antes de construir una feature y cítala por nombre, nunca por número (la numeración cambia).
- Cuando un cambio altera el modelo del dominio, una decisión o una feature, actualiza `diseno.md` como parte del cierre de ese cambio. Los conflictos reales se plantean a la desarrolladora, no se resuelven en silencio.
- `docs/reference/` es la app anterior en Apps Script (repo propio, ignorado acá). Sirve de referencia de reglas probadas y de origen del historial a migrar; no es una especificación a portar.

## Paquetes

- Es un workspace de Dart (pub workspaces): usa `flutter pub get` desde la raíz después de cambiar cualquier `pubspec.yaml`. No hay npm ni yarn.
- Fija cada dependencia nueva a una versión exacta publicada hace al menos dos semanas.
- Los imports entre paquetes son siempre `package:`; nunca rutas relativas hacia otro paquete o hacia `lib/` desde `test/`.

## Despliegue

- En el commit previo a cada despliegue de la app, sube la versión de `apps/frontend/pubspec.yaml`: el número del medio cuando entran funciones nuevas (1.1.0), el último para arreglos chicos (1.1.1), y el `+N` en cada despliegue. El `BUILD_ID` del service worker es automático y no lo reemplaza.

## Subagentes

- En el brief de cada subagente, pide que ejecute tests y analyzers con la salida recortada a las últimas líneas (por ejemplo `flutter test 2>&1 | tail -3`) y que mire la salida completa solo si algo falla, re-ejecutando el archivo que falló. El informe da los conteos reales y cita los fallos textualmente.

## Código compartido (`packages/maktub_core`)

- Las reglas que importan en el backend y en la app van en `maktub_core`, con tests.
- Al agregar un modelo, incluye todos los campos que `diseno.md` ya define para él, aunque las primeras pantallas no los usen.
- Las fechas de calendario son `DateTime.utc(y,m,d)` y viajan como `yyyy-MM-dd`; los instantes viajan como ISO 8601 UTC.

## Backend

- Cada consulta filtra por `clubId` (aislamiento entre clubes).
- El backend no usa APIs específicas de Google Cloud: la misma imagen tiene que poder moverse a cualquier VM.
- La autenticación viaja en el header `Authorization`, nunca en cookies (la app y la API están en sitios distintos).
- El servidor no escribe en stderr al arrancar: `dart_frog dev` lo mata.
- Antes de dar por buena una ruta nueva, compila el servidor con `dart_frog build` (ver `docs/troubleshooting.md`).

## Design System (`packages/design-system/maktub_ui`)

- La UI compartida se implementa en `packages/design-system/maktub_ui`. Un componente dentro de una feature es la excepción, no la norma: si falta, agrégalo al paquete con su sección en la galería.
- Las pantallas nunca usan colores, tamaños, espaciados ni estilos de texto literales: usa `context.esquema`, `context.colores`, `context.textos`, `context.numeros`, `context.densidad`, `Espacio.*`, `Radios.*` o un componente del paquete.
- Muestra a la desarrolladora cualquier cambio en el Design System antes de hacerlo: afecta a todas las pantallas que lo consumen.
- La paleta y la tipografía están aprobadas (decisiones DS6 y DS7). Cambiar la identidad visual es cambiar `tokens/primitivos.dart`.
- Después de un cambio visual intencional, regenera los goldens con `flutter test --update-goldens --tags golden` (son específicos de macOS).

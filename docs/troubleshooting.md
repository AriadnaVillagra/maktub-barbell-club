# Troubleshooting

Problemas técnicos que ya pasaron, con su solución verificada.

## Desarrollo local

### El login con Google falla en local
- **Causa**: el cliente OAuth solo acepta `http://localhost` y `http://localhost:5000`. Además, Google bloquea el login en el Chrome que abre `flutter run -d chrome`.
- **Solución**: levanta la app con `make dev` o `make app` y ábrela en `http://localhost:5000` desde tu propio Chrome.

### El puerto 5000 está ocupado (macOS)
- **Causa**: el Receptor AirPlay de macOS usa el puerto 5000.
- **Solución**: desactiva el Receptor AirPlay en Ajustes del Sistema → General → AirDrop y Handoff.

### Un cambio del frontend no aparece al recargar el navegador
- **Causa**: `make dev` / `make app` usan `flutter run -d web-server`, que no recompila al recargar: F5 sigue sirviendo lo último compilado.
- **Solución**: presiona `R` (hot restart) en la terminal de `make dev` y recarga. Para ver qué se está sirviendo: `curl localhost:5000/packages/maktub_frontend/<ruta>.dart.lib.js | grep <símbolo>`.

## Frontend (Flutter)

### Un control se marca, se desmarca solo y se vuelve a marcar
- **Causa**: un hermano condicional (por ejemplo la insignia "Conectando…") aparece o desaparece encima de un widget sin `key` en la misma lista de hijos. Flutter recrea ese widget y su `State` pierde lo que mostraba mientras se guardaba. Pasó con la primera serie del día, que crea la sesión.
- **Solución**: dale una `key` estable al widget que tiene estado (`SessionLoadsView` tiene `Key('session-loads')`). Para confirmarlo, loguea `initState`/`dispose` del `State`: si aparecen al cambiar algo de arriba, se está recreando.

### Pantalla roja `framework.dart:2170 _elements.contains(element)` al agrandar la ventana
- **Causa**: un bug de Flutter. Una página tapada por otra (por ejemplo, la lista del catálogo debajo del formulario de ejercicio) tiene un `Tooltip`, y al cambiar el tamaño de la ventana su `OverlayPortal` falla en el layout (`overlay.dart: size == theater.size`). Ese es el primer error en la consola; el de la pantalla roja viene después, como consecuencia.
- **Solución**: no pongas `tooltip` en widgets de páginas que quedan debajo de otra (FAB, `IconButton`). Para lectores de pantalla, usá `semanticLabel` en el ícono, o un `FloatingActionButton.extended` con texto. Para diagnosticar, buscá el **primer** error en la consola del navegador, no el de la pantalla roja.

## Subagentes

### `isolation: "worktree"` falla con "not in a git repository"
- **Solución**: crea el worktree a mano con `git worktree add -b <rama> .claude/worktrees/<nombre> <rama-de-trabajo>` y pide al subagente que trabaje solo bajo esa ruta absoluta. `.claude/worktrees/` está en `.gitignore`.

### El subagente no ve commits locales recientes
- **Causa**: los worktrees de `isolation: "worktree"` salen de `origin/main`, no del HEAD local de la rama de trabajo.
- **Solución**: antes de una tanda en paralelo, revisa `git log origin/main..<rama-de-trabajo>`. Si no está vacío, crea los worktrees a mano desde la rama de trabajo (entrada anterior).

## Backend (Dart Frog)

### Una ruta no responde o el handler no compila al desplegar
Ni los tests ni el analyzer detectan estos dos casos; `scripts/desplegar-backend.sh` (o `dart_frog build`) compila el servidor y falla en ambos.
- **Segmentos dinámicos**: Dart Frog pasa todos los segmentos dinámicos a `onRequest`. Un handler en `routes/clubes/[clubId]/…/[id].dart` es `onRequest(context, String clubId, String id)` aunque lea el club de `ClubContext`.
- **"Rogue route"**: una ruta que además tiene sub-rutas va en `<nombre>/index.dart`. Si existe `<nombre>.dart` junto a una carpeta `<nombre>/`, Dart Frog lo descarta.

## Base de datos

### Los datos aparecen en la base `test`
- **Causa**: si `MONGO_URL` no incluye el nombre de la base, el driver usa `test` sin avisar.
- **Solución**: la URL termina en `/maktub`.

## Workspace

### Errores de tipos o "imports" duplicados después de mover un paquete
- **Causa**: al mover carpetas, el IDE reescribe los imports `package:maktub_core/...` como rutas relativas hacia `lib/` del paquete. La misma librería queda cargada con dos URIs distintas y sus tipos dejan de coincidir.
- **Solución**: vuelve los imports a `package:` (regla en `.claude/rules/project.md`) y actualiza las rutas del `pubspec.yaml` raíz (`workspace:`), de los `path:` de las dependencias, del `Makefile` y de `.github/workflows/pages.yml`. Después, `flutter pub get` desde la raíz.

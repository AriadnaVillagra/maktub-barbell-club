# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository. Project rules are in `.claude/rules/` (Maktub-specific ones in `project.md`).

## What this is

A training app for weightlifting and gym clubs: coaches plan, athletes run the day together from several devices in sync. Flutter PWA + Dart Frog + MongoDB.

Where things are documented:
- `docs/diseno.md`: domain model, decisions log, feature list with dependencies.
- `docs/milestones/` and `docs/work/`: milestones, plans and their trackers (current status lives there).
- `docs/features/`: per-feature specs (e.g. `F17-design-system.md`).
- `docs/infraestructura.md`: production, secrets, backup, hosting, env vars.
- `docs/despliegue.md`: how to deploy, step by step.
- `docs/troubleshooting.md`: known problems and verified fixes.
- `docs/workflow/`: templates and policy for the workflow skills.

## Layout

```
pubspec.yaml                       workspace root: one resolution and one pubspec.lock for all members
packages/maktub_core/              pure Dart, no deps: shared models (JSON contracts) + training rules
packages/design-system/maktub_ui/  design system (F17): tokens, light/dark themes, densities, components, gallery
apps/backend/                      Dart Frog + MongoDB (mongo_dart), vertical slices
apps/frontend/                     Flutter PWA, Riverpod + go_router, clean architecture per feature
docker-compose.yml                 local MongoDB
```

## Commands

`make dev` starts MongoDB, the API (:8080) and the app (:5000); `make api` / `make app` start one side; `make help` lists the rest. Local sign-in has caveats: see `docs/troubleshooting.md`.

```bash
docker compose up -d                                   # MongoDB on localhost:27018
cd apps/backend && dart_frog dev                       # API on :8080 (CLI: dart pub global activate dart_frog_cli)
cd apps/backend && dart_frog build                     # production build + Dockerfile in build/
cd apps/frontend && flutter run -d chrome              # API_URL via --dart-define (default http://localhost:8080)
cd apps/frontend && flutter build web                  # PWA in build/web

dart test                                              # in packages/maktub_core or apps/backend
flutter test                                           # in apps/frontend or packages/design-system/maktub_ui
flutter test test/app/navegacion_test.dart             # one file
flutter test --plain-name "usa un riel lateral"        # one test by name
dart analyze / flutter analyze                         # per member
```

## Architecture

### `maktub_core`
- `src/reglas/`: pure rules shared by both sides: nearest loadable weight (`Equipo`), `%` normalization, daily adjustment and `%` derived from typed kg (`porcentajes.dart`), plan week from a start date (`UbicacionEnCiclo`; plans last 4 weeks and don't repeat), timer expansion into phases (`fasesDe`).
- `src/modelos/`: wire contracts, following "Modelo del dominio" in `docs/diseno.md`. Common base is `DelClub` (every document has `clubId`) and `Auditoria` (created/modified by user + UTC instant). Enums implement `ConCable` with a stable wire name.

### Backend: vertical slices
- One folder per use case: `lib/features/<feature>/<slice>/` with `<slice>.dart` (endpoint function + use-case class) and `<slice>_store.dart` (an interface with only what that slice reads and writes, plus its Mongo implementation). Slices don't share repositories, and tests use fake stores.
- `routes/` files only dispatch by HTTP method to the slice endpoint (Dart Frog pitfalls in `docs/troubleshooting.md`).
- `main.dart` opens Mongo once in `init` and provides `Db`. Realtime fan-out and resync: "Multi-dispositivo" in `docs/diseno.md`.
- `lib/infraestructura/` holds only cross-cutting code: Mongo connection and `_id`↔`id` mapping, collection names (`Colecciones`), `asegurarIndices`, error middleware (`ErrorDeSolicitud` → 4xx `{error}`, anything else → 500 without details), CORS.

### `maktub_ui` (spec in `docs/features/F17-design-system.md`)
- Tokens come in three layers: primitives (`Paleta`, not exported; `Espacio`, `Radios`, `Borde`), then semantics (Material `ColorScheme` plus the `ColoresMaktub`, `NumerosMaktub` and `DensidadMaktub` theme extensions), then component themes inside `TemaMaktub`.
- Colors and fonts are specified in F17. In code: the primary button uses `context.colores.botonPrimario`; `ColorScheme.primary` is a light red in dark mode because Material also uses it as a text color. Fonts are bundled assets referenced through `Familias`.
- Each mode has its own theme: `TemaDeModo` (used by the shell) makes training dark with 56 dp touch targets, while planning follows the system with 48 dp. A user preference (`preferenciaTemaProvider`) can override either.
- Tests: `contraste_test.dart` enforces WCAG AA on every text/background pair in both themes; `tema_test.dart` enforces minimum touch sizes per density; goldens are tagged `golden`. The gallery is at `/galeria` in debug builds.

### Frontend: clean architecture per feature
- `lib/features/<feature>/{data,domain,presentation}`. `domain/` is pure (entities, repository interfaces, use cases). Each feature's DI lives in `presentation/providers.dart`, so tests override the repository provider. Riverpod `Notifier`/`AsyncNotifier`, without codegen.
- `lib/app/`: `MaterialApp.router`, `router.dart` (`Rutas`: `/entrenamiento`, `/planificacion` as `StatefulShellRoute` branches; features add child routes under their mode), `shell.dart` (applies each mode's theme, a bottom `NavigationBar` on compact screens and a `NavigationRail` from medium width up, plus the running timer bar), `modos.dart` (mode landing pages).
- `lib/core/red/cliente_api.dart`: HTTP client (`ErrorDeApi` carries the backend's `{error}`).
- Offline: the app ships its own service worker for the app shell, scoped to the Pages base path (`/maktub-barbell-club/`), because Flutter's generated one caches nothing. The day's data (session, plan, references) and the retry queue are stored locally by the app. See `docs/work/M1-mvp/design.md`.
- `features/temporizador`: `Crono` (immutable, measured against the wall clock) + `CronoController` (200 ms tick, haptics).

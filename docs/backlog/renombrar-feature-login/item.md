---
name: renombrar-feature-login
magnitude: preliminary task
status: proposed
---

En `apps/frontend/lib/features/` conviven `sesion` (la sesión de entrenamiento) y `session` (la sesión de login: tokens, renovación, cerrar sesión e ingreso, E1.12). Los nombres casi iguales se confunden. Renombrar `session` a un nombre que diga lo que es (por ejemplo `auth` o `login`) y actualizar sus imports y tests.

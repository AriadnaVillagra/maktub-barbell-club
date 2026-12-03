# Permisos y autorizaciones

- Puedes leer libremente archivos y carpetas dentro del proyecto autorizado.
- Puedes ejecutar Bash dentro del proyecto autorizado sin aprobación previa. Los permisos de Claude Code los aprueba la desarrolladora en la sesión; el proyecto no los define en `.claude/settings.json`.
- Para leer, prefiere las herramientas de lectura y búsqueda a Bash.
- Puedes crear, editar y borrar archivos dentro de `.claude/` sin aprobación previa. Avisa en una línea qué cambias.
- Puedes trabajar sin aprobación previa en el scratchpad de la sesión: crear, ejecutar, cambiar permisos y borrar sus archivos. También puedes usar `git rm` en el proyecto.
- Para acceder a archivos o carpetas fuera del proyecto y del scratchpad, solicita autorización.
- Nunca busques fuera del proyecto: ni `find /`, ni búsquedas en la carpeta personal o por encima de la raíz del repositorio. En macOS, una búsqueda en todo el disco dispara avisos de privacidad.
- Fuera de esas excepciones, las operaciones destructivas, irreversibles o que puedan causar pérdida de información requieren aprobación previa.
- Las autorizaciones se limitan al alcance expresamente aprobado.
- El permiso para ejecutar Bash no implica autorización para actuar fuera del proyecto ni realizar operaciones destructivas.

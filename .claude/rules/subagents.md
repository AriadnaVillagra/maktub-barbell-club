# Subagentes

- Elige el modelo más barato que haga bien el trabajo: el más chico para búsquedas y tareas mecánicas, el intermedio para implementar y el mayor para diseño, arquitectura y revisión.
- Los subagentes trabajan en la rama actual o, cuando conviene aislarlos (por ejemplo, para ejecutar issues en paralelo), en un worktree propio.
- Dentro de su worktree, un subagente puede hacer commits sin pedir autorización. Las reglas de commits de `version-control.md` se aplican a la rama de trabajo, no al worktree.
- Los commits del worktree se integran a la rama de trabajo con `git cherry-pick --no-commit` y forman parte del único commit de la task, que sigue las reglas de `version-control.md`.
- Al terminar, elimina siempre el worktree y su rama, haya salido bien o mal, y comprueba con `git worktree list` y `git branch` que no quedó nada.
- Cada brief prohíbe explícitamente buscar fuera del repositorio.
- Acuerda con la desarrolladora los textos visibles para el usuario antes de lanzar un subagente y fíjalos en el brief. No pidas al subagente que consulte a mitad de la tarea: sus preguntas llegan cuando ya terminó.
- Si un subagente hace trabajo fuera de su brief, describe lo que hizo y pregunta si se conserva. No lo reviertas por tu cuenta.
- No lances subagentes cuando quede poco presupuesto de uso: trabaja en la conversación principal o lanza uno solo. Un subagente interrumpido pierde todo lo que leyó.

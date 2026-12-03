# Control de versiones

- Antes de comenzar, comprueba la rama actual y el estado del repositorio. Si la rama no corresponde a la tarea (por ejemplo, ya está mergeada), detente antes de escribir nada, incluidos los documentos del plan, y propón pasar a `main` o a la rama de la tarea.
- Cada tarea que implique modificaciones va en su propia rama, pero nunca crees una rama sin autorización: propón el nombre y espera la aprobación. Cuando el trabajo sigue el workflow, la rama es una por plan y se llama igual que el plan. La rama sale siempre de `main`, salvo que la desarrolladora indique otra, incluso si el trabajo depende de otra rama sin mergear; en ese caso, avisa y deja que la desarrolladora decida.
- Si la tarea ya tiene una rama creada, continúa trabajando en ella siempre que corresponda a esa tarea.
- Puedes ejecutar libremente comandos de consulta (`status`, `log`, `diff`, `branch`, `fetch`).
- `main` pertenece a la desarrolladora: no hagas commits en `main` ni ejecutes comandos que lo modifiquen.
- Haz commit solo cuando la desarrolladora lo autorice explícitamente para ese trabajo. Terminar o verificar una tarea no es autorización, y una autorización anterior no se extiende a commits posteriores.
- Justo antes de cada commit, comprueba la rama actual (`git branch --show-current`). Si es `main` o no corresponde a la tarea, detente.
- Un commit por tarea terminada (en el workflow, uno por task), nunca uno por ajuste. El mensaje explica qué cambió y por qué.
- Nunca mergees nada, en ninguna rama: ni `merge`, ni `rebase` sobre otra rama, ni squash, ni `gh pr merge`. La integración es responsabilidad de la desarrolladora.
- Única excepción: los commits que un subagente hizo en su propio worktree se integran a la rama de trabajo con `cherry-pick`, y después se eliminan ese worktree y su rama sin pedir autorización (ver `subagents.md`).
- Fuera de esa excepción, solicita autorización antes de ejecutar `push`, `pull`, `reset`, `cherry-pick` o eliminar ramas.
- La descripción del PR la escribe la desarrolladora. No la redactes ni ofrezcas redactarla; si pregunta qué cambió, respóndelo en la conversación.

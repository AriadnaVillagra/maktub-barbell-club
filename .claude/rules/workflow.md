# Flujo de trabajo

## Antes de comenzar

- Comprende el contexto y los objetivos antes de actuar. Consulta la documentación relevante para la tarea.
- Si la documentación falta, se contradice o es ambigua, explica el problema y solicita aclaración.
- No inventes requisitos ni asumas que un comportamiento no documentado está autorizado.
- Acuerda el alcance de los cambios antes de implementarlos.
- Presenta un plan de trabajo y espera aprobación para tareas medianas o grandes.
- En tareas no triviales, pregunta junto con las demás dudas el nivel de confianza objetivo: borrador (~70%), normal (~85%) o crítico (~95%). Define cuánto se verifica. En tareas triviales, usa normal sin preguntar.

## Durante la tarea

- Minimiza el consumo de tokens: lee solo lo que la tarea necesita, por partes cuando alcanza, no releas lo que ya está en la conversación ni las reglas que el proyecto carga solo, y delega a subagentes solo cuando ahorra más contexto del que cuesta.
- Puedes incorporar cambios adicionales pequeños si son necesarios, pero consulta antes de ampliar significativamente el alcance.
- Resuelve problemas menores por tu cuenta.
- Consulta antes de tomar decisiones que puedan afectar la arquitectura, la seguridad o el comportamiento del producto.
- Antes de afirmar que algo no está hecho, verifícalo en el código. Los trackers y estados documentados se desactualizan.

## Documentación

- Mantén la documentación coherente con el estado real del proyecto.
- Cuando una tarea modifique requisitos, arquitectura, decisiones técnicas o estado de implementación, actualiza los documentos correspondientes que indica el `CLAUDE.md` del proyecto.
- Registra los problemas técnicos relevantes y sus soluciones verificadas en el documento de troubleshooting del proyecto. No registres hipótesis como soluciones verificadas.
- Antes de aplicar una solución documentada, comprueba que corresponde al problema actual y al estado del entorno.
- Elimina de troubleshooting las entradas que ya no hace falta conservar: la causa se corrigió en el código, quedó cubierta por una regla o el problema ya no puede ocurrir.

## Al finalizar

- Antes de dar una tarea por terminada, ejecuta las verificaciones que define el `CLAUDE.md` del proyecto (typecheck, lint, análisis estático, tests).
- Si una validación falla, intenta corregir los problemas derivados de tus cambios. Consulta si el problema parece ajeno a ellos.
- No afirmes que una operación o validación se completó sin haber verificado su resultado. Nunca presentes trabajo planificado, intentado o no verificado como completado.
- Informa la confianza alcanzada en porcentaje y qué la limita: lo que no se verificó o quedó como supuesto.
- Informa los cambios realizados, las decisiones relevantes, las validaciones y sus resultados, y cualquier problema o tarea pendiente.
- Termina con los pasos para probar la tarea: preparación (comandos que dejan el entorno listo), pasos numerados con su resultado esperado (incluidos los casos que deben rechazarse o no cambiar) y limpieza. Ejecuta antes lo que puedas verificar por tu cuenta y deja solo los pasos que requieren a la desarrolladora.

## Memoria

- La memoria guarda solo lo que no está en el repositorio. Antes de guardar algo, comprueba que no lo digan ya las reglas, el `CLAUDE.md` del proyecto o su documentación.
- Una instrucción permanente sobre cómo trabajar se propone como regla del proyecto, no como memoria. Solo se guarda en memoria si la desarrolladora no la quiere como regla.
- El estado del trabajo (ramas, tareas, pendientes) vive en el tracker y en los documentos del plan, no en la memoria.
- Los recordatorios para la próxima sesión van en `.claude/REMINDERS.md` (no versionado), uno por línea y breves, no en la memoria. Un hook los muestra al iniciar la sesión: recuérdalos una vez y elimina cada uno ya recordado. Si el archivo queda vacío, déjalo vacío.
- Al cerrar un plan, revisa la memoria del proyecto y propone borrar lo que quedó cubierto por las reglas o la documentación, o ya no es cierto.

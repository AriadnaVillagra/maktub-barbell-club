# Desarrollo

- Escribe código, identificadores y comentarios en inglés.
- Mantén los componentes y módulos pequeños, cohesivos y reutilizables. Ningún archivo supera las 700 líneas: si se acerca, divídelo por responsabilidad.
- Cada función hace una sola cosa y su nombre describe la intención. Evita abreviaturas y nombres genéricos (`data`, `utils`, `handle`, `manager`).
- La lógica de negocio y las decisiones del dominio viven en casos de uso (capa de aplicación), nunca en la UI. Los componentes visuales solo muestran datos y delegan acciones.
- No dupliques código: antes de crear algo, busca si ya existe y reutilízalo. Si tu cambio repetiría lógica existente, extráela a un lugar compartido.
- No dejes código muerto, comentado ni trazas de depuración.
- Antes de incorporar dependencias, comprueba que no dupliquen funcionalidades existentes.
- Antes de eliminar código aparentemente no utilizado, comprueba sus referencias y dependencias.
- No refactorices código ajeno a la tarea; informa las oportunidades de mejora relevantes.
- Prioriza soluciones simples y evita complejidad innecesaria.
- Los comentarios tienen como máximo dos líneas y solo se escriben cuando aportan información relevante. Las justificaciones y el historial van en la documentación, no en el código.
- Escribe tests nuevos solo cuando se pidan. Ejecutar los tests existentes sigue siendo obligatorio.
- `.env.example` contiene solo los nombres de las variables, sin valores ni comentarios.

## Nombres

- Las funciones y los métodos se nombran con un verbo (`createProject`, `validatePath`); las clases, los tipos y las interfaces, con un sustantivo (`ProjectRepository`). Excepciones: los componentes de UI son sustantivos (`ProjectCard`) y los hooks empiezan con `use`.
- Los booleanos llevan prefijo `is`, `has`, `can` o `should` (`isValid`, `hasChildren`).
- Las colecciones van en plural (`projects`) y sus elementos en singular (`project`), sin sufijos como `List` o `Array`.
- Cada verbo tiene un solo significado en todo el código y no se usan como sinónimos. Por ejemplo: `get` es síncrono y barato, `fetch` va a la red y `load` lee de disco o base de datos.
- Los conceptos del dominio usan siempre el término del glosario del proyecto, traducido de una sola forma y sin sinónimos.
- camelCase para variables y funciones; PascalCase para clases, tipos y componentes; UPPER_SNAKE_CASE para constantes globales. Las interfaces no llevan prefijo `I`.
- Si un número tiene unidad, la unidad va en el nombre (`timeoutMs`, `maxSizeBytes`).

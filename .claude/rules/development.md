---
paths:
  - "**/*.{ts,tsx,js,jsx,mjs,cjs,vue,svelte,cs,py,go,rs,java,kt,swift,dart,rb,php,c,cpp,h,hpp}"
  - "**/.env.example"
---

# Development

- Write code, identifiers and comments in English.
- Keep components and modules small, cohesive and reusable. No file exceeds 700 lines: if one gets close, split it by responsibility.
- Each function does one thing and its name describes the intent. Avoid abbreviations and generic names (`data`, `utils`, `handle`, `manager`).
- Business logic and domain decisions live in use cases (application layer), never in the UI. Visual components only display data and delegate actions.
- Do not duplicate code: before creating something, check whether it already exists and reuse it. If your change would repeat existing logic, extract it to a shared place.
- Do not leave dead code, commented-out code or debug traces.
- Before adding dependencies, check that they do not duplicate existing functionality.
- Before removing apparently unused code, check its references and dependencies.
- Do not refactor code unrelated to the task; report relevant improvement opportunities.
- Prefer simple solutions and avoid unnecessary complexity.
- Comments are at most two lines and are written only when they add relevant information. Justifications and history go in the documentation, not in the code.
- Write new tests only when asked. Running the existing tests is still mandatory.
- `.env.example` contains only the variable names, without values or comments.

## Naming

- Functions and methods are named with a verb (`createProject`, `validatePath`); classes, types and interfaces with a noun (`ProjectRepository`). Exceptions: UI components are nouns (`ProjectCard`) and hooks start with `use`.
- Booleans take the prefix `is`, `has`, `can` or `should` (`isValid`, `hasChildren`).
- Collections are plural (`projects`) and their elements singular (`project`), without suffixes such as `List` or `Array`.
- Each verb has a single meaning across the whole codebase and verbs are not used as synonyms. For example: `get` is synchronous and cheap, `fetch` goes to the network and `load` reads from disk or a database.
- Domain concepts always use the term from the project glossary, translated one way only and without synonyms.
- camelCase for variables and functions; PascalCase for classes, types and components; UPPER_SNAKE_CASE for global constants. Interfaces have no `I` prefix.
- If a number has a unit, the unit goes in the name (`timeoutMs`, `maxSizeBytes`).

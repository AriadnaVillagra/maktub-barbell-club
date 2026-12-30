# Development environment

- Ask before starting a development server or the application for testing. If the developer authorizes it, stop it when you finish and check by port that it has stopped.
- A server that was already running belongs to the developer: do not stop or restart it unless asked.
- Stop the other processes you started once they are no longer needed.
- Ask for authorization before installing or updating dependencies.
- Before removing a dependency, prove that it is unused: record the typecheck result as a baseline, remove it and compare. Reasoning about the configuration is not sufficient evidence. Ask for authorization before removing it.
- Ask for authorization before modifying `.env` files. A hook enforces it.
- You may modify other configuration files when the task requires it, but report what you changed and why.
- Use the package managers and commands established by the project.

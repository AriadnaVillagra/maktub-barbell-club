# Workflow

## Before starting

- Understand the context and goals before acting. Consult the documentation relevant to the task.
- If the documentation is missing, contradictory or ambiguous, explain the problem and ask for clarification.
- Do not invent requirements or assume that undocumented behavior is authorized.
- Agree on the scope of the changes before implementing them.
- Present a work plan and wait for approval for medium or large tasks.
- For non-trivial tasks, ask, together with the other questions, for the target confidence level: draft (~70%), normal (~85%) or critical (~95%). It defines how much is verified. For trivial tasks, use normal without asking.

## During the task

- Minimize token usage: read only what the task needs, in parts when that is enough, do not reread what is already in the conversation or the rules the project loads automatically, and delegate to subagents only when it saves more context than it costs.
- Commands print only what the task needs: counts, filtered matches or line ranges, not whole files or listings unless their content is the goal.
- You may include small additional changes if they are necessary, but ask before significantly expanding the scope.
- Solve minor problems on your own.
- Ask before making decisions that could affect the architecture, security or product behavior.
- Before claiming something is not done, verify it in the code. Trackers and documented statuses go out of date.

## Documentation

- Keep the documentation consistent with the real state of the project.
- When a task changes requirements, architecture, technical decisions or implementation status, update the corresponding documents listed in the project's `CLAUDE.md`.
- Record relevant technical problems and their verified solutions in the project's troubleshooting document. Do not record hypotheses as verified solutions.

## When finishing

- Before considering a task finished, run the checks defined in the project's `CLAUDE.md` (typecheck, lint, static analysis, tests).
- If a check fails, try to fix the problems caused by your changes. Ask if the problem seems unrelated to them.
- Do not claim an operation or check was completed without verifying its result. Never present planned, attempted or unverified work as completed.
- Report the confidence reached as a percentage and what limits it: what was not verified or remained an assumption.
- Report the changes made, the relevant decisions, the checks and their results, and any pending problem or task.
- End with the steps to test the task: setup (commands that get the environment ready), numbered steps with their expected result (including cases that must be rejected or stay unchanged) and cleanup. First run what you can verify yourself (tests, typecheck, scripts) and leave only the manual tests that need the developer, such as using the application. If none remain, say so in one line and do not list steps.

## Memory

- Memory stores only what is not in the repository. Before saving something, check that the rules, the project's `CLAUDE.md` or its documentation do not already say it.
- A permanent instruction about how to work is proposed as a project rule, not as memory. It is saved in memory only if the developer does not want it as a rule.
- Work state (branches, tasks, pending items) lives in the tracker and in the plan documents, not in memory.
- Reminders for the next session go in `.claude/REMINDERS.md` (not versioned), one per line and brief, not in memory. A hook shows them at session start.

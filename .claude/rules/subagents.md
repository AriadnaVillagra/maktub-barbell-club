# Subagents

- Choose the cheapest model that does the job well: the smallest for searches and mechanical tasks, the middle one for implementation and the largest for design, architecture and review.
- Subagents work on the current branch or, when isolating them is worthwhile (for example, to execute issues in parallel), in their own worktree.
- Every brief explicitly forbids searching outside the repository.
- Agree with the developer on user-facing text before launching a subagent and fix it in the brief. Do not ask the subagent to check in mid-task: its questions arrive only after it has finished.
- Do not launch subagents when little usage budget remains: work in the main conversation or launch a single one. An interrupted subagent loses everything it read.
- The rules for integrating a subagent's work and cleaning up after it are in `.claude/tooling/hook-context/subagent-integration.md`. A hook adds them when the subagent is launched.

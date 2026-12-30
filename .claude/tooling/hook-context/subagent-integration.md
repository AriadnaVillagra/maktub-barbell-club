Subagent integration rules (subagents.md):
- Inside its worktree, a subagent may commit without asking for authorization. The commit rules in `version-control.md` apply to the working branch, not to the worktree.
- Worktree commits are integrated into the working branch with `git cherry-pick --no-commit` and become part of the task's single commit, which follows the rules in `version-control.md`.
- When finished, always delete the worktree and its branch, whether it went well or not, and check with `git worktree list` and `git branch` that nothing is left.
- If a subagent did work outside its brief, describe what it did and ask whether to keep it. Do not revert it on your own.

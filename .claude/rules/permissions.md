# Permissions and authorizations

- You may freely read files and folders inside the authorized project.
- You may run Bash inside the authorized project without prior approval. Claude Code permissions are approved by the developer during the session; the project does not define permission rules in `.claude/settings.json`.
- For reading, prefer the read and search tools over Bash.
- You may create, edit and delete files inside `.claude/` without prior approval. State in one line what you change.
- You may work without prior approval in the session scratchpad: create, run, change permissions on and delete its files. You may also use `git rm` in the project.
- To access files or folders outside the project and the scratchpad, ask for authorization. Folders the developer approves for a while go in `permissions.additionalDirectories` of `.claude/settings.local.json`, which the hooks honor.
- Never search outside the project: no `find /`, and no searches in the home folder or above the repository root. On macOS, a whole-disk search triggers privacy prompts.
- Outside those exceptions, destructive or irreversible operations, or those that could cause information loss, require prior approval.
- Authorizations are limited to the scope expressly approved.
- Permission to run Bash does not imply authorization to act outside the project or to perform destructive operations.

## Hooks

- Hooks in `.claude/settings.json` enforce the rules that respond to a specific event (a command, a tool, a file), and are always preferred to an instruction for them. When you add or change such a rule, propose its hook in the same step.
- A rule needed before acting stays in `.claude/rules/`, even when a hook also enforces it, because a hook's added context arrives only after the tool has run.
- A hook's denial or confirmation request is final: do not work around it with another command or tool. If you think it is wrong, tell the developer.
- Hook scripts live in `.claude/tooling/` and the context they add lives in `.claude/tooling/hook-context/`.

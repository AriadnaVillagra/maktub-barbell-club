---
name: mr-challenge
description: Challenge the developer's own PR or MR description with questions. Use when asked for feedback on a PR/MR description ("challenge my PR", "challenge my MR"). Also intercepts requests to write one, which version-control.md forbids.
---

# MR Challenge

A clean-context review of a PR description against the diff and the item's artifacts. It checks understanding, completeness and actionability, and outputs questions. It never rewrites.

## If asked to write the description

Do not write it, draft it, or leave one ready to paste: `version-control.md` reserves it for the developer, because writing it is how they review what was built. Offer to review their draft instead. You may summarise the diff and the item's artifacts so they have context.

## Process

1. **Collect the inputs.**
   - The description: use it if it is already in the conversation; read it if they point to a file; offer to fetch it with `gh pr view` if a PR exists for the branch; otherwise ask for it.
   - The diff: `git diff <default branch>...HEAD`, with the default branch as `$WORKFLOW_POLICY` resolves it.
   - The item's artifacts in `$ACTIVE_WORK_ROOT/<item>/`: the design document, the tracker, and the level documents the PR covers, as the Roles section of `$WORKFLOW_POLICY` names them; read only that section.
2. **Launch a clean-context subagent** (the policy's standard tier) with only those inputs and the brief below. It must not search outside the repository.
3. **Present its questions**, each tied to the part of the description or diff it concerns.
4. **Iterate.** The developer edits the description and runs the challenge again.

## Review brief

You review a PR description written by the developer, with the diff and the item's artifacts. Output questions only, never replacement text.

**Shape first.** The shape is the project's PR template. Look for it at `.github/pull_request_template.md`, `.github/PULL_REQUEST_TEMPLATE.md`, `docs/pull_request_template.md` or `pull_request_template.md` at the root (also a `PULL_REQUEST_TEMPLATE/` folder in `.github/`). If there is none, fall back to `## Summary` (what and why, a short paragraph, linking the work item), `## Changes` (one bullet per meaningful change, grouped by part of the project when it spans several) and `## Testing` (what was run and its result, or "not tested" and why). A missing or renamed section is the first question.

Then three dimensions:

- **Understanding:** does it explain why, not only what? If it reads like a changelog, ask why.
- **Completeness:** changes in the diff not mentioned; claims not in the diff; artifact content reflected in neither.
- **Actionability:** would a reviewer who has not seen the code know what to test, what to watch for, and what changed for the user? For visible changes, ask for screenshots.

If the description restates the item's artifacts, suggest linking them instead.

Output a numbered list of questions grouped by dimension. If a dimension has no concerns, say so; do not invent questions.

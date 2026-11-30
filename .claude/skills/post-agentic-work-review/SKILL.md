---
name: post-agentic-work-review
description: Adversarial self-review of your own uncommitted change before reporting it done or committing. Finds bugs and missing edge cases, trims comments, and checks the change against the project rules. Use after finishing a change, before a commit, or when asked to review your changes or find edge cases.
---

# Post-Agentic Work Review

Run this on your own diff before saying "done". Scope is the uncommitted change only; do not widen it to untouched code.

```bash
git diff HEAD                                   # the whole change, staged or not
git diff HEAD -U0 | grep '^+' | grep -E '//|/\*|#'   # comments you added
```

## Pass 1: Adversarial review

Read the whole diff as a senior developer who wants to reject it. Answer specifically:

- What would you tear apart? Wrong abstraction, hidden coupling, a function doing too much, state that can drift, a simpler approach ignored, logic in a visual component.
- **Which edge cases are missing?** Empty, zero, one, many; null or undefined; duplicates; invalid input from another process, layer or the user; partial failure; concurrent calls; a file or record that disappears mid-operation; existing data saved by an older version.
- Does it do what was asked, or only compile?
- Are the claims you are about to make ("works", "tested") verified, or assumed?

Write the criticisms as a short list and fix the real ones. A real gap you will not fix now is reported to the developer, never buried.

## Pass 2: Comments

Comments follow `development.md`: two lines at most, only when the *why* is not obvious.

- Delete comments that restate the code or the name, narrate history, or cite the task that motivated them (that belongs in the commit or the work item).
- Keep and trim comments that state a non-obvious reason, an invariant, or why a guard exists.

## Pass 3: Project rules

Check the diff against every rule in `.claude/rules/` and the project's `CLAUDE.md`. In particular:

- No new dependency, `.env` change or configuration change that was not authorised.
- Every reference to something moved or deleted was updated.

## Report

Say what the passes changed (for example: "fixed 2 edge cases, removed 4 comments") and list any gap left open.

---
name: workflow-execute
description: Execution stage of a piece of work. Carries refined work to commits on the item's work branch, one task at a time, until each is merge-ready, without ever merging into the protected branch. Use once an item is broken down and its tracker exists. When the moment fits, suggest it and ask before running it.
argument-hint: <item name> [afk]
---

# Workflow Execute

Carry a broken-down item forward one task at a time. The task, the level directly above the execution level, is the unit of a run: its execution-level children are dispatched, in parallel where they are independent and in order where they are not, until the task has delivered what its role says: one commit when it is the commit level, merge-ready when it is the merge level.

**Input:** an item folder in `$ACTIVE_WORK_ROOT` holding the tracker. Without one, the item is not broken down: point at `/workflow-breakdown` and stop.
**Output:** commits for the work executed, a tracker kept true as the work lands, `implementation-notes.md` carrying what the code will not, and tasks brought to done or merge-ready. It never merges into the protected branch, never writes to it, and never writes the merge request description.

The tracker is the only source of what to do next. State is never reconstructed from the documents beneath an entry; that is the cost the tracker exists to remove.

## Parameters

Resolve before anything else.

- **`$WORKFLOW_POLICY`**: read it and, of the files it links, only the tracker's format and states. Its Roles section resolves the levels and which hold the merge and commit roles, the merge configuration and its branch names, the model tiers, the validation commands, the protected branch, the unattended-run rules, the long-term tracker and the rules this skill invokes. The version-control and subagent rules govern every branch, commit and dispatch here; the project already loads them, so follow them without re-reading.
- **The item folder**: `$ACTIVE_WORK_ROOT/<item>`, resolved once as an absolute path and passed to every subagent.
- **Merge target**: read from the item document.
- **`$WORKFLOW_FANOUT`**: whether execution-level work may run in subagents, as the policy defines its values. Without fan-out, it runs one at a time in the main conversation.
- **Isolation**: whether the environment can give a subagent its own worktree. Determine it once. A worktree starts from the last commit: when the branch carries uncommitted work the task needs, run without isolation.
- **`afk`**: whether this run is unattended, from the last argument; attended by default. Unattended, write the policy's marker before anything else, follow its unattended-run rules throughout, and delete the marker when the run ends for any reason.
- **Usage budget**: ask, as one multiple-choice question, whether what remains covers a whole task. If it does not, do not start one. Unattended, proceed and stop cleanly at the end of the current task.
- **The branch**: the item's work branch, named after the item. If it does not exist, stop and point at `/workflow-prep`. If it is not the current branch, switch to it. Execution creates no branch except the temporary worktree branches of its subagents.
- **The plan on the target**: before the first task, check that the merge target holds the tracker (`git cat-file -e <target>:<tracker path>`). If it does not, warn that the plan has not been merged into the target, as the policy's lifecycle expects, and carry on.

## 1. Select the task

Open the tracker and nothing else. Bring it current as the tracker's catching-up section says.

Before selecting, where the last done merge-level entry has no staged task branch, ask whether its merge is in: a merge request follows the work branch's head, so new commits would join it. If it is not, stop and offer `/workflow-merge-prep` to stage it. Unattended, merge prep has already staged it.

Then ask whether the manual test steps of the last finished task have been run and passed. If they have not, stop: they are run first, and any failure is fixed in that task's scope before a new task starts. Unattended, do not ask: proceed, and list that task's steps as pending in the final report.

In id order, take the first task that is `refined` or `in-progress`, not `blocked`, with at least one `refined` child that nothing blocks. That task is this run's unit. Do all of the task's work on the work branch.

Where the item's top level is the task level, the item itself is the task: the run's unit is the whole item, its issues are the tracker's top rows, its branch is the work branch, and its test steps go in the tracker's `Test steps` section, since it has no task document.

If there is none, do not descend into documents to find work. Resolve why:

- The next open entry is a `stub`: the work is not broken down that far. Point at `/workflow-breakdown` and stop.
- Everything open is blocked: report the blockers as the tracker records them, and stop.
- A review-level entry is in `review`: stop. Its review is the developer's gate.
- Every task is done or merge-ready: point at `/workflow-merge-prep` for a merge-ready task (every child `done`, the task not yet), or for a single-merge item when the tracker has no merge-prep note; otherwise at `/workflow-consolidate`. Stop.

## 2. Read the task

Read the task's document. Its concurrency section is the authority on which children run together and which wait on a sibling; take it as given and never re-derive dependency from the children's bodies. Breakdown settled that at the one level that sees all of them at once.

The runnable set is the children that are `refined`, blocked by nothing, and not waiting on an open sibling. Read only each one's mode and its suggested model and effort; its full body is read by whoever executes it, so the coordinator's context stays lean.

## 3. Plan the wave

A wave is the runnable set that can start together now.

- **By mode.** An `AFK` child is dispatched as below. An `HITL` child is not dispatched: present it with its human step for the developer to carry out or pair on, mark it `in-progress` when they take it up, and close it like any other once its result is in. Unattended, an `HITL` child is a hard gate: present it in the report and stop once the rest of the wave has landed.
- **Model and effort.** Start from each child's suggested model and effort. Lower it on your own where the change is plainly cheaper, saying why. Raise it only with the developer's OK, carrying the reason; a raise is confirmed at the wave or it does not happen. Unattended, nothing is raised.
- **Concurrency.** Independent children with isolation run concurrently, each in its own worktree. Without isolation, they run concurrently only where their changes land on disjoint files; otherwise in order. Dependent children run in order, each after its predecessor's work is in.

Present the wave (children, modes, models, efforts, how it runs) and wait for authorization, per wave. Unattended, present it and proceed.

## 4. Execute the wave

Mark each child `in-progress` at the moment it is dispatched: the mark is the claim, and it precedes the work. Only the main conversation edits the tracker.

One subagent per child, clean context, at the chosen model and effort, in its worktree where the wave is isolated. Give it the item folder path, the child's document, its parent's document, and the subagent rule's limits, including that it must not search outside the repository. It resolves the rules the document names, makes the change, runs the project's validation, and may commit inside its worktree as the subagent rule allows. It writes nothing outside its document's scope.

Each returns whether done was met, its commits, anything that blocked it, and its implementation notes: what the code will not carry but a reviewer should know, such as an abandoned approach and why, a non-obvious constraint the problem imposed, or a dead end that will look tempting again. Not a changelog: the diff shows what changed.

- **Done:** bring its work onto the work branch as the subagent rule says. Where the child is the commit level, commit it there as its own commit, as `version-control.md` says, and fill its hash in the tracker. Mark the child `done` and run the tracker's close sweep. Append its implementation notes verbatim to `implementation-notes.md` in the item folder, under the child's id.
- **Blocked:** mark it `blocked` with the cause recorded as the tracker writes causes, keep or drop what is coherent, and carry on with the rest of the wave. A blocker is found by attempting the work; finding one is normal.
- **Always:** clean up the worktree and its branch as the subagent rule says, and confirm nothing remains.
- **Out of brief:** if a subagent did work beyond its document, describe it and ask whether to keep it. Unattended, keep it out of the commit, leave it uncommitted in a stash named after the child, and list it in the report.

Where the policy defines a long-term tracker, set the smallest tracker artifact for this task in progress when its first child is dispatched, as the policy's mapping says, once per task, and never set done.

Re-read the tracker after the wave. If the task now has a further runnable set, plan the next wave within the same task.

**Promotion halts execution.** If a child will not fit its parent, or the task will not fit what its role delivers (one reviewable commit, or one MR a reviewer can evaluate), stop, keep what is coherent, report what does not fit, and point at `/workflow-design`. Do not push through to a change nobody can review, and do not rename or amend anything already written.

## 5. Finish the task

When every child is done:

1. Run `/post-agentic-work-review` over the task's change.
2. Run the project's validation and report the results.
3. Write the task's test steps (setup, numbered steps with expected results including the cases that must be refused or left unchanged, teardown) into its document's test steps section, and show them.
4. Where the task is the commit level: ask for the OK to commit (unattended, proceed), then make the single commit as `version-control.md` says, with the test steps, the tracker and the implementation notes in it. Fill its hash in the tracker and mark the task `done`.
5. Where the task is the merge level: commit the test steps, the tracker and the implementation notes on the work branch. The task is merge-ready; merge prep marks it `done`. Point at `/workflow-merge-prep`, and say that the next task waits until this merge is in or staged. Unattended, run `/workflow-merge-prep <item> afk`, which stages it, before taking the next task.
6. If that completes a review-level entry, mark it `review` and stop: the developer reviews it.

Then stop. Attended, the next task is a fresh selection the developer authorizes, not a continuation assumed: recommend `/clear` and resuming with `/workflow-execute <item>`. Unattended, return to step 1 for the next task until a hard gate, the end of the budget or the marker's expiry, then delete the marker and report: what landed, with hashes; where it stopped and what it needs; the manual test steps still pending.

## Discovered work

Execution routinely turns up work the plan does not cover: a change that pulls in an unscoped refactor elsewhere, developer feedback that contradicts a design decision, a shortfall in what is being delivered, or a task nobody had named. What becomes of it is the developer's decision, never the skill's; the skill only surfaces it.

When it surfaces, stop and put it to the developer with what was found and where it touches. Unattended, this is a hard gate: land what is coherent and report it.

- **Fold in** returns to `/workflow-design` or `/workflow-breakdown`; it is never an edit made mid-wave.
- **Table it** writes it where that kind of work lives: a committed shortfall to the debt register, proposed work to `$BACKLOG_ROOT`. That write happens only on the developer's word and is the last thing done. Reference an existing entry by its identifier rather than restating it.

Never silently widen the plan and never silently file work away. Work found to need more than one merge is the promotion case and halts execution as well.

A bug found while working:

- Inside the current task's scope and fixable without deviating from the plan: fix it as part of the work, with nothing further tracked.
- Unrelated to the current task: do not fix it in passing. Surface it as discovered work for the developer to table.
- Blocking the current task: fix it if it is small, to clear the block, and say so in the implementation notes; otherwise record it as the blocker and surface it.

## Boundaries

- Execution does not design, break down or revise magnitude. It reports a stub, a blocker, a deviation or an overflow, and stops.
- It never merges into the protected branch, never writes to it, and never writes the merge request description. It merges nothing at all: readying and merging belong to merge prep and the developer.
- It creates no branch except temporary worktree branches, and deletes only those.
- Only the main conversation edits the tracker, at claim, close, block and unblock.
- State is read from the tracker, never reconstructed from the documents beneath it. Concurrency is read from the task's document, never re-derived.
- No wave runs past a gate the developer has not given; unattended, past a hard gate.

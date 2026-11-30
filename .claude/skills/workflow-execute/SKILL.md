---
name: workflow-execute
description: Execution stage of a piece of work. Carries refined work to one commit per commit-level entry on the item's branch, one at a time. Use once an item is broken down and its tracker exists. When the moment fits, suggest it and ask before running it.
argument-hint: <item name>
---

# Workflow Execute

Carry a broken-down item forward one commit-level entry at a time. That entry is the unit of a run: its execution-level children are dispatched, in parallel where they are independent and in order where they are not, and the run ends in one commit on the item's branch.

**Input:** an item folder in `$ACTIVE_WORK_ROOT` holding the tracker. Without one, the item is not broken down: point at `/workflow-breakdown` and stop.
**Output:** one commit per finished commit-level entry on the item's branch, and a tracker kept true as the work lands. It never merges and never writes to the default branch.

The tracker is the only source of what to do next. State is never reconstructed from the documents beneath an entry; that is the cost the tracker exists to remove.

## Parameters

Resolve before anything else.

- **`$WORKFLOW_POLICY`**: read it and, of the files it links, only the tracker's format and states. Its Roles section resolves the levels, the model tiers, the validation commands, the default branch and the rules this skill invokes. The version-control and subagent rules govern every branch, commit and dispatch here; the project already loads them, so follow them without re-reading.
- **The item folder**: `$ACTIVE_WORK_ROOT/<item>`, resolved once as an absolute path and passed to every subagent.
- **`$WORKFLOW_FANOUT`**: whether execution-level work may run in subagents, as the policy defines its values. Without fan-out, it runs one at a time in the main conversation.
- **Isolation**: whether the environment can give a subagent its own worktree. Determine it once. A worktree starts from the last commit: when the branch carries uncommitted work the entry needs, run without isolation.
- **Usage budget**: ask, as one multiple-choice question, whether what remains covers a whole commit-level entry. If it does not, do not start one.
- **The branch**: named after the item. If it does not exist, create it from the default branch. If the current branch is neither, stop and ask.

## 1. Select the entry

Open the tracker and nothing else. In id order, take the first commit-level entry that is `refined` or `in-progress`, not `blocked`, with at least one `refined` child that nothing blocks. That entry is this run's unit.

If there is none, do not descend into documents to find work. Resolve why:

- The next open entry is a `stub`: the work is not broken down that far. Point at `/workflow-breakdown` and stop.
- Everything open is blocked: report the blockers as the tracker records them, and stop.
- A review-level entry is in `review`: stop. Its review is the developer's gate.
- Everything is done: go to close.

## 2. Read the entry

Read the entry's document. Its concurrency section is the authority on which children run together and which wait on a sibling; take it as given and never re-derive dependency from the children's bodies. Breakdown settled that at the one level that sees all of them at once.

The runnable set is the children that are `refined`, blocked by nothing, and not waiting on an open sibling. Read only each one's suggested model and effort; its full body is read by whoever executes it, so the coordinator's context stays lean.

## 3. Plan the wave

A wave is the runnable set that can start together now.

- Start from each child's suggested model and effort. Lower it on your own where the change is plainly cheaper, saying why. Raise it only with the developer's OK, carrying the reason; a raise is confirmed at the wave or it does not happen.
- Independent children with isolation run concurrently, each in its own worktree. Without isolation, they run concurrently only where their changes land on disjoint files; otherwise in order.
- Dependent children run in order, each after its predecessor's work is in.

Present the wave (children, models, efforts, mode) and wait for authorization, per wave.

## 4. Execute the wave

Mark each child `in-progress` at the moment it is dispatched: the mark is the claim, and it precedes the work. Only the main conversation edits the tracker.

One subagent per child, clean context, at the chosen model and effort, in its worktree where the wave is isolated. Give it the item folder path, the child's document, its parent's document, and the subagent rule's limits, including that it must not search outside the repository. It resolves the rules the document names, makes the change, runs the project's validation, and may commit inside its worktree as the subagent rule allows. It writes nothing outside its document's scope.

Each returns whether done was met, its commits, and anything that blocked it.

- **Done:** bring its work onto the item's branch as the subagent rule says, mark the child `done`, and run the tracker's close sweep.
- **Blocked:** mark it `blocked` with the cause recorded as the tracker writes causes, keep or drop what is coherent, and carry on with the rest of the wave. A blocker is found by attempting the work; finding one is normal.
- **Always:** clean up the worktree and its branch as the subagent rule says, and confirm nothing remains.
- **Out of brief:** if a subagent did work beyond its document, describe it and ask whether to keep it.

Re-read the tracker after the wave. If the entry now has a further runnable set, plan the next wave within the same entry.

**Promotion halts execution.** If a child will not fit its parent, or the entry will not fit one reviewable commit, stop, keep what is coherent, report what does not fit, and point at `/workflow-design`. Do not push through to a change nobody can review, and do not rename or amend anything already written.

## 5. Finish the entry

When every child is done:

1. Run `/post-agentic-work-review` over the change.
2. Run the project's validation and report the results.
3. Write the entry's test steps (setup, numbered steps with expected results including the cases that must be refused or left unchanged, teardown) into its document's test steps section, and show them.
4. Ask for the OK to commit. With it, check the branch as the version-control rule says and make the single commit. Fill its hash in the tracker and mark the entry `done`.
5. If that completes a review-level entry, mark it `review` and stop: the developer reviews it.

Then stop. The next entry is a fresh selection the developer authorizes, not a continuation assumed. Nothing in this conversation is needed for it: recommend `/clear` and resuming with `/workflow-execute <item>`.

## Close

When every entry is done, follow the policy's close step: propose moving what outlives the work into the project documents, update the development status, then propose deleting the item folder or archiving it. Act only on the developer's answer. The merge request is the developer's.

## Boundaries

- Execution does not design, break down or revise magnitude. It reports a stub, a blocker or an overflow, and stops.
- It never merges, never writes to the default branch, and never writes the merge request description.
- State is read from the tracker, never reconstructed from the documents beneath it. Concurrency is read from the entry's document, never re-derived.
- No wave runs past a gate the developer has not given.

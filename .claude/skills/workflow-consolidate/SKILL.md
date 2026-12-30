---
name: workflow-consolidate
description: Closeout stage of a piece of work, for every item whatever its size, and the only stage that removes or archives the item folder. Resolves what is left open, moves the item's lasting value into permanent homes, reviews the whole item when it took more than one merge, locks its assumptions with tests, retires scaffolding, and removes or archives the item folder. Use once every task is done and every story is reviewed. When the moment fits, suggest it and ask before running it.
argument-hint: <item name> [afk]
---

# Workflow Consolidate

Close an item: leave nothing open in its tracker, and move everything worth keeping out of its folder before the folder is gone. The code and commits survive in version history; the understanding around them does not, unless it is moved somewhere permanent first. This stage is that move: knowledge into the project documents, loose ends into the backlog and the debt register, assumptions into tests and instrumentation.

**Input:** an item folder in `$ACTIVE_WORK_ROOT` holding the tracker, with every merge-level entry `done` (a single-merge item: its one merge prep run) and every review-level entry reviewed. For the smallest item (one commit, one merge) it is short: steps with nothing to move say so in one line, but the folder is still removed or archived here. Without a tracker there is nothing to close: say so and stop.
**Output:** commits on the item's work branch holding the document updates, the tests and instrumentation agreed, the scaffolding removed, and the folder's removal or archive. It never merges, never writes to the protected branch and never writes the merge request description.

Consolidation is the item's last gate. Each thing it moves, deletes or leaves open is proposed and acted on only with the developer's answer. It does not reopen delivered work: what its review finds becomes an entry or a follow-up item, never an edit to what was delivered. The one exception is the change set this stage produces itself.

## Parameters

Resolve before anything else.

- **`$WORKFLOW_POLICY`**: read it and, of the files it links, only the tracker's format and states. Its Roles section resolves the levels, the documents, the project documents, the merge configuration, the protected branch, the correctness stakes, the unattended-run rules, the long-term tracker and the rules this skill invokes. The version-control rule governs the branch and the commits; the project already loads it, so follow it without re-reading.
- **`$ACTIVE_WORK_ROOT`** and **`$BACKLOG_ROOT`**: the active-work and proposed-work locations, with the defaults the policy states.
- **The item folder**: `$ACTIVE_WORK_ROOT/<item>`. If no item is given and only one folder is active, propose it; otherwise ask.
- **The branch**: the item's work branch must be the current branch. If it is not, switch to it; if it does not exist, stop and ask.
- **Merge count**: whether the item is a single-merge or a multi-merge item, from its top level and the policy's merge configuration. A single merge's prep already reviewed and cleaned the whole item, so steps 4 and 6 are skipped for it and say so; a multi-merge item's whole footprint was never reviewed at once, so they run. The count follows the configuration, never a fixed level: under a finer merge granularity the same item becomes multi-merge and gets the review.
- **`afk`**: whether this run is unattended, from the last argument; attended by default. Every step here ends in a content decision, so an unattended consolidation drafts the proposals of steps 2 to 6 as its report, changes nothing, and stops.
- **Usage budget**: ask, as one multiple-choice question, whether what remains covers this whole stage. If it does not, stop before writing anything.

Consolidation runs in the main conversation: every step ends in a developer decision.

## 1. Check the tracker

Open the tracker and nothing else.

- An entry in `in-progress`: execution is mid-flight. Report it, point at `/workflow-execute` and stop.
- A task whose children are all `done` but which merge prep has not marked `done`, or, for a single-merge item, no merge-prep note: point at `/workflow-merge-prep` and stop.
- A review-level entry in `review`: its review is the developer's gate. Report it and stop.
- Every entry `done`: go to step 3.
- Otherwise the open entries (`stub`, `refined`, `blocked`) go to step 2.

## 2. Resolve open entries

An item does not close with an open entry. Present each open entry at its highest open level (a story carries its open children with it), with its state and its `Blocked by`, and ask, one multiple-choice question per entry, what becomes of it:

- **Move to the backlog:** into a new item at `$BACKLOG_ROOT/<new-item>/item.md`, named as the policy's naming scheme says, or into an existing backlog item. Carry its level documents and the parts of the design they depend on, so the backlog item reads cold.
- **Decline:** it will not be done. Record the reason.
- **Keep open:** the item does not close. Stop here and leave everything as it is.

Record each resolution in the tracker's Notes, one line each, and leave the entry's state as it is: the Notes say why it closes open.

## 3. Consolidate the knowledge

Read the tracker's Notes, `implementation-notes.md`, the design document and the findings. Write the item's final state into its permanent homes, assuming the folder will not be there to consult later. Propose, as one list grouped by destination:

- **Current state:** the systems the item altered or introduced, as they now stand, to the documentation root (`docs/architecture/` and its index): current state, not a history of the change.
- **Design** that is still true: the design document is scoped to the item and goes with it, so whatever the project should keep moves to the documentation root or the decisions document, not copied.
- **Decisions** taken during design or execution that no project document holds yet: to the decisions document.
- **Problems solved with a verified fix:** to the troubleshooting document, if the project names one.
- **What `implementation-notes.md` carries** that a future reader of the code needs: to the document of the system it concerns.
- **Debt the work found and left**, from the Notes and the implementation notes: to the debt register, or reported as prose without one.
- **Design that a backlog item depends on**, from step 2 or already existing: to that backlog item's folder, cited from its documents.

Refer to what is already there; never restate it. Make each addition findable from the index of the folder it lands in. Write only what the developer approves.

## 4. Review the whole

Multi-merge items only; for a single-merge item, say that its merge prep already reviewed the whole item and go to step 5.

Review the item's total footprint for coherence, from the `base` commit on the item document to the work branch's head (earlier merges already put part of it in the target, so a diff against the target would miss it), the one view no per-merge review had: an abstraction that grew across tasks and should be unified, duplication introduced independently, an interface phrased against a shape it has since outgrown. Delegate it to one clean-context subagent on the strong tier where fan-out is allowed; it gets the full diff and the design document, returns findings, not edits, and must not search outside the repository.

Each finding becomes an entry, not a fix. Draft it and write it only with the developer's answer:

- **Committed shortfalls** in what was delivered: to the debt register (what falls short, why it matters, the path to addressing it), or reported as prose without one.
- **Potential work not committed to**, such as an improvement or a larger follow-up: to `$BACKLOG_ROOT`, as proposed work awaiting a decision.
- Design that a backlog item depends on: to that backlog item's folder, cited from its documents.

## 5. Lock the assumptions

Aim at the policy's correctness stakes. Propose, as one list:

- **Tests** that hold the item's invariants durably, where they survive today only as manual test steps or one-off validation output. Tests are opt-in per the design's acceptance; propose, do not assume.
- **Instrumentation** that makes a silent assumption announce itself: asserts on invariants, warnings and errors on misuse, logging across a multi-step process where it aids diagnosis.

Apply what the developer agrees to, run the validation, and send the rest to `$BACKLOG_ROOT` as entries.

## 6. Retire the scaffolding

Multi-merge items only, for the same reason as step 4.

Propose removing transitional code that only made sense while the item was being built: a bridge between an old path and its replacement, a temporary flag, a migration harness. Code recognisable as disposable only now, once the whole item is verified; per-task cleanup could not see it as temporary. Remove what the developer approves and run the validation.

## 7. Update the project's state

- **Development status:** record the item as closed with its date, what it delivered and what stays pending outside it, verified against the code and the tracker, not against the item's own claims. Correct any earlier statement the work made false.
- **Roadmap:** when the item document names a phase, update that phase's state and its open points. Input the work gathered for a later phase goes to that phase's open points.
- **References:** search the repository for the item folder's path. Every reference outside the folder is rewritten to where its content went, or dropped when nothing went anywhere. No reference to a removed path survives.

## 8. Review the memory

List the project's memories covered by the rules or the documentation, or no longer true after the work, and propose deleting them. Delete only what the developer approves. Memory lives outside the repository and is not part of any commit.

## 9. Remove or archive the folder

Confirm nothing useful remains only inside the folder: the tracker's Notes routed, `implementation-notes.md` consumed, the design's lasting parts moved. Then propose one, with the reason:

- **Delete** the folder: the default when the steps above carried out everything worth keeping.
- **Archive** it to `$ACTIVE_WORK_ROOT/archive/<item>/`: when something in it is worth keeping and belongs in no project document. Set `status: finished` in the item document and record the reason in its body.

Act only on the developer's answer.

## 10. Commit and hand off

1. Run `/post-agentic-work-review` over this stage's code changes, if it made any, and the project's validation; report the results.
2. Show the changes grouped by step and ask for the OK to commit. With it, make the closing commit on the item's work branch (`Close the <item> plan`, with the body saying what moved where); tests and instrumentation may go in their own commit first when they are a coherent change of their own.
3. Hand off:
   - A single-merge item: its merge prep has run, so report that the branch is ready for the developer's merge request and that its description is the developer's; `/mr-challenge` can question it once written.
   - A multi-merge item: point at `/workflow-merge-prep` for the item's last merge.
   - Where the policy defines a long-term tracker, consolidation creates and closes no tracker artifacts.

Nothing in this conversation is needed afterwards: recommend `/clear`. Deleting the work branch after its merge is the developer's.

## Boundaries

- Consolidation does not execute, design or break down. Open work is moved, declined or left open, never finished here, and delivered work is never reopened.
- It never merges, never writes to the protected branch, and never writes the merge request description.
- It deletes, moves or archives nothing without the developer's answer, and leaves no reference to a path it removed.
- State is read from the tracker; what the item delivered is verified against the code before the development status claims it.

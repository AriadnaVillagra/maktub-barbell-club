---
name: workflow-merge-prep
description: Merge-preparation stage of a piece of work, run once per merge. Makes a merge-ready branch something a reviewer can understand before the merge request is opened - integrated with its target, cleaned, reviewed as a whole and verified - and closes its entry on the tracker. Use once a task or item is merge-ready, before the MR is opened. When the moment fits, suggest it and ask before running it.
argument-hint: <item name> [afk]
---

# Workflow Merge Prep

Take a branch that execution left merge-ready and make it something a reviewer can learn from: current with its target, free of trial and scaffolding, reviewed as a whole, and understood well enough that the developer can write the MR from it. The aim is that whoever reviews the merge understands what it introduces, not a smaller diff.

**Input:** the item's work branch at a merge-ready point that passes validation on its own: a task's merge, a single-merge item's one merge, or a multi-merge item's last merge after consolidation. Do not assume cleanup, simplification or whole-diff review has run; assume it has not.
**Output:** the same branch, integrated with its target, cleaned, reviewed and verified, with its merge-level entry closed on the tracker, ready for the developer to open the MR. It never writes the MR description and never writes to the protected branch.

## Parameters

Resolve before anything else.

- **`$WORKFLOW_POLICY`**: read it and none of its linked files except the tracker's states. Its Roles section resolves the merge configuration, the protected branch, the merge-prep checklist, the validation commands, the model tiers, the unattended-run rules and the long-term tracker.
- **The item folder**: `$ACTIVE_WORK_ROOT/<item>`.
- **The branch and its target.** The item's work branch, and the merge target on the item document. Merge prep creates no branch except a staged task branch (step 8). If the current branch is not the work branch, switch to it.
- **The merge base**: the newest staged task branch not yet merged into the target, or the target when there is none, as the policy's staging section says. Every diff below is against it.
- **Review effort**: one step above the highest `suggested_effort` among the merge's issues, as the policy's merge-prep checklist maps it. Execution only lowers a suggestion on its own, so this stays above what actually ran.
- **`afk`**: whether this run is unattended, from the last argument; attended by default. Unattended, write the policy's marker unless the calling run already holds one, follow its unattended-run rules, and delete the marker at the end if this run wrote it. The hand-off still stops for the developer.
- **Usage budget**: ask, as one multiple-choice question, whether what remains covers this whole stage. If it does not, stop before changing anything.

## 1. Integrate the target

Bring the target into the branch before touching anything else (`git merge <target>`, with the developer's OK when attended). When the merge base is a staged branch, skip this step: the chain is integrated at its bottom, and the target's changes would otherwise show in this diff. Cleanup on a stale base wastes effort and can hide a conflict as a clean deletion.

Resolve textual conflicts. Then look for silent breakage: changes on the target that compile against this branch but break its assumptions, such as a changed signature reached through an overload, an altered default, a moved invariant, or an interface member this branch's implementation does not provide. Build and run the validation on the integrated branch. It must pass here before cleanup begins.

## 2. Establish the boundary

Diff the branch against the merge base (`git diff <merge base>...HEAD`) and take that as the full set of changes this stage works on. Every edit below is confined to it; code the branch did not touch is left alone.

## 3. Clean for reading

Two passes, both within the boundary:

- **Trial and dead code:** commented-out experiments, debug output, temporary asserts, unused locals and functions the branch introduced, and scaffolding that never landed.
- **Comments to intent:** delete comments that restate the code or narrate iteration; keep only those that explain a non-obvious why, as `development.md` says.

Run the validation again. Removing supposedly dead code is where behaviour is lost silently, so this run proves the cleanup changed nothing.

## 4. Review the whole

Run the policy's merge-prep checklist over the boundary: the whole-diff review at the review effort, the self-review pass, and the security review where the checklist calls for it. Run the tools it names; do not build a second reviewer around them. Reviewing the whole merge at once catches what per-entry review could not see.

Address the findings. A finding outside the boundary, or one that would change the design, is not fixed here: it is surfaced as discovered work, as `/workflow-execute` describes, and the developer decides. Unattended, it goes in the report. After any code change, run the validation again before moving on.

## 5. Verify the seams

Check the boundary against the seams the merge-prep checklist names: layer boundaries held, dependencies pointing the way the architecture rule says, documentation updated for any system whose documented behaviour changed. Integration and cleanup are where these regress.

## 6. Surface the notes

On a multi-merge item's last merge, consolidation has run and may have removed the item folder: with no folder, skip this step and the tracker part of step 7, and commit only this stage's code changes.

Read `implementation-notes.md` from the item folder. Cleanup has removed most of what was learned from the code by design, so this file is the channel that carries it to the reviewers. Bring it to the developer as material for the MR, alongside the diff. If it is absent or empty, nothing was worth carrying, and that is fine. It stays in the folder for consolidation.

Remove any other working notes in the item folder that no later stage reads.

## 7. Close the entry on the tracker

Where the merge is a merge-level entry's: if every child is `done`, mark the entry `done` and run the close sweep; otherwise leave it and report which children are open, since merge prep does not finish them. Where that completes a review-level entry, mark it `review`. Set nothing above that. Where the merge has no merge-level row (a single-merge item), check that every entry below the item is `done`, report any that is not, and add the tracker's merge-prep note.

Commit this stage's changes on the branch, as `version-control.md` says (unattended, without asking), so the tracker's marks reach the target with the merge.

## 8. Hand off

The branch is ready. The developer writes the MR description; offer `/mr-challenge` to question it once written, and never write it, draft it or leave one ready to paste. On request, help them navigate the diff and explain what changed and why, in the conversation.

- The merge is always the developer's, whatever the target.
- Where more of the item remains, ask whether the developer will merge before the next task or wants it staged. To stage, cut the staged task branch at the work branch's head, under the name the policy gives it (with the name's approval when attended), and report it as the merge request's source, based on the merge base. Unattended, stage without asking.
- Where the policy defines a long-term tracker, its artifact is not marked done here: done means merged into the intended target, and that move is the developer's.

Unattended, end with the report: the branch, what each phase changed, the validation results, the review findings left open, and that the MR description is waiting for the developer.

## Boundaries

- Merge prep does not design, break down or execute. It readies a finished branch and stops.
- It assumes cleanup and whole-diff review have not run, and runs them here.
- It closes only the branch's own merge-level entry on the tracker, and touches no other level except moving a completed review-level entry to `review`.
- It never authors the MR description.
- It never writes to the protected branch, and merges nothing except the target into the work branch.
- Every edit is confined to the branch's diff against its merge base.
- The validation runs again after every step that touches code.

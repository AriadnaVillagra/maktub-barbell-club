# Progress Tracking

Each item has one tracker, `progress.md`, in its folder. It is the only source of what to do next: execution reads state from it and never reconstructs state from the documents beneath an entry.

## Format

```markdown
# Progress: <item>

Branch: `<item>`

| Id | Title | State | Blocked by | Commit |
|---|---|---|---|---|
| story-01 | Project list | in-progress | | |
| task-01-01 | List query | done | | |
| issue-01-01-01 | Repository method | done | | a1b2c3d |
| task-01-02 | List screen | refined | | |
| issue-01-02-01 | Empty state | blocked | ext: design-system Table missing | |
| story-02 | Project detail | stub | | |

## Notes

- 2026-11-26: decision taken during execution, one line each.

## Test steps

Only for an item whose top level is the task level, which has no task document to hold them.
```

- One row per entry, in id order. Nesting is read from the id.
- `Commit` is filled for commit-level entries only: the short hash of the entry's commit. A merge-level entry has no hash of its own.
- `Notes` records decisions taken during execution that no document holds yet. Consolidation moves them to their permanent place.
- A merge with no merge-level row (a single-merge item) records its merge prep as a note: `merge-prep: <branch> <date>`. It tells execution and consolidation that merge prep has run.

## States

| State | Means |
|---|---|
| `stub` | Named, with nothing refined beneath it yet. |
| `refined` | Its document is written and it can be taken. |
| `in-progress` | Claimed. The claim is written before the work is dispatched. |
| `blocked` | It cannot proceed. `Blocked by` says why. |
| `review` | Review level only: every child is done and the developer's review is pending. |
| `done` | Finished. For a review-level entry, only the developer moves it from `review` to `done`. A merge-level entry is marked `done` by merge prep, on its own branch, so the mark reaches the target with the merge. |

A child waiting for a sibling that is still open is not blocked: it is next. Sibling order comes from the parent's concurrency section, not from the tracker.

## Blockers

- `Blocked by` points backwards: at the entry ids that must finish first, or at an outside cause written as `ext: <cause>`.
- **Close sweep:** when an entry is done, remove its id from every `Blocked by` list, and return each entry left with an empty list to the state it held before it was blocked.

## Catching up

Merges and reviews happen outside the skills, so the tracker can fall behind. Before selecting work, execution reads the tracker as it stands on the item's work branch. A merge-level entry still `in-progress` whose children are all `done` there was merged without merge prep: mark it `done` and run the close sweep. A review-level entry whose children are all `done` goes to `review`. Nothing above that is set: a review-level entry's `done` is the developer's.

## Ownership

Only the main conversation (the coordinator) edits `progress.md`. No subagent touches it.

# Progress Tracking

Each item has one tracker, `progress.md`, in its folder. It is the only source of what to do next: execution reads state from it and never reconstructs state from the documents beneath an entry.

## Format

```markdown
# Progress: <item>

Branch: `<item>`

| Id | Title | State | Blocked by | Commit |
|---|---|---|---|---|
| story-01 | Project list | in-progress | | |
| task-01-01 | List query | done | | a1b2c3d |
| issue-01-01-01 | Repository method | done | | |
| task-01-02 | List screen | refined | | |
| issue-01-02-01 | Empty state | blocked | ext: design-system Table missing | |
| story-02 | Project detail | stub | | |

## Notes

- 2026-11-26: decision taken during execution, one line each.
```

- One row per entry, in id order. Nesting is read from the id.
- `Commit` is filled for tasks only: the short hash of the task's commit.
- `Notes` records decisions taken during execution that no document holds yet. Close moves them to their permanent place.

## States

| State | Means |
|---|---|
| `stub` | Named, with nothing refined beneath it yet. |
| `refined` | Its document is written and it can be taken. |
| `in-progress` | Claimed. The claim is written before the work is dispatched. |
| `blocked` | It cannot proceed. `Blocked by` says why. |
| `review` | Stories only: every task is done and the developer's review is pending. |
| `done` | Finished. For a story, only the developer moves it from `review` to `done`. |

A child waiting for a sibling that is still open is not blocked: it is next. Sibling order comes from the parent's concurrency section, not from the tracker.

## Blockers

- `Blocked by` points backwards: at the entry ids that must finish first, or at an outside cause written as `ext: <cause>`.
- **Close sweep:** when an entry is done, remove its id from every `Blocked by` list, and return each entry left with an empty list to the state it held before it was blocked.

## Ownership

Only the main conversation (the coordinator) edits `progress.md`. No subagent touches it.

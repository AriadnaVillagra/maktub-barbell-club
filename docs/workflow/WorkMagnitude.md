# Work Magnitude

Magnitude is the highest ladder level a piece of work needs. It decides which levels the item has (see [WorkArtifacts.md](WorkArtifacts.md)).

## Scale

| Magnitude | Fits when | Typical signs |
|---|---|---|
| `no-op` | One of the no-op conditions in WorkArtifacts.md holds. | Already built, declined, blocked, debt, or a direct change. |
| `task` | One commit a reviewer reads in one sitting delivers the whole thing. | One part of the project; no decision that could reshape later work. |
| `story` | Several commits, one outcome the developer can try. | Crosses several parts of the project toward a single outcome. |
| `plan` | Several outcomes, each worth reviewing on its own. | A roadmap phase or a feature where finishing one part may change the design of the next. |

Take the smallest magnitude that fits. Size by the outcome, not by the number of files.

## Preliminary and confirmed

- `/workflow-prep` records a **preliminary** magnitude from the research.
- `/workflow-design` challenges it as scope and impact settle, and records the **confirmed** magnitude.
- Breakdown and execution never change it.

## Promotion

When a level will not fit inside its parent, the work stops at that point:

- An issue that will not fit in its task.
- A commit-level entry that will not fit in one reviewable commit.
- A merge-level entry that will not fit in one MR a reviewer can evaluate.
- A story that will not fit in one review.

Report what does not fit and return to `/workflow-design` to re-size. Never stretch a level past its definition to absorb the overflow, and never rename what is already written.

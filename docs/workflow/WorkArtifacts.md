# Work Artifacts

The work policy (`WORKFLOW_POLICY`). Every `/workflow-*` skill resolves its locations, levels, names and documents from this file, and reads only the linked files its step needs:

- [WorkMagnitude.md](WorkMagnitude.md): how big a piece of work is.
- [ProgressTracking.md](ProgressTracking.md): the tracker and its states.
- [DesignInterrogation.md](DesignInterrogation.md): design questions and the design document.
- [StoryTemplate.md](StoryTemplate.md), [TaskTemplate.md](TaskTemplate.md), [IssueTemplate.md](IssueTemplate.md): level documents.

The agent rules in `.claude/rules/` apply throughout. Where this policy and a rule disagree, the rule wins and the disagreement is reported.

## Roles

The skills name what they work with by role, never by level, file or model name. This section resolves each role. A project that changes its ladder, its documents or its models edits this policy and its templates, not the skills.

### Levels

| Role | Level | Is |
|---|---|---|
| Item | plan | The piece of work as a whole, on its own work branch. |
| Review level | story | Ends in a human review; the point where the design may be re-evaluated. |
| Merge level | task | Ends in one merge of the work branch into the merge target, readied by `/workflow-merge-prep` and opened by the developer. |
| Commit level | issue | Ends in exactly one commit on the branch it merges from. |
| Execution level | issue | What one agent executes in one sitting; records a suggested model and effort, and an execution mode. |

[The ladder](#the-ladder) defines each level. An item's top level is the highest its magnitude reaches. [Merge configuration](#merge-configuration) says which levels may hold the merge and commit roles.

### Documents

| Role | Resolves to |
|---|---|
| Item document | `item.md` ([Item folder](#item-folder)) |
| Findings | `findings.md` |
| Design notes | `notes.md` |
| Design document | `design.md`, sections in [DesignInterrogation.md](DesignInterrogation.md) |
| Design review | The adversarial review `/workflow-design` runs on the written design, on the strong tier |
| Implementation notes | `implementation-notes.md`: what the code will not carry but a reviewer should know |
| Design questions | [DesignInterrogation.md](DesignInterrogation.md) |
| Tracker | `progress.md`, format and states in [ProgressTracking.md](ProgressTracking.md) |
| Level documents and their templates | `stories/`, `tasks/`, `issues/`; [StoryTemplate.md](StoryTemplate.md), [TaskTemplate.md](TaskTemplate.md), [IssueTemplate.md](IssueTemplate.md) |
| Magnitude scale and promotion | [WorkMagnitude.md](WorkMagnitude.md) |

Tracker states (`stub`, `refined`, `in-progress`, `blocked`, `review`, `done`) are the tracker's vocabulary: the skills name them directly.

### Project

| Role | Resolves to |
|---|---|
| Validation | The commands the project's `CLAUDE.md` lists to build, check and test it. Where it lists none, ask. |
| Protected branch | `main`. No agent writes to it, by commit or by merge, attended or not. |
| Default merge target | `main`. Prep confirms the item's merge target with the developer and records it on `item.md`. |
| Project documents | Roadmap, development status, decisions, troubleshooting, debt register and documentation root, as the project's `CLAUDE.md` names them. Where it names no debt register, report debt as prose and ask before creating one. |
| Merge-prep checklist | [Merge prep](#merge-prep). |
| Correctness stakes | [Correctness stakes](#correctness-stakes). |
| Unattended-run rules | [Unattended runs](#unattended-runs). |
| Long-term tracker | None. This project aligns no item to an outside tracker, so every long-term-tracker step is skipped. |
| Story review types | None. A story's `Review judges` section says what its review looks at. |
| Breakdown rules | None beyond the templates. |
| Version-control rule | `version-control.md` |
| Subagent rule | `subagents.md` |
| Development rule | `development.md` |

## Stages

| Skill | Takes | Leaves |
|---|---|---|
| `/workflow-prep` | A statement of intent | `item.md` + `findings.md`, or a no-op resolution |
| `/workflow-design` | `item.md` + `findings.md` | `design.md` and a confirmed magnitude, or a no-op resolution |
| `/workflow-breakdown` | `design.md` | `progress.md` and the level documents |
| `/workflow-execute` | `progress.md` | One commit per commit-level entry, the tracker kept true, `implementation-notes.md`, merge-level entries brought to merge-ready |
| `/workflow-merge-prep` | A merge-ready branch, once per merge | The same branch integrated with its target, cleaned, reviewed and verified, its merge-level entry closed on the tracker, ready for the developer's MR |
| `/workflow-consolidate` | An item whose merge-level entries are all done and whose stories are reviewed | Open entries resolved, lasting content in the project documents, the whole item reviewed when it took more than one merge, assumptions locked by tests, scaffolding retired, the folder deleted or archived |

Support skills: `/post-agentic-work-review` (self-review before reporting a commit-level entry done) and `/mr-challenge` (questions on the developer's MR description, also called by merge prep).

Every `/workflow-*` skill takes `afk` as a last argument for an [unattended run](#unattended-runs).

## Locations

| Location | Path | Holds |
|---|---|---|
| Proposed work | `BACKLOG_ROOT` (default `docs/backlog`) | Items not yet taken up, one folder each. |
| Resolved proposals | `$BACKLOG_ROOT/done/` | No-op resolutions: one file per item, with the evidence. |
| Active work | `ACTIVE_WORK_ROOT` (default `.plans`) | Items in progress, one folder each. |
| Archive | `$ACTIVE_WORK_ROOT/archive/` | Finished items kept for a stated reason. |

## The ladder

`plan → story → task → issue`

| Level | Is | Delivers |
|---|---|---|
| Plan | The item itself. It has no document of its own: `item.md`, `design.md` and `progress.md` are the plan. | One work branch named after the item, cut from its merge target. |
| Story | An outcome the developer can try and judge on its own: a flow, a feature or component working end to end, a set of documents. | A human review. This is the point where the design may be re-evaluated, not only continued. |
| Task | A coherent change that leaves the project passing its validation. | What its role says: one commit as the commit level, one MR as the merge level. |
| Issue | The smallest unit one agent executes in one sitting. | Its part of its task's commit, or its own commit when it is the commit level. A subagent may also commit inside its worktree (see `subagents.md`). |

An item occupies the ladder from its magnitude down. A `plan` item has stories, tasks and issues. A `story` item has tasks and issues, and so on.

## Merge configuration

The merge and commit levels are a project choice made here, never in a skill. Two configurations are supported:

Whatever the configuration, an item lives on one work branch `<item>`, cut from its merge target at intake. Every commit lands on it, and each merge takes the work branch into the merge target. The branch survives each merge and is removed by the developer after the item's last one.

| Configuration | Merge level | Commit level | Merges |
|---|---|---|---|
| Item merge | plan | task | One, at the end: every item is a single-merge item. |
| Task merge (current) | task | issue | One per task, then one last merge after consolidation. |

Whatever the configuration, the item's top level must not sit below the merge level. An item whose top level is the merge level is a **single-merge item**: its work branch merges once (a `task` item under task merge, every item under item merge). Any other item is a **multi-merge item**: its work branch merges once per merge-level entry, and once more after consolidation.

### Staging

A task's merge normally lands before the next task starts, because a merge request follows its branch's head and would pick up the next task's commits. When the developer wants to work ahead of the merges (a story testable only as a whole, or merges that have to wait), merge prep stages each readied task instead: it cuts `<item>--<task id>` at the work branch's head, that branch becomes the task's merge request, and execution carries on on `<item>`. Each staged branch builds on the one before it, so they merge in order as a chain, and each merge request diffs against the previous staged branch while that one is unmerged.

The merge base of a merge prep is therefore the newest staged branch not yet merged, or the merge target when there is none. Because each merge lands in the target, the diff against that base is always the part no earlier merge prep reviewed.

### Branch kinds

| Kind | Branches | Created by | Deleted by |
|---|---|---|---|
| Protected | `main` | — | No agent. |
| Work branch | `<item>` | `/workflow-prep` | The developer, after the item's last merge. |
| Staged task branch | `<item>--<task id>` | `/workflow-merge-prep`, when staging | Anyone with `git branch -d` once merged; git refuses while it holds unmerged work. |
| Temporary | Subagent worktree branches (`worktree-...`) | The harness | The agent, once their commits are integrated. Never pushed. |

Execution creates no branch except temporary ones.

## Item folder

```text
$ACTIVE_WORK_ROOT/<item>/
├── item.md                  name, magnitude, merge target, base commit, purpose
├── findings.md              evidenced current state (prep)
├── notes.md                 design working notes, deleted once the design review is settled
├── design.md                the settled design
├── progress.md              the tracker
├── implementation-notes.md  what execution learned that the code will not carry (execute appends, merge prep surfaces, consolidate consumes)
├── stories/
├── tasks/
└── issues/
```

`item.md` frontmatter:

```yaml
---
name: <item>
magnitude: <preliminary|confirmed> <task|story|plan>
status: <proposed|active|finished>
merge_target: <branch the item's work merges into; the default merge target unless the developer names another>
base: <commit the work branch was cut from; consolidation reviews the whole item from it>
phase: <roadmap phase number, if the work belongs to one>
---
```

Its body says what the work is for, in a short paragraph. Nothing that changes while the work is carried out.

`phase` optionally links the item to a phase of the project's roadmap document (named in the project's `CLAUDE.md`, like the other project documents), so the progress tracker can group it. Omit it when the project has no roadmap or the work is outside it.

## Naming

- **Item:** kebab-case noun phrase of at most four words (`standards-manager`, `theme-selector`). The work branch has the same name.
- **Staged task branches** (see [Staging](#staging)): `<item>--<task id>`, for example `theme-selector--task-01-02`. Not `<item>/<task id>`: git cannot hold a branch `<item>` and a branch under `<item>/` at once.
- **Level documents:** the id, then a kebab-case slug: `story-01-project-list.md`, `task-01-02-list-query.md`, `issue-01-02-03-empty-state.md`.
- **Ids:** two digits per level, starting at the item's top level. In a `story` item, tasks are `task-01`, `task-02` and issues are `issue-01-01`.
- Ids are stable and never reused or renumbered.

## Lifecycle

1. **Intake.** `/workflow-prep` confirms the merge target, creates the work branch `<item>` from it, records its base commit, and creates `$ACTIVE_WORK_ROOT/<item>/` on that branch. If the work comes from `$BACKLOG_ROOT/<item>/`, Claude moves it into `$ACTIVE_WORK_ROOT` in the same step and rewrites every reference to the old path. Branches and commits follow `version-control.md`.
2. **Design** and **breakdown** add their documents to the folder, each committed on the work branch. Before the first execution, the developer merges the plan into the merge target, so the plan is on the target the work lands in.
3. **Execution.** Each finished commit-level entry is one commit on the work branch. When every child of a merge-level entry is done, it is merge-ready. When all the tasks of a story are done, the story waits for the developer's review.
4. **Merge prep.** `/workflow-merge-prep` runs once per merge: it readies the work branch for the developer's MR (or stages it), and closes its merge-level entry on the tracker. A single-merge item's one merge prep runs before consolidation.
5. **Consolidation.** `/workflow-consolidate` closes the item, whatever its size; it is the only stage that removes or archives the item folder. For the smallest item (one commit, one merge) it is short: little to move and no whole-item review. It resolves every open entry, moves whatever outlives the work into the project documents, reviews the whole item and retires scaffolding when the item took more than one merge (a single merge's prep already saw the whole item), locks the item's assumptions with tests, updates the development status and roadmap, and proposes deleting the folder (the default when nothing is worth keeping) or archiving it to `$ACTIVE_WORK_ROOT/archive/<item>/` with the reason recorded in `item.md`. It acts only on the developer's explicit answer. A multi-merge item's work branch then goes through merge prep once more for its last merge.

## No-op conditions

A request may resolve without being executed. That is the developer's decision: the skill presents the condition and its evidence, and writes the resolution below only on the developer's word, on the branch they name. Removing the item (its folder and work branch) is the developer's, by hand; where the plan was already merged into the target, they revert it or delete it in a closing change. Each condition's resolution:

| Condition | When | Resolution |
|---|---|---|
| `already-exists` | The need is already met. | `$BACKLOG_ROOT/done/<item>.md` citing the files that meet it. |
| `declined` | The developer decides not to do it. | `$BACKLOG_ROOT/done/<item>.md` with the reason. |
| `blocked` | It depends on a foundation the developer keeps out of this work. | A backlog item for the foundation (or a reference to the existing one) and `$BACKLOG_ROOT/<item>/item.md` naming it as the blocker. |
| `debt` | The obstacle is technical debt, not missing work. | An entry in the debt register, or prose if the project has none. |
| `direct` | Smaller than a task: a single obvious change. | Done directly, outside the workflow. |

## Fan-out

`WORKFLOW_FANOUT` in `.claude/settings.json`:

| Value | Meaning |
|---|---|
| `allowed` | Subagents may be dispatched. Default. |
| `ask` | Ask before each dispatch. |
| `off` | Everything runs in the main conversation. |

`subagents.md` governs every dispatch.

## Unattended runs

A skill invoked with `afk` as its last argument runs unattended. The developer is away, so the run proceeds through routine authorizations on its own and stops only at a hard gate. Attended runs are unchanged.

**The marker.** At the start of an unattended run, a skill that runs git operations unattended (`/workflow-execute`, `/workflow-merge-prep`) writes `.claude/afk.local.json` (not versioned); the other stages stop at their first content decision and need none:

```json
{ "item": "<item>", "expires": "<ISO 8601 time, at most 12 hours ahead>" }
```

It deletes the marker when the run ends, whether the run finished or stopped at a gate. The command hook reads the marker and allows, while it is unexpired, the git operations below on the item's branches only: `<item>` and `<item>--...`. Only a skill the developer invoked with `afk` writes the marker; nothing else creates or extends it.

**Routine: proceeds without waiting.**

- The usage-budget question: the run proceeds and stops cleanly at the end of the current task.
- Authorizing the dispatch of a wave or a breakdown layer, and the stated cost of verification batches.
- Staging a readied task on its staged task branch, so the run can take the next task.
- Committing on the work branch, one commit per commit-level entry, with a message as `version-control.md` describes.
- Bringing the merge target into the work branch (`git merge <target>`).
- Deleting temporary branches and worktrees once their commits are integrated, and staged task branches once merged (`git branch -d`).
- Asking whether the last task's manual test steps were run: the run proceeds and lists every task whose manual test steps are still pending in its final report.
- Taking up the next task once one is finished, until a hard gate, the end of the budget or the marker's expiry.
- Lowering a child's suggested model and effort. Raising one is never routine.
- Work a subagent did beyond its brief: kept out of the commit, stashed under the child's id and reported, without stopping.

**Hard gates: the run stops, reports and waits, even unattended.**

- Any write to the protected branch, by commit or by merge. The hook denies it regardless.
- `push`, `pull`, `reset`, and merging a merge request on the remote.
- The MR description, which is the developer's.
- Content decisions: the prep checkpoint, the design convergence and every design-review concern, naming the top layer and confirming each breakdown layer, and confirming what consolidation moves, deletes or archives.
- An `HITL` issue.
- A review-level entry reaching `review`: its review is the developer's.
- Discovered work, a promotion, a deviation from the design, and a run with nothing left runnable.
- Anything the other rules gate: installing or removing dependencies, `.env` files, starting the application, destructive operations outside the item's branches.

At a hard gate the run finishes what is coherent, deletes the marker, and ends with a report: what landed, the gate it stopped at and what it needs, and the manual test steps still pending.

## Merge prep

What `/workflow-merge-prep` runs over the work branch, on its diff against the merge base (see [Staging](#staging)):

| Check | How |
|---|---|
| Whole-diff review | `/code-review` over the diff against the merge base, at one effort level above the highest `suggested_effort` among the merge's issues: low → medium, medium → high, high → xhigh. Never max unless the developer asks for it. |
| Self-review pass | `/post-agentic-work-review` rules for comments and the project rules, over the same diff. |
| Validation | Every command the project's `CLAUDE.md` lists under Verify, after the build. |
| Seams | The layer boundaries in the architecture rule (`architecture.md`) hold; dependencies point the way it says; new behaviour that changes a documented system is reflected in `docs/architecture/`. |
| Security | `/security-review` only when the diff touches secrets, credentials, external connections or input from outside the application. |

## Correctness stakes

The failures this project most has to guard against, which consolidation aims instrumentation and tests at:

- An external integration failing or returning partial data while the dashboard shows it as current.
- Persisted state or configuration from an earlier version that no longer loads.
- A multi-step action that stops halfway and leaves the integrated tools inconsistent.

## Model and effort

The skills name a tier; this table resolves it.

| Tier | Work | Model | Effort |
|---|---|---|---|
| Light | Locate and report, conformance checks, mechanical edits | `haiku` | low |
| Standard | An ordinary issue within one part of the project | `sonnet` | medium |
| Strong | Changes across parts of the project, architectural changes, security, top-layer documents, verifying load-bearing claims | `opus` | high |

Choose by what a mistake would cost, not by how much text the job produces. An error the next gate would catch takes the cheapest tier that can do the job; one that would propagate into everything derived from it takes a stronger one. State the choice when dispatching.

## Writing standard

- Artifacts are written in English, like the code.
- Each document is read cold by someone who was not in the conversation.
- Refer to a document; never restate it. Name the rule that governs a change by its file (`development.md`), not by paraphrasing it.
- Short over complete: a section with nothing to say is omitted unless its template marks it mandatory.

## Context economy

Tokens are a cost to minimise. A skill reads this file and only the linked files its step needs; a subagent brief carries only the parts of a document that bear on its job; rules the project already loads are followed, never re-read. Delegation that would re-read what the main conversation already holds is done in place.

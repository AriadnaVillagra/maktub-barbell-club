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
| Item | plan | The piece of work as a whole: one branch, one MR. |
| Review level | story | Ends in a human review; the point where the design may be re-evaluated. |
| Commit level | task | Ends in exactly one commit on the item's branch. |
| Execution level | issue | What one agent executes in one sitting; records a suggested model and effort. |

[The ladder](#the-ladder) defines each level. An item's top level is the highest its magnitude reaches.

### Documents

| Role | Resolves to |
|---|---|
| Item document | `item.md` ([Item folder](#item-folder)) |
| Findings | `findings.md` |
| Design notes | `notes.md` |
| Design document | `design.md`, sections in [DesignInterrogation.md](DesignInterrogation.md) |
| Design questions | [DesignInterrogation.md](DesignInterrogation.md) |
| Tracker | `progress.md`, format and states in [ProgressTracking.md](ProgressTracking.md) |
| Level documents and their templates | `stories/`, `tasks/`, `issues/`; [StoryTemplate.md](StoryTemplate.md), [TaskTemplate.md](TaskTemplate.md), [IssueTemplate.md](IssueTemplate.md) |
| Magnitude scale and promotion | [WorkMagnitude.md](WorkMagnitude.md) |

Tracker states (`stub`, `refined`, `in-progress`, `blocked`, `review`, `done`) are the tracker's vocabulary: the skills name them directly.

### Project

| Role | Resolves to |
|---|---|
| Validation | The commands the project's `CLAUDE.md` lists to build, check and test it. Where it lists none, ask. |
| Default branch | The branch the version-control rule protects (`main`). |
| Project documents | Roadmap, development status, decisions, debt register, documentation root, design intent location and glossary (the project's domain terms and the words to avoid), as the project's `CLAUDE.md` names them. Where it names no debt register, report debt as prose and ask before creating one. |
| Version-control rule | `version-control.md` |
| Subagent rule | `subagents.md` |
| Development rule | `development.md` |

## Stages

| Skill | Takes | Leaves |
|---|---|---|
| `/workflow-prep` | A statement of intent | `item.md` + `findings.md`, or a no-op resolution |
| `/workflow-design` | `item.md` + `findings.md` | `design.md` and a confirmed magnitude, or a no-op resolution |
| `/workflow-breakdown` | `design.md` | `progress.md` and the level documents |
| `/workflow-execute` | `progress.md` | One commit per task on the plan branch |

Support skills: `/post-agentic-work-review` (self-review before reporting a task done) and `/mr-challenge` (questions on the developer's PR description).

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
| Plan | The item itself. It has no document of its own: `item.md`, `design.md` and `progress.md` are the plan. | One branch named after the item, cut from `main`, and one MR at the end, opened by the developer. |
| Story | An outcome the developer can try and judge on its own: a flow, a feature or component working end to end, a set of documents. | A human review. This is the point where the design may be re-evaluated, not only continued. |
| Task | A coherent change that leaves the project passing its validation. | Exactly one commit on the plan branch. |
| Issue | The smallest unit one agent executes in one sitting. | Its part of the task's commit. It has no commit of its own on the plan branch; a subagent may commit inside its worktree (see `subagents.md`). |

An item occupies the ladder from its magnitude down. A `plan` item has stories, tasks and issues. A `story` item has tasks and issues, and so on.

## Item folder

```text
$ACTIVE_WORK_ROOT/<item>/
├── item.md          name, magnitude, purpose
├── findings.md      evidenced current state (prep)
├── notes.md         design working notes, deleted once design.md exists
├── design.md        the settled design
├── progress.md      the tracker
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
phase: <roadmap phase number, if the work belongs to one>
---
```

Its body says what the work is for, in a short paragraph. Nothing that changes while the work is carried out.

`phase` optionally links the item to a phase of the project's roadmap document (named in the project's `CLAUDE.md`, like the other project documents), so the progress tracker can group it. Omit it when the project has no roadmap or the work is outside it.

## Naming

- **Item:** kebab-case noun phrase of at most four words (`standards-manager`, `theme-selector`). The branch has the same name.
- **Level documents:** the id, then a kebab-case slug: `story-01-project-list.md`, `task-01-02-list-query.md`, `issue-01-02-03-empty-state.md`.
- **Ids:** two digits per level, starting at the item's top level. In a `story` item, tasks are `task-01`, `task-02` and issues are `issue-01-01`.
- Ids are stable and never reused or renumbered.

## Lifecycle

1. **Intake.** `/workflow-prep` creates `$ACTIVE_WORK_ROOT/<item>/`. If the work comes from `$BACKLOG_ROOT/<item>/`, Claude moves it into `$ACTIVE_WORK_ROOT` in the same step and rewrites every reference to the old path.
2. **Design** and **breakdown** add their documents to the folder.
3. **Execution.** The first task creates the branch `<item>` from `main`. Each finished task is one commit, made under the rules in `version-control.md`. When all the tasks of a story are done, the story waits for the developer's review.
4. **Close.** When every entry is done, Claude:
   - Proposes moving whatever outlives the work (design intent that is still true, decisions, terms the work introduced or redefined) into the project documentation, such as `DECISIONS.md`, the architecture docs or the glossary.
   - Updates the project's development status document.
   - Proposes either deleting the folder (the default when nothing is worth keeping) or moving it to `$ACTIVE_WORK_ROOT/archive/<item>/` with the reason recorded in `item.md`.
   - Acts only on the developer's explicit answer.

## No-op conditions

A request may resolve without being executed. Each condition leaves exactly these artifacts:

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

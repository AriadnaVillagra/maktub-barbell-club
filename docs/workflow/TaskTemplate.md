# Task template

File: `tasks/task-NN-MM-<slug>.md` (ids start at the item's top level; see WorkArtifacts.md)

```markdown
---
id: task-NN-MM
title: <title>
level: task
parent: <story id, or the item for a story-sized item>
---

## Change
<!-- mandatory: the coherent change this task makes, narrowed from its parent -->

## Done means
<!-- mandatory: one commit that passes the project's validation, plus the task-specific result -->

## Excludes
<!-- mandatory: what is left to sibling tasks -->

## Concurrency
<!-- written by the breakdown pass that derives this task's issues: which issues may run together and which wait on a sibling -->

## Test steps
<!-- mandatory once the task is executed: setup, numbered steps with expected results (negative cases included), teardown -->
```

Rules:

- State only what the parent does not.
- A task always ends in exactly one commit on the plan branch.

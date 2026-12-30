# Issue template

File: `issues/issue-NN-MM-KK-<slug>.md`

```markdown
---
id: issue-NN-MM-KK
title: <title>
level: issue
parent: <task id>
suggested_model: <haiku|sonnet|opus>
suggested_effort: <low|medium|high>
mode: <AFK|HITL>
---

## Where
<!-- mandatory: the files, modules or documents the change lands in. Point at them; never reproduce them -->

## Must be true after
<!-- mandatory: the checkable result -->

## Constraints
<!-- conditional: the rules and decisions that bind the change, named by file or id (development.md, ADR-019) -->

## Closed decisions
<!-- conditional: decisions already taken that the executor must not reopen -->

## Done means
<!-- mandatory: what the executor shows when it finishes (the project's validation, output, acceptance shown) -->

## Human step
<!-- mandatory when mode is HITL: the act a person has to perform or judge, and why an agent cannot stand in for it -->
```

Rules:

- Carry only what cannot be read off the material it changes.
- An issue contributes to its parent's commit, or ends in exactly one commit when it is the commit level (see Merge configuration in WorkArtifacts.md).
- `mode` is a property of the change, decided at breakdown: `AFK` where an agent can carry it to done unattended, `HITL` where done needs a person in the loop (a visual judgement, a credential, a manual run against a real service).
- The suggested model and effort follow the table in WorkArtifacts.md. They are a starting point for the executor, not a binding assignment.

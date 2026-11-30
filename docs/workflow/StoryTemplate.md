# Story template

File: `stories/story-NN-<slug>.md`

```markdown
---
id: story-NN
title: <title>
level: story
parent: <item>
---

## Outcome
<!-- mandatory: what the developer can try when this story is done, narrowed from design.md -->

## Done means
<!-- mandatory: the observable result that passes review -->

## Review judges
<!-- mandatory: what the developer looks at in the review, and what would reopen the design -->

## Excludes
<!-- mandatory: what is deliberately left to other stories -->

## Concurrency
<!-- written by the breakdown pass that derives this story's tasks: which tasks may be taken together and which wait on a sibling -->
```

Rules:

- State only what `design.md` does not. Refer to it; never restate it.
- Do not anticipate or summarise the tasks beneath.

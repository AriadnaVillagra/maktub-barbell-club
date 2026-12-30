---
name: workflow-prep
description: Conception stage of a piece of work. Establishes what is true today, what is being asked for, and whether the work should proceed at all. Use when a feature, problem, metric or improvement is first raised, before any design. When the moment fits, suggest it and ask before running it.
argument-hint: <what you want to change> [afk]
---

# Workflow Prep

Establish the gap between the project as it is and the state the request describes, size it roughly, and either leave a researched starting position on record or resolve the request as work that will not be executed.

**Input:** a statement of intent. It says what someone wants to be true and nothing reliable about what has to change.
**Output:** the item's work branch holding an item folder with the item document and the findings; or a no-op resolution; or an account of what blocked the research where a gate question could not be answered.

## Parameters

Resolve before anything else, silently where the project establishes them, asking only on genuine absence.

- **`$WORKFLOW_POLICY`**: read it and, of the files it links, only the magnitude scale. It gives the magnitude scale, the documents and their names, the naming scheme, the merge configuration, the no-op conditions, the unattended-run rules and the model tiers. If it is unset, ask for it; if the project has no policy, say so and stop.
- **`$BACKLOG_ROOT`** and **`$ACTIVE_WORK_ROOT`**: the proposed-work and active-work locations, with the defaults the policy states.
- **Project documents**: the roadmap, the debt register and the documentation root, as the policy's Roles section says to resolve them. Without a debt register, blocking debt is reported as prose.
- **Default merge target** and **long-term tracker**: from the policy's Roles section. Where the policy defines no long-term tracker, skip every step that mentions it.
- **`$WORKFLOW_FANOUT`**: whether research may be delegated to subagents, as the policy defines its values.
- **`afk`**: whether this run is unattended, from the last argument; attended by default. Unattended, follow the policy's unattended-run rules. Prep's checkpoint is a content decision, so an unattended prep researches, presents the checkpoint as its report, and stops there.
- **Usage budget**: ask, as one multiple-choice question, whether what remains covers this whole stage. If it does not, stop before writing anything.

Choose every subagent's tier by what it costs to be wrong, as the policy's model table says, and state the model and effort when dispatching.

## 1. Intake

Gather only what is needed to know what to search for.

1. Record the stated intent close to as given. Do not refine it, improve it or propose a solution shape.
2. Ask whether existing material is being worked from: a proposed item, a debt entry, a design document, a prior discussion.
3. Ask at most what is needed to make the request searchable, for example which part of the project it concerns when the phrasing does not say.

Existing material is a starting point, never a resumption, and is re-checked in research like anything else.

## 2. Research

Read until the gate questions are answered with file-level evidence, then stop. Answering them from three files is a complete research step.

**Gate questions:**

1. **Does this already exist?** Search for what was described. If found, is it the right shape, and does it meet the stated need? A yes is a no-op candidate.
2. **What does it depend on that the project lacks?** Name the missing foundation, if any, in terms of what exists today.
3. **Is there a clear starting point?** A change with no identifiable first point of contact with the material it changes is not ready. Material is whatever the work delivers in: code, content, documentation, configuration or a prototype alike.
4. **Can it be named confidently** under the policy's naming scheme? If the name will not come, research is not finished.

**Sweeps, in parallel with the above:**

- `$BACKLOG_ROOT`, its resolved proposals and `$ACTIVE_WORK_ROOT`, for work that touches this. Report every relation found, not only an exact match: the same work already proposed, partial overlap, a prerequisite that must land first, something this would block. There may be several.
- The debt register, for entries that obstruct the change.
- The documentation root and the decisions document, for stated intent this change would contradict or fulfil.

**Fan-out.** The sweeps run in the main conversation: they search known locations. Where fan-out is allowed, delegate the code research as two dispatches: locating what exists and where on the light tier, judging whether it is the right shape and meets the need on the standard tier. Without fan-out, research in the main conversation and keep the reading narrow.

Do not begin designing a solution.

## 3. Checkpoint

Present in the conversation, not on disk:

1. **Current state**, with the evidence behind it. Cite files.
2. **The gap** between that and what was asked for.
3. **What the sweeps found**, by relation.
4. **A preliminary magnitude**, stated as preliminary and taken as the smallest that fits.
5. **The proposed name**, checked against what the sweeps returned from both work locations, the existing branches, and anything else the project uses to name work in progress. The work branch takes the same name.
6. **The merge target**: the policy's default merge target unless the developer names another branch.
7. **The roadmap phase** it belongs to, if the project has a roadmap and the work sits in it.

Where research found a missing foundation, ask the question that decides the outcome: is closing that gap part of this work? A yes usually raises the magnitude. A no makes this a no-op blocked on the foundation.

If a gate question could not be answered, say which and stop. Give the developer a short account of what is missing, carrying the evidence the research did establish, not only the obstruction's name. Create nothing.

State which step follows and why: a no-op goes to 4b, naming the policy's no-op condition reached; anything else goes to 4a. Where the research supports a no-op but the developer's account does not, say so and let them decide.

Wait for confirmation or correction. The developer's confirmation of the name and the merge target is the authorization `version-control.md` asks for to create the work branch.

## 4a. The work proceeds

1. Create the work branch from the confirmed merge target, under the confirmed name, and switch to it. Note the commit it was cut from: it is the item's base.
2. Create the item folder in `$ACTIVE_WORK_ROOT` under the same name. If the work came from `$BACKLOG_ROOT`, move it in the same step and rewrite every reference to the old path, as the policy's lifecycle says.
3. Write the two documents the policy assigns to conception, under the names it gives them:
   - **The item document**: the fields the policy defines (the name, the preliminary magnitude, the status, the merge target, the base commit, the roadmap phase if any) and what the work is for. Nothing that will change while the work is carried out. Where the policy defines a long-term tracker and research already identified the container this item hangs under, record its key as the policy says; this never blocks.
   - **The findings**: the evidenced current state, the intent as given, the gap, everything the sweeps returned, and known blockers written as outside causes (`ext: <cause>`). Written to be read cold by someone who was not present for the research.
4. Commit the folder on the work branch, as `version-control.md` says.

Write nothing else: not the design, not any level of the breakdown and not the tracker.

## 4b. The work is a no-op

Nothing has been written to disk at this point, and no work branch exists.

The no-op is the developer's decision. Present the resolution the policy prescribes for the condition named at the checkpoint, every artifact it calls for and no others, and write it only on the developer's word, on the branch they name.

- A resolution that references something existing (a proposed item, a debt entry, a dependency) names it by its identifier instead of restating it.
- A new debt register entry outlives the item and is read by people without this context: where fan-out is allowed, delegate it to the strong tier; otherwise write it in place. Either way, it is the last thing prep does.

Where an item folder already exists from earlier work on this request, tell the developer it is no longer needed once its material is distilled into the resolution, and leave its removal to them.

## Boundaries

- Prep establishes what is true now and whether to proceed. It does not interrogate the desired change; that is design.
- It moves work from `$BACKLOG_ROOT` only on the developer's confirmation at the checkpoint, and never decides on its own that work is or is not taken up.
- It creates the work branch only after the checkpoint's confirmation, and never writes to the protected branch.
- When an item comes back with a specific gap named in its findings, re-enter at research against that gap alone. Do not restart intake.

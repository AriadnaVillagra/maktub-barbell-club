---
name: workflow-design
description: Design stage of a piece of work. Settles what should be true when it is done, what has to change to get there, and how it is accepted, then has the written design challenged by a clean-context review. Use once an item has its item document and findings, before breakdown. When the moment fits, suggest it and ask before running it.
argument-hint: <item name> [afk]
---

# Workflow Design

Turn a researched starting position into a settled design: what should be true when the work is done, what has to change to get there, and what accepting it means. Or conclude that the work will not be executed.

**Input:** an item folder in `$ACTIVE_WORK_ROOT` holding the item document and the findings. If either is missing, say so and ask whether to proceed on the developer's own account or have it established first; that account then stands in for the evidence, and its claims go to verification rather than into the design as fact. Do not survey the project to replace it.
**Output:** the design document, reviewed, and a confirmed magnitude on the item document, committed on the work branch; or a no-op resolution.

## Parameters

Resolve before anything else.

- **`$WORKFLOW_POLICY`**: read it and, of the files it links, only the design questions and the magnitude scale. Its Roles section resolves the documents this skill names (item document, findings, design notes, design document, design review), the design questions with the families and the required sections of the design document, the magnitude scale, the no-op conditions, the unattended-run rules and the model tiers. If the policy does not establish the question families, ask for them and do not improvise a set.
- **`$BACKLOG_ROOT`** and **`$ACTIVE_WORK_ROOT`**: the proposed-work and active-work locations.
- **Project documents**: the decisions document, the documentation root and the debt register, as the policy's Roles section says to resolve them.
- **`$WORKFLOW_FANOUT`**: whether verification and the design review may be delegated to subagents, as the policy defines its values.
- **`afk`**: whether this run is unattended, from the last argument; attended by default. Interrogation needs the developer, so an unattended design says so and stops without writing anything.
- **Usage budget**: ask, as one multiple-choice question, whether what remains covers this whole stage. If it does not, stop before writing anything.

Choose every subagent's tier by what it costs to be wrong, as the policy's model table says, and state the model and effort when dispatching.

## 1. Orient

Check that the current branch is the item's work branch; if it is not, switch to it, and if it does not exist, stop and ask. Read the item document and the findings. Do not re-establish what they already record.

Before asking anything, note privately: parts of the intent that state a wish rather than a checkable state, scope boundaries never stated, decisions presented as obvious, and claims the findings do not cover.

Open the design notes in the item folder, in two parts: one section per question family, then the list of required design document sections with a status each (`settled`, `short`, `parked`). The notes are kept through the design review and deleted when it is settled.

## 2. Interrogation

Cover every family the policy defines, in its order. Depth within a family is judgement; visiting it is not. A family with nothing to settle is recorded in the notes as visited with that outcome, never passed over silently.

Stop at the later of two points: every required section can be written without inventing anything, and a round has passed that only restated answers already given.

- Ask 2 to 4 questions per round from the family in hand, as multiple choice with the recommended option first. Prefer questions whose answer changes the shape of the work over ones that add detail to a shape already agreed.
- Open questions while the shape is still moving; closed confirmations once it has settled.
- Where the findings already answer part of a family, state the answer and ask for confirmation instead of asking open.
- Where a family holds no question whose answer could change the design, do not invent one. State the conclusion and what it was drawn from, specific enough to disagree with, and ask for agreement. Disagreement reopens the family as an ordinary round.
- When an answer contradicts an earlier one or the findings, state the contradiction and ask which side holds.
- Challenge the magnitude on the item document as the scope and impact families move it.
- Park a question the developer cannot answer as a deliberately open question, recorded with what it holds up; its section then counts as written. State every parking at convergence, and never park to close a family that was not pressed.
- After three rounds on one family without settling, put the remaining gaps to the developer as a decision: press further or park them.
- Rewrite the notes at the end of every round: per family, what is settled and what is open; then the sections list with each status.

Do not decompose the work, order it, or name files and symbols.

## 3. Verification

Verify the factual claims interrogation raised that the findings do not cover. Do not accept them.

- A claim one lookup settles is checked in the main conversation. Anything wider is delegated, related claims batched into one subagent rather than one each, and nothing else is read in the main conversation.
- Locate-and-report checks take the light tier. A claim about how something behaves, or whether existing behaviour meets a need, takes the standard or strong tier. For a claim the whole design rests on, two independent light checks beat one strong one: two can disagree, one model cannot disagree with itself.
- Where the batch exceeds a handful of subagents, say what will run and what it costs, and wait.
- Without fan-out, name the claim to the developer and ask them to confirm it or authorise the check. Never proceed on an unverified claim.
- Report contradictions between a claim and the project as they are found, and return to interrogation on anything they reopen.
- A contradiction that invalidates the recorded current state is not repaired here. Name the gap, stop, and report that the findings have to be re-established before the design can continue.

## 4. Converge

Restate in the conversation, not yet on disk, every section the policy requires of the design document, in its order, plus the magnitude the work now warrants and the reason if it moved. Do not restate a subset.

State which step follows: 5b where interrogation concluded the work should not proceed, naming the policy's no-op condition; otherwise 5a. Wait for confirmation. A correction goes back to interrogation or verification; it is not patched into a draft.

## 5a. The work proceeds

Write the design document into the item folder with every section the policy requires, to be read cold by someone who was not present for the interrogation. Fill each from what interrogation settled or the findings say, inventing nothing. A section that cannot be written from interrogation is a family not covered deeply enough: return to interrogation. One that cannot be written from the findings is a current state to re-establish (see verification).

Describe changes by the parts of the project and the interfaces they touch, and the nature of each change. Keep the relations between them in the kinds the policy distinguishes: a change that must merely exist before another, apart from a change whose design holds only while an earlier one turns out as intended. No ordering of the work, no slicing, no file or symbol inventory, no code.

Record the confirmed magnitude on the item document, replacing what it held. Keep the design notes for the review and leave the findings in place. Then go to step 6.

## 5b. The work is a no-op

The no-op is the developer's decision. Present the resolution the policy prescribes for the condition named at convergence, every artifact it calls for and no others, and write it only on the developer's word, on the branch they name.

- A new debt register entry outlives the item and is read by people without this context: where fan-out is allowed, delegate it to the strong tier.

Then tell the developer the item folder and the work branch are no longer needed. Removing them is theirs, by hand, and so is reverting the plan if it was already merged into the target.

## 6. Design review

The design document now exists, so have it challenged by a reviewer that took no part in the interrogation: the review tests the document, not the reasoning that produced it. Dispatch one clean-context subagent on the tier the policy's Roles section gives the design review. Without fan-out, run the pass in the main conversation and say plainly that it cannot be fully independent.

Give it the design document, the findings and the design notes, and nothing of this conversation; it must not search outside the repository. It returns specific concerns, not rewrites, on three things:

- **Fidelity:** decisions the interrogation settled that the document lost or softened, and commitments the document makes that neither the interrogation nor the findings support.
- **Internal consistency:** sections that contradict one another: a desired state at odds with a constraint, an acceptance that does not match the outcome, an open question answered elsewhere.
- **Project-context conflict:** the design against the findings, the existing structure, other active items the findings named, and any recorded intent, decision or debt it would violate.

Put each concern to the developer. Nothing is applied without their decision, with no exception for an obvious fix. A fidelity or consistency gap returns to interrogation; a project-context conflict returns to verification; a concern the developer judges unfounded is recorded in the notes as considered and dismissed, not dropped.

When every concern is resolved:

- Delete the design notes.
- Commit the design document and the item document on the work branch, as `version-control.md` says.

Write nothing else: not any level of the breakdown and not the tracker.

## Boundaries

- Design never moves work between `$BACKLOG_ROOT` and `$ACTIVE_WORK_ROOT`, and never decides whether work is taken up.
- Design does not survey the project. It verifies specific claims raised in interrogation and has the written design reviewed before it is settled.
- It never writes to the protected branch.

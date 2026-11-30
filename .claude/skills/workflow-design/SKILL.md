---
name: workflow-design
description: Design stage of a piece of work. Settles what should be true when it is done, what has to change to get there, and how it is accepted. Use once an item has its item document and findings, before breakdown. When the moment fits, suggest it and ask before running it.
argument-hint: <item name>
---

# Workflow Design

Turn a researched starting position into a settled design: what should be true when the work is done, what has to change to get there, and what accepting it means. Or conclude that the work will not be executed.

**Input:** an item folder in `$ACTIVE_WORK_ROOT` holding the item document and the findings. If either is missing, say so and ask whether to proceed on the developer's own account or have it established first; that account then stands in for the evidence, and its claims go to verification rather than into the design as fact. Do not survey the project to replace it.
**Output:** the design document and a confirmed magnitude on the item document, or a no-op resolution.

## Parameters

Resolve before anything else.

- **`$WORKFLOW_POLICY`**: read it and, of the files it links, only the design questions and the magnitude scale. Its Roles section resolves the documents this skill names (item document, findings, design notes, design document), the design questions with the families and the required sections of the design document, the magnitude scale, the no-op conditions and the model tiers. If the policy does not establish the question families, ask for them and do not improvise a set.
- **`$BACKLOG_ROOT`** and **`$ACTIVE_WORK_ROOT`**: the proposed-work and active-work locations.
- **Project documents**: the design intent location, the debt register and the glossary, as the policy's Roles section says to resolve them.
- **`$WORKFLOW_FANOUT`**: whether verification may be delegated to subagents, as the policy defines its values.
- **Usage budget**: ask, as one multiple-choice question, whether what remains covers this whole stage. If it does not, stop before writing anything.

Choose every subagent's tier by what it costs to be wrong, as the policy's model table says, and state the choice when dispatching.

## 1. Orient

Read the item document and the findings. Do not re-establish what they already record.

Before asking anything, note privately: parts of the intent that state a wish rather than a checkable state, scope boundaries never stated, decisions presented as obvious, claims the findings do not cover, and terms that are missing from the glossary or used against it.

Open the design notes in the item folder, in two parts: one section per question family, then the list of required design document sections with a status each (`settled`, `short`, `parked`). The notes are deleted when the design document is written.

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

Then:

- Record the confirmed magnitude on the item document, replacing what it held.
- Delete the design notes. Leave the findings in place.
- If the design intent will outlive the work, say so and recommend moving it to the design intent location. Terms the design introduced or redefined are recommended for the glossary the same way. The move is the developer's call.

Write nothing else: not any level of the breakdown, not the tracker, not the branch or workspace.

## 5b. The work is a no-op

Resolve against the no-op condition named at convergence, producing every artifact the policy prescribes for it and no others.

- A new debt register entry outlives the item and is read by people without this context: where fan-out is allowed, delegate it to the strong tier.
- An account for the developer to carry to their team is evidenced, not impressionistic.

Then tell the developer the item folder is no longer needed and leave its removal, and any decision to stage or escalate, to them.

## Boundaries

- Design never moves work between `$BACKLOG_ROOT` and `$ACTIVE_WORK_ROOT`, and never decides whether work is taken up.
- Design does not survey the project. It verifies specific claims raised in interrogation.

---
name: workflow-breakdown
description: Breakdown stage of a piece of work. Derives the executable levels beneath a settled design and opens the tracker that carries them. Use once the design document exists and before any implementation. When the moment fits, suggest it and ask before running it.
argument-hint: <item name> [afk]
---

# Workflow Breakdown

Break a designed item into the levels beneath it, one layer at a time, with the developer confirming each layer before the next is started.

**Input:** an item folder in `$ACTIVE_WORK_ROOT` holding the item document with a confirmed magnitude, the design document and the findings. Without the design document, report that the work is not designed and stop.
**Output:** the tracker, the documents of the top layer, and those of any layer refined beneath them this session, committed on the work branch. Layers left unrefined are a valid end state.

Everything written here traces back to the design or to the layer above it. What cannot be traced goes back to design rather than being invented here.

## Parameters

Resolve before anything else.

- **`$WORKFLOW_POLICY`**: read it and, of the files it links, only the tracker's format and states, the magnitude scale and the templates of the levels this session writes. Its Roles section resolves every role this skill names: the levels (including which hold the merge and commit roles), the documents, the templates, the tracker, the naming scheme, the model tiers, the story review types, the breakdown rules and the long-term tracker. Never improvise a definition the policy gives. Where the policy says a role is none, skip every step that uses it. If the policy is unset, ask for it.
- **The item folder**: `$ACTIVE_WORK_ROOT/<item>`, resolved once as an absolute path and passed to every subagent that writes a document. A subagent cannot find where its work goes and must not be left to guess.
- **`$WORKFLOW_FANOUT`**: whether work may be delegated to subagents, as the policy defines its values.
- **`afk`**: whether this run is unattended, from the last argument; attended by default. Unattended, follow the policy's unattended-run rules: dispatch authorizations proceed, and naming the top layer and confirming each layer are hard gates, so an unattended run ends at the first of them with the layer presented in its report.
- **Usage budget**: ask, as one multiple-choice question, whether what remains covers this stage. If it does not, stop before writing anything.

Pick each subagent's tier by what a mistake would cost, as the policy's model table says, and state the model and effort when dispatching.

## 1. Orient

Look for an existing tracker first. If there is one, the item has been broken down before and its entries and names are settled: skip steps 2 to 4 and enter step 5 at the shallowest layer whose entries have nothing beneath them.

Check that the current branch is the item's work branch; if it is not, switch to it, and if it does not exist, stop and ask. Read the item document, the design and the findings in full.

Where the policy defines a long-term tracker, the item must be bound to its container before it is decomposed, as the policy's mapping says; do not name the top layer until it is.

Work out, without writing anything yet:

- Which levels the item's magnitude occupies, and which of them hold the merge and commit roles. If the item's top level sits below the merge level, the policy's merge configuration says how it is delivered.
- What kinds of deliverable the design implies. Read its consequential impact too, not only what has to change; the policy's scale does not privilege one kind of deliverable over another.
- Which changes have to come before others, keeping two relations apart. **Ordering**: one change simply has to be in place first. **Contingency**: a later change is shaped by an earlier one and holds only if that one turns out as intended.
- Which questions the design left open, and what each one holds up. These are blockers that exist before any work starts.

If the design is missing a section the policy requires, or has one that cannot be used, name it and stop.

## 2. Name the top layer

The top layer is the set of documents at the item's top level. Nothing sits above it but the design, which each member narrows.

This step settles the members and their order. It writes nothing and touches nothing below them.

- Judge each candidate against its level's definition and against one question: what is true after this alone that is not true now? No answer means the candidate sits at the wrong level.
- When the top layer is the review level, a candidate must also discharge a contingency the design records, not merely sit at an ordering boundary. It fails on either condition alone. A boundary drawn where the design records ordering only belongs one level down.
- A single member carries the whole design and narrows nothing; it says so plainly instead of inventing a narrower framing, and this step confirms the magnitude rather than decomposing.
- Order follows the design's ordering relations first, then the earliest discharge of contingency.

Present the members, the reason for each boundary and their order. Wait for confirmation.

## 3. Open the tracker

Only when step 1 found none; an existing tracker is never rewritten here.

Write it in the format the policy defines, with the branch set to the item name and every top-layer entry as a `stub`. Only the main conversation ever edits the tracker.

## 4. Write the top layer

One subagent per document, clean context, on the strong tier: every layer beneath inherits from these documents. This holds when the layer has one member too.

Give each subagent the item folder path, the document's id and name, the level's template, only the parts of the design bearing on it, and the boundary and order settled in step 2. When the document is at the review level and the policy defines story review types, also give it those, so it records the review type its template asks for. It writes that one document and nothing else: not the tracker, the design or the findings, and it must not search outside the repository. A section describing how its children relate cannot be written yet; it is left for the pass that derives them, as the template says.

Each returns the title it settled on, what done means, and anything it could not derive. Run the conformance check, mark the entries `refined`, present the layer and wait. Once it is confirmed, align it to the long-term tracker where the policy defines one.

## 5. Refine one layer down

Repeat per layer until the execution level, or until the developer stops. Where the item occupies more than two levels, ask how far to go rather than assuming the leaves.

1. Say how many parents will be dispatched and what that costs, and wait for authorization, per layer. A layer too wide to review in one sitting is dispatched and gated in batches.
2. One subagent per parent, clean context. Give it the item folder path, the parent document and its id, only the parts of the design bearing on it, the level's template, the naming scheme, the breakdown rules that apply to this level, and that it must not search outside the repository. The folder path says where to write; it is not an invitation to read the folder. When the children are at the execution level, also give it the model table and the meaning of the two execution modes, so each child records a suggested model and effort and its mode (`AFK` where an agent can carry it to done unattended, `HITL` where done needs a person, with the human step). The model is a starting recommendation for the executor, not an assignment; the mode is a property of the change, decided here and not at execution.
3. Pick the tier by depth: the cheapest that can hold the level definition (standard for the commit level, light or standard for the execution level). A thin parent is fixed in the parent, not by raising the tier.
4. Each subagent numbers and writes its own children under its parent's id, and nothing else: not the tracker, the design, the findings or another parent's documents. Two parents cannot collide, and the parents' order already fixes the layer's.
5. Judge a child by its level's definition and by whether its delivery reads on its own to whoever receives it. Splitting a child to keep it small, at the cost of it no longer reading on its own, is a boundary in the wrong place.
6. Without fan-out, refine parents one at a time in the main conversation and keep the reading narrow.

A layer with a single parent is still dispatched and still gets its sibling dependencies worked out; only the cross-parent reconciliation is skipped.

Each subagent returns one entry per child: id, the change it delivers, what done means, its blockers, the suggested model, effort and mode at the execution level, and anything it could not derive; plus anything of the parent it could not decompose at all. The drafts are not read back beyond the conformance check.

A subagent that cannot derive part of its layer stops at the gap instead of inventing across it. Its parent stays a `stub` with the gap recorded as an outside blocker, the rest of the layer carries on, and the gaps are reported together at the gate as a return to design.

Run the conformance check, then reconcile in the main conversation:

- Two children under different parents describing the same change.
- A change the design named that no child claims.
- A boundary two children both cross.
- A blocker under one parent that another parent does not know about.
- A breakdown rule from the policy that the layer does not follow.
- Which siblings depend on each other. Work it out from what each child needs in place before it starts, not from the order they came back in, and do not assume a chain. Write it into each parent's concurrency section. It does not go on the tracker: a child waiting on an open sibling is next, not blocked.

Present the layer and wait. Then update the tracker: entries that now have children become `refined`, entries still without them stay `stub`, and blockers found during the layer go on the entries they block. Align the layer to the long-term tracker where the policy defines one.

## 6. Commit

At the end of the session, commit the tracker and the documents written this session on the work branch, as `version-control.md` says. Report which layers remain unrefined.

Once the layers needed to start are refined, ask the developer to merge the plan into the merge target before the first execution, as the policy's lifecycle says. The merge is theirs.

## Conformance check

Mechanical, over every document a subagent writes, at every layer: the document matches its level's template on frontmatter, identity and mandatory sections (including the mode and, for an `HITL` issue, its human step), and `parent` names the document it was dispatched under, or the item for the top layer. A failing document goes back to the subagent that wrote it; it is not fixed in the main conversation.

Where a level has no template, check it against the rules below instead:

- A document states only what its parent does not. It refers upward, never restates, and never anticipates or summarises the level below.
- Every document says what done means, in the terms its level delivers in.
- A level that carries a review says what that review judges. A level that decomposes says what it excludes and, once its children exist, which may be taken together.
- The execution level points at the material it changes and never reproduces it: where the change lands, what must be true afterwards, the constraints on it and the decisions already closed.
- Name the rules that govern a change by their file, not by describing them. A document short because it assumed knowledge the project does not load is incomplete, not minimal.

## Promotion halts breakdown

If a level will not fit inside its parent, stop, name what does not fit, and follow the policy's promotion rules. Do not correct the magnitude, amend the design, rename anything already written, or let a level grow past its definition to absorb the overflow.

## Boundaries

- Breakdown does not design. It does not reopen decisions the design closed or settle questions it left open.
- It does not assign or revise magnitude.
- The findings stay in the item folder; the policy decides when they go.
- It never moves work between `$BACKLOG_ROOT` and `$ACTIVE_WORK_ROOT`, creates no branch, never writes to the protected branch, and never carries out any part of the work.
- No layer is refined past a gate the developer has not given.

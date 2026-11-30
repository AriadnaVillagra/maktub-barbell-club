# Design Interrogation

How `/workflow-design` questions a piece of work, and what the design document must contain.

## Question families

Visit every family, in this order. Depth is judgement; visiting is not. A family with nothing to settle is recorded as visited, with the conclusion it was drawn from.

| # | Family | Settles |
|---|---|---|
| 1 | Outcome | What is true when the work is done, stated so it can be checked. |
| 2 | Scope | What is in, what is explicitly out, and where the boundary sits. |
| 3 | Behaviour | Who uses it and what they experience: flows, errors, edge states, and any text they read. |
| 4 | Architecture | Which parts of the project's structure and which interfaces change, and which approved decisions it touches. |
| 5 | Data | What the work stores, reads or publishes, and compatibility with what already exists in that form. |
| 6 | Security | What the work may access or expose, secrets, and validation of what it takes in. |
| 7 | Impact | What else changes as a consequence: other parts of the project, documentation, existing behaviour. |
| 8 | Acceptance | How the work is accepted: checks, manual test steps, and whether new tests are wanted (tests are opt-in). |
| 9 | Risks | What could invalidate the design, and the questions left open on purpose. |

Ask questions as multiple choice with the recommended option first, 2 to 4 per round.

## Design document

`design.md` has these sections, in this order. All are mandatory; write "None" rather than omitting one.

1. **Summary**: the work in one paragraph.
2. **Desired state**: what is true when it is done (family 1).
3. **Scope**: in and out (family 2).
4. **Changes**: per part of the project's structure or interface, the nature of the change. No files, symbols, code or ordering of the work.
5. **Relations**: between the changes, kept in two kinds:
   - *Ordering*: one change only has to exist before another.
   - *Contingency*: a later change holds only if an earlier one turns out as intended. A contingency is where a story boundary may go.
6. **Acceptance**: what accepting the work means (family 8).
7. **Closed decisions**: what the interrogation settled, with the reason.
8. **Open questions**: what was parked on purpose, and what each one holds up.
9. **Documentation**: the project documents this work will need to update.
10. **Magnitude**: confirmed magnitude, and the reason if it moved from the preliminary one.

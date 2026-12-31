# What this project does not adopt, and open points

[日本語](not-adopted-and-open-points.ja.md)

This file belongs to the [methodology](README.md).

## What this project does not adopt

| Not adopted | Reason |
|---|---|
| A review by another model that looks for gaps in the acceptance criteria (ACs) | It costs tokens and time on every task, and no measurement shows the benefit. [Step 2](rules.md#find-gaps-while-writing) of the atdd skill looks for the same kinds of gaps while writing. [One reader](rules.md#have-one-reader-check-what-the-sentences-mean) checks only what the sentences mean. |
| Approval at each stage | The atdd skill waits for one approval, the one of the ACs and the BCs (behavior contracts), see [Tell the user where the ACs are and wait for the approval](rules.md#tell-the-user-where-the-acs-are-and-wait-for-the-approval). Apart from it, the skill asks only what the user alone can decide. |
| A risk-tier judgment inside the atdd skill | Leaving it out keeps the atdd skill thin. |
| Calling `/verify` or `/code-review` from the atdd skill | The report ends the atdd skill. See [Running the app and review](../optional-skills/running-and-review.md). |
| A checklist for human verification and steps for pull requests and merging | The report lists what was not verified. The project decides what to do with it. |
| A log of decisions | A point that the request leaves open is a question to the user before the ACs are written, so the agent has no decision of its own to log. A rejected option goes into an ADR (architecture decision record) only when it meets the questions in [When to write a Design Doc or an ADR](../optional-skills/design.md#when-to-write-a-design-doc-or-an-adr). |

Source: Original.

## Open points

| Point | State |
|---|---|
| One read of the request and the spec file by a small model, to list behavior in the request that no AC covers | Not adopted for now. |
| How the report is presented | Plain text for now. |
| A page of its own for a PRD (product requirements document), a Design Doc, a state table, and a screen map | [The page](rules.md#build-a-page-of-the-flow-of-the-task) sums up the PRD and the Design Doc of a task. A page of its own for each of them is decided with the skills that write them. |
| Whether finding gaps while writing finds as many as a separate review | Not checked. |
| Whether naming a skill in the settings works inside the atdd skill itself | Tried with a test plugin only. See [Project settings](reference.md#project-settings). No skill for E2E (end-to-end) Tests exists yet. |
| The parts of the rules for property-based testing (PBT) that no test checks | `tests/skill-pbt.sh` checks the empty implementation, an explicit example, the fixed seed, the search, and its line in the report. It does not check the number of properties, which values the explicit examples hold, the break on purpose for a property that passes against the empty implementation, or the table for failures. These rules are in [the section on PBT](rules.md#check-each-bc-with-pbt). |
| A `Postcondition:` line that holds several conditions | The spec file does not ask for one condition in each line. With the older rules, one run wrote one property for a line with three conditions. Not decided. |
| PBT with sequences of operations | Not tried. |
| Who chooses the test runner or the PBT library after the project agrees to add one | The atdd skill names one candidate in its question. Not decided further. |

# Design

This file belongs to the [optional skills](README.md).

A Design Doc describes the design of one task: the boundaries that change and the options that lost.
An ADR (architecture decision record) holds one decision, its context, and its consequences.

## When to write a Design Doc or an ADR

| Question | If yes |
|---|---|
| 1. Does the task create or change a module boundary, a data shape, or a connection to an outside system? | Write a Design Doc. |
| 2. Does the task include a decision that is hard to reverse later? | Write a Design Doc, and put the decision in an ADR. |
| 3. Are there two or more realistic options, and does the choice change the design of other parts? | If only this question is yes and there is one decision, write an ADR only. |

If the answer to all three is no, write nothing.
What to write when only question 3 is yes and the task holds two or more decisions is an [open point](open-points.md).

Why: Most tasks need no design record, and a required Design Doc for a small change is waste.
The three questions pick out the cases where a later reader will need the reasoning.

Source: Original for the three questions.
Related outside views: [Ubl 2020][ubl] puts at the center of the decision "whether the solution to the design problem is ambiguous".
[Costa 2026][costa] asks a design document to "Capture intent, hard-to-reverse decisions, and shared context" and to "Sketch boundaries, not implementations". It is an opinion piece without data.
The [Rust RFC process][rustrfc] sends bug fixes through the normal pull request workflow and asks only "substantial" changes to go through a design process.

## What a Design Doc contains

| Item | Content |
|---|---|
| Background | What the reader must know to follow the design. |
| Goals and non-goals | If a PRD (product requirements document) exists, point to it and do not copy. |
| Design | The boundaries that change: modules, data shapes, connections to outside systems. No implementation steps. |
| Alternatives | Each option that lost, with the reason it lost. |
| Open points | Questions that are not answered yet. |

Why: The implementation changes during the task, and the boundaries are what a reviewer needs to judge.

Source: External parts.
[Ubl 2020][ubl] uses the sections "Context and scope", "Goals and non-goals", "The actual design", "Alternatives considered", and "Cross-cutting concerns", and says design docs do not follow a strict guideline for content.
This project leaves out the section on cross-cutting concerns and adds open points.

## What an ADR contains

| Item | Content |
|---|---|
| Title | A short name for the decision. |
| Status | One of `Proposed`, `Accepted`, and `Superseded`. |
| Context | The forces at play. The options that were compared go here. |
| Decision | The one decision that was made. |
| Consequences | What becomes easier and what becomes harder. |

Rules:

- Write one decision in one ADR.
- When a Design Doc is written, still put each hard-to-reverse decision in an ADR. The Design Doc points to the ADR and does not copy the reasons.

Why: The Design Doc is deleted when the task ends, so the decisions and reasons that must last go into ADRs.

Source: External for the format. [Nygard 2011][nygard] defines the five items and writes that each record describes "a single decision".
Nygard puts the status after the decision. The order here, with the status second, is the order of the headings in the template of [adr-tools][adrtools].
Nygard lets a later ADR mark an earlier one as "deprecated" or "superseded". Using superseded alone is original, so that one word names one state.
External parts for using both: the [GitLab handbook][gitlab] recommends adding ADRs as subpages and linking them from a decision section of the design document.

## Where design records live and how long

| Record | Place | Lifetime |
|---|---|---|
| ADR | One folder for the project, numbered in sequence. Do not reuse a number. Name the file `<number>-<short-title>.md`, such as `0001-round-half-up.md`. | Keep it and do not rewrite it. To reverse a decision, write a new ADR and mark the old one as superseded, with a link. |
| Design Doc | The file `docs/issues/<number>/design-doc.md`, in the folder of the issue of the task. When the task names no issue, the folder takes a short name of the task. A working file for the task. No number. | Delete it in the commit that completes the task. State at the top that it is a working file. The Git history keeps it. |

If the project already has a place for these records, follow the project.

- When no folder of the project holds an ADR, use `docs/adr/`.
- When two or more folders hold ADRs, ask the user which one to use.
- Write the number of the first ADR with four digits. Write a later number with as many digits as the highest number in the folder has.

Why: Decisions cut across issues and outlive them, so ADRs do not go into the folder of an issue. A Design Doc is written for one task, so it goes into the folder of the issue of that task, next to the PRD.
After the task, the current state lives in the spec files and the code, and the lasting reasons live in the ADRs. A Design Doc that nobody updates would contradict them.

Source: External for ADRs. [Nygard 2011][nygard] keeps ADRs in the repository under sequential numbers that are not reused, and keeps a reversed decision marked as superseded. [Fowler, ADR][fowleradr] writes that an accepted ADR "should never be reopened or changed - instead it should be superseded".
The file name of an ADR follows the records that [adr-tools][adrtools] keeps for itself, such as `0001-record-architecture-decisions.md`. Its default folder is `doc/adr`.
The default folder `docs/adr/`, asking the user when two or more folders hold ADRs, and the place and the name of the Design Doc are original.
Deleting the Design Doc is original, and the outside sources recommend the opposite. [Ubl 2020][ubl] writes "It is strongly recommended to update the design doc" when the design changes, and observes that in practice "changes are often isolated into new documents". The [GitLab handbook][gitlab] asks to keep the document current because agents use it as context.

## Connection to the atdd skill

- Run the design-doc skill after the PRD and before the atdd skill, which writes the tests and implements the task.
- The design-doc skill can also be run during implementation, when a decision that meets one of the three questions comes up.
- Do not keep a log of decisions. Ask the user what a person must decide. Put a rejected option in an ADR only when it meets the three questions.

Source: Original.

[ubl]: https://www.industrialempathy.com/posts/design-docs-at-google/ "Malte Ubl, Design Docs at Google, 2020-07-06"
[costa]: https://www.lucasfcosta.com/blog/design-docs "Lucas Fernandes da Costa, Design docs considered harmful, 2026-02-17"
[rustrfc]: https://rust-lang.github.io/rfcs/ "The Rust RFC Book, Introduction"
[nygard]: https://www.cognitect.com/blog/2011/11/15/documenting-architecture-decisions "Michael Nygard, Documenting Architecture Decisions, 2011-11-15"
[fowleradr]: https://martinfowler.com/bliki/ArchitectureDecisionRecord.html "Martin Fowler, Architecture Decision Record, 2026-03-24"
[gitlab]: https://handbook.gitlab.com/handbook/engineering/architecture/workflow "GitLab handbook, Architecture Design Workflow"
[adrtools]: https://github.com/npryce/adr-tools "npryce, ADR Tools, a command-line tool for working with a log of Architecture Decision Records"

# Methodology

[日本語](README.ja.md)

The documents in this folder define how the skills in this repository work and where each rule comes from.
The center is the atdd skill, which runs acceptance test-driven development (ATDD) for one task: it writes the acceptance criteria (ACs) and their tests before the implementation.
It also takes the request of the user to the last step that the project set, such as a commit or a merge. The rules for that are in [Flow](../optional-skills/flow.md).
The skills around it (requirements, design, UI and state, running the app, review) are optional.
The documents in [optional-skills](../optional-skills/README.md) define them.

## Contents

- [Terms](terms.md): the terms that every file uses.
- [Rules of the atdd skill](rules.md): the rules, each with its reason and its source.
  - [Why ATDD](rules.md#why-atdd)
  - [Scope](rules.md#scope)
  - [Step 1: Classify the task](rules.md#step-1-classify-the-task)
  - [Step 2: Write the ACs](rules.md#step-2-write-the-acs)
  - [Step 3: Write the tests first, then implement](rules.md#step-3-write-the-tests-first-then-implement)
  - [Step 4: Check the completion conditions and report](rules.md#step-4-check-the-completion-conditions-and-report)
  - [What each task type requires](rules.md#what-each-task-type-requires)
  - [When the tests run](rules.md#when-the-tests-run)
- [Reference](reference.md): the format of the spec file, the states of the completion check, and the project settings.
  - [The spec file](reference.md#the-spec-file)
  - [The completion check](reference.md#the-completion-check)
  - [Project settings](reference.md#project-settings)
- [Trial runs of the atdd skill](trial-runs.md): what the atdd skill did on sample projects.
- [What this project does not adopt, and open points](not-adopted-and-open-points.md): what was left out, and what is not decided.
  - [What this project does not adopt](not-adopted-and-open-points.md#what-this-project-does-not-adopt)
  - [Open points](not-adopted-and-open-points.md#open-points)

## How to read these documents

Each group of rules ends with two paragraphs.

- "Why" gives the context and the reason for the rules.
- "Source" says where the rules come from, using the labels below.

| Label | Meaning |
|---|---|
| External | An outside source states the rule. The source is linked. |
| External parts | Outside sources state the parts. The way this project combines them is original. |
| Author's material | A talk or a column by this project's author states the rule. It explains the reasoning. It is not independent evidence. |
| Original | The rule is original to this project. No outside source states it. |

Each source is linked at the place where a "Source" paragraph cites it.
The slide numbers of the talk are the numbers in the transcript on the web page that publishes the slides.

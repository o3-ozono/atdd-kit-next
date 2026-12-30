---
name: design-doc
description: Decides whether a coding task needs a design record and, only if it does, writes a Design Doc, an ADR (architecture decision record), or both. Use this skill before the atdd skill, or during implementation, when a task creates or changes a module boundary, a data shape, or a connection to an outside system, when it includes a decision that is hard to reverse, or when it chooses between realistic options that change other parts. Also use it when the user asks for a Design Doc or an ADR. Do not use it to write code, tests, or acceptance criteria.
argument-hint: "[task]"
---

# Design Doc and ADR

Decide whether one task needs a design record. If it does, write a Design Doc, an ADR, or both.
The task is: $ARGUMENTS

If no task is given above, use the task in the conversation.
If a PRD exists for the task, read it as input. The prd skill writes it to `docs/issues/<issue>/prd.md`.

A Design Doc describes the boundaries that a task changes. It is a working file that lives only during the task.
An ADR is an architecture decision record: one decision with its context and its consequences. It stays in the repository.
The atdd skill takes one coding task from its acceptance criteria to a report, and reads both records as input. This skill works without it.

The skill has four steps.

1. Decide which records the task needs.
2. Write the ADRs.
3. Write the Design Doc.
4. End the turn.

## Rules for the whole skill

Most tasks need no design record, and a Design Doc for a small change is waste. Keep these rules through every step.

1. Write no file other than the Design Doc and the ADRs. Do not change code, tests, settings, or other documents, also when the task asks for a change to the code. The change itself is the work of the step after this skill.
2. Write nothing for a task that needs no design record.
3. Do not wait for approval of a Design Doc or an ADR. Ask the user only what a person must decide.
4. Do not keep a log of decisions. Put a rejected option into an ADR only when the choice meets one of the three questions.

## How to ask

This skill asks the user in two cases: which folder to use when two or more folders hold ADRs, and an open point that a person must decide.
A question inside a long reply is easy to miss, so the way to ask depends on the session.
Before you ask, look through the tools of the session for one that asks the user.

| The session | How to ask |
|---|---|
| Offers a tool for asking the user a question, such as `AskUserQuestion` in Claude Code | Ask with that tool. Write no question in the text of your reply. The user may see only the question while it is open, so say in the call what the question is about. When you ask for the folder of the ADRs, give the path of each folder that holds ADRs as an option. Go on with the answer in the same turn. |
| Offers no such tool | Ask in the text of your reply and end the turn. |

## Step 1: Decide which records the task needs

Answer the three questions from the task.

| Question | Examples |
|---|---|
| 1. Does the task create or change a module boundary, a data shape, or a connection to an outside system? | A new module, a new field in a record, a call to another service. |
| 2. Does the task include a decision that is hard to reverse later? | The shape of stored data, a published API, a data migration. |
| 3. Are there two or more realistic options, and does the choice change the design of other parts? | A way of rounding that other modules must follow. |

| Answers | What to write |
|---|---|
| All three are no. | Nothing. |
| 1 is yes, and 2 is no. | A Design Doc, and no ADR. |
| 2 is yes. | A Design Doc, and one ADR for each decision that is hard to reverse. |
| Only 3 is yes, and the task holds one decision. | One ADR, and no Design Doc. |
| Only 3 is yes, and the task holds two or more decisions. | A Design Doc, and no ADR. |

When the answer to all three questions is no:

- Write no file.
- End the turn with a reply of one or two lines. The first line starts with `No design record:` and gives the reason in a few words.

## Step 2: Write the ADRs

Skip this step when the task needs no ADR.

### Where they live

- Find the ADR folder: the folder of the project that already holds ADRs. An ADR is a Markdown file whose name is a number, a hyphen, and a short title, such as `docs/decisions/0003-prices-in-yen.md`.
- If no folder of the project holds an ADR, use `docs/adr/`.
- If two or more folders hold ADRs, ask the user which one to use.
- Name the file `<number>-<short-title>.md`. The number is 1 greater than the highest number in the folder, also when a lower number is free. Do not reuse a number.
- Write the number with as many digits as the highest number in the folder has, such as `0004` after `0001` and `0003`. The first ADR of a project is `0001`.
- Do not rename or remove an existing ADR.

### Format

```markdown
# <short title of the decision>

## Status

<Proposed, Accepted, or Superseded>

## Context

<The forces at play. The options that were compared go here.>

## Decision

<The one decision that was made.>

## Consequences

<What becomes easier and what becomes harder.>
```

Rules:

- Write one decision in one ADR.
- Use one level-1 heading, the title, and these four headings as the only level-2 headings, in this order.
- Write the status as one of the words `Proposed`, `Accepted`, and `Superseded`, in English in every language. Use `Accepted` when the task states the decision as made, and `Proposed` when a person has yet to decide.
- Do not rewrite an existing ADR. To reverse a decision, write a new ADR.
- When the decision of the new ADR replaces the decision of an existing ADR, so that the existing decision no longer holds, change the lines under `## Status` of the existing ADR to `Superseded by <file name of the new ADR>`. Change nothing else in the existing ADR. Name the replaced ADR in the context of the new ADR.

## Step 3: Write the Design Doc

Skip this step when the task needs no Design Doc.

### Where it lives

- Write the file `docs/issues/<issue>/design-doc.md`.
- When the task names an issue, with `#` and its number or with a link to the issue, `<issue>` is that number: `docs/issues/12/design-doc.md` for `#12`.
- When the task names no issue, `<issue>` is a short name of the task, such as `receipt-storage`. Start it with a letter from `a` to `z`, and use only those letters, digits, and hyphens. Do not ask for an issue.
- If a folder of the task already exists, for example with its PRD, use it.
- The Design Doc has no number. It is deleted in the commit that completes the task, and the Git history keeps it.

### Format

```markdown
# <title of the task>

Working file for this task. Delete it in the commit that completes the task.

## Background

<What the reader must know to follow the design.>

## Goals and non-goals

<If a PRD exists, point to it and do not copy.>

## Design

<The boundaries that change: modules, data shapes, connections to outside systems. No implementation steps.>

## Alternatives

<Each option that lost, with the reason it lost. Write that there is none when no other option was considered.>

## Open points

<Each question that is not answered yet. Write that there is none when nothing is open.>
```

Rules:

- Use these five headings as the only level-2 headings, in this order.
- Keep the line under the title, which says that the file is a working file to delete in the commit that completes the task. Write it in the language of the Design Doc.
- When an ADR holds a decision, give the file name of the ADR in the Design Doc and do not copy the reasons.

## Language of both records

- Write the sentences under the headings in the language that `spec_language` in `.atdd-kit/config.yml` gives, such as `en` or `ja`.
- Without that setting, write in the language of the task. Do not ask about the language, and do not save a setting.
- Keep the headings in English in every language. The reader of a record finds the items by them.
- Talk to the user in the language of the conversation.

## Step 4: End the turn

- Do not ask for approval of what you wrote, and do not ask whether to continue.
- If a point is open that a person must decide, ask about one open point in one question.
- Otherwise end with a reply that lists the path of each file that you created or changed, from the project root, one in each line. An existing ADR whose status you changed is one of them. This reply holds no question and no question mark.

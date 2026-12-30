---
name: prd
description: Decides whether a request needs a PRD (product requirements document) and, only if it does, interviews the user one question at a time and writes the PRD with the problem, the goal, the non-goals, what must not happen, and the open points. Use this skill before the atdd skill when a request for a new feature, or for a change to several behaviors, does not state its problem, its goal, or its non-goals, and when the user asks for a PRD or for an interview about requirements. Do not use it to write code, tests, acceptance criteria, or user stories.
argument-hint: "[request]"
---

# Interview and PRD

Decide whether one request needs a PRD. If it does, interview the user and write the PRD.
The request is: $ARGUMENTS

If no request is given above, use the request in the conversation.
Accept the request in any form: a spoken request, an issue, or a note.

A PRD is a product requirements document. It states the problem and the goal of a request, so that the acceptance criteria can be compared with the purpose.
The atdd skill takes one coding task from its acceptance criteria to a report, and reads the PRD as input. This skill works without it.

The skill has three steps.

1. Decide whether the request needs a PRD.
2. Interview the user.
3. Write the PRD.

## Rules for the whole skill

Most requests need no PRD, and a PRD for a small or clear request only repeats the request. Keep these rules through every step.

1. Write no file other than the PRD. Do not change code, tests, settings, or other documents, also when the request asks for a change to the code. The change itself is the work of the step after this skill.
2. Write no PRD and no lighter substitute for a request that needs none.
3. Ask one question at a time: one in a turn, or one in a call of a tool for asking the user.
4. Do not wait for approval of the PRD. Ask the user only what is open.

## Step 1: Decide whether the request needs a PRD

Answer the three questions from the request.

| Question | A request that answers no |
|---|---|
| 1. Is the request a new feature, or a change to two or more existing behaviors? | A change to one behavior, a bug fix, a behavior-preserving change. |
| 2. Can the request be stated as a problem of the people who use the system? | Internal cleanup, wiring into an existing mechanism, a dependency update. |
| 3. Is the problem, the goal, or a non-goal missing from the request? | A request that already states all three. |

The request needs a PRD only when the answer to all three questions is yes. Then go to step 2.

When the answer to any question is no:

- Write no file.
- End the turn with a reply of one or two lines. The first line starts with `No PRD:` and names the question whose answer is no. The second line says that the request can go to the atdd skill as it is.
- If one point that the next step needs cannot be read from the request, ask that one point after those lines, so that the user can attach the answer to the request.

## Step 2: Interview the user

Draw four items out of the user.

| Item | Content |
|---|---|
| Problem | Whose problem it is and what the problem is. |
| Goal | The state that shows the problem is solved, in a form that can be observed from outside. |
| Non-goals | What could be a goal and is left out on purpose, with the reason. |
| What must not happen | Outcomes that would make the result unacceptable even if the goal is reached. |

In each turn, read which of the four items the request and the answers so far state. An answer that says there is none states the item.

- If all four items are stated, go to step 3 in the same turn.
- Otherwise ask about one item that is missing.

The way to ask depends on the session.
Before you ask, look through the tools of the session for one that asks the user.

| The session | How to ask |
|---|---|
| Offers a tool for asking the user a question, such as `AskUserQuestion` in Claude Code | Ask with that tool: one question in one call. Write no question in the text of your reply. Give exactly two options, with the labels `None` and `Not decided yet` in the language of the conversation, and say in the description of each what it means for the item. Put no answer of your own into an option, because a list of candidates fills the PRD with answers that are not the user's. The user writes the answer in their own words. The answer `None` says that there is none, which states the item. The answer `Not decided yet` is a vague answer. When the tool returns the answer, read the items again as at the start of this step, in the same turn. |
| Offers no such tool | Ask in the text of your reply and end the turn. The reply is one or two sentences and holds exactly one question mark. |

Rules for a question:

- Ask one question. Do not add a second question, an example in the form of a question, or a list of questions.
- Write no file before all four items are stated.
- Draw the answer out of the user. Do not present a finished list of candidates for the user to pick from. Offering options is fine for methods, such as how to measure the goal.
- Use the words of the user. Keep internal IDs and the terms of this skill out of the question.
- Take everything that an answer states, also when it answers more than the question asked. Do not ask again about an item that an answer states.
- When the user says the feature is for everyone, ask once who needs it most.

When an answer is vague, that is, when it does not state the item that the question asked about:

1. Ask about the same item once more, in other words.
2. If the answer to that question is vague again, stop the interview. Write no PRD. End the turn with a reply that names the item that stayed open and suggests a spike. Use the word `spike` and say what it is in one sentence: trying the idea with code that is thrown away, to learn what to build.

## Step 3: Write the PRD

### Where it lives

- Write the file `docs/issues/<issue>/prd.md`.
- When the request names an issue, with `#` and its number or with a link to the issue, `<issue>` is that number: `docs/issues/12/prd.md` for `#12`.
- When the request names no issue, `<issue>` is a short name of the request, such as `loyalty-points`. Start it with a letter from `a` to `z`, and use only those letters, digits, and hyphens. Do not ask for an issue.
- If the folder already holds a `prd.md`, rewrite that file. It is the PRD of this request.
- Do not change the PRD of another request. A PRD stays as the record of its request, and a later request gets a PRD in a folder of its own.
- Keep the PRD separate from the spec files. Do not write or change a spec file.

### Language

- Write the sentences under the headings in the language that `spec_language` in `.atdd-kit/config.yml` gives, such as `en` or `ja`.
- Without that setting, write in the language of the request. Do not ask about the language, and do not save a setting.
- Keep the five headings in English in every language. The reader of the PRD finds the items by them.
- Talk to the user in the language of the conversation.

### Format

```markdown
# <name of the feature>

## Problem

<Whose problem it is and what the problem is.>

## Goal

<The state that shows the problem is solved, written so that it can be observed from outside.>

## Non-goals

- <What is left out on purpose, with the reason.>

## What must not happen

- <An outcome that would make the result unacceptable even if the goal is reached.>

## Open points

- <A question that is not answered yet. Write that there is none when nothing is open.>
```

Rules:

- Use these five headings as the only level-2 headings, in this order.
- Write what the user stated. Do not add a goal, a non-goal, or an outcome that the user did not state.
- Do not write a list of features. The conditions to verify belong to the acceptance criteria.
- Do not write user stories. Who needs what goes into the problem and the goal.
- When the problem, the goal, or a non-goal changed during the interview, add a line under that item with the change, the reason, and the date.

### End the turn

- Do not ask for approval of the PRD, and do not ask whether to continue.
- If the PRD has an open point that only the user can answer, ask about one open point, as in step 2.
- Otherwise end with a reply that gives the path of the PRD from the project root, such as `docs/issues/12/prd.md`, and says that the atdd skill reads it as input. This reply holds no question and no question mark.

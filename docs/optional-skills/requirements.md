# Requirements

This file belongs to the [optional skills](README.md).

A PRD (product requirements document) gives the problem that a request solves, the goal, the non-goals, and what must not happen.
The atdd skill then turns the request into acceptance tests and implements it.

## When to write a PRD

Write a PRD only when the answer to all three questions is yes.

| Question | A request that answers no |
|---|---|
| Is the request a new feature, or a change to two or more existing behaviors? | A change to one behavior, a bug fix, a behavior-preserving change. |
| Can the request be stated as a problem of the people who use the system? | Internal cleanup, wiring into an existing mechanism, a dependency update. |
| Is the problem, the goal, or a non-goal missing from the request? | A request that already states all three. |

When the answer to any question is no, write no PRD and no lighter substitute.
Pass the request to the atdd skill as it is.
If one point cannot be read from the request, ask that point only and attach the answer to the request.

Why: A PRD for a small fix, for a clear request, or for work that is hard to state as a requirement repeats the request and adds nothing.

Source: Original.

## What a PRD contains

| Item | Content |
|---|---|
| Problem | Whose problem it is and what the problem is. |
| Goal | The state that shows the problem is solved, written so that it can be observed from outside. |
| Non-goals | What could be a goal and is left out on purpose, with the reason. |
| What must not happen | Outcomes that would make the result unacceptable even if the goal is reached. |
| Open points | Questions that are not answered yet. |

Rules:

- Do not write a list of features. The conditions to verify belong to the acceptance criteria (ACs), which the atdd skill writes.
- Do not write user stories as a separate artifact. Who needs what goes into the problem and the goal.

Why: A document between the PRD and the ACs states the same content a third time.

Source: External parts.
[Spolsky 2000][spolsky] asks a spec to have a nongoals section for the things the team is not going to do.
[Shape Up][shapeup] (chapter 6) lists five ingredients of a pitch. Two of them are the problem and the no-gos.
[Eisele 2026][eisele] prefers to specify, for an agent, "what must be true, what must not happen, what evidence is required, and which decisions still need a human".
[Google re:Work][rework] writes that key results "should describe outcomes, not activities".
[Ubl 2020][ubl] defines non-goals as "things that could reasonably be goals, but are explicitly chosen not to be goals".
The author's [Talk][talk] (slide 17) says a PRD states why the feature is needed, which user need it answers, and what counts as achieving it.
The set of five items and leaving out user stories are original.

## Interview rules

- Ask one question at a time: one in a turn, or one in a call of the question tool of the session.
- With a question tool, give two options and no other: `None` and `Not decided yet`, in the language of the conversation. Put no candidate answer into an option. The user writes the answer in their own words.
- Draw the essence of the product out of the user: what the problem is, what to achieve, what to build. Do not present a finished list of candidates for the user to pick from. Offering options is fine for methods, such as how to measure.
- Use the user's own words. Keep internal IDs and framework terms out of the questions.
- When the problem, the goal, or a non-goal changes during the interview, record the change, the reason, and the date in the PRD.
- When an answer stays vague, dig once. If it stays vague, stop writing the PRD and suggest a [spike](#spike).
- When the user says the feature is for everyone, ask once who needs it most.

Why: A list of candidates from the agent fills the PRD with general answers that are not the user's.
A question tool asks multiple-choice questions, and options with candidate answers would be that list in another form. So the options say only that there is none, or that the item is not decided yet.

Source: Original.

## Where a PRD lives

- Put the PRD in the folder of its issue, in the file `docs/issues/<number>/prd.md`, separate from the spec file.
- When the request names no issue, name the folder with a short name of the request.
- Keep the PRD after the task ends, as the record of its request. Do not rewrite it for a later request. A later request gets a PRD in the folder of its own issue.

Why: A PRD is written for one request. The spec file of a feature describes its current behavior, which many requests have shaped.
The ID of an AC carries the number of the issue that introduced it, so a reader can go from an AC to the PRD of its request.

Source: Original.
OpenSpec divides its files in a similar way. Its [concepts page][openspecconcepts] calls the specs "the source of truth" for how the system currently behaves, and its [README][openspec] says that "each change gets its own folder with proposal, specs, design, and tasks". OpenSpec moves the folder of a finished change into an archive. This project leaves the folder of the issue where it is.
Outside views differ on the lifetime. [Eisele 2026][eisele] writes that a design document "needs to shrink" once the code exists. What it keeps is "business rationale, non-goals, safety constraints, external contracts, and the few invariants you do not want rediscovered by trial and error". This project keeps the PRD whole, because no step after the atdd skill owns the shrinking.

## Spike

- When the interview cannot settle what to build, try it with code that will be thrown away.
- Do not keep the code. Write what was learned into the PRD.

Why: Some questions are answered faster by trying than by discussing.

Source: External for doing a spike before the document. [Costa 2026][costa] writes "Spike first, document after."
Throwing the code away is original.

## Splitting a large request

- List the tasks in the order to do them. Each task must fit in one run of the atdd skill.
- Put the list into `tasks.md` in the folder of the issue, next to the PRD: `docs/issues/<issue>/tasks.md`. Write one checklist item for each task. Below the items, write the request word for word.
- If the request meets the three questions for a PRD, write one PRD for the whole request. Keep the list out of the PRD.
- If it does not, write no PRD. The list is then the only file of the folder. A large internal cleanup is an example.
- Do not build a story map.

Why: The unit that the atdd skill takes is a task, so the split is made in tasks and not in user stories.
A PRD has five fixed items, and none of them is a list of tasks.
A file of its own also lets a later session check off a task without editing the PRD.
A later session has no conversation of the session that split the request, so it reads the details of each task from the request in the file.

Source: Original.

[talk]: https://speakerdeck.com/o3/2026-devsumi-ozono "「なぜ「テストが通った」は AI 時代に信用できなくなったのか 〜受け入れテスト駆動開発(ATDD)にたどり着くまで〜」, slides of a talk at Developers Summit 2026 FUKUOKA, 2026-09-11"
[spolsky]: https://www.joelonsoftware.com/2000/10/03/painless-functional-specifications-part-2-whats-a-spec/ "Joel Spolsky, Painless Functional Specifications - Part 2: What's a Spec?, 2000-10-03"
[shapeup]: https://basecamp.com/shapeup/1.5-chapter-06 "Ryan Singer, Shape Up, chapter 6, Write the Pitch, Basecamp"
[eisele]: https://www.oreilly.com/radar/the-right-amount-of-spec-for-agentic-development/ "Markus Eisele, The Right Amount of Spec for Agentic Development, O'Reilly Radar, 2026-07-17"
[rework]: https://rework.withgoogle.com/intl/en/guides/set-goals-with-okrs "Google re:Work, Guides: Set goals with OKRs"
[ubl]: https://www.industrialempathy.com/posts/design-docs-at-google/ "Malte Ubl, Design Docs at Google, 2020-07-06"
[costa]: https://www.lucasfcosta.com/blog/design-docs "Lucas Fernandes da Costa, Design docs considered harmful, 2026-02-17"
[openspec]: https://github.com/Fission-AI/OpenSpec "Fission-AI, OpenSpec, README"
[openspecconcepts]: https://github.com/Fission-AI/OpenSpec/blob/main/docs/concepts.md "Fission-AI, OpenSpec, Concepts"

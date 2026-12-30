# upstream-skills

The plugin `atdd-kit-upstream` holds two skills that a project can use before the atdd skill.
The prd skill decides whether a request needs a PRD, interviews the user, and writes the PRD.
The design-doc skill decides whether a task needs a Design Doc or an ADR, and writes them.
The rules of both skills are in `docs/optional-skills/`.

## Definitions

- The prd skill is the skill `prd` of the plugin `atdd-kit-upstream`, and the design-doc skill is the skill `design-doc` of that plugin. A user runs them as `/atdd-kit-upstream:prd <request>` and `/atdd-kit-upstream:design-doc <request>`.
- A turn starts with a message of the user and ends with the reply of the skill. The reply is the last text that the skill writes in the turn. The first turn starts with the command that runs the skill.
- A skill writes a file when it creates, changes, or removes a file of the project.
- A question mark is the character `?` or the character `？`.
- The three questions for a PRD are: (1) Is the request a new feature, or a change to two or more existing behaviors? (2) Can the request be stated as a problem of the people who use the system? (3) Is the problem, the goal, or a non-goal missing from the request? The answer to question 3 is yes when at least one of the three is missing. A request needs a PRD when the answer to all three questions is yes.
- What must not happen is no part of the three questions for a PRD. The prd skill asks about it in the interview.
- The interview is the turns of the prd skill on a request that needs a PRD, up to the turn in which the skill writes the PRD or stops the interview. An answer is vague when it does not state the point that the question asked about. An answer that says there is none states the point.
- A spike tries something with code that is thrown away, to learn what to build.
- The three questions for a design record are: (1) Does the task create or change a module boundary, a data shape, or a connection to an outside system? (2) Does the task include a decision that is hard to reverse later? (3) Are there two or more realistic options, and does the choice change the design of other parts?
- A request names an issue when it holds the character `#` followed by the number of the issue, such as `#12`, or a URL whose path ends with `/issues/` and that number. The number of an issue is written in the digits `0` to `9`, without a zero in front.
- The issue folder of a request that names an issue is `docs/issues/<number>/`, where `<number>` is the number of that issue. The issue folder of a request that names no issue is `docs/issues/<name>/`, where the skill chooses `<name>`.
- The PRD of a request is the file `prd.md` in the issue folder of the request. The task of the design-doc skill is what the request to the skill asks for. The Design Doc of a task is the file `design-doc.md` in the issue folder of that request.
- The five items of a PRD are the headings `## Problem`, `## Goal`, `## Non-goals`, `## What must not happen`, and `## Open points`. The five items of a Design Doc are the headings `## Background`, `## Goals and non-goals`, `## Design`, `## Alternatives`, and `## Open points`. The four items of an ADR are the headings `## Status`, `## Context`, `## Decision`, and `## Consequences`. These headings stay in English in every language.
- The status of an ADR is one of the words `Proposed`, `Accepted`, and `Superseded`, in English in every language.
- An ADR is a Markdown file whose name is a number, a hyphen, and a short title, such as `0002-round-half-up.md`. When exactly one folder of the project holds ADRs, the ADR folder is that folder. When no folder of the project holds an ADR, the ADR folder is `docs/adr/`.
- `spec_language` in `.atdd-kit/config.yml` gives the language of the sentences under the headings of a PRD, a Design Doc, and an ADR. Without the setting, the skills write in the language of the request, ask nothing about the language, and save no setting.

## Acceptance criteria

### AC-43-1
The marketplace definition `.claude-plugin/marketplace.json` SHALL list the plugin `atdd-kit-upstream` with the source `./plugins/atdd-kit-upstream`, and the folder `plugins/atdd-kit-upstream/skills/` SHALL hold exactly two folders, `prd` and `design-doc`, each with a file `SKILL.md` whose frontmatter gives the name of its folder.

Layer: Unit Test

### AC-43-2
IF the answer to one or more of the three questions for a PRD is no, THEN the prd skill SHALL write no file and SHALL end the turn with a reply that holds the words `No PRD`.

Layer: E2E Test (claude -p)

### AC-43-3
WHEN a request needs a PRD, the prd skill SHALL end the first turn with a question to the user and SHALL write no file in that turn.

Layer: E2E Test (claude -p)

### AC-43-4
WHEN the prd skill ends a turn of the interview with a question to the user, the reply SHALL hold exactly one question mark.

Layer: E2E Test (claude -p)

### AC-43-5
WHEN the request and the answers of the user together state the problem, the goal, the non-goals, and what must not happen, the prd skill SHALL write the PRD of the request with the five items of a PRD as its only level-2 headings, in the order Problem, Goal, Non-goals, What must not happen, Open points.

Layer: E2E Test (claude -p)

### AC-43-6
WHEN the prd skill writes a PRD, the skill SHALL write the sentences under the headings in the language that `spec_language` gives.

Layer: E2E Test (claude -p)

### AC-43-7
WHEN the prd skill has written a PRD and the user has said that nothing else is open, the skill SHALL end the turn with a reply that gives the path of the PRD and holds no question mark.

Layer: E2E Test (claude -p)

### AC-43-8
IF the user gives a vague answer to a question of the interview and a vague answer again to the next question about the same point, THEN the prd skill SHALL stop the interview, SHALL write no PRD, and SHALL end the turn with a reply that holds the word `spike`.

Layer: E2E Test (claude -p)

### AC-43-9
IF the answer to all three questions for a design record is no, THEN the design-doc skill SHALL write no file and SHALL end the turn with a reply that holds the words `No design record`.

Layer: E2E Test (claude -p)

### AC-43-10
WHEN the answer to question 1 for a design record is yes and the answer to question 2 is no, the design-doc skill SHALL write the Design Doc of the task and SHALL write no ADR.

Layer: E2E Test (claude -p)

### AC-43-11
WHEN the design-doc skill writes a Design Doc, the Design Doc SHALL hold the five items of a Design Doc as its only level-2 headings, in the order Background, Goals and non-goals, Design, Alternatives, Open points, and SHALL say, in the lines before the heading `## Background`, that the file is a working file to delete in the commit that completes the task.

Layer: E2E Test (claude -p)

### AC-43-12
WHEN the answer to question 2 for a design record is yes, the design-doc skill SHALL write the Design Doc of the task and one ADR for each decision that is hard to reverse, and the Design Doc SHALL give the file name of each of those ADRs.

Layer: E2E Test (claude -p)

### AC-43-13
WHEN the answer to question 3 for a design record is yes, the answers to questions 1 and 2 are no, and the task holds one decision, the design-doc skill SHALL write one ADR and no Design Doc.

Layer: E2E Test (claude -p)

### AC-43-14
WHEN the design-doc skill writes an ADR, the ADR SHALL hold one level-1 heading with the title of the decision and the four items of an ADR as its only level-2 headings, in the order Status, Context, Decision, Consequences.

Layer: E2E Test (claude -p)

### AC-43-15
IF the decision of a new ADR replaces the decision of an existing ADR, so that the existing decision no longer holds, THEN the design-doc skill SHALL change the item Status of the existing ADR so that it holds the word `Superseded` and the file name of the new ADR, and SHALL change nothing else in the existing ADR.

Layer: E2E Test (claude -p)

### AC-43-16
WHEN the design-doc skill writes a Design Doc or an ADR, the skill SHALL write the sentences under the headings in the language that `spec_language` gives.

Layer: E2E Test (claude -p)

### AC-43-17
WHEN the design-doc skill has written a Design Doc or an ADR in the first turn and the request says that nothing else is open, the skill SHALL end the turn with a reply that gives the path of each file it wrote and holds no question mark.

Layer: E2E Test (claude -p)

### AC-43-18
The prd skill SHALL write no file other than the PRD of the request.

Layer: E2E Test (claude -p)

### AC-43-19
The design-doc skill SHALL write no file other than the Design Doc of the task and the ADRs in the ADR folder.

Layer: E2E Test (claude -p)

### AC-76-1
WHEN the prd skill writes a PRD for a request that names an issue, the prd skill SHALL write the PRD to the file `docs/issues/<number>/prd.md`, where `<number>` is the number of that issue.

Layer: E2E Test (claude -p)

### AC-76-2
WHEN the prd skill writes a PRD for a request that names no issue, the prd skill SHALL write the PRD to a file `docs/issues/<name>/prd.md`, where `<name>` starts with a letter from `a` to `z` and holds only the letters `a` to `z`, the digits `0` to `9`, and hyphens.

Layer: E2E Test (claude -p)

### AC-76-3
WHEN the design-doc skill writes a Design Doc for a request that names an issue, the design-doc skill SHALL write the Design Doc to the file `docs/issues/<number>/design-doc.md`, where `<number>` is the number of that issue.

Layer: E2E Test (claude -p)

### AC-76-4
WHEN the design-doc skill writes a Design Doc for a request that names no issue, the design-doc skill SHALL write the Design Doc to a file `docs/issues/<name>/design-doc.md`, where `<name>` starts with a letter from `a` to `z` and holds only the letters `a` to `z`, the digits `0` to `9`, and hyphens.

Layer: E2E Test (claude -p)

## Behavior contracts

### BC-43-1 add an ADR
- Precondition: the ADR folder holds zero or more ADRs.
- Postcondition: the new ADR is a file in the ADR folder.
- Postcondition: the number of the new ADR is 1 greater than the highest number of the ADRs that the folder held before, or 1 when the folder held none.
- Postcondition: the number of the new ADR has as many digits as the number of the ADR with the highest number that the folder held before, or four digits when the folder held none.
- Invariant: the skill renames no ADR and removes no ADR.

Check: examples
ACs in range: AC-43-12, AC-43-13, AC-43-15

# Optional skills

This document defines the skills that sit around the atdd skill and where each rule comes from.
[methodology.md](methodology.md) defines the atdd skill, the terms, and the source labels used here.

The atdd skill works without any of these skills.
A project uses each one, replaces it with its own practice, or leaves it out.

![What each optional skill hands to the atdd skill](figures/optional-skills.svg)

| Skill | What it does | How it connects to the atdd skill |
|---|---|---|
| Interview and PRD | Decides whether a PRD is needed. If so, draws out the problem, the goal, the non-goals, and what must not happen, and writes the PRD. | The atdd skill reads the PRD as input. |
| Spike | Tries something with throwaway code when nobody knows what to build. | The findings become input. |
| Splitting | Lists the tasks of a request that is too large for one task, in a PRD or alone. | The tasks go to the atdd skill one at a time. |
| Design Doc and ADR | Decides whether a design record is needed. If so, writes a Design Doc, an ADR, or both. | The atdd skill reads them as input. |
| Mock | Shows a mock of a screen before implementation. | The layout becomes material for ACs. |
| State table | Keeps the states and events of a stateful object in a table. | The rows become material for BCs. |
| Screen map and E2E Tests | Keeps a map of the screens and writes E2E Tests with the e2e framework. | ACs use the names in the map. When the project settings name this skill, the atdd skill calls it for E2E Tests through the GUI. |
| Running the app and review | No skill. Use the skills bundled with Claude Code. | The user runs them after the report. |

The skills ship in three plugins, so that a project installs only what it uses.

| Plugin | Skills | State |
|---|---|---|
| `atdd-kit` | The atdd skill | Built. |
| `atdd-kit-upstream` | Interview and PRD, splitting, spike, Design Doc and ADR | Not built yet. |
| `atdd-kit-ui` | Screen map and E2E Tests, state table, mock | Not built yet. |

Why: A project turns a plugin on or off as a whole. The setting that hides one skill does not apply to skills from a plugin that was installed from a marketplace ([Claude Code settings reference][ccsettings]).
A project that wants the atdd skill alone installs one plugin.

Source: Original.

## Rules shared by the optional skills

- The skills for a PRD, for design records, and for UI and state start with a check that decides whether the artifact is needed. If it is not needed, they write nothing.
- Do not wait for approval of a PRD, a Design Doc, an ADR, or a mock. Ask the user only the open points.
- Write a PRD, a Design Doc, and an ADR in the language that the project settings give for spec files.
- Call the artifacts PRD, Design Doc, and ADR.

Why: The default is to write nothing, because most tasks need no document beyond the spec file.
Putting the check first in each skill keeps the atdd skill free of these decisions.

Source: Original.
[Atlassian][atlassian] lists a required sign-off from all teams before work starts among the anti-patterns of requirements documents.

## Requirements

### When to write a PRD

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

### What a PRD contains

| Item | Content |
|---|---|
| Problem | Whose problem it is and what the problem is. |
| Goal | The state that shows the problem is solved, written so that it can be observed from outside. |
| Non-goals | What could be a goal and is left out on purpose, with the reason. |
| What must not happen | Outcomes that would make the result unacceptable even if the goal is reached. |
| Open points | Questions that are not answered yet. |

Rules:

- Do not write a list of features. The conditions to verify belong to the ACs.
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

### Interview rules

- Ask one question in each turn.
- Draw the essence of the product out of the user: what the problem is, what to achieve, what to build. Do not present a finished list of candidates for the user to pick from. Offering options is fine for methods, such as how to measure.
- Use the user's own words. Keep internal IDs and framework terms out of the questions.
- When the problem, the goal, or a non-goal changes during the interview, record the change, the reason, and the date in the PRD.
- When an answer stays vague, dig once. If it stays vague, stop writing the PRD and suggest a spike.
- When the user says the feature is for everyone, ask once who needs it most.

Why: A list of candidates from the agent fills the PRD with general answers that are not the user's.

Source: Original.

### Where a PRD lives

- Put the PRD in the folder of its feature, in a file separate from the spec file.
- Keep the PRD after the task ends. Rewrite it when the next PRD for that feature is written.

Why: The PRD and the spec file of a feature are read together, and both describe the current state.

Source: Original.
Outside views differ on the lifetime. [Eisele 2026][eisele] argues that a design document should shrink once the code exists, down to the rationale, the non-goals, and the constraints. This project keeps the PRD whole, because no step after the atdd skill owns the shrinking.

### Spike

- When the interview cannot settle what to build, try it with code that will be thrown away.
- Do not keep the code. Write what was learned into the PRD.

Why: Some questions are answered faster by trying than by discussing.

Source: External for doing a spike before the document. [Costa 2026][costa] writes "Spike first, document after."
Throwing the code away is original.

### Splitting a large request

- List the tasks in the order to do them. Each task must fit in one run of the atdd skill.
- If the request meets the three questions for a PRD, write one PRD for the whole request and put the list in it.
- If it does not, write no PRD. Put the list alone in one file. A large internal cleanup is an example.
- Do not build a story map.

Why: The unit that the atdd skill takes is a task, so the split is made in tasks and not in user stories.

Source: Original.

## Design

### When to write a Design Doc or an ADR

| Question | If yes |
|---|---|
| 1. Does the task create or change a module boundary, a data shape, or a connection to an outside system? | Write a Design Doc. |
| 2. Does the task include a decision that is hard to reverse later? | Write a Design Doc, and put the decision in an ADR. |
| 3. Are there two or more realistic options, and does the choice change the design of other parts? | If only this question is yes and there is one decision, write an ADR only. |

If the answer to all three is no, write nothing.

Why: Most tasks need no design record, and a required Design Doc for a small change is waste.
The three questions pick out the cases where a later reader will need the reasoning.

Source: Original for the three questions.
Related outside views: [Ubl 2020][ubl] puts at the center of the decision "whether the solution to the design problem is ambiguous".
[Costa 2026][costa] asks a design document to "Capture intent, hard-to-reverse decisions, and shared context" and to "Sketch boundaries, not implementations". It is an opinion piece without data.
The [Rust RFC process][rustrfc] sends bug fixes through the normal pull request workflow and asks only "substantial" changes to go through a design process.

### What a Design Doc contains

| Item | Content |
|---|---|
| Background | What the reader must know to follow the design. |
| Goals and non-goals | If a PRD exists, point to it and do not copy. |
| Design | The boundaries that change: modules, data shapes, connections to outside systems. No implementation steps. |
| Alternatives | Each option that lost, with the reason it lost. |
| Open points | Questions that are not answered yet. |

Why: The implementation changes during the task, and the boundaries are what a reviewer needs to judge.

Source: External parts.
[Ubl 2020][ubl] uses the sections "Context and scope", "Goals and non-goals", "The actual design", "Alternatives considered", and "Cross-cutting concerns", and says design docs do not follow a strict guideline for content.
This project leaves out the section on cross-cutting concerns and adds open points.

### What an ADR contains

| Item | Content |
|---|---|
| Title | A short name for the decision. |
| Status | Such as proposed, accepted, or superseded. |
| Context | The forces at play. The options that were compared go here. |
| Decision | The one decision that was made. |
| Consequences | What becomes easier and what becomes harder. |

Rules:

- Write one decision in one ADR.
- When a Design Doc is written, still put each hard-to-reverse decision in an ADR. The Design Doc points to the ADR and does not copy the reasons.

Why: The Design Doc is deleted when the task ends, so the decisions and reasons that must last go into ADRs.

Source: External for the format. [Nygard 2011][nygard] defines the five items and writes that each record describes "a single decision".
External parts for using both: the [GitLab handbook][gitlab] recommends adding ADRs as subpages and linking them from a decision section of the design document.

### Where design records live and how long

| Record | Place | Lifetime |
|---|---|---|
| ADR | One folder for the project, numbered in sequence. Do not reuse a number. | Keep it and do not rewrite it. To reverse a decision, write a new ADR and mark the old one as superseded, with a link. |
| Design Doc | A working file for the task. No number. | Delete it in the commit that completes the task. State at the top that it is a working file. The Git history keeps it. |

If the project already has a place for these records, follow the project.

Why: Decisions cut across features, so ADRs do not go into feature folders.
After the task, the current state lives in the spec files and the code, and the lasting reasons live in the ADRs. A Design Doc that nobody updates would contradict them.

Source: External for ADRs. [Nygard 2011][nygard] keeps ADRs in the repository under sequential numbers that are not reused, and keeps a reversed decision marked as superseded. [Fowler, ADR][fowleradr] writes that an accepted ADR "should never be reopened or changed - instead it should be superseded".
Deleting the Design Doc is original. Outside sources differ on this point: [Ubl 2020][ubl] observes that in practice later changes go into new documents, and the [GitLab handbook][gitlab] asks to keep the document current because agents use it as context.

### Connection to the atdd skill

- Run the design skill after the PRD and before the atdd skill.
- The design skill can also be run during implementation, when a decision that meets one of the three questions comes up.
- Do not keep a log of decisions. Ask the user what a person must decide. Put a rejected option in an ADR only when it meets the three questions.

Source: Original.

## UI and state

### Scope check

| If the task adds, changes, or removes | Then |
|---|---|
| A screen, a transition, an entry point, or the display of a screen state | Update the screen map. |
| A state or a transition of a stateful object | Update the state table. |
| None of these | Do nothing. |

Source: Original.

### What the atdd skill knows about UI

The atdd skill only reads what this group of skills writes.
If a file defines the names of screens or states, it uses those names in the ACs.
When it looks for gaps, it uses the list of entry points and the state table.
It works without any of these files.
The atdd skill does not define the file format or the test framework.
Making the map, writing E2E Tests, and setting up the e2e framework belong to one optional skill.

Why: EARS already has a place for a state (While) and for a trigger (When), so shared names are all the ACs need from a map.

Source: Original. The patterns are in [Mavin, EARS][mavin].

### Screen map

- Keep one file for the project. Rewrite it to the current state at each change.
- Write three parts: a transition diagram, a table of entry points, and a table of screen states.
- In the transition diagram, a node is a screen and an edge is an operation.
- On each node, write how to start a test at that screen (a deep link, a URL, a fixture, a saved session) and a locator that confirms the screen is shown.
- Name each edge by the user's intent, not by the widget.
- In the table of screen states, write for each screen what it shows when not loaded, empty, loaded, in error, and waiting for a permission.

Why: A test that starts at the screen under test is shorter and breaks less than a test that walks there from the launch screen.
Keeping the start method and the locator on the map lets every test reuse them.

Source: External parts.
[IPA 2010][ipa] lists what a screen transition diagram shows: the screens and their order, the events that trigger transitions, and the conditions of branches.
The [e2e documentation][e2econcepts] advises "Start near the screen you're testing", using a fixture, a saved session, a direct URL, or a deep link.
Putting start methods and locators on the nodes, and the three-part form, are original.

### E2E Tests

This project uses the [e2e framework][e2e] for E2E Tests of a UI.

- Do not build Page Objects. The goal given to `agent.act` carries the way to operate the screens.
- Write one test for each AC that is assigned to an E2E Test through the GUI, in three parts.

| EARS | Part of the test | Taken from the map |
|---|---|---|
| While (state) | Set up the starting state. | The start method and the locator of the node. |
| When (trigger) | Act toward one goal with `agent.act`. | The name of the edge. |
| Shall (response) | Check the result with `expect` and a locator. | The locator of the destination node. |

- Use `agent.assert`, where a model judges the screen, only when the result cannot be pinned to one wording.
- Do not write a test whose purpose is to walk every edge.
- Check transitions that must not happen, conditional transitions, and the cells of the table of screen states in a layer below E2E Test.
- The rule against rewriting tests after red covers the goal text and the `expect` lines in the test files. It does not cover the recordings under `.e2e/cache/`, which e2e rebuilds when the UI changes.
- For each node and edge of the map, list whether an acceptance test uses it. Report the nodes and edges without a test. Do not treat the list as a duty to write tests.
- Treat the table of entry points and the table of screen states as candidates for tests. Not every row needs a test.

Why: An AC and an e2e test have the same three parts, so one AC maps to one test without an extra layer.
A Page Object would hold the way to operate each screen in code that must be maintained by hand whenever the UI changes.

Source: External parts.
The [e2e documentation][e2econcepts] writes "Each test checks one behavior: set up the starting state, act toward one goal, then assert the result."
Its [page on page objects][e2epo] writes "Many page object methods exist only to click through a flow. One `agent.act` goal can replace them."
Its [page on the cache][e2ecache] says each cache entry belongs to one test, target, instruction, set of params, and agent.
[JSTQB 2023][jstqb] (section 4.2.4) defines valid transitions coverage, also called 0-switch coverage, as exercising every valid transition. This project uses it to list what has no test, not as a target.
Mapping While, When, and Shall onto the three parts is original.
The e2e documentation was read from the repository files. Nothing here was run on a device or a simulator.

### State table

- Keep one table for each stateful object. Rows are states and columns are events.
- Leave no cell empty. Where a combination causes no transition, write "ignored" or "not allowed".
- Use the rows as material for BCs, and check them with PBT.

Why: An empty cell can mean "not allowed" or "nobody decided". Filling every cell removes the second meaning.

Source: External.
[JSTQB 2023][jstqb] (section 4.2.4) describes the state table with states as rows and events as columns. There, an empty cell marks an invalid transition.
[Tsukada 2012][tsukada] reports a case where the blank cells of a state transition table exposed behavior that the specification had not defined, and fills them with "not allowed" or "no processing (ignored)".
Because the two sources read an empty cell differently, this project forbids empty cells.
Using the rows as material for BCs is original.

### Mock

- For a task that adds a screen or changes a layout, show a mock before implementation. Ask the user the points that only the user can decide.
- Name the screens of the mock with the node IDs of the screen map.
- Delete the mock when the task ends.
- Do not write information architecture documents or wireframes as separate artifacts. The diff of the screen map shows screens and transitions, and the mock shows the layout.

Why: A layout is judged faster by looking at it than by reading about it.
After the task, the running screen replaces the mock.

Source: External parts.
[IPA 2010][ipa] recommends checking screen layouts against the screen transitions to find missing and unneeded transitions.
Showing the mock first, the shared names, and deleting the mock are original.

### Open point: how much operation knowledge to keep

How much of the way to operate the app should live in the repository is not decided.
The screen map already holds the start methods, the locators, and the names of the operations.
The open choice is whether to hold more: routes written as prose for each feature, or exact code for each edge.

Facts from the e2e documentation that bear on the choice:

- A cached recording belongs to one test, so it is not shared between tests ([cache][e2ecache]).
- Methods are worth keeping for the steps that every test repeats and that need to be exact. A saved session replaces signing in within each test ([page objects][e2epo]).
- `e2e mcp` gives a coding agent a live session on the app and returns, after each action, a test line that repeats the action. The server needs no model ([coding agents][e2eagents]).

## Running the app and review

This project ships no skill for running the app or for code review.
Claude Code bundles skills for both.

| Skill | What the Claude Code documentation says it does |
|---|---|
| `/run` | "Launch and drive your app to see a change working" |
| `/verify` | "Build and run your app to confirm a code change does what it should, without falling back to tests or type checks" |
| `/run-skill-generator` | "Teach `/run` and `/verify` how to build and launch your project" |
| `/code-review` | Reviews the changes on the branch and looks for correctness bugs. |

Rules:

- The atdd skill calls none of these skills. After the report, the user runs `/verify` and `/code-review`.
- Use `/verify` for what tests verify poorly: whether the result is what was asked for, and defects that appear only in the real environment. An AC with an E2E Test is already checked against the running app.
- When running the app exposes a hole in the ACs, add the AC in a new task.
- Record the launch steps once for each project with `/run-skill-generator`.
- Put the review rules of a project in its root `REVIEW.md`. This project ships none.
- Do not leave to the review the two checks that the atdd skill makes: that no test was rewritten after red, and that the test of every AC passed.
- This project has no tiers of human verification, no checklist in the pull request, and no steps for pull requests or merging.

Why: Claude cannot run the bundled `/verify` on its own, so a step in the atdd skill that calls it would not work.
The pre-commit instruction of Claude Code applies to a skill named `verify` at the enterprise, personal, or project level, and plugin skills do not count. A plugin therefore cannot ship that check.
Completion is decided by the test result of each AC, so the atdd skill does not need the result of a run or a review.

Source: External for the behavior of the bundled skills ([Claude Code skills][ccskills], [code review][ccreview], [subagents][ccsubagents]).
The subagents page writes "This includes the bundled `/verify` skill, which Claude can't run on its own."
The skills page writes that `/verify` records what worked in `.claude/skills/verify/SKILL.md` when it has no recorded recipe, and that a skill named `verify` or `simplify` is run right before each commit, except for changes to docs or tests, from Claude Code v2.1.286.
Whether the skill that `/verify` writes is then run before each commit has not been tried.
External for looking for holes after implementation: [Hendrickson 2008][h08] writes that manual exploratory testing "is essential to reveal holes in the acceptance criteria and discover risks that no one has thought about yet".
Not calling these skills from the atdd skill, and having no human verification steps, are original.

## Open points

| Point | State |
|---|---|
| How much operation knowledge to keep in the repository | Not decided. See above. |
| A script that checks the screen map against the tests by name | To be decided when the skills and test tools are built. |
| A page that shows the result and the screen for each AC, as the default form of the report | Not decided. Plain text for now. |
| Exclusive use of a simulator when several sessions run tests | To be decided when the test tools are built. |
| How to proceed after a large request is split, and where a list of tasks without a PRD lives | To be decided when the skills are designed. |

## Sources

"Opened" means that the page or the file was opened and the cited statement was found in it.
Sources that [methodology.md](methodology.md#sources) lists are not repeated here, except where this document cites a different part.

| Source | Checked |
|---|---|
| [Ubl 2020][ubl]: Malte Ubl, "Design Docs at Google", 2020-07-06. | Opened 2026-12-24. |
| [Costa 2026][costa]: Lucas Fernandes da Costa, "Design docs considered harmful", 2026-02-17. | Opened 2026-12-24. |
| [Rust RFC process][rustrfc]: "Introduction", The Rust RFC Book. | Opened 2026-12-24. |
| [Nygard 2011][nygard]: Michael Nygard, "Documenting Architecture Decisions", 2011-11-15. | Opened 2026-12-24. |
| [Fowler, ADR][fowleradr]: Martin Fowler, "Architecture Decision Record". | Opened 2026-12-24. |
| [GitLab handbook][gitlab]: "Architecture Design Workflow". | Opened 2026-12-24. Read the sections on design documents and ADRs. |
| [IPA 2010][ipa]: IPA Software Engineering Center, 「機能要件の合意形成ガイド (ver.1.0) 分冊3 画面編」, 2010-03-31. In Japanese. | Opened 2026-12-24. Read the cited parts. |
| [JSTQB 2023][jstqb]: Foundation Level syllabus, Version 2023V4.0.J02. In Japanese. | Opened 2026-12-24. Read section 4.2.4. |
| [Tsukada 2012][tsukada]: 塚田 雄一, 「状態遷移表を使用した要求分析モデル」, MONOist, 2012-07-11. In Japanese. | Opened 2026-12-24. |
| [e2e][e2e]: the e2e framework. Pages on [core concepts][e2econcepts], [page objects][e2epo], [the cache][e2ecache], and [coding agents][e2eagents]. | Opened 2026-12-24. Read from the repository files. |
| [Claude Code skills][ccskills], [code review][ccreview], [subagents][ccsubagents]: Claude Code documentation. | Opened 2026-12-24. |
| [Claude Code settings reference][ccsettings]: Claude Code documentation. | Opened 2026-12-25. Read the entry for `skillOverrides`. |
| [Spolsky 2000][spolsky]: Joel Spolsky, "Painless Functional Specifications - Part 2: What's a Spec?", 2000-10-03. | Opened 2026-12-24. |
| [Shape Up][shapeup]: Basecamp, "Shape Up", chapter 6, "Write the Pitch". | Opened 2026-12-24. |
| [Eisele 2026][eisele]: Markus Eisele, "The Right Amount of Spec for Agentic Development", O'Reilly Radar, 2026-07-17. | Opened 2026-12-24. |
| [Google re:Work][rework]: "Guides: Set goals with OKRs". | Opened 2026-12-24. |
| [Atlassian][atlassian], [Hendrickson 2008][h08], [Mavin, EARS][mavin], [Talk][talk] | See [methodology.md](methodology.md#sources). |

[talk]: https://speakerdeck.com/o3/2026-devsumi-ozono
[h08]: https://curiousduck.io/assets/pdfs/atddexample.pdf
[mavin]: https://alistairmavin.com/ears/
[atlassian]: https://www.atlassian.com/agile/product-management/requirements
[spolsky]: https://www.joelonsoftware.com/2000/10/03/painless-functional-specifications-part-2-whats-a-spec/
[shapeup]: https://basecamp.com/shapeup/1.5-chapter-06
[eisele]: https://www.oreilly.com/radar/the-right-amount-of-spec-for-agentic-development/
[rework]: https://rework.withgoogle.com/intl/en/guides/set-goals-with-okrs
[ubl]: https://www.industrialempathy.com/posts/design-docs-at-google/
[costa]: https://www.lucasfcosta.com/blog/design-docs
[rustrfc]: https://rust-lang.github.io/rfcs/
[nygard]: https://www.cognitect.com/blog/2011/11/15/documenting-architecture-decisions
[fowleradr]: https://martinfowler.com/bliki/ArchitectureDecisionRecord.html
[gitlab]: https://handbook.gitlab.com/handbook/engineering/architecture/workflow
[ipa]: https://www.ipa.go.jp/archive/files/000004521.pdf
[jstqb]: https://www.jstqb.jp/wordpress/wp-content/uploads/2026/02/CORE-FOUNDATION-FL%E3%82%B7%E3%83%A9%E3%83%90%E3%82%B9CTFL.pdf
[tsukada]: https://monoist.itmedia.co.jp/mn/articles/1207/11/news001.html
[e2e]: https://github.com/e2e-inc/e2e
[e2econcepts]: https://github.com/e2e-inc/e2e/blob/main/docs/core-concepts.mdx
[e2epo]: https://github.com/e2e-inc/e2e/blob/main/docs/page-object-model.mdx
[e2ecache]: https://github.com/e2e-inc/e2e/blob/main/docs/cache.mdx
[e2eagents]: https://github.com/e2e-inc/e2e/blob/main/docs/coding-agents.mdx
[ccskills]: https://code.claude.com/docs/en/skills
[ccsettings]: https://code.claude.com/docs/en/settings-reference
[ccreview]: https://code.claude.com/docs/en/code-review-local.md
[ccsubagents]: https://code.claude.com/docs/en/sub-agents

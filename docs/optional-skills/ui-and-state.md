# UI and state

This file belongs to the [optional skills](README.md).

## Scope check

| If the task adds, changes, or removes | Then |
|---|---|
| A screen, a transition, an entry point, or the display of a screen state | Update the screen map. |
| A state or a transition of a stateful object | Update the state table. |
| None of these | Do nothing. |

Source: Original.

## What the atdd skill knows about UI

The atdd skill only reads what this group of skills writes.
If a file defines the names of screens or states, it uses those names in the acceptance criteria (ACs).
When it looks for gaps, it uses the list of entry points and the state table.
It works without any of these files.
The atdd skill does not define the file format or the test framework.
Making the map, writing E2E (end-to-end) Tests, and setting up the [e2e framework][e2e], a test framework of that name, belong to one optional skill.

Why: EARS (Easy Approach to Requirements Syntax), the set of sentence patterns for the ACs, already has a place for a state (While) and for a trigger (When), so shared names are all the ACs need from a map.

Source: Original. The patterns are in [Mavin, EARS][mavin].

## Screen map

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

## E2E Tests

This project uses the [e2e framework][e2e] for E2E Tests of a UI.

- Do not build Page Objects. The goal given to `agent.act`, the call of the framework that operates the application toward a goal in text, carries the way to operate the screens.
- Write one test for each AC that is assigned to an E2E Test through the GUI, in three parts.

| EARS | Part of the test | Taken from the map |
|---|---|---|
| While (state) | Set up the starting state. | The start method and the locator of the node. |
| When (trigger) | Act toward one goal with `agent.act`. | The name of the edge. |
| Shall (response) | Check the result with `expect` and a locator. | The locator of the destination node. |

- Use `agent.assert`, where a model judges the screen, only when the result cannot be pinned to one wording.
- Do not write a test whose purpose is to walk every edge.
- Check transitions that must not happen, conditional transitions, and the cells of the table of screen states in a layer below E2E Test.
- The rule against rewriting tests after red, which is the failure of a test before the implementation, covers the goal text and the `expect` lines in the test files. It does not cover the recordings under `.e2e/cache/`, which e2e rebuilds when the UI changes.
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

## State table

- Keep one table for each stateful object. Rows are states and columns are events.
- Leave no cell empty. Where a combination causes no transition, write "ignored" or "not allowed".
- Use the rows as material for behavior contracts (BCs), which give the preconditions, postconditions, and invariants of an operation, and check them with property-based testing (PBT).

Why: An empty cell can mean "not allowed" or "nobody decided". Filling every cell removes the second meaning.

Source: External.
[JSTQB 2023][jstqb] (section 4.2.4) describes the state table with states as rows and events as columns. There, an empty cell marks an invalid transition.
[Tsukada 2012][tsukada] reports a case where the blank cells of a state transition table exposed behavior that the specification had not defined, and fills them with "not allowed" or "no processing (ignored)".
Because the two sources read an empty cell differently, this project forbids empty cells.
Using the rows as material for BCs is original.

## Mock

- For a task that adds a screen or changes a layout, show a mock before implementation. Ask the user the points that only the user can decide.
- Name the screens of the mock with the node IDs of the screen map.
- Delete the mock when the task ends.
- Do not write information architecture documents or wireframes as separate artifacts. The diff of the screen map shows screens and transitions, and the mock shows the layout.

Why: A layout is judged faster by looking at it than by reading about it.
After the task, the running screen replaces the mock.

Source: External parts.
[IPA 2010][ipa] recommends checking screen layouts against the screen transitions to find missing and unneeded transitions.
Showing the mock first, the shared names, and deleting the mock are original.

## Open point: how much operation knowledge to keep

How much of the way to operate the app should live in the repository is not decided.
The screen map already holds the start methods, the locators, and the names of the operations.
The open choice is whether to hold more: routes written as prose for each feature, or exact code for each edge.

Facts from the e2e documentation that bear on the choice:

- A cached recording belongs to one test, so it is not shared between tests ([cache][e2ecache]).
- Methods are worth keeping for the steps that every test repeats and that need to be exact. A saved session replaces signing in within each test ([page objects][e2epo]).
- `e2e mcp` gives a coding agent a live session on the app and returns, after each action, a test line that repeats the action. The server needs no model ([coding agents][e2eagents]).

[mavin]: https://alistairmavin.com/ears/ "Alistair Mavin, EARS: Easy Approach to Requirements Syntax"
[ipa]: https://www.ipa.go.jp/archive/files/000004521.pdf "IPA Software Engineering Center, 「機能要件の合意形成ガイド (ver.1.0) 分冊3 画面編」, 2010-03-31"
[jstqb]: https://www.jstqb.jp/wordpress/wp-content/uploads/2026/02/CORE-FOUNDATION-FL%E3%82%B7%E3%83%A9%E3%83%90%E3%82%B9CTFL.pdf "JSTQB, Foundation Level syllabus, Version 2023V4.0.J02"
[tsukada]: https://monoist.itmedia.co.jp/mn/articles/1207/11/news001.html "塚田 雄一, 「状態遷移表を使用した要求分析モデル」, MONOist, 2012-07-11"
[e2e]: https://github.com/e2e-inc/e2e "The e2e framework"
[e2econcepts]: https://github.com/e2e-inc/e2e/blob/main/docs/core-concepts.mdx "The e2e framework, core concepts"
[e2epo]: https://github.com/e2e-inc/e2e/blob/main/docs/page-object-model.mdx "The e2e framework, page objects"
[e2ecache]: https://github.com/e2e-inc/e2e/blob/main/docs/cache.mdx "The e2e framework, the cache"
[e2eagents]: https://github.com/e2e-inc/e2e/blob/main/docs/coding-agents.mdx "The e2e framework, coding agents"

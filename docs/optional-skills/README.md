# Optional skills

The documents in this folder define the skills that sit around the atdd skill and where each rule comes from.
The documents in [methodology](../methodology/README.md) define the atdd skill, the terms, and the source labels used here.

The atdd skill works without any of these skills.
A project uses each one, replaces it with its own practice, or leaves it out.
The [flow](flow.md) of a project says which of them run, and how far the agent goes after the atdd skill.

## Contents

- [Rules shared by the optional skills](shared-rules.md): the rules that hold for every optional skill.
- [Requirements](requirements.md): the PRD (product requirements document), the interview, the spike, and splitting a large request.
  - [When to write a PRD](requirements.md#when-to-write-a-prd)
  - [What a PRD contains](requirements.md#what-a-prd-contains)
  - [Interview rules](requirements.md#interview-rules)
  - [Where a PRD lives](requirements.md#where-a-prd-lives)
  - [Spike](requirements.md#spike)
  - [Splitting a large request](requirements.md#splitting-a-large-request)
- [Design](design.md): the Design Doc and the ADR (architecture decision record).
  - [When to write a Design Doc or an ADR](design.md#when-to-write-a-design-doc-or-an-adr)
  - [What a Design Doc contains](design.md#what-a-design-doc-contains)
  - [What an ADR contains](design.md#what-an-adr-contains)
  - [Where design records live and how long](design.md#where-design-records-live-and-how-long)
  - [Connection to the atdd skill](design.md#connection-to-the-atdd-skill)
- [UI and state](ui-and-state.md): the screen map, E2E (end-to-end) Tests, the state table, and the mock.
  - [Scope check](ui-and-state.md#scope-check)
  - [What the atdd skill knows about UI](ui-and-state.md#what-the-atdd-skill-knows-about-ui)
  - [Screen map](ui-and-state.md#screen-map)
  - [E2E Tests](ui-and-state.md#e2e-tests)
  - [State table](ui-and-state.md#state-table)
  - [Mock](ui-and-state.md#mock)
  - [Open point: how much operation knowledge to keep](ui-and-state.md#open-point-how-much-operation-knowledge-to-keep)
- [Running the app and review](running-and-review.md): what the user runs after the report.
- [Flow](flow.md): the steps from a request to the merge or the release, the settings that hold them, the setup skill, and the flow skill.
  - [What the flow is](flow.md#what-the-flow-is)
  - [Flow settings](flow.md#flow-settings)
  - [Deciding the flow](flow.md#deciding-the-flow)
  - [Taking a request through the flow](flow.md#taking-a-request-through-the-flow)
  - [Taking a request that does not fit in one task](flow.md#taking-a-request-that-does-not-fit-in-one-task)
  - [Asking the user](flow.md#asking-the-user)
  - [Merge and release in Claude Code](flow.md#merge-and-release-in-claude-code)
- [Open points](open-points.md): what is not decided.

## The skills

The atdd skill turns a request into acceptance criteria (ACs), behavior contracts (BCs), and tests.
An AC is one condition that the finished task must satisfy.
A BC gives the preconditions and postconditions of an operation, and the invariants of the object that the operation works on.
The figure shows what each optional skill adds to that work.

![What each optional skill hands to the atdd skill](figures/optional-skills.svg)

| Skill | What it does | How it connects to the atdd skill |
|---|---|---|
| Interview and PRD | Decides whether a PRD is needed. If so, draws out the problem, the goal, the non-goals, and what must not happen, and writes the PRD. | The atdd skill reads the PRD as input. |
| Spike | Tries something with throwaway code when nobody knows what to build. | The findings become input. |
| Splitting | No skill of its own. The flow skill lists the tasks of a request that is too large for one task. | The tasks go to the atdd skill one at a time. |
| Design Doc and ADR | Decides whether a design record is needed. If so, writes a Design Doc, an ADR, or both. | The atdd skill reads them as input. |
| Mock | Shows a mock of a screen before implementation. | The layout becomes material for ACs. |
| State table | Keeps the states and events of a stateful object in a table. | The rows become material for BCs. |
| Screen map and E2E Tests | Keeps a map of the screens and writes E2E Tests with e2e, a [test framework of that name](ui-and-state.md#e2e-tests). | ACs use the names in the map. When the project settings name this skill, the atdd skill calls it for E2E Tests through the GUI. |
| Running the app and review | No skill. Use the skills bundled with Claude Code. | The user runs them after the report. |
| Setup | Decides the flow of the project with the user, and changes it later. | The flow says which skills run before and after the atdd skill. |
| Flow | Takes one request through the steps of the flow, up to the last step that the project gave to the agent. Splits a request that does not fit in one task and takes the tasks in order. Takes a request up where an earlier run left it. | Calls the atdd skill in the step `atdd`, once for each task. |

## Plugins

The skills ship in three plugins, so that a project installs only what it uses.

| Plugin | Skills | State |
|---|---|---|
| `atdd-kit` | The atdd skill, setup, flow | The atdd skill, the skill `setup`, and the skill `flow` are built. The skill `flow` also splits a request that does not fit in one task and takes the tasks in order, and takes a request up where an earlier run left it. |
| `atdd-kit-upstream` | Interview and PRD, spike, Design Doc and ADR | The skill `prd` for the interview and the PRD, and the skill `design-doc` for the Design Doc and the ADR, are built. Spike is not built yet. |
| `atdd-kit-ui` | Screen map and E2E Tests, state table, mock | Not built yet. |

Why: A project turns a plugin on or off as a whole. The setting that hides one skill does not apply to skills from a plugin that was installed from a marketplace ([Claude Code settings reference][ccsettings]).
A project that wants the atdd skill alone installs one plugin.

Source: Original.

[ccsettings]: https://code.claude.com/docs/en/settings-reference "Claude Code documentation, settings reference"

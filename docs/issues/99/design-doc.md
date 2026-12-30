# Merge the flow skill and the setup skill into the atdd skill

Working file for this task. Delete it in the commit that completes the task.

## Background

The issue #99 holds the request. `docs/adr/0002-one-skill-for-the-flow.md` holds the decision to have one skill, and `docs/adr/0001-flow-in-project-settings.md` holds the decision on the settings.
`specs/flow/spec.md` holds the acceptance criteria of the flow. Most of them name the flow skill or the setup skill.

## Goals and non-goals

Goals:

- `/atdd-kit:atdd` takes a request from the interview to the step that `flow_until` names.
- `skills/atdd/SKILL.md` has no more than 290 lines.

Non-goals:

- The four keys, the meaning of their present values, the step lines, the split of a request, the way to take up the work of an earlier run, and the cases in which a run stops early stay as they are.
- The plugin `atdd-kit-upstream` does not change.

## Design

### Files of the skill

| File in `plugins/atdd-kit/skills/atdd/` | What it holds | When a run reads it |
|---|---|---|
| `SKILL.md` | The rules, the settings, how to ask, how to start with the flow, and the four steps of acceptance test-driven development (ATDD) | Always |
| `references/flow.md` | The step lines, the work of each step, when to stop early, and the report of the run | When the flow is decided |
| `references/setup.md` | How to propose, save, show, and change a flow | When the flow is not decided, or when the request is about the flow |
| `references/split.md` | The task list and the order of the tasks | When a request does not fit in one task |
| `references/resume.md` | How far an earlier run came, and what is left | When the project holds work of an earlier run |
| `references/held.md` | An AC that holds before the implementation | When the test of a changed AC passes before the implementation |
| `references/bug-fix.md` | The guard for the behavior next to a bug | For a bug fix |
| `references/refactoring.md` | The procedure for a behavior-preserving change | For such a change |

The scripts `flow.sh`, `steps.sh`, `lines.sh`, and `lines.py` move to `skills/atdd/scripts/`.
`SKILL.md` registers the hooks of `lines.sh` next to the hooks of `place.sh`.

### Start of a run

| The request | The flow | What the run does |
|---|---|---|
| Is about the flow itself | Decided or not | It follows `setup.md` and ends. |
| Any other request | Not decided | It follows `setup.md` with one question, reads the flow again, and goes on with the request. |
| Any other request | Decided | It follows `flow.md`. The step `atdd` is the four steps of `SKILL.md`. |

`steps.sh` reads the flow for a request, and `flow.sh show` reads it for the setup. The hooks start to wait for the first step line only after `steps.sh`, so a run that only changes the flow writes no step line.

### The value `report`

With `flow_until: report`, the steps end with the last skill of `flow_after`, or with `atdd` when there is none. The run makes no commit.
For a split request, the run ends after one task, as with `commit` and `pr`. It checks the item of the task in the task list at the end of the task, because no step `commit` does it.

### The calls that the hooks refuse

Between the first step line and the next one, the hooks refuse the calls that do the work of a later step.
A call of the atdd skill was one of them. It no longer happens inside a run, so a call of `record.sh` takes its place: it is the first call that only the step `atdd` makes.

## Alternatives

- A flow of `interview` and `atdd` could skip `references/flow.md`. A run would then follow one of two texts for the same steps, and each needs its own tests.
- `flow.sh show` could replace `steps.sh`. The hooks could then not tell a run that only shows the flow from a run that takes a request through it.
- The report could stand in place of the lines of the flow when the last step is `atdd`. The hooks end their wait at the line `Flow: ...`, so every run writes that line.

## Open points

None.

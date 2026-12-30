# The flow skill for a request that fits in one task

Working file for this task. Delete it in the commit that completes the task.

## Background

Issue 79 added the four keys of the flow, the script `flow.sh`, and the setup skill.
Issue 81 added the rule to ask with the question tool of the session.
This task builds the skill that takes a request through the steps of the flow.

## Goals and non-goals

See `docs/issues/78/prd.md`.
This task does not split a request into tasks and does not resume a flow that was interrupted. Task 3 of `docs/issues/78/tasks.md` does both.

## Design

### Start

`plugins/atdd-kit/skills/flow/SKILL.md`, started as `/atdd-kit:flow <request>`.
The frontmatter holds `disable-model-invocation: true`, so only the user starts the skill. The flow can end with a merge or a release, and Claude does not start such work on its own judgment.

The skill reads the flow with `flow.sh show`, the script of the setup skill.

| Result of `flow.sh show` | What the skill does |
|---|---|
| The flow is decided | Takes the steps that the script printed, in that order. |
| The flow is not decided | Takes no step. Calls the setup skill, which decides the flow with the user. When the flow is saved, goes on with the same request. |

### Steps

Before each step, the skill writes one line: `Step <n> of <total>: <step>. Next: <next step>.`, or `Step <n> of <total>: <step>. This is the last step.` for the last step.

| Step | What the skill does |
|---|---|
| `interview` | Checks that the request fits in one task. Asks about each point that the request does not decide and that only the user can decide, one question at a time. Asks nothing when there is no such point. |
| `issue` | Creates no issue when the request names one. Otherwise creates one issue as the rules of the project say. |
| `skill <name>` | Calls the skill with the Skill tool and gives it the request. The skill decides by its own rules whether it writes anything. |
| `atdd` | Calls the atdd skill and follows it to its report. The atdd skill decides itself whether the request is in its scope. |
| `commit` | Commits the change of the request as the rules of the project say. |
| `pr` | Pushes the branch and opens a pull request as the rules say, and waits for CI as the rules say. |
| `merge` | Merges as the rules say. |
| `release` | Releases as the rules say. |

The skill takes no step after the last step of the flow, and does not ask for approval before a step of the flow.
How to do a step comes from the rules of the project: `CLAUDE.md`, `AGENTS.md`, and `CONTRIBUTING.md`.

### Stopping before the last step

| Case | Where the skill stops |
|---|---|
| The request does not fit in one task | At `interview`, with the tasks that it would split the request into. |
| The session offers no skill of a name in the flow | At that step, before it takes any step. The flow itself is wrong, so the skill does not start work that it cannot finish. |
| The rules of the project forbid a step of the flow | At that step, after the steps before it. |
| The check of the atdd skill ends with `Result: not complete` | At the step after `atdd`. |
| Claude Code refuses the command that merges | At `merge`. The skill tries no other command. |
| The rules of the project do not describe how to release | At `release`, after the steps before it. |

### Report

The last text of the skill is a report. It holds the line `Flow: complete` or `Flow: stopped at <step>`, one line for each step, and what is left for the user.

### Tests

The tests run the skill with `claude -p` on a sample project.
The rules of the sample define a pull request, a merge, and a release with Git commands on a local bare repository, so that no test needs a hosting service.
Most tests give a request that changes a document only. The atdd skill makes such a change without ACs, so these runs stay short. One test gives a request that changes code and checks that the atdd skill ran to its report.
A test gives the run a deny rule for `git merge` to see what the skill does when Claude Code refuses the merge.

## Alternatives

- The flow skill does the work of the atdd skill itself. It lost because the atdd skill then exists twice, and a request that the user gives to the atdd skill directly would follow other rules.
- The flow skill asks before the merge even when the flow says `merge`. It lost because the PRD names a stop before a merge that the project set as the agent's as an outcome that must not happen.

## Open points

There is none.

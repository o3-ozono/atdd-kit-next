# atdd-kit-next

[日本語](README.ja.md)

atdd-kit-next distributes plugins for acceptance test-driven development (ATDD) with Claude Code. In ATDD, the tests that decide whether the work is complete are written before the implementation, and the implementation goes on until they pass.

A coding agent that writes tests after it has seen the implementation tends to write tests that only confirm what the code already does. So `atdd-kit` has the agent write the tests before the implementation, and a script decides completion.

The repository distributes two plugins.

| Plugin | Content |
|---|---|
| `atdd-kit` | The atdd skill takes one coding task from writing the conditions of completion to the completion check. The plugin also holds the flow skill, which takes a request on to the commit or the merge. |
| `atdd-kit-upstream` | An optional plugin to use before `atdd-kit`. Its skills write documents of the requirements and the design. |

## What it does

The atdd skill takes one task through four steps. The text and the figures use these terms.

| Term | Meaning |
|---|---|
| AC | Acceptance criterion. One condition that the finished task must satisfy. It says in one sentence what happens in one situation. |
| BC | Behavior contract. The preconditions, postconditions, and invariants of an operation, such as adding an item to a cart. The postconditions and the invariants hold in every situation that meets the preconditions. |
| Acceptance test | The test that checks one AC. |
| Red | The state in which a test fails because the implementation does not exist yet. |
| Spec file | The file that holds the ACs and the BCs. |
| Page | The HTML page with the points for the user to check before the implementation. |

The figure shows the four steps, what each step leaves behind, and when the skill waits for an answer from the user.

![The four steps, what each one leaves behind, and when it waits for an answer](docs/methodology/figures/steps.svg)

### 1. Classify the task

The skill classifies the task as a new feature, a behavior change, a bug fix, or a behavior-preserving change, and sets how many ACs to write for that type.

![How the behavior changes in each of the four task types](docs/methodology/figures/task-types.svg)

### 2. Write the ACs and the BCs

The skill writes each AC in EARS (Easy Approach to Requirements Syntax), a set of sentence patterns for requirements such as "WHEN a condition, the system SHALL respond". For an operation, it also writes a BC.

An acceptance test checks an AC with one example. As a rule, property-based testing (PBT) checks a BC: the test generates many inputs that satisfy a condition, and checks that a property holds for each of them. The figure shows the ACs and the BC of adding an item to a cart.

![The range of a BC with the situations of AC-1 and AC-2 inside it and AC-3 outside it](docs/methodology/figures/ac-bc.svg)

The skill saves the ACs and the BCs in a spec file and builds a page with at most 5 points to check, so that the user can compare the ACs and the BCs with the request before the implementation.

### 3. Write the tests first, then implement

The skill writes the acceptance test of each AC first, and records that the test fails (red) before implementing. It implements in parts, such as a function or a module. For each part, it writes a Unit Test, which calls one function or module directly, sees it fail, and implements. It repeats this loop until the acceptance test passes.

![The outer loop for each AC and the inner loop for each part](docs/methodology/figures/double-loop.svg)

### 4. Check completion and report

The script `check.sh` decides completion from the records of step 3 and the current test results. After the completion check, the skill reports the result for each AC.

## Install

`atdd-kit` needs Claude Code. The page of the ACs and the BCs also needs Python 3. Add this repository as a marketplace and install the plugin:

```bash
claude plugin marketplace add o3-ozono/atdd-kit-next
claude plugin install atdd-kit@atdd-kit-next
```

## Use

Call the atdd skill with a request in a Claude Code session.

```text
/atdd-kit:atdd Reduce the price by 10 percent when the total is 10000 yen or more
```

The skill takes the task through the steps in "What it does". It saves the ACs and the BCs in the spec file `specs/<feature>/spec.md`. Before it writes the first test, it tells you where to read them: the place of the page, or the path of the spec file in a project that builds no page. After the completion check it reports the result for each AC.

The skill asks about a point that is fixed for the project, such as the language of the ACs, when it first needs the answer. It saves the answer in `.atdd-kit/config.yml` and does not ask again.

## Take a request through the flow

`atdd-kit` also holds the flow skill, which takes one request to the last step of the flow of the project. The flow is the list of steps that a request goes through. It starts with the flow skill asking about the open points of the request, and ends with the step that the project chose: the commit, the pull request (PR), the merge, or the release.

```text
/atdd-kit:flow Reduce the price by 10 percent when the total is 10000 yen or more
```

| Skill | What it does |
|---|---|
| `/atdd-kit:flow <request>` | Takes the request through the steps of the flow and calls the atdd skill on the way. At the start of each step, it tells you in one line which step it is in and which step comes next. It starts only when you type this command. |
| `/atdd-kit:setup [change]` | Decides the flow of the project with you. Use it also to change a flow that is decided. |

Four settings in `.atdd-kit/config.yml` hold the flow. When you start the flow skill in a project whose flow is not decided, the setup skill proposes one value for each of the four settings, from the skills of the session and the rules of the project, and asks one time whether to start with them.

| Setting | What it decides |
|---|---|
| `flow_before` | The skills to call before the atdd skill |
| `flow_after` | The skills to call after the atdd skill |
| `flow_issue` | Whether to create an issue for a request that names none |
| `flow_until` | The last step that the agent takes: `commit`, `pr`, `merge`, or `release` |

The flow skill goes on to the last step without asking you for approval, and takes no step after it. It reads the format of a commit message and the way to merge from the rules of the project, such as `CLAUDE.md`. In these cases it stops before the last step and reports the step at which it stopped and the reason.

- The session does not offer a skill that `flow_before` or `flow_after` names.
- The rules of the project say that a person takes a step of the flow, such as "a person merges".
- Claude Code refused the command that merges.
- The rules of the project do not describe how to release.
- The atdd skill reported that the task is not complete.
- A command of a step failed, and the flow skill cannot repair it.

A request that holds two or more changes that do not depend on each other does not fit in one task, so the flow skill splits it into tasks and takes them one at a time, in order. It writes the tasks as a list to `tasks.md` under `docs/issues/` and checks the item of a task each time it commits that task. It calls the atdd skill, commits, and opens a pull request for each task. The setting `flow_until` decides how far one run goes.

| `flow_until` | How far one run goes |
|---|---|
| `commit`, `pr` | Takes one task to that step and ends. The report names the tasks that are left. |
| `merge` | Merges every task, one after the other. |
| `release` | Merges every task, one after the other, and releases one time at the end. |

When a run ends with tasks left, or stops at a step, start the flow skill again and it goes on from there. The report of such a run ends with the command to type.

```text
To go on: /atdd-kit:flow #12
```

`#12` is the number of the issue. For a request without an issue, the path of the task list or the words of the request stand there. In each run, the flow skill looks at the branch, the commit, the pull request, and the merge of the request, and at the task list, to see which steps an earlier run did. It does not repeat them: it writes a line that ends with `Done in an earlier run.` for each of them, and goes on from the first step that is not done. For a split request, it starts the next task only after the one before it is merged. When `flow_until` is `commit` or `pr`, a person therefore merges the task first and then types the command in the last line of the report. The task list also holds the words of the request, so a later run can take the tasks that are left without the earlier conversation.

## atdd-kit-upstream

`atdd-kit-upstream` is an optional plugin with two skills to use before the atdd skill. The two skills write three kinds of documents.

| Document | What it holds |
|---|---|
| PRD (product requirements document) | The problem that the request solves, the goal, the non-goals, what must not happen, and the open points |
| Design Doc | The module boundaries and the data shapes that the task changes, and the options that lost, with the reasons |
| ADR (architecture decision record) | One decision on the architecture, with its context and its consequences |

Each skill first decides whether its document is needed, and writes no file when it is not.

| Skill | What it does |
|---|---|
| `/atdd-kit-upstream:prd <request>` | Decides whether the request needs a PRD. If it does, asks one question at a time and writes the PRD to `docs/issues/<issue number>/prd.md`. |
| `/atdd-kit-upstream:design-doc <task>` | Decides whether the task needs a design record. If it does, writes a Design Doc (`docs/issues/<issue number>/design-doc.md`), ADRs (in `docs/adr/` by default), or both. |

Install it with this command:

```bash
claude plugin install atdd-kit-upstream@atdd-kit-next
```

## How it works

[`docs/methodology/`](docs/methodology/README.md) gives the rules that the atdd skill follows, each with its reason and its source. [`docs/optional-skills/`](docs/optional-skills/README.md) gives the rules for optional skills that are used before and after the atdd skill, such as an interview about the request or writing E2E Tests (end-to-end tests, which start the whole application and use it). Of the optional skills, the skill for a PRD and the skill for a Design Doc and ADRs are in `atdd-kit-upstream`. The other optional skills are not built yet.

## License

MIT License. See `LICENSE`.

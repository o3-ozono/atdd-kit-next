# atdd-kit-next

[日本語](README.ja.md)

atdd-kit-next distributes plugins for acceptance test-driven development (ATDD) with Claude Code. In ATDD, the tests that decide whether the work is complete are written before the implementation, and the implementation goes on until they pass.

A coding agent that writes tests after it has seen the implementation tends to write tests that only confirm what the code already does. So `atdd-kit` has the agent write the tests before the implementation, and a script decides completion.

The repository distributes three plugins.

| Plugin | Content |
|---|---|
| `atdd-kit` | Holds one skill, the atdd skill. It takes a coding request from writing the conditions of completion to the completion check, and goes on to the commit or the merge as the settings of the project say. |
| `atdd-kit-upstream` | An optional plugin to use before `atdd-kit`. Its skills write documents of the requirements and the design. |
| `atdd-kit-ios` | An optional plugin for projects whose tests run with `xcodebuild`. Its skill also checks whether the selected tests ran. |

## What it does

The atdd skill takes one task through four steps. The text and the figures use these terms.

| Term | Meaning |
|---|---|
| AC | Short for acceptance criteria. One AC is one condition that the finished task must satisfy. It says in one sentence what happens in one situation. |
| BC | Behavior contract. The preconditions, postconditions, and invariants of an operation, such as adding an item to a cart. The postconditions and the invariants hold in every situation that meets the preconditions. |
| Acceptance test | The test that checks one AC. |
| Red | The state in which a test fails because the implementation does not exist yet. |
| Spec file | The file that holds the ACs and the BCs. |
| Page | The HTML page that sums up the task from the request to the tests, for the user to check before the implementation. |

The figure shows the four steps, what each step leaves behind, and when the skill waits for an answer from the user.

![The four steps, what each one leaves behind, and when it waits for an answer](docs/methodology/figures/steps.svg)

### 1. Classify the task

The skill classifies the task as a new feature, a behavior change, a bug fix, or a behavior-preserving change, and sets how many ACs to write for that type.

![How the behavior changes in each of the four task types](docs/methodology/figures/task-types.svg)

### 2. Write the ACs and the BCs

The skill writes each AC in EARS (Easy Approach to Requirements Syntax), a set of sentence patterns for requirements such as "WHEN a condition, the system SHALL respond". For an operation, it also writes a BC.

An acceptance test checks an AC with one example. As a rule, property-based testing (PBT) checks a BC: the test generates many inputs that satisfy a condition, and checks that a property holds for each of them. The figure shows the ACs and the BC of adding an item to a cart.

![The range of a BC with the situations of AC-1 and AC-2 inside it and AC-3 outside it](docs/methodology/figures/ac-bc.svg)

The skill saves the ACs and the BCs in a spec file and builds a page that sums up why the task is done, how it is built, what must hold, and how it is tested. The user checks the whole flow before the implementation, and opens the details and asks only where something looks wrong. The skill writes no test and no code before the user has approved the ACs and the BCs.

In a behavior change, the skill looks for the existing tests that expect the old behavior when it writes the ACs, and records the files that it will rewrite or remove with `record.sh outdated`. The page lists them, and in a project that builds no page the skill names the files in the reply that asks for the approval. The skill changes no recorded file before the user has approved. A test that turns up after the approval is left as it is and recorded, and the skill asks for the approval again.

### 3. Write the tests first, then implement

The skill writes the acceptance test of each AC first, and records that the test fails (red) before implementing. It implements in parts, such as a function or a module. For each part, it writes a Unit Test, which calls one function or module directly, sees it fail, and implements. It repeats this loop until the acceptance test passes.

![The outer loop for each AC and the inner loop for each part](docs/methodology/figures/double-loop.svg)

### 4. Check completion and report

The script `check.sh` decides completion from the records of step 3 and the current test results. After the completion check, the skill reports the result for each AC.

The skill reads the command that the completion check runs from the project, for example from its CI definition, and saves it as `test_command` in `.atdd-kit/config.yml`. A project whose run of every test takes more than 3 minutes can save a command that runs the tests that it selects for a change as `test_select_command`. The completion check then runs that command, and the skill says in the report that it did not run every test.

While a test fails that already failed before the task, the completion check does not become complete. The skill does not repair or change that test. It first tries whether the failure goes away when it takes in the default branch of the remote and sets up what the documents of the project ask for. A test that still fails is recorded with `record.sh before`, together with the reason why the task cannot make it pass. The script records the test only when it also fails against the last commit and against the default branch of the remote. When such tests are all that is left, the skill asks you whether to stop and repair them first, or to go on.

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

In a project that has not used it before, the skill first asks one time how far to take a request, see "Take a request through the flow". Then it takes the task through the steps in "What it does". It saves the ACs and the BCs in the spec file `specs/<feature>/spec.md`. Before it writes the first test, it tells you where to read them, asks whether they are right, and stops: the place is that of the page, or the path of the spec file in a project that builds no page. When you answer "OK", it goes on to the tests and the implementation, and reports the result for each AC after the completion check. When you ask a question or want a change, it answers or changes the ACs, and asks again.

The skill asks about a point that is fixed for the project, such as the language of the ACs, when it first needs the answer. It saves the answer in `.atdd-kit/config.yml` and does not ask again.

## Take a request through the flow

The atdd skill takes one request to the last step of the flow of the project. The flow is the list of steps that a request goes through. It starts with a step in which the skill asks about the open points of the request, and ends with the step that the project chose: the report, the commit, the pull request (PR), the merge, or the release. The order of the steps is fixed, and the four steps of "What it does" are one step with the name `atdd`.

```text
open points → issue → skills of flow_before → atdd → skills of flow_after → commit → PR → merge → release
```

Four settings in `.atdd-kit/config.yml` decide which of these steps the skill takes. At the start of each step, it tells you in one line which step it is in and which step comes next.

| Setting | What it decides |
|---|---|
| `flow_before` | The skills to call before the step `atdd` |
| `flow_after` | The skills to call after the step `atdd` |
| `flow_issue` | Whether to create an issue for a request that names none |
| `flow_until` | The last step that the agent takes: `report`, `commit`, `pr`, `merge`, or `release`. With `report`, the agent changes the files and ends with the report, without a commit |

When you give the first request in a project whose flow is not decided, the skill proposes one value for each of the four settings, from the skills of the session and the rules of the project, and asks one time whether to start with them. Write in your answer what you want to change. The skill saves the answer and goes on with the request that you gave. It asks nothing about the flow for later requests. To see or change a flow that is decided, call the atdd skill too.

```text
/atdd-kit:atdd Show me the flow
/atdd-kit:atdd Change the flow to end with the PR
```

The skill waits for your approval in one place only: in the step `atdd`, after it wrote the ACs and the BCs. After the approval it goes on to the last step, and takes no step after it. In a project that should go on without the approval, write `spec_approval: none` in `.atdd-kit/config.yml`. For a request that changes what code does, Claude can start the atdd skill although you did not type the command, and it then also goes on to the step in `flow_until`. In a project where a person merges, set `flow_until` to `report`, `commit`, or `pr`.

The skill reads the format of a commit message and the way to merge from the rules of the project, such as `CLAUDE.md`. In these cases it stops before the last step. It reports the step at which it stopped, the reason, and what you do before it can go on.

- The session does not offer a skill that `flow_before` or `flow_after` names.
- The rules of the project say that a person takes a step of the flow, such as "a person merges".
- Claude Code refused the command that merges.
- The rules of the project do not describe how to release.
- The completion check still says that the task is not complete, and the skill cannot repair it.
- A test that failed before the task still fails. Also when you chose to go on, the skill stops before the steps that merge and release.
- A command of a step failed, and the skill cannot repair it.

A request that holds two or more changes that do not depend on each other does not fit in one task, so the skill splits it into tasks and takes them one at a time, in order. It writes the tasks as a list to `docs/issues/<number of the issue>/tasks.md`, with a short name in place of the number for a request without an issue, and checks the item of a task each time it finishes that task. Each task gets its own ACs and tests, its own commit, and its own pull request. The setting `flow_until` decides how far one run goes.

| `flow_until` | How far one run goes |
|---|---|
| `report`, `commit`, `pr` | Takes one task to that step and ends. The report names the tasks that are left. |
| `merge` | Merges every task, one after the other. It waits for your approval of the ACs and the BCs of each task. |
| `release` | Merges every task, one after the other, and releases one time at the end. |

When a run ends with tasks left, or stops at a step, start the atdd skill again and it goes on from there. The report of such a run ends with the command to type.

```text
To go on: /atdd-kit:atdd #12
```

`#12` is the number of the issue. For a request without an issue, the path of the task list or the words of the request stand there. In each run, the skill looks at the branch, the commit, the pull request, and the merge of the request, and at the task list, to see which steps an earlier run did. It does not repeat them: it writes a line that ends with `Done in an earlier run.` in its reply for each of them, and goes on from the first step that is not done.

For a split request with `flow_until` set to `commit` or `pr`, the skill starts the next task only after the commit of the one before it is in the default branch. A person merges the work branch or the pull request first and then types the command in the last line of the report. With `report`, the skill takes the first task whose item is not checked, whether or not the earlier change is committed. The task list also holds the words of the request, so a later run can take the tasks that are left without the earlier conversation.

## Give work to a subagent

A subagent is another agent that the main conversation starts for one piece of work. It does the work in a context of its own and returns only the result. Four settings in `.atdd-kit/config.yml` decide which work of the atdd skill goes to a subagent, and on which model.

| Setting | The work | Default |
|---|---|---|
| `agent_research` | Reads the code and the documents that the request touches, before the ACs are written | `none` |
| `agent_ac_reading` | Reads the ACs and the BCs once as a reader who does not know the conversation, and reports each sentence that has more than one meaning | `haiku` |
| `agent_implementation` | Implements until the tests pass, after red is recorded for every AC and every BC | `none` |
| `agent_skills` | Runs a skill that `flow_before` or `flow_after` names | `none` |

| Value | Meaning |
|---|---|
| `none` | No subagent. For `agent_ac_reading`, nobody reads the ACs and the BCs. For the other settings, the main conversation does the work |
| `session` | A subagent on the same model as the session |
| `haiku`, `sonnet`, `opus`, `fable` | A subagent on the model of that name |

For `agent_skills`, write the name and the value of each skill that goes to a subagent.

```yaml
agent_research: sonnet
agent_ac_reading: haiku
agent_implementation: session
agent_skills: atdd-kit-upstream:prd sonnet, atdd-kit-upstream:design-doc opus
```

In a project whose flow is not decided, the skill shows these four values together with the flow that it proposes, and the same single question decides both. In a project whose flow is decided, it asks nothing and uses the default of each setting that is not written. To change a value, call the atdd skill.

```text
/atdd-kit:atdd Give the implementation to a subagent on Sonnet
```

When the skill saves these four settings, it also writes the meaning, the values, and an example of each item of the settings file into the file, as comments.

When the skill tries to start a subagent for work that the settings do not give to one, or on another model, a hook of the plugin refuses the call. The records of red, the completion check, the questions to you, and the steps from the commit on stay in the main conversation with every setting.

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

### Run the tests of an Xcode project

`xcodebuild` exits with 0 even when no test matches `-only-testing`. A wrong test name then looks like a pass, which is a problem for ATDD, where a test has to fail first. The skill `xcode-test` of `atdd-kit-ios` runs `xcodebuild` through a script that fails when a selected test did not run.

After the install, the agent uses the skill whenever it runs tests with `xcodebuild`, also when the atdd skill records a failing test. You can also call it yourself.

```text
/atdd-kit-ios:xcode-test Run the tests of AppTests
```

It needs Xcode and the Python 3 that comes with Xcode. Install it with this command:

```bash
claude plugin install atdd-kit-ios@atdd-kit-next
```

## How it works

[`docs/methodology/`](docs/methodology/README.md) gives the rules that the atdd skill follows, each with its reason and its source. [`docs/optional-skills/`](docs/optional-skills/README.md) gives the rules for optional skills that are used before and after the atdd skill, such as an interview about the request or writing E2E Tests (end-to-end tests, which start the whole application and use it). Of the optional skills, the skill for a PRD and the skill for a Design Doc and ADRs are in `atdd-kit-upstream`, and the skill that runs the tests of an Xcode project is in `atdd-kit-ios`. The other optional skills are not built yet.

## License

MIT License. See `LICENSE`.

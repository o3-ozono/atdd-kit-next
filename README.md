# atdd-kit-next

[日本語](README.ja.md)

atdd-kit-next distributes plugins for acceptance test-driven development (ATDD) with Claude Code. It holds two plugins now. `atdd-kit` takes one coding task from writing the acceptance criteria (ACs) to the completion check. `atdd-kit-upstream` is an optional plugin to use before `atdd-kit`. Its skills write a PRD (a document of the requirements), a Design Doc (a document of the design), and ADRs (records of architecture decisions).

A coding agent that writes tests after it has seen the implementation tends to write tests that only confirm what the code already does. So `atdd-kit` has the agent write the tests before the implementation, and a script decides completion.

## What it does

The atdd skill takes one task through four steps. The figure shows the four steps, what each step leaves behind, and when the skill waits for an answer from the user.

![The four steps, what each one leaves behind, and when it waits for an answer](docs/methodology/figures/steps.svg)

### 1. Classify the task

The skill classifies the task as a new feature, a behavior change, a bug fix, or a behavior-preserving change, and sets how many ACs to write for that type.

![How the behavior changes in each of the four task types](docs/methodology/figures/task-types.svg)

### 2. Write the ACs and the BCs

The skill writes each AC in EARS, a fixed sentence pattern such as "WHEN a condition, the system SHALL respond". For an operation such as adding an item to a cart, it writes the preconditions, postconditions, and invariants as a behavior contract (BC). An AC says what happens in one situation. A BC says what holds in every situation that meets its preconditions.

![The range of a BC with the situations of AC-1 and AC-2 inside it and AC-3 outside it](docs/methodology/figures/ac-bc.svg)

The skill saves the ACs and the BCs in a spec file and builds a page with at most 5 points to check, so that the user can compare them with the request before the implementation.

### 3. Write the tests first, then implement

The skill writes the acceptance test of each AC first, and records that the test fails before implementing. While it implements, it repeats a loop of writing a Unit Test, seeing it fail, and implementing, until the acceptance test passes.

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

## atdd-kit-upstream

`atdd-kit-upstream` is an optional plugin with two skills to use before the atdd skill. Each skill first decides whether its output is needed, and writes no file when it is not.

| Skill | What it does |
|---|---|
| `/atdd-kit-upstream:prd <request>` | Decides whether the request needs a PRD. If it does, asks one question at a time and writes the problem, the goal, the non-goals, what must not happen, and the open points to `docs/issues/<issue number>/prd.md`. |
| `/atdd-kit-upstream:design <task>` | Decides whether the task needs a design record. If it does, writes a Design Doc (`docs/issues/<issue number>/design-doc.md`), ADRs (in `docs/adr/` by default), or both. |

Install it with this command:

```bash
claude plugin install atdd-kit-upstream@atdd-kit-next
```

## How it works

[`docs/methodology/`](docs/methodology/README.md) gives the rules that the atdd skill follows, each with its reason and its source. [`docs/optional-skills/`](docs/optional-skills/README.md) gives the rules for optional skills that are used before and after the atdd skill, such as an interview about the request or writing E2E Tests. Of the optional skills, the skill for a PRD and the skill for a Design Doc and ADRs are in `atdd-kit-upstream`. The other optional skills are not built yet.

## License

MIT License. See `LICENSE`.

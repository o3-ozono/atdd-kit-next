# atdd-kit-next

[日本語](README.ja.md)

atdd-kit-next distributes plugins for acceptance test-driven development (ATDD) with Claude Code. It holds one plugin now, `atdd-kit`, which takes one coding task from writing the acceptance criteria (ACs) to the completion check.

A coding agent that writes tests after it has seen the implementation tends to write tests that only confirm what the code already does. So `atdd-kit` has the agent write the tests before the implementation, and a script decides completion.

## What it does

- Classifies the task as a new feature, a behavior change, a bug fix, or a behavior-preserving change, and sets how many ACs to write for that type.
- Writes each AC in EARS, a fixed sentence pattern such as "WHEN a condition, the system SHALL respond", and writes the preconditions, postconditions, and invariants of an operation as a behavior contract (BC).
- Writes the acceptance test of each AC first, and records that the test fails before implementing.
- Decides completion with the script `check.sh`, from the records and the test results.
- Saves the ACs and the BCs in a spec file and builds a page from it, so that the user can compare them with the request before the implementation.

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

## How it works

[`docs/methodology/`](docs/methodology/README.md) gives the rules that the skill follows, each with its reason and its source. [`docs/optional-skills/`](docs/optional-skills/README.md) gives the rules for optional skills that are used before and after the atdd skill, such as an interview about the request or writing E2E Tests. The optional skills are not built yet.

## License

MIT License. See `LICENSE`.

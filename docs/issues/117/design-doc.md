# The completion check reads its test commands from the project settings

Working file for this task. Delete it in the commit that completes the task.

An AC (acceptance criterion) is one condition that the finished task must satisfy. A BC (behavior contract) holds the terms of one operation.

## Background

`check.sh` decides completion. It takes the command for every test of the project as the argument of `--all`, runs it once, and answers not complete when it fails.
The agent builds that command in each run. `SKILL.md`, `refactoring.md`, and `subagents.md` each call it "the command that runs every test of the project" and say nothing about where it comes from.

`docs/methodology/rules.md` splits the tests when the run of every test takes more than 3 minutes. Before a push, a developer then runs a part of the tests and the acceptance tests of the ACs of the task. The other tests run in CI.
The rule selects that part by how long a test takes. A test that a change touches can be slow, so the task changes the rule: a project selects the tests that the change touches, and selects by time only where it cannot tell which tests those are.
The completion check is the run before a push. It already runs the recorded test of each AC and each BC of the task.

The settings file holds one value in each line. `settings.sh` reads a value without a comment at its end and without quotes around it.

## Goals and non-goals

Issue #117 gives the problem, the goal, and what stays as it is.

## Design

| Part | What changes |
|---|---|
| `.atdd-kit/config.yml` | The new keys `test_command` and `test_select_command`. The decision is in `docs/adr/0006-test-commands-in-project-settings.md`. |
| `tests.sh` | New. `tests.sh show` prints the two values and the command that the completion check runs. `tests.sh all '<command>'` saves `test_command`. `tests.sh select '<command>'` and `tests.sh select none` save `test_select_command`. The script refuses a value that the settings file cannot give back as it was written. |
| `check.sh` without `--all` and `--no-all` | Reads the two keys. With a command in `test_select_command`, it runs that command in place of the command for every test, and it prints a line that says that every test was not run, with the command of `test_command`. Without such a command, it runs the command of `test_command`. Without `test_command`, it runs nothing and says how to save the command. |
| `check.sh` after a run of every test | Prints the seconds that the run took. When the run took more than 180 seconds and the settings hold no line of `test_select_command`, it prints a line that says so. |
| `check.sh` with `--all` or `--no-all` | Stays as it is. |
| `examples.sh` | Writes a comment for each of the two keys. |
| `SKILL.md`, `refactoring.md`, `subagents.md`, `report.md`, `setup.md` | The skill saves the command for every test when the settings hold none, runs `check.sh` without a command, repeats the line about 180 seconds in the report, and names in the report the tests that the completion check did not run. |
| `docs/methodology/rules.md` and its Japanese file | The section "When the tests run" says how a project selects tests after a split: by what the change touches, and by time only where the project cannot tell. The limit of 3 minutes and the three stages stay. |

The data goes this way: the skill reads the command from the CI definition and the build files of the project, saves it with `tests.sh all`, and runs `check.sh <spec-file>`. The script reads the settings, runs one command, and prints which tests ran.

An AC that stood before the task has no record in the task. Today it counts when every test passes. With a command in `test_select_command` it counts when the selected tests pass, and its row says so.

The limit of 180 seconds is the limit of the methodology. A test sets a lower limit through the environment, so that no test waits 3 minutes.

## Alternatives

| Option | Why it lost |
|---|---|
| Keep the command in the text of the skill only | An agent can give another command, and no script test can see it. |
| Let `check.sh` run the selected tests and then every test in the background | The turn ends before the result, and the report would name a run that nobody read. |
| Let the skill select the tests from the changed files by rules of its own | The skill would have to know how each test runner maps a file to its tests, and a test that the rules miss fails only after the merge. The project's own tool does this better. |
| Ask the user in the middle of the flow when a run is slow | The flow stops for a question that can wait. The report carries it, and a request changes the setting. |
| Select the tests by the layer of each test | A slow Unit Test delays a task as much as a slow E2E Test (E2E is short for end-to-end), and the layer says nothing about what a change touches. |
| Ask for the command for every test before the first task | The project already states it in its CI definition, so the user has nothing to decide. |

## Open points

None.

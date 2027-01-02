# Tests that fail before the task

Working file for this task. Delete it in the commit that completes the task.

## Background

The atdd skill decides completion with `check.sh`. The script runs the command of the completion check, which is the command for every test of the project or the command that the project selects, and it answers complete only when that command passes.

That command can fail for a cause that the task did not create: a test that already failed in the last commit, or a test that fails only on this machine.
`check.sh` then answers not complete, and the skill stops at the step `atdd`, as the flow says.
Nothing tells the agent how to show that a failure is older than the task, and nothing tells it what to write in the report. Each agent checks in its own way, and the user cannot tell a checked claim from a guess.

The scripts already treat the last commit as the code before the task: `record.sh reset` reads the acceptance criteria (ACs) that stood before the task from it, and a test file that differs from it counts as added in the task.

## Goals and non-goals

The goals and the non-goals are in issue 118. In short: record that a test fails against the code before the task, show such failures apart from the failures of the task, and ask the user whether to go on when only they are left. The task still does not count as complete, and the skill does not repair such a test on its own.

A way to go on while a test fails can become the usual way, and then a failing test is ignored. The design keeps it to the failures that the task cannot avoid, with the four limits of the section "Limits".

## Design

### A new kind of record

`record.sh before <spec-file> '<reason>' -- '<command>'` records one test that fails before the task. `<command>` runs that test alone, and `<reason>` says why the task cannot make it pass.
For a behavior-preserving change, the first argument is the name of the change in place of the spec file, as for `record.sh guard`.

The script runs the command up to three times, and stops at the first run that passes or that could not run:

1. in the working tree, as it stands
2. in a copy of the last commit, which the script makes with `git worktree add --detach` in a temporary folder and removes afterward
3. in a copy of the commit that `refs/remotes/origin/HEAD` names, when the repository holds that ref and it names another commit than the last commit

It records the test only when every run fails. It prints the exit code and the last lines of each run, so that the agent can compare the causes.
It records nothing in these cases, and says why:

| Case | What it shows |
|---|---|
| The command passes in the working tree | There is no failure to record. |
| The command passes in the copy of the last commit | The change of the task causes the failure. |
| The command passes in the copy of the default branch of `origin` | That branch already holds the repair, or a commit that it does not hold brought the failure. The branch of the task takes that branch in, or those commits are repaired. |
| The command could not run in one of the runs: it ends with the exit code 126 or 127 | A command that does not start says nothing about the test. A command name with a typing error would otherwise be recorded as a failure. |
| The call gives no reason | Nobody can judge a failure that is set aside without a reason. |
| The project has no Git repository, or no commit | There is no code before the task to run. |
| The working tree holds no change since the last commit | The last commit already holds the task, so it is not the code before it. |

The record holds the command, the reason, the commit, and the exit codes. It holds no test file, because the test is not a test of the task.
The script changes no file of the working tree, and it leaves the index, the stash, and the list of worktrees as they were.

### The completion check

`check.sh` prints one row for each such record, after the rows of the guards, with the name `before-<n>`, and the reason in the line after the row.

| The command now | State | Counts as a failure of the check |
|---|---|---|
| fails | `failed-before` | No |
| passes | `passes-now` | No |

When the command of the completion check fails and a row has the state `failed-before`, `check.sh` prints a line that starts with `Failed before the task:` and names those rows.
`check.sh` runs one command for all tests, so it does not know which tests of that command fail. The line says so, and tells the agent to read the output.
When the failed command is the only thing to fix, apart from the rows that fail only because of it, `check.sh` prints a second line that starts with `Only the command fails:`. The answer stays not complete in every case.

### The skill

A new reference file, `references/before.md`, holds the procedure. `SKILL.md` points to it from the line about `Result: not complete`.

1. For a failing test that the change of the task explains, fix the implementation.
2. For a failing test that the change does not explain, first try what removes the failure without a change to the code or the tests: fetch the default branch of the remote and take it in when it holds a repair, and set up what the documents of the project ask for.
3. When the test still fails, run `record.sh before` with a command for that test alone and with the reason, and compare the outputs that the script prints.
4. Do not change, skip, or repair such a test.
5. When `check.sh` prints the line `Only the command fails:` and every failing test in the output of the command has a row `failed-before`, ask the user whether to stop, so that the tests are repaired first, or to go on. The answer to stop is the first one, and the one that the skill recommends. When the step `atdd` is the last step, ask nothing.
6. After the answer to go on, take the steps of the flow up to the pull request. Do not take the step `merge` or `release`: stop at it.
7. The report never says that the task is complete. It repeats the line `Failed before the task:`, gives each `before-<n>` row with its command and its reason, and says what the user answered.

### Limits

| Limit | Who keeps it |
|---|---|
| A record needs a failure against the last commit and, when the repository knows it, against the default branch of `origin`. | `record.sh` |
| A record needs a reason, and the row, the question, and the report show it. | `record.sh`, `check.sh`, the skill |
| The question comes for every task, and the answer to stop is the recommended one. | The skill |
| The skill does not merge and does not release while such a failure is left. | The skill |

## Alternatives

| Option | Why it lost |
|---|---|
| Run the code before the task in place, with `git stash` | A run that is interrupted leaves the work of the task in the stash and the old code in the working tree. The copy never touches the working tree. |
| Run the whole command of the completion check against the last commit, in place of one test | The run can take as long as the completion check itself, and it still does not show that the task added no failure. One test is faster and names what fails. |
| Let the agent also give a command for every test except the recorded ones, so that the script can show that nothing else fails | Each test runner excludes tests in its own way, and every test runs one more time. The answer stays not complete either way, and the user decides with the list. |
| Count the task as complete when only recorded failures are left | A passing run of the command is what shows that earlier ACs still hold. Without it the script cannot say so. |
| Keep the commit of the start of the task in the records, in place of the last commit | The other scripts already take the last commit as the code before the task. A second definition would disagree with them. The run against the default branch of `origin` catches a failure that an earlier commit of the same branch brought. |
| Let the skill merge when the checks of the pull request pass | The checks of a project do not always run the test that fails, so a passing check does not show that the failure is gone. A person merges. |
| Ask for an issue that tracks the repair before a record | The skill would have to look for an issue that already tracks it, and a project without issues would have no way to record. The report names the failures, and the user decides where to track them. |

## Open points

There is none.

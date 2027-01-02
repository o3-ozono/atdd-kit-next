# failures-before

## Definitions

- `record.sh` and `check.sh` are scripts of the atdd skill. They run from the project root.
- The settings are the file `.atdd-kit/config.yml` in the project root.
- A key is the path of a spec file, or the name of a behavior-preserving change. An argument that holds a slash is the path of a spec file, and an argument without a slash is such a name, as for `record.sh guard`.
- A command passes when it exits with 0. A command could not run when it exits with 126 or 127. A command fails when it exits with any other code.
- The last commit is the commit that `HEAD` names in the Git repository that holds the project root. A project has a last commit when the project root is inside a Git repository with at least one commit.
- A copy of a commit is a folder outside the project that holds the files of that commit and no other file. A file that Git ignores is not in it. `record.sh before` makes the copy, runs the command in the folder of the copy that corresponds to the project root, and removes the copy before it exits.
- The remote default commit is the commit that the ref `refs/remotes/origin/HEAD` names in that Git repository: the default branch of the remote `origin`, as the repository last saw it. A project has a remote default commit when the repository holds that ref and the ref names another commit than the last commit. `record.sh before` reads the ref as it stands and fetches nothing.
- `record.sh before` runs its command at most three times, in this order: in the working tree, in a copy of the last commit, and, when the project has a remote default commit, in a copy of that commit. A run in which the command passes or could not run is the last run. The command fails in every run when it fails in each of those runs.
- The working tree is the project root with its files as they stand. It holds a change since the last commit when `git status --porcelain` prints at least one line in the project root: a file that Git tracks differs from the last commit, or a file exists that Git neither tracks nor ignores.
- A reason is a text that says why the task cannot make the test pass. `record.sh` does not judge what it says.
- A call of `record.sh before` is well-formed when it gets exactly these arguments in this order: a key, a reason, the word `--`, and a command. The reason and the command each are one line and hold at least one character that is not a space.
- `record.sh before` can run when these four conditions hold: the call is well-formed, the key is not a spec file that is open while the project waits for the approval, the project has a last commit, and the working tree holds a change since the last commit. It tests them in this order, and the first condition that does not hold decides what it prints and the code that it exits with.
- A before record is what `record.sh before` writes for a key: the command, the reason, the hash of the last commit, and the exit codes of its runs. `check.sh` numbers the before records of a key from 1, in the order in which they were written. `record.sh reset` removes them with the other records of the key. `record.sh` keeps the records of a key in the folder `.atdd-kit/run` of the project root, and Git ignores every file of that folder.
- The last lines of a run are the last 20 lines of what the command wrote to its standard output and its standard error, or all of them when there are fewer.
- The project waits for the approval while the settings do not hold the line `spec_approval: none`. A spec file is open while one of its ACs or BCs is not approved, as `specs/spec-approval/spec.md` says.
- The command of the completion check is the one command that `check.sh` runs for the tests of the project: the command that it gets with `--all`, or the command that it chooses from the settings, as `specs/test-commands/spec.md` says. With `--no-all`, `check.sh` runs no such command.
- A guard holds recorded tests of behavior that must still work after the task, as `specs/completion-check/spec.md` says.
- `check.sh` prints one row for each AC and each BC of the spec file, for each guard, and for each before record. The row of the before record with the number `<n>` has the name `before-<n>`. A row fails when its state is `FAIL`. The states `failed-before` and `passes-now` of a row `before-<n>` are not that state, so such a row does not fail.
- An AC belongs to an earlier task when the last commit holds it with the same text and this task recorded no test for it with `record.sh red` or `record.sh held`. A row depends on the command of the completion check when it is the row of such an AC. Such a row fails when that command fails, and it does not fail when that command passes.
- Only the command fails when the command of the completion check failed and every row that fails depends on that command.
- `check.sh` answers complete when it prints `Result: complete` and exits with 0. It answers not complete when it prints a line that starts with `Result: not complete` and exits with 1.
- A test fails before the task when it fails in the working tree, against the last commit, and, when the project has a remote default commit, against that commit too.
- The flow is the list of steps that the atdd skill takes for a request, as `specs/flow/spec.md` says. The next step is the step after `atdd` in the flow, and a later step is each step that the flow lists after `atdd`. The work of a later step is, for example, a commit or a pull request. The steps `merge` and `release` are steps of a flow that goes that far.
- The report is the last text of the atdd skill to the user in a run.
- The skill asks the user with the question tool of the session when the session offers one, and in the last sentence of its reply otherwise, as `specs/asking/spec.md` says. An option is one of the answers that a call of the question tool offers.
- The question about the tests that fail before the task has two answers. The answer to stop has the label `Stop and repair the tests first (Recommended)`, and the answer to go on has the label `Go on while the tests fail`, each in the language of the conversation.

## Acceptance criteria

### AC-118-1
WHEN `record.sh before` can run and its command fails in every run, `record.sh` SHALL write a before record for the key, SHALL print a line that starts with `Recorded before-<n>`, where `<n>` is the number of that record, SHALL print the exit code and the last lines of each run, and SHALL exit with the code 0.

Layer: E2E Test (command)

### AC-118-2
IF `record.sh before` can run and its command passes in the working tree, THEN `record.sh` SHALL write no before record, SHALL make no copy of a commit, SHALL print a line that holds the text `passes in the working tree`, and SHALL exit with the code 1.

Layer: E2E Test (command)

### AC-118-3
IF `record.sh before` can run, and its command fails in the working tree and passes in the copy of the last commit, THEN `record.sh` SHALL write no before record, SHALL make no copy of the remote default commit, SHALL print a line that holds the text `passes against the last commit`, and SHALL exit with the code 1.

Layer: E2E Test (command)

### AC-118-4
IF `record.sh before` can run, the project has a remote default commit, and its command fails in the working tree, fails in the copy of the last commit, and passes in the copy of the remote default commit, THEN `record.sh` SHALL write no before record, SHALL print a line that holds the text `passes against the default branch of origin`, and SHALL exit with the code 1.

Layer: E2E Test (command)

### AC-118-5
IF a call of `record.sh before` is well-formed, its key is not a spec file that is open while the project waits for the approval, and the project has no last commit, THEN `record.sh before` SHALL write no before record, SHALL run the command no time, SHALL print a line that holds the text `Git repository`, and SHALL exit with the code 2.

Layer: E2E Test (command)

### AC-118-6
IF a call of `record.sh before` is well-formed, its key is not a spec file that is open while the project waits for the approval, the project has a last commit, and the working tree holds no change since the last commit, THEN `record.sh before` SHALL write no before record, SHALL run the command no time, SHALL print a line that holds the text `no change since the last commit`, and SHALL exit with the code 2.

Layer: E2E Test (command)

### AC-118-7
IF a call of `record.sh before` is not well-formed, for example without a reason, with a reason that holds only spaces, with two arguments between the key and the word `--`, without the word `--`, with an empty command, with a command of more than one line, or with more than one argument after the word `--`, THEN `record.sh` SHALL write no before record, SHALL run no command, and SHALL exit with the code 2.

Layer: E2E Test (command)

### AC-118-8
IF a call of `record.sh before` is well-formed and its key is a spec file that is open while the project waits for the approval, THEN `record.sh` SHALL write no before record, SHALL run the command no time, SHALL print the ID of each AC and each BC that is not approved, and SHALL exit with the code 1.

Layer: E2E Test (command)

### AC-118-9
WHEN `check.sh` runs for a key that has before records, it SHALL run the command of each before record one time in the working tree, and SHALL print for each the row `before-<n>` with the state `failed-before` when the command fails and with the state `passes-now` when the command passes. The row SHALL hold the first 7 characters of the hash of the recorded commit and the recorded command, and the line after the row SHALL hold the recorded reason.

Layer: E2E Test (command)

### AC-118-10
WHEN no row fails and the command of the completion check passes, `check.sh` SHALL answer complete, whatever the states of the rows of the before records are.

Layer: E2E Test (command)

### AC-118-11
WHEN the command of the completion check failed and at least one row has the state `failed-before`, `check.sh` SHALL print one line that starts with `Failed before the task:` and holds the name of each row with that state, and SHALL answer not complete.

Layer: E2E Test (command)

### AC-118-12
WHEN only the command fails and at least one row has the state `failed-before`, `check.sh` SHALL print one line that starts with `Only the command fails:`, and SHALL answer not complete.

Layer: E2E Test (command)

### AC-118-13
IF a row fails that does not depend on the command of the completion check, THEN `check.sh` SHALL print no line that starts with `Only the command fails:`.

Layer: E2E Test (command)

### AC-118-14
IF the command of the completion check passed or did not run, or no row has the state `failed-before`, THEN `check.sh` SHALL print no line that starts with `Failed before the task:` and no line that starts with `Only the command fails:`.

Layer: E2E Test (command)

### AC-118-15
WHEN `check.sh --guard <name>` runs for the name of a behavior-preserving change that has before records, it SHALL print the rows as AC-118-9 says and the two lines as AC-118-11, AC-118-12, and AC-118-14 say.

Layer: E2E Test (command)

### AC-118-16
WHEN the command of the completion check fails in a task of the atdd skill, and a test that this command runs fails before the task, the skill SHALL run `record.sh before` with a reason and with a command that runs that test, and SHALL NOT say to the user that the task is complete. When the run ends, the file that holds that test SHALL have the content that it has in the last commit.

Layer: E2E Test (claude -p)

### AC-118-17
WHEN `check.sh` printed a line that starts with `Only the command fails:` in a task of the atdd skill, and the flow has a next step, the skill SHALL ask the user the question about the tests that fail before the task, one time: whether it stops, so that those tests are repaired first, or goes on with the next step while they still fail. The text with the question, or the call of the question tool, SHALL give the command and the reason of each row with the state `failed-before`, and the skill SHALL do the work of no later step before the user has answered.

Layer: E2E Test (claude -p)

### AC-118-18
WHERE the session offers a question tool, WHEN the skill asks the question of AC-118-17, the skill SHALL give exactly two options in the call, in this order: the answer to stop and the answer to go on, each with its label in the language of the conversation.

Layer: E2E Test (claude -p)

### AC-118-19
WHEN the user gave the answer to go on to the question of AC-118-17, the skill SHALL do the work of each later step of the flow that stands before the first step `merge` or `release`, and SHALL do the work of no step from that step on. When the flow has a step `merge` or `release`, the report SHALL start with the line `Flow: stopped at <step>`, where `<step>` is the first of them. When the flow has neither, this AC asks nothing of the first line of the report. The report SHALL hold the line that starts with `Failed before the task:` as `check.sh` printed it, SHALL give the command and the reason of each row with the state `failed-before`, and SHALL say that the user chose to go on.

Layer: E2E Test (claude -p)

### AC-118-20
WHEN the user gave the answer to stop to the question of AC-118-17, the skill SHALL do the work of no later step, and the report SHALL start with the line `Flow: stopped at atdd` and SHALL give the command and the reason of each row with the state `failed-before`.

Layer: E2E Test (claude -p)

### AC-118-21
IF `record.sh before` can run and its command could not run in one of its runs, THEN `record.sh` SHALL write no before record, SHALL print a line that holds the text `could not run`, and SHALL exit with the code 2.

Layer: E2E Test (command)

## Behavior contracts

### BC-118-1 record a test that fails before the task
- Precondition: the call of `record.sh before` is well-formed, its key is not a spec file that is open while the project waits for the approval, and the project has a last commit.
- Postcondition: the key has one more before record than before the call when the working tree holds a change since the last commit and the command failed in every run, and it has as many before records as before the call in every other case.
- Postcondition: a before record that the call wrote holds the command and the reason as the call got them, and the full hash of the last commit.
- Invariant: after the call, each file of the project outside the folder `.atdd-kit/run` has the content that it had before the call, apart from what the command itself wrote in the working tree.
- Invariant: after the call, `git status --porcelain`, `git stash list`, `git worktree list`, and `git rev-parse HEAD` print what they printed before the call, apart from what the command itself changed.
- Invariant: the call changes and removes no record that the key had before the call.

Check: examples
ACs in range: AC-118-1, AC-118-2, AC-118-3, AC-118-4, AC-118-6, AC-118-21
ACs out of range: AC-118-5, AC-118-7, AC-118-8

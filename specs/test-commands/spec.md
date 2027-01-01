# test-commands

## Definitions

- The settings are the file `.atdd-kit/config.yml` in the project root.
- The key `test_command` of the settings holds the command that runs every test of the project.
- The key `test_select_command` holds the command that runs the selected tests of the project, or the word `none`. The selected tests are the tests that the project selects for a change: the tests that the change touches, the tests that take little time, or both. The project decides what its command selects, and the atdd skill selects no test itself. With `none`, the project says that the completion check runs every test.
- The value of one of the two keys is the text after the key and its colon in the first line of the settings file that starts with the key and a colon, without the white space around that text. A text in one pair of quotes gives the text between the quotes as the value.
- A text is in one pair of quotes when it starts and ends with `"` and holds no other `"`, or starts and ends with `'` and holds no other `'`.
- A key is set when its value holds at least one character. A key is not set when the settings file is missing, when the file holds no line of the key, and when the value is empty.
- The settings name a selection command when `test_select_command` is set and its value is not `none`. That value is the selection command.
- `tests.sh` is a script of the atdd skill in the folder of `check.sh`. It takes the argument after `all` or `select` without the white space around it.
- `tests.sh` writes the line of a key in place of the first line of that key in the settings file, and removes each other line of that key. Without a line of the key, it writes the line directly below the comment of the key. Without that comment too, it writes the line at the end of the file.
- An argument can be saved when it is one line, holds at least one character, and is not in one pair of quotes. The settings would give back an argument in one pair of quotes without its quotes.
- `examples.sh` is a script of the atdd skill that adds a comment for each key to the settings file. The comment of a key is every line of the settings file from the line that starts with `# <key>: ` to the next line that starts with `#   Example: <key>: `, both included.
- `check.sh` chooses the command when it gets neither `--all` nor `--no-all`. While `test_command` is set, the command that `check.sh` chooses is the selection command when the settings name one, and the value of `test_command` otherwise. While `test_command` is not set, `check.sh` chooses no command, also when the settings name a selection command. These rules hold for a call that gets the path of a spec file and for a call with `--guard <name>`.
- A command passes when it exits with 0, and fails when it exits with another code.
- `check.sh` answers complete when it prints `Result: complete` and exits with 0. It answers not complete when it prints a line that starts with `Result: not complete` and exits with 1.
- `check.sh` prints one row for each AC and each BC of the spec file and for each guard. A guard holds recorded tests of behavior that must still work after the task, as `specs/completion-check/spec.md` says. A row fails when its state is `FAIL`.
- An AC belongs to an earlier task when `record.sh reset` wrote it down with the same text as an AC that stood before the task, and the task recorded no test for it. An AC that the last commit before the task holds with the same text is such an AC.
- The seconds of a run are the whole seconds of the clock at the end of the command minus the whole seconds of the clock at its start.
- The limit for a slow run is 180 seconds. While the environment variable `ATDD_KIT_SLOW_SECONDS` holds one or more digits and nothing else, the limit is the decimal number that those digits give.
- The completion check of the atdd skill is each run of `check.sh` in a task.
- The report is the last text of the atdd skill to the user in a task.
- The flow is the list of steps that the atdd skill takes for a request, from `interview` to the last step that the settings give, as `specs/flow/spec.md` says. The work of a step is, for example, a new branch, a spec file, a test, a change to the code, or a commit.
- A later stage is a stage after the completion check at which a project runs tests: a pull request, or the main branch after a merge.
- A project has a test command when a command runs every test of the project. The atdd skill reads that command from the CI definition, the build files, or the documents of the project.
- The implementation goes to a subagent when `agents.sh show` prints another value than `none` for the key `agent_implementation`.

## Acceptance criteria

### AC-117-1
WHEN `tests.sh all` gets an argument that can be saved and that is not the word `none`, `tests.sh` SHALL write the line `test_command: <argument>` to the settings file, create the settings file when it does not exist, print the line `saved test_command: <argument>`, and exit with the code 0.

Layer: E2E Test (command)

### AC-117-2
WHEN `tests.sh select` gets an argument that can be saved, which can be the word `none`, `tests.sh` SHALL write the line `test_select_command: <argument>` to the settings file, create the settings file when it does not exist, print the line `saved test_select_command: <argument>`, and exit with the code 0.

Layer: E2E Test (command)

### AC-117-3
WHEN `tests.sh show` runs, `tests.sh` SHALL print the line `test_command: <value>`, then the line `test_select_command: <value>`, each with the words `not set` in place of the value of a key that is not set, then the line `completion check: <command>` with the command that `check.sh` chooses, or the line `completion check: no command` when `test_command` is not set, and SHALL exit with the code 0.

Layer: E2E Test (command)

### AC-117-4
WHEN the settings file holds the comment of the key that `tests.sh all` or `tests.sh select` writes and holds no line of that key, `tests.sh` SHALL write the line of the key directly below the last line of that comment.

Layer: E2E Test (command)

### AC-117-5
IF the argument of `tests.sh all` or of `tests.sh select` cannot be saved, or `tests.sh all` gets the word `none`, THEN `tests.sh` SHALL leave the settings file as it is, write to the standard error a line that starts with `tests.sh:` and gives the reason, and exit with the code 2.

Layer: E2E Test (command)

### AC-117-6
IF `tests.sh all` or `tests.sh select` cannot write the settings file, THEN `tests.sh` SHALL write to the standard error a line that starts with `tests.sh:` and exit with the code 2.

Layer: E2E Test (command)

### AC-117-7
WHEN `check.sh` chooses the command, `test_command` is set, the settings name no selection command, and the command of `test_command` passes, `check.sh` SHALL run that command one time, print the line `All tests: pass (<command>)`, and answer complete when no row fails.

Layer: E2E Test (command)

### AC-117-8
IF `check.sh` chooses the command, `test_command` is set, the settings name no selection command, and the command of `test_command` fails, THEN `check.sh` SHALL print the line `All tests: FAIL (exit <code>) (<command>)` and answer not complete.

Layer: E2E Test (command)

### AC-117-9
WHEN `check.sh` chooses the command, `test_command` is set, and the settings name a selection command that passes, `check.sh` SHALL run the selection command one time, SHALL NOT run the command of `test_command`, SHALL print the line `Selected tests: pass (<selection command>)` and a line that starts with `All tests: not run` and holds the value of `test_command`, and SHALL answer complete when no row fails.

Layer: E2E Test (command)

### AC-117-10
IF `check.sh` chooses the command, `test_command` is set, and the settings name a selection command that fails, THEN `check.sh` SHALL print the line `Selected tests: FAIL (exit <code>) (<selection command>)` and answer not complete.

Layer: E2E Test (command)

### AC-117-11
IF `check.sh` chooses the command and `test_command` is not set, THEN `check.sh` SHALL run no command, SHALL write to the standard error a line that starts with `check.sh:` and holds the text `test_command`, and a line that holds the text `tests.sh all`, SHALL write no line that starts with `Result:`, and SHALL exit with the code 2.

Layer: E2E Test (command)

### AC-117-12
WHEN an AC of the spec file belongs to an earlier task, `check.sh` chooses the command, `test_command` is set, and the settings name a selection command that passes, `check.sh` SHALL show that AC as `earlier` with the words `the selected tests pass` in its row.

Layer: E2E Test (command)

### AC-117-13
WHEN `check.sh --guard <name>` chooses the command, `test_command` is set, and the settings name a selection command that passes, `check.sh` SHALL run the selection command one time, SHALL NOT run the command of `test_command`, and SHALL print the line `Selected tests: pass (<selection command>)`.

Layer: E2E Test (command)

### AC-117-14
WHEN `check.sh` gets `--all '<command>'` or gets `--no-all`, `check.sh` SHALL run neither the command of `test_command` nor the selection command of the settings.

Layer: E2E Test (command)

### AC-117-15
WHEN `check.sh` chose and ran the command of `test_command`, the run took more seconds than the limit for a slow run, and `test_select_command` is not set, `check.sh` SHALL print a line that starts with `Slow run:` and holds the number of seconds of the run, the number of the limit, and the text `tests.sh select`.

Layer: E2E Test (command)

### AC-117-16
WHEN `check.sh` chose and ran the command of `test_command`, the run took more seconds than the limit for a slow run, and the value of `test_select_command` is the word `none`, `check.sh` SHALL print no line that starts with `Slow run:`.

Layer: E2E Test (command)

### AC-117-17
WHEN the atdd skill takes a task that changes the behavior of code in a project that has a test command, and `test_command` is not set, the skill SHALL save that command with `tests.sh all` before the completion check, SHALL run `check.sh` with neither `--all` nor `--no-all`, and SHALL name the key `test_command` with the saved command in the report.

Layer: E2E Test (claude -p)

### AC-117-18
WHILE `test_command` is set, the atdd skill SHALL run `check.sh` with neither `--all` nor `--no-all`, and SHALL leave the line of `test_command` in the settings file as it is.

Layer: E2E Test (claude -p)

### AC-117-19
WHEN the completion check printed a line that starts with `All tests: not run` and holds the value of `test_command`, the atdd skill SHALL say in the report that the completion check did not run every test, SHALL name the command of `test_command` there, and SHALL say there that this command is left to a later stage of the project.

Layer: E2E Test (claude -p)

### AC-117-20
WHEN the completion check printed a line that starts with `Slow run:`, the atdd skill SHALL say in the report that the run of every test took longer than the limit, and SHALL name the key `test_select_command` there, which the project sets to select the tests of the completion check or to keep every test in it.

Layer: E2E Test (claude -p)

### AC-117-21
WHEN the implementation of a task goes to a subagent, the atdd skill SHALL give the subagent the command that `tests.sh show` prints in the line `completion check:`, as the command with which the subagent sees that the other tests of the project still pass, and SHALL NOT give it the command of `test_command` while the settings name a selection command.

Layer: E2E Test (claude -p)

### AC-117-22
WHEN the user asks the atdd skill to set or to change the command for every test or the command for the selected tests, the skill SHALL save the value with `tests.sh all` or `tests.sh select`, SHALL show the user the lines that `tests.sh show` prints after that, and SHALL do the work of no step of the flow.

Layer: E2E Test (claude -p)

## Behavior contracts

### BC-117-1 save a test command with tests.sh
- Precondition: the argument can be saved, and it is not the word `none` when the key is `test_command`.
- Precondition: the settings file can be written, or it does not exist and its folder can be created.
- Postcondition: the settings file holds exactly one line of the key, and the value of the key is the argument, character for character.
- Postcondition: `tests.sh show` prints the argument as the value in the line of the key.
- Invariant: each line of the settings file that is no line of the key is the same as before the call, and those lines stand in the same order.

Check: examples
ACs in range: AC-117-1, AC-117-2, AC-117-3, AC-117-4
ACs out of range: AC-117-5, AC-117-6

### BC-117-2 choose the command of the completion check
- Precondition: `check.sh` gets neither `--all` nor `--no-all`, and `test_command` is set.
- Postcondition: `check.sh` ran the command that it chooses one time, and it ran no other command of the settings.
- Postcondition: when `check.sh` ran the selection command, its output holds a line that starts with `All tests: not run` and holds the value of `test_command`.
- Invariant: `check.sh` never answers complete after the command that it chose failed.
- Invariant: `check.sh` never prints a line that starts with `Slow run:` after a run that took no more seconds than the limit, after a run of the selection command, or while `test_select_command` is set.

Check: examples
ACs in range: AC-117-7, AC-117-8, AC-117-9, AC-117-10, AC-117-12, AC-117-13, AC-117-15, AC-117-16
ACs out of range: AC-117-11, AC-117-14

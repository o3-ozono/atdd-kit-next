# The test commands of the project

Read this file before the completion check, before you start a subagent for the implementation, and when the user asks to set one of the commands.
Write the folder of this skill in the place of `${CLAUDE_SKILL_DIR}`, and run the scripts from the project root.

Two keys of `.atdd-kit/config.yml` hold a command each. Read and write them only with `tests.sh`: it keeps a command character for character, and another tool can change a quote or a `#` in it.

| Key | Meaning |
|---|---|
| `test_command` | The command that runs every test of the project. |
| `test_select_command` | The command that runs the tests that the project selects for a change: the tests that the change touches, the tests that take little time, or both. The project decides what its command selects. The word `none` says that the completion check runs every test. |

| Command | What it does |
|---|---|
| `tests.sh show` | Prints the two values, and in the line `completion check:` the command that `check.sh` runs. |
| `tests.sh all '<command>'` | Saves `test_command`. |
| `tests.sh select '<command>'` | Saves `test_select_command`. `tests.sh select none` saves the word `none`. |

Give the command as one quoted argument, as you would type it in a shell, such as `tests.sh all 'sh ci/test.sh'`.

You select no test yourself. Which tests a change touches depends on the language and the tools of the project, and a test that is left out by mistake fails only after the merge. So the selection is a command of the project, and only the project sets `test_select_command`.

## Before the completion check and before a subagent implements

1. Run `tests.sh show`.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/tests.sh" show
   ```

2. When it prints `test_command: not set`, find the command with which the project runs every test: in the CI definition first, then in the build files, then in the documents and the rules of the project. Save it with `tests.sh all`, and do not ask the user about it. Take the command as the project gives it. Do not build one from the test files that you see: such a command can leave out a test or a step of preparation that the project runs.
3. When `test_command` is set, leave its line as it is, also when you would choose another command.
4. When the project has no test command at all, save nothing, and give `--no-all` to `check.sh`.
5. Otherwise run `check.sh` with the spec file, or with `--guard <name>`, and with neither `--all` nor `--no-all`. It runs the command of the line `completion check:`.

## What check.sh prints, and what the report says

| `check.sh` printed | Meaning |
|---|---|
| `All tests: pass`, and you saved `test_command` in this task | The project has its test command in the settings from now on. |
| `Selected tests:` and `All tests: not run (test_command:` | The project selects the tests of the completion check, and only they ran. |
| `Slow run:` | The run of every test took longer than the limit, and the project has not said what to do about it. |

The report says each of the three. Part 7 of `report.md` gives the line to copy for each, so read `report.md` before you write the report.

Do not ask the user about a slow run, and do not set `test_select_command`. The report is where the project learns about it.

## The command for a subagent that implements

Give the subagent the command of the line `completion check:`, as the command with which it sees that the other tests of the project still pass.
While the settings hold a selection command, that line holds it. Do not give the subagent the command of `test_command` then, and do not name that command in the prompt.

## When the user asks to set a command

The request asks to set or to change the command that runs every test, or the command that runs the selected tests.

1. Save each value that the request gives with `tests.sh all` or `tests.sh select`. When the request gives no value, ask one question first: which command.
2. Run `tests.sh show`, and show the user its three lines in a code block, as the script printed them.
3. End the turn. Do the work of no step of the flow: create no branch, no spec file, and no test, and commit nothing. Do not run `examples.sh`.

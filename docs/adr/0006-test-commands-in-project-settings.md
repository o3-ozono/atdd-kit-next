# The completion check reads its test commands from the project settings, and runs every test unless a project names a command that selects tests

## Status

Accepted

## Context

The atdd skill decides completion with `check.sh`, which runs the command for every test of the project.
The agent gives that command to the script in each run and builds it from what it reads in the project.
Nothing keeps the command from one task to the next, so two tasks of one project can check completion with different commands.

The methodology runs every test at every stage by default.
When the run of every test takes more than 3 minutes, a project runs fewer tests before a push: the tests that it selects, and the acceptance tests of the task.
The skill has no way to follow that rule, so a project whose tests take an hour waits an hour for each completion check.

A project can select tests in more than one way: the tests that a change touches, the tests that take little time, or both.
Test runners and build tools differ in how they map a changed file to its tests, and some run a whole group of tests or none of it.

The keys in `.atdd-kit/config.yml` are a published format. Projects commit the file, so a key and the meaning of its absence are hard to change later.

These options were compared.

| Option | What it costs |
|---|---|
| The agent gives the command in each run, as today | The command can differ from run to run, and no script can check which tests ran. |
| The skill selects the tests from the changed files by rules of its own | The skill has to know how each language and test runner maps a file to its tests. A test that the rules miss fails only after the merge. |
| The skill leaves out the slow tests on its own when a run is slow | The choice changes what is checked before a commit, and only the project can accept that. |
| One key that holds a table of stages and commands | The settings file holds one value in each line, and the scripts read it line by line. |
| Two keys, and every test unless a project sets the second one | A project with slow tests has to write the command that selects, and keep one more line. |

## Decision

The key `test_command` in `.atdd-kit/config.yml` holds the command that runs every test of the project.
The key `test_select_command` holds the command that runs the tests that the project selects for a change, or the value `none`.
The project decides how that command selects. The skill selects no test itself.

`check.sh` reads both keys when it gets no command.
With a command in `test_select_command`, it runs that command and the recorded tests of the task, and it says that every test was not run.
Without that key, and with the value `none`, it runs the command of `test_command`.

Without `test_command`, the agent reads the command from the project, saves it, and tells the user the saved line. It asks no question.
After a run of every test that took more than 3 minutes, `check.sh` says so, and the report of the task repeats it until the project sets `test_select_command`. The value `none` records that the project keeps every test in the completion check.

## Consequences

- Every task of a project checks completion with the same command.
- A project that sets neither key by hand gets the same check as before.
- A project with slow tests chooses once which tests run before a commit, with the tool that fits its language. The other tests run in its CI, and the report of each task says so.
- After a project set `test_select_command`, an acceptance criterion of an earlier task counts when the selected tests pass. A test of such a criterion that the command does not select can fail without a word from the completion check.
- A wrong command in `test_command` stays until someone corrects the line, so the skill shows the line when it saves it.

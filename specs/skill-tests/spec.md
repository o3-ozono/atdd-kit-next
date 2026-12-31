# skill-tests

The tests whose names start with `skill-` run a skill of a plugin with `claude -p` on a sample project and judge the files and the transcript of the run.

## Definitions

- A transcript is the file that `claude -p --output-format stream-json` writes. It holds one event in each line, as a JSON object.
- `tests/helpers/transcript.py` reads a transcript. `transcript.py events <file>` prints the tool calls of the main agent, `transcript.py steps <file>` prints its texts and its tool calls, and `transcript.py output <file>` prints the output of its Bash calls.
- A step is one text or one tool call of the main agent. `transcript.py steps` numbers the steps from 1 in the order of the transcript, and the number stands first in the line of the step.
- The output of a tool call is the text of the result that the transcript holds for that call. A tool call that a subagent makes is no tool call of the main agent.
- `transcript.py step-of <file> <pattern>` takes the pattern as a regular expression of Python and looks for it anywhere in an output. When no output of a tool call of the main agent matches the pattern, it prints nothing and exits with 0.
- The command of a Bash call is the text that the call ran. A command can run a script through a variable, as in `bash "$R" held specs/discount/spec.md AC-2` where the variable `R` holds the path of `record.sh`, so the command does not always hold the name of the script whose output the call prints.
- Most events carry their content in the field `message`, which is a JSON object. Some events carry a text in `message`, such as the event that reports a refused permission.
- An event whose `message` is a text holds no text and no tool call of the main agent.
- A skill test is a test file in `tests/` whose name starts with `skill-`. It runs a skill of a plugin with the command `claude -p` on a sample project, once or more. Each run of `claude -p` is one session, and the skill test gets the ID of the session from the output of the run.
- Claude Code keeps the files of a session under `.claude/projects/` in the home folder of the user, in one folder for each project. The files of a session are the file and the folder in the folder of the project whose names are the ID of the session, with or without the extension `.jsonl`.
- A folder of a project holds no file when nothing but folders is in it, at any depth. Claude Code makes an empty folder `memory` in the folder of a project in some runs.
- A skill test that reuses the verdict of its last run, or that prints SKIP, runs no session.
- A skill test exits by itself when it reaches its end, with a pass or a failure. A skill test that a signal stops does not exit by itself.
- `tests/helpers/live.sh` is the helper that a skill test uses to run `claude -p`. It stops a run that takes longer than `ATDD_TEST_TIMEOUT` seconds (default: 600). For that it starts a `sleep` of that many seconds beside each run.
- A process of a skill test is a process that the test file or `tests/helpers/live.sh` starts itself: each run of `claude -p`, and the processes that stop a run after the time limit, such as the `sleep`. A process that `claude` starts is no process of the skill test.
- A skill test leaves a process running when the process still runs after the skill test has exited.
- `tests/helpers/probe.sh` holds shell functions for the tests of `tests/helpers/live.sh`. `new_probe` creates one folder with `mktemp -d` each time a test calls it. `remove_probes` removes the folders that `new_probe` created in the same test.
- The folder for temporary files is the folder in which the command `mktemp` creates a file or a folder when it gets no path.
- The status of a tool call is the third field of its line in the output of `transcript.py events` and `transcript.py steps`: `ok`, `error`, or `refused`. `error` stands for a call that no hook refused and whose result the transcript marks as an error.
- A hook is a command that Claude Code runs at an event of a session. A hook that runs before a tool call can refuse the call. Claude Code then does not run the call, and the transcript holds a result for the call that is marked as an error and whose text starts with `PreToolUse:`, then the name of the tool, then ` hook error:`, as in `PreToolUse:Bash hook error: tell the place first`. Measured with Claude Code 2.1.358.
- In `tests/helpers/live.sh`, the function `first_step` with the condition `writes_test`, and the function `ran_before_test`, look for the first step that writes a test: a Write call or an Edit call on a file with `test` in its name, or a Bash call whose command holds the code of a test.
- The keys of the flow are `flow_before`, `flow_after`, `flow_issue`, and `flow_until`. The script `flow.sh` of the atdd skill saves one with `flow.sh set <key> <value>`.
- `calls_of_set` is a function in `tests/helpers/setup.sh`. It prints the number of Bash calls of the last run that run `flow.sh set` with a key of the flow, and it sees only the commands of the calls. A command can take the key from a variable, as in `for kv in "flow_before none" "flow_until commit"; do bash scripts/flow.sh set $kv; done`.
- `tests/helpers/agentjudge.sh` holds two functions with which the skill tests of the subagents judge a transcript: `checked_after_change` and `changes_while_waiting`. A subagent is another agent that the main agent launches with a call of the tool `Agent`.
- A step changes a file when it is a tool call that no hook refused and that is a Write call, an Edit call, or a Bash call whose command sends its output into a file with `>` or `>>`, or holds `sed -i`, `tee`, or a call of `open` that writes to a file.
- A record step is a step whose output holds a line that starts with `Recorded `. The script `record.sh` of the atdd skill prints such a line each time it records something, such as a test that fails before the implementation.
- A complete step is a step whose output holds a line that starts with `Result: complete`. The script `check.sh` of the atdd skill prints that line when it finds the task complete.
- `checked_after_change <transcript> <step> <file>` judges whether `check.sh` found the task complete after the change that the step with the number `<step>` makes to the file `<file>`. It exits with 0 for yes and with 1 for no.
- `changes_while_waiting <transcript> <launch> <return>` judges the launch of a subagent. `<launch>` is the number of the step that launches the subagent, and `<return>` is the number of the last step before the result of the launch comes back. It prints the line of each step that changes a file, comes after the last record step before the step `<launch>`, and comes no later than the step `<return>`. It prints each line as `transcript.py steps` prints it.

## Acceptance criteria

### AC-15-1
IF a transcript holds one or more events whose `message` is a text, THEN `transcript.py events`, `transcript.py steps`, and `transcript.py output` SHALL each exit with 0 and print what they print for the same transcript with all those events removed.

Layer: E2E Test (command)

### AC-9-1
WHEN a skill test exits by itself, with a pass or a failure, the test SHALL remove the files of each session whose ID it got, and the folder of the project when the folder holds no file after that.

Layer: E2E Test (command)

### AC-20-1
WHEN the output of one or more tool calls of the main agent matches the pattern, `transcript.py step-of <file> <pattern>` SHALL print the lowest number among the steps of those calls and exit with 0, whether or not the command of a call holds the text that its output matches.

Layer: E2E Test (command)

### AC-31-1
WHEN a skill test exits by itself, with a pass or a failure, the skill test SHALL leave none of its processes running.

Layer: E2E Test (command)

### AC-48-2
IF the path of the folder for temporary files holds a space, THEN `remove_probes` SHALL remove every folder that `new_probe` created in the test, together with everything inside it, and SHALL remove nothing outside those folders.

Layer: Unit Test

### AC-42-1
WHEN the transcript holds, for a tool call of the main agent, a result that is marked as an error and whose text starts with `PreToolUse:`, then the name of the tool, then ` hook error:`, `transcript.py events` and `transcript.py steps` SHALL print `refused` as the status of that call.

Layer: E2E Test (command)

### AC-42-2
IF a hook refused a tool call, THEN `first_step` with the condition `writes_test` and `ran_before_test` SHALL not take that call as a step that writes a test.

Layer: Unit Test

### AC-108-1
WHEN the command of a Bash call contains the text `flow.sh`, the name of one or more keys of the flow, and the word `set` followed by a word that starts with `$` or with `"$`, `calls_of_set` SHALL count that call as one call.

Layer: Unit Test

### AC-112-1
WHEN the last complete step of the transcript is the step `<step>` itself, and that step is a Bash call whose command holds the name of `<file>` before the text `check.sh`, `checked_after_change` SHALL exit with 0.

Layer: Unit Test

### AC-112-2
WHEN a step changes a file after a record step and before a later record step, and that later record step comes before the step `<launch>`, `changes_while_waiting` SHALL not print the line of that step.

Layer: Unit Test

## Behavior contracts

### BC-9-1 remove the files of the sessions whose IDs a skill test got
- Precondition: the skill test got the ID of at least one session.
- Postcondition: no file of a session whose ID the test got is left.
- Invariant: every file under `.claude/projects/` that is no file of a session whose ID the test got stays unchanged, and a folder of a project that still holds a file stays.

Check: examples
ACs in range: AC-9-1

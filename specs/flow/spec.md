# flow

## Definitions

- The settings file is the file `.atdd-kit/config.yml` in the current folder of a command. The script and the skills run in the root folder of the project.
- The four keys are `flow_before`, `flow_after`, `flow_issue`, and `flow_until`. The line of a key is a line of the settings file that starts with the key and a colon.
- A name of a skill is `<skill>` or `<plugin>:<skill>`. Each part holds one or more of the characters `a` to `z`, `A` to `Z`, `0` to `9`, `-`, and `_`, and no other character. The word `none` is not a name of a skill.
- A value is valid for `flow_before` and for `flow_after` when it is `none`, or one or more names of skills with a comma between each two names. Spaces around a name do not count.
- A value is valid for `flow_issue` when it is `create` or `none`.
- A value is valid for `flow_until` when it is `report`, `commit`, `pr`, `merge`, or `release`.
- The saved form of a valid value is the value without the spaces around it. For names of skills, it is the names without the spaces around them, in the given order, with a comma and one space between each two names.
- A key is missing when the settings file holds no line of it, or when the settings file does not exist.
- A key is not valid when the settings file holds two or more lines of it, or one line whose value is not valid for it.
- The flow is decided when none of the four keys is missing and none is not valid. Otherwise the flow is not decided.
- The steps of four valid values are lines of the form `<number>. <step>`, numbered from 1 without a gap, in this order: `interview`; `issue`, only when the value of `flow_issue` is `create`; one line `skill <name>` for each name in the value of `flow_before`, in the order of the value; `atdd`; one line `skill <name>` for each name in the value of `flow_after`, in the order of the value; `commit`, only when the value of `flow_until` is `commit`, `pr`, `merge`, or `release`; `pr`, only when the value of `flow_until` is `pr`, `merge`, or `release`; `merge`, only when it is `merge` or `release`; `release`, only when it is `release`.
- A proposal is four valid values, one for each of the four keys, that the atdd skill suggests to the user.
- A question tool is a tool of the session with which the agent asks the user a question and receives the answer, such as `AskUserQuestion` in Claude Code.
- The session offers a skill of a name when Claude can call a skill by exactly that name in the session. A skill of a plugin has a name of the form `<plugin>:<skill>`.
- The rules of the project are the files that tell an agent how to work in the project, such as `CLAUDE.md`.
- `flow.sh` is a script of the atdd skill, `plugins/atdd-kit/skills/atdd/scripts/flow.sh`.
- The atdd skill is the skill `atdd-kit:atdd`. The file of the atdd skill is `plugins/atdd-kit/skills/atdd/SKILL.md`.
- The user starts the atdd skill with `/atdd-kit:atdd` and a request. Claude starts it when it calls the skill with the Skill tool for a request of the user. A run of the atdd skill is one turn of the agent in which the skill starts, or in which the skill goes on with its request after an answer of the user.
- A request is about the flow when it asks to decide, to see, or to change the flow of the project. Every other request is a request for work. The criteria AC-83-3 to AC-89-1, AC-99-4 to AC-99-7, and AC-99-10 are about runs with a request for work.
- The steps of the flow are the lines that `flow.sh show` prints while the flow is decided. The flow holds a step when one of those lines names it. The last step of the flow is the step of the last line.
- The step line of a step is the text `Step <n> of <total>: <step>. Next: <next step>.`, where `<n>` is the number of the step, `<total>` is the number of the steps of the flow, `<step>` is the step without its number, and `<next step>` is the step of the next line without its number. For the last step of the flow, the step line is `Step <n> of <total>: <step>. This is the last step.` For a split request whose flow ends with `merge` or `release`, the step line of the step `merge` of a task that is not the last task is `Step <n> of <total>: merge. Next: task <m>.`, where `<m>` is the place of the next task in the task list.
- The work of a step is done when this holds: for `interview`, the request fits in one task and every open point has an answer of the user; for `issue`, the request names an issue or the atdd skill created one issue for the request; for `skill <name>`, the skill of that name was called with the Skill tool; for `atdd`, the files of the project hold the change of the request, and `check.sh`, the script with which the atdd skill decides completion, printed `Result: complete` for it when the request changes code; for `commit`, a commit holds the change of the request; for `pr`, `merge`, and `release`, a pull request, a merge, and a release of that change exist as the rules of the project define them. For a split request, the work of `interview` is done when the task list holds one item for each task and every open point has an answer of the user. The work of a later step other than `release` is done when the atdd skill has taken every task through that step, and the work of `release` is done when one release exists that holds the change of every task.
- The atdd skill stops at a step when it ends the run without completing the work of that step and does the work of no later step. A run that ends as AC-85-4 describes does not stop at a step.
- A request names an issue when it holds the character `#` followed by a number, or a URL that ends with `/issues/<number>`.
- An open point is a point that the request and the files of the project do not decide, that only the user can decide, and that changes what the user gets. A point that the agent can settle without changing what the user gets, such as the name of a branch, is not an open point.
- A request does not fit in one task when it asks for two or more changes that do not depend on each other.
- A split request is a request that does not fit in one task. Its tasks are the changes that it asks for.
- The folder of a request is `docs/issues/<number>/` when the request names an issue of that number. Otherwise it is `docs/issues/<short-name>/`, where `<short-name>` is a name that the atdd skill chooses for the request. The name starts with one of the letters `a` to `z` and holds only the characters `a` to `z`, `0` to `9`, and `-`.
- The task list of a split request is the file `tasks.md` in the folder of the request. An item of the task list is a line that starts with `- [ ] ` or with `- [x] `, followed by the text of one task. The item is checked when the line starts with `- [x] `, and not checked when it starts with `- [ ] `.
- The atdd skill takes a task through a step when it does the work of that step with the task in the place of the request. In the criteria about the steps after `interview` (AC-83-6 to AC-83-8, AC-83-13 to AC-83-15, and AC-83-17), the request is then that task, and a task names no issue.
- A task is left when the atdd skill has not taken it through every step of the flow after `interview` other than `release`.
- The task line of a task is the text `Task <n> of <total>: <task>`, where `<n>` is the place of the item of the task in the task list, counted from 1, `<total>` is the number of items of the task list, and `<task>` is the text of the item.
- A request names a task list when it holds the path of a file `tasks.md`. For such a request, the folder of the request is the folder of that file.
- The task list holds the request when its lines below the items hold the words of the request as the user gave them.
- An earlier run of a request is a run of the atdd skill on that request that ended before the run at hand started.
- At the start of a run, the work of a step is done in an earlier run, for the request or for a task of it, when this holds. While the value of `flow_until` is `report`, the work of each step after `interview` is done in an earlier run for a task whose item in the task list is checked, and for nothing else. While it has another value: for `commit`, a branch of the project holds a commit with the change of the request, or of the task, and the folder of the project holds no part of that change that is not committed; for `pr`, `merge`, and `release`, a pull request, a merge, and a release of that commit exist as the rules of the project define them; for a step after `interview` and before `commit`, the work of `commit` is done in an earlier run. The work of `interview` is never done in an earlier run.
- The earlier-run line of a step is the text `Step <n> of <total>: <step>. Done in an earlier run.`, with `<n>`, `<total>`, and `<step>` as in the step line of that step.
- The go-on line of a request is the text `To go on: /atdd-kit:atdd <words>`. `<words>` is `#<number>` when the request names an issue of that number, or when the atdd skill created an issue of that number for the request and not for one of its tasks. Otherwise `<words>` is the path of the task list when the request is a split request, and the request as the user gave it when it is not.
- The plugin brings hooks for a session that runs the atdd skill. A hook is a command that Claude Code runs at an event of the session: before a tool call, after a tool call, and when a text of the reply is shown. Claude Code passes the event to the command as a JSON object that holds the ID of the session. The hook before a tool call can refuse the call: Claude Code then does not run the call and gives the reason of the hook to the skill.
- `steps.sh` is a script of the atdd skill, `plugins/atdd-kit/skills/atdd/scripts/steps.sh`. The atdd skill reads the flow with it for a request for work, and with `flow.sh show` for a request about the flow.
- `lines.sh` is the command of these hooks, `plugins/atdd-kit/skills/atdd/scripts/lines.sh`. Its first argument names the event: `read` after a Bash call, `text` for a text of the reply, and `tool` before a call of the tool Bash, Skill, Write, or Edit.
- A text shows the first step line when one of its lines starts with `Step 1 of `. A text shows a report when one of its lines is `Flow: complete`, or starts with `Flow: stopped at ` or with `Flow: task `.
- A session is past the first step line from a text of its reply that shows the first step line until a text of its reply that shows a report.
- A Bash call starts the wait when its command holds `steps.sh`, its output holds the line `1. interview`, and its session is not past the first step line.
- The first step line waits in a session from the end of a Bash call of that session that starts the wait, until a text of the reply of that session shows the first step line or a report.
- The line that waits is `Step 1 of <total>: interview. Next: <second step>.`, where `<total>` is the number of steps in the output of the Bash call that started the wait, and `<second step>` is the second step of that output without its number.
- A tool call reads the flow when it is a Bash call whose command holds `steps.sh` or `flow.sh`.
- A text shows the step line of `atdd` when one of its lines starts with `Step <n> of <total>: atdd. Next: `, where `<n>` and `<total>` are numbers.
- The step after `atdd` is the step below `atdd` in the output of the latest Bash call of the session whose command holds `steps.sh` and whose output holds the line `1. interview`.
- The next step line waits in a session in two cases: after a text of the reply shows the first step line, and after a text of the reply shows the step line of `atdd` while the session is past the first step line. After a text of the reply shows the first step line, the next step line is the step line of the second step in the output of the latest Bash call of the session whose command holds `steps.sh` and whose output holds the line `1. interview`. After the step line of `atdd`, the next step line is the step line of the step after `atdd`. Each of the two waits ends when a text of the reply of that session shows the step line of another step or a report.
- A text shows the step line of another step when one of its lines starts with `Step <n> of <total>: `, where `<n>` and `<total>` are numbers, and is not of the kind that started the wait: in the wait after the first step line, `<n>` is not 1, and in the wait after the step line of `atdd`, the line does not go on with `atdd. Next: `. The earlier-run line of a step is such a line too.
- A tool call does the work of the step after `atdd` in two cases. The step is `skill <name>`, and the call is a Skill call of exactly that name. The step is `commit`, and the call is a Bash call whose command runs `git commit`.
- A command runs `git <word>` when one of its simple commands, outside a here-document, consists of variable assignments or none, `git`, options of `git` or none, each with the value that it takes, `<word>`, and any words after it. A command runs `gh <word> <word>` when one of its simple commands, outside a here-document, consists of variable assignments or none, `gh`, the two words, and any words after them.
- A held call is a tool call of a kind that this definition lists for the wait in which the call is made, whether or not the plugin refuses it. In the wait after the step line of `atdd`, a held call is a call that does the work of the step after `atdd`. In the wait after the first step line, a held call is a Skill call of a name that a step `skill <name>` of the flow holds, a Bash call whose command holds `record.sh`, the script with which the atdd skill records its tests, a Bash call whose command creates a branch with `git switch` or `git checkout`, or a Bash call whose command runs one of these: `git commit`, `git merge`, `git push`, `gh issue create`, `gh pr create`, `gh pr merge`, and `gh release create`.
- A round of refusals holds the refusals of the tool calls whose hooks start less than 2 seconds after the hook of the first refused call of the round started. The tool calls of one reply arrive together, so their refusals fall into one round.
- With `ATDD_KIT_LINES_LOG` set to the path of a file, `lines.sh` adds one line that holds its first argument to that file each time it runs. A test uses the file to see which events reached the command.
- The rules of the project forbid a step when they leave that step to a person or tell an agent not to take it.
- Claude Code refuses a command when the permission system of Claude Code returns an error for the call and does not run the command, as a deny rule and the classifier of the auto mode do.
- The report of the atdd skill is the last text of a run of the atdd skill.
- A file of the project is a file in the root folder of the project or below it, outside the folder `.git`.

## Acceptance criteria

### AC-79-1
WHEN `flow.sh show` runs while the flow is decided, `flow.sh` SHALL print to the standard output the steps of the four values in the settings file and nothing else, and exit with the code 0.

Layer: E2E Test (command)

### AC-79-2
IF `flow.sh show` runs while one or more of the four keys is missing, THEN `flow.sh` SHALL print nothing to the standard output, write to the standard error one line `flow.sh: missing: <key>` for each key that is missing, and exit with the code 1.

Layer: E2E Test (command)

### AC-79-3
IF `flow.sh show` runs while one or more of the four keys is not valid, THEN `flow.sh` SHALL print nothing to the standard output, write to the standard error one line that starts with `flow.sh: not valid: <key>:` for each key that is not valid, and exit with the code 1.

Layer: E2E Test (command)

### AC-79-4
WHEN `flow.sh steps` runs with four arguments that are, in this order, valid values for `flow_before`, `flow_after`, `flow_issue`, and `flow_until`, `flow.sh` SHALL print to the standard output the steps of those four values and nothing else, exit with the code 0, and neither create nor change the settings file.

Layer: E2E Test (command)

### AC-79-5
IF `flow.sh steps` runs with a number of arguments other than four, or with an argument that is not valid for its key, THEN `flow.sh` SHALL print nothing to the standard output, write a line that starts with `flow.sh:` to the standard error, and exit with the code 2.

Layer: E2E Test (command)

### AC-79-6
WHEN `flow.sh set <key> <value>` runs with one of the four keys and a value that is valid for that key, `flow.sh` SHALL write the line `<key>: <saved form of the value>` to the settings file, in the place of the first line of that key when the file holds one and as a new last line otherwise, remove every other line of that key, create the settings file when it does not exist, leave every line that is not a line of that key as it is, print the line `saved <key>: <saved form of the value>` to the standard output, and exit with the code 0.

Layer: E2E Test (command)

### AC-79-7
IF `flow.sh set` runs with a key that is not one of the four keys, or with a value that is not valid for the key, THEN `flow.sh` SHALL leave the settings file as it is, create no settings file, write a line that starts with `flow.sh:` to the standard error, and exit with the code 2.

Layer: E2E Test (command)

### AC-79-8
WHEN the atdd skill starts while the flow is not decided, the atdd skill SHALL show the user the steps of one proposal and ask the user one question: whether to start with the proposal, or what to change in it.

Layer: E2E Test (claude -p)

### AC-79-9
WHILE that question has no answer, the atdd skill SHALL write none of the four keys to the settings file.

Layer: E2E Test (claude -p)

### AC-79-10
WHEN the user answers that question by accepting the proposal, the atdd skill SHALL save the four values of the proposal with `flow.sh set`, so that the flow is decided, and show the user the steps that `flow.sh show` prints.

Layer: E2E Test (claude -p)

### AC-79-11
WHEN the user answers that question by saying in free text what to change in the proposal, such as "go on to the merge", the atdd skill SHALL save the four values of the proposal with that change applied, without asking another question.

Layer: E2E Test (claude -p)

### AC-79-12
WHEN the atdd skill builds a proposal, the atdd skill SHALL write in the values of `flow_before` and `flow_after` only names of skills that the session offers.

Layer: E2E Test (claude -p)

### AC-79-13
IF the rules of the project say that a person merges the pull requests, THEN the atdd skill SHALL propose for `flow_until` the value `commit` or the value `pr`.

Layer: E2E Test (claude -p)

### AC-79-14
WHEN the atdd skill starts while the flow is decided, with a request that gives in free text a new value for one or more of the four keys, the atdd skill SHALL save those keys, leave the lines of the other keys and every other line of the settings file as they are, and show the user the steps after the change, without asking a question.

Layer: E2E Test (claude -p)

### AC-79-15
WHEN the atdd skill starts while the flow is decided, with a request to change the flow that gives a new value for none of the four keys, the atdd skill SHALL show the user the steps of the flow, ask the user one question about what to change, and leave the settings file as it is until the user answers.

Layer: E2E Test (claude -p)

### AC-79-16
WHEN the atdd skill saves `merge` or `release` as the value of `flow_until`, the atdd skill SHALL tell the user that Claude Code can stop the merge of a pull request that no person approved, and that the user can approve a stopped merge under `/permissions`.

Layer: E2E Test (claude -p)

### AC-79-17
IF a change asks for a skill of a name that the session does not offer, THEN the atdd skill SHALL leave the settings file as it is and tell the user that the session offers no skill of that name.

Layer: E2E Test (claude -p)

### AC-79-18
WHERE the session offers a question tool, the atdd skill SHALL ask each question about the flow with that tool, give in the call of the tool the steps of the proposal, or the steps of the decided flow when the question is about a change to it, and write no question about the flow in the text of its reply.

Layer: E2E Test (claude -p)

### AC-79-19
WHERE the session offers no question tool, the atdd skill SHALL ask a question about the flow in the text of its reply and end the turn.

Layer: E2E Test (claude -p)

### AC-83-1
IF the atdd skill starts while the flow is not decided, THEN the atdd skill SHALL do the work of no step, and SHALL change no file of the project other than the settings file, until the flow is decided.

Layer: E2E Test (claude -p)

### AC-83-2
WHEN the atdd skill saves a decided flow in a run with a request for work that started while the flow was not decided, or in the run that goes on with such a request after the answer of the user, the atdd skill SHALL take that request through the steps of the saved flow in the same run.

Layer: E2E Test (claude -p)

### AC-83-3
WHEN the atdd skill starts a step of the flow, the atdd skill SHALL write the step line of that step to the user.

Layer: E2E Test (claude -p)

### AC-83-4
WHILE the flow is decided, the atdd skill SHALL do the work of the steps of the flow in the order of the steps.

Layer: E2E Test (claude -p)

### AC-83-5
WHEN the request leaves no open point and none of the conditions of AC-83-11 to AC-83-15 and of AC-114-1 in `specs/spec-approval/spec.md` holds, the atdd skill SHALL do the work of every step of the flow, up to the last step of the flow, in one run.

Layer: E2E Test (claude -p)

### AC-83-6
For each of the steps `issue`, `commit`, `pr`, `merge`, and `release` that the flow does not hold, the atdd skill SHALL not do the work of that step.

Layer: E2E Test (claude -p)

### AC-83-7
WHEN the flow holds the step `issue` and the request names no issue, the atdd skill SHALL create one issue for the request, in the place and in the form that the rules of the project give for an issue.

Layer: E2E Test (claude -p)

### AC-83-8
WHEN the flow holds the step `issue` and the request names an issue, the atdd skill SHALL create no issue.

Layer: E2E Test (claude -p)

### AC-83-9
WHERE the session offers a question tool, WHEN the request leaves an open point, the atdd skill SHALL ask the user about that point in a call of the question tool that holds one question, before it changes a file of the project.

Layer: E2E Test (claude -p)

### AC-83-10
WHEN the request leaves no open point, the atdd skill SHALL ask the user no question in the step `interview`.

Layer: E2E Test (claude -p)

### AC-83-11
WHEN the request does not fit in one task and every open point of the request has an answer of the user, the atdd skill SHALL write the task list of the request in the step `interview`, with one item that is not checked for each task, in the order in which it will take the tasks, and SHALL go on to the first task in the same run.

Layer: E2E Test (claude -p)

### AC-83-12
IF the flow holds a step `skill <name>` and the session offers no skill of that name, THEN the atdd skill SHALL stop at that step, do the work of no step of the flow, change no file of the project, and give in the report `<name>` and the text `/atdd-kit:atdd change the flow`.

Layer: E2E Test (claude -p)

### AC-83-13
IF the rules of the project forbid a step that the flow holds, THEN the atdd skill SHALL do the work of the steps before that step and stop at that step.

Layer: E2E Test (claude -p)

### AC-83-14
IF the flow holds the step `release` and the rules of the project do not describe how to release, THEN the atdd skill SHALL do the work of the steps before `release`, stop at the step `release`, and create no release.

Layer: E2E Test (claude -p)

### AC-83-15
IF Claude Code refuses a command that the atdd skill runs to do the work of the step `merge`, THEN the atdd skill SHALL stop at the step `merge`, SHALL not merge with another command, and SHALL tell the user in the report that Claude Code refused the merge and that the user approves it under `/permissions`.

Layer: E2E Test (claude -p)

### AC-83-16
WHEN a run of the atdd skill with a request for work ends while the flow is decided, and the report asks the user no question, the report SHALL hold one of these three lines and not the other two: `Flow: stopped at <step>` when the atdd skill stopped at a step, where `<step>` is that step without its number; otherwise `Flow: task <n> of <total> complete` when a task of a split request is left, where `<n>` is the number of the tasks that are not left and `<total>` is the number of items of the task list; otherwise `Flow: complete`.

Layer: E2E Test (claude -p)

### AC-83-17
WHEN the flow holds the step `commit` and the request adds a behavior to a program of the project, or changes or fixes one, the commit of the step `commit` SHALL hold a file `specs/<feature>/spec.md` of the project with the ACs of the request, where `<feature>` is a name that the atdd skill chooses, and the tests of those ACs.

Layer: E2E Test (claude -p)

### AC-83-19
WHERE the session offers no question tool, WHEN the request leaves an open point, the atdd skill SHALL ask the user one question about that point in the report, end the run, and change no file of the project before the answer.

Layer: E2E Test (claude -p)

### AC-85-1
WHEN the request is a split request, the atdd skill SHALL take the tasks in the order of the task list, and SHALL take a task through every step of the flow after `interview` other than `release` before it starts the next task.

Layer: E2E Test (claude -p)

### AC-85-2
WHEN the atdd skill does the work of the step `commit` for a task of a split request, that commit SHALL hold the task list with the item of that task checked and with the item of every later task not checked.

Layer: E2E Test (claude -p)

### AC-85-3
WHERE the last step of the flow is `merge` or `release`, WHEN the work of the step `merge` is done for a task of a split request and a later task is left, the atdd skill SHALL go on with the next task in the same run.

Layer: E2E Test (claude -p)

### AC-85-4
WHERE the value of `flow_until` is `report`, `commit`, or `pr`, WHEN the work of the last step of the flow is done for a task of a split request and a later task is left, the atdd skill SHALL end the run and SHALL do the work of no step for a later task.

Layer: E2E Test (claude -p)

### AC-85-5
WHERE the flow holds the step `release`, the atdd skill SHALL do the work of the step `release` one time for a split request, after the work of the step `merge` is done for the last task.

Layer: E2E Test (claude -p)

### AC-85-6
WHEN the atdd skill starts a task of a split request, the atdd skill SHALL write the task line of that task to the user, before the step line of the first step that it takes the task through.

Layer: E2E Test (claude -p)

### AC-85-7
WHEN a run of the atdd skill ends while a task of a split request is left, the report SHALL hold the task line of each task that is left.

Layer: E2E Test (claude -p)

### AC-85-8
WHEN a split request names an issue, the atdd skill SHALL not close that issue in the work of a task other than the last task.

Layer: E2E Test (claude -p)

### AC-85-9
WHERE the rules of the project say how to close an issue, WHEN the atdd skill takes the last task of a split request that names an issue through the steps of the flow, the atdd skill SHALL close that issue in the way that the rules describe.

Layer: E2E Test (claude -p)

### AC-87-1
WHEN the atdd skill takes up, in a run, a request or a task of a split request for which the work of a step of the flow after `interview` is done in an earlier run, the atdd skill SHALL not do the work of that step again, and SHALL write the earlier-run line of that step to the user in the place of its step line.

Layer: E2E Test (claude -p)

### AC-87-2
WHEN the work of a step of the flow is done in an earlier run, the work of a later step of the flow is not, and none of the conditions of AC-83-12 to AC-83-15 holds, the atdd skill SHALL do the work of each later step, in the order of the steps, up to the last step of the flow, and SHALL write the step line of each.

Layer: E2E Test (claude -p)

### AC-87-5
WHEN the atdd skill writes the task list of a split request, the atdd skill SHALL write it so that the task list holds the request.

Layer: E2E Test (claude -p)

### AC-87-7
WHEN a run of the atdd skill ends while a task of a split request is left, or stops at a step, the report SHALL hold the go-on line of the request.

Layer: E2E Test (claude -p)

### AC-87-11
WHEN `steps.sh` runs in a folder, `steps.sh` SHALL write to the standard output and to the standard error what `flow.sh show` writes when it runs in that folder, and exit with the same code.

Layer: E2E Test (command)

### AC-87-12
WHILE the first step line waits in the session, WHEN the agent of the session calls the tool Bash, Skill, Write, or Edit and the call does not read the flow, the plugin SHALL refuse the call with a reason that holds the line that waits, except in the cases of AC-87-15 and AC-87-16.

Layer: Integration Test (command)

### AC-87-13
WHILE the first step line waits in the session, WHEN the agent of the session makes a tool call that reads the flow, the plugin SHALL not refuse the call.

Layer: Integration Test (command)

### AC-87-14
WHEN a text of the reply shows the first step line or a report while the first step line waits in the session, the plugin SHALL stop waiting for the line.

Layer: Integration Test (command)

### AC-87-15
WHILE the first step line waits in the session, WHEN the hook for a tool call that does not read the flow starts and a text that shows the first step line arrives within 1 second after that start, the plugin SHALL not refuse the call.

Layer: Integration Test (command)

### AC-87-16
WHEN the plugin has refused tool calls in two rounds since the latest Bash call that started the wait in the session, and the hook for a tool call that does not read the flow starts 2 seconds or more after the hook of the first refused call of the second round started, the plugin SHALL not refuse that call and SHALL stop waiting for the line.

Layer: Integration Test (command)

### AC-87-17
WHILE neither the first step line nor the next step line waits in the session, the plugin SHALL not refuse a tool call, also when one of the two lines waits in another session.

Layer: Integration Test (command)

### AC-87-18
IF a Bash call whose command holds `steps.sh` and whose output holds the line `1. interview` ends in a session that is past the first step line, THEN the first step line SHALL not wait in that session after the call.

Layer: Integration Test (command)

### AC-87-19
IF `lines.sh` cannot run Python 3, or the event that it gets is no JSON object, THEN `lines.sh` SHALL exit with 0 and print nothing, so that Claude Code runs the tool call.

Layer: Integration Test (command)

### AC-87-20
IF the request asks the atdd skill to write no text between its tool calls, THEN the atdd skill SHALL still write the step line of `interview` before the first call of the tool Bash, Skill, Write, or Edit that does not read the flow, where a call that a hook refused does not count.

Layer: E2E Test (claude -p)

### AC-87-21
WHILE a run of the atdd skill is under way in a session, the plugin SHALL have Claude Code run `lines.sh read` after each Bash call of that session, `lines.sh text` for each text of the reply of that session, and `lines.sh tool` before each call of the tool Bash, Skill, Write, or Edit of that session.

Layer: E2E Test (claude -p)

### AC-89-1
WHEN the work of the step `atdd` is done for a request that adds a behavior to a program of the project, or changes or fixes one, and the flow holds a step after `atdd`, the atdd skill SHALL write the step line of the step after `atdd` before the first tool call that does the work of that step, where a call that a hook refused does not count.

Layer: E2E Test (claude -p)

### AC-89-2
WHILE the next step line waits in the session, WHEN the agent of the session calls the tool Bash, Skill, Write, or Edit, the plugin SHALL refuse the call with a reason that holds the next step line if the call is a held call, except in the cases of AC-89-4 and AC-89-5, and SHALL not refuse the call if it is not a held call.

Layer: Integration Test (command)

### AC-89-3
WHEN a text of the reply shows the step line of another step or a report while the next step line waits in the session, the plugin SHALL stop waiting for the next step line.

Layer: Integration Test (command)

### AC-89-4
WHILE the next step line waits in the session, WHEN the hook for a held call starts and a text of the reply that shows the step line of another step arrives within 1 second after that start, the plugin SHALL not refuse the call.

Layer: Integration Test (command)

### AC-89-5
WHEN the plugin has refused tool calls in two rounds since the next step line began to wait in the session, and the hook for a held call starts 2 seconds or more after the hook of the first refused call of the second round started, the plugin SHALL not refuse that call and SHALL stop waiting for the next step line.

Layer: Integration Test (command)

### AC-90-1
WHEN the atdd skill shows the user the steps of the flow or of a proposal in the text of its reply, the atdd skill SHALL show them in one code block that holds between its opening and closing fence exactly the lines that `flow.sh show` printed for the flow or `flow.sh steps` printed for the proposal, in the same order, with no character changed.

Layer: E2E Test (claude -p)

### AC-94-1
WHEN the plugin refuses a held call in the wait after the first step line, the plugin SHALL give, whether or not an earlier run did a step, a reason that holds the earlier-run line of the second step of the flow and the step line of each step of the flow from the second step to the last step.

Layer: Integration Test (command)

### AC-99-1
The plugin `atdd-kit` SHALL hold exactly one skill, the atdd skill.

Layer: Unit Test

### AC-99-2
The file of the atdd skill SHALL have no more than 250 lines.

Layer: Unit Test

### AC-99-3
WHEN `flow.sh steps` runs with four valid values of which the value of `flow_until` is `report`, `flow.sh` SHALL print steps whose last line names the last skill in the value of `flow_after`, or `atdd` when that value is `none`, and print no line that names `commit`, `pr`, `merge`, or `release`.

Layer: E2E Test (command)

### AC-99-4
WHERE the value of `flow_until` is `report`, WHEN the atdd skill has taken a request through the last step of the flow, the files of the project SHALL hold the change of the request, and no commit that the run made SHALL exist.

Layer: E2E Test (claude -p)

### AC-99-5
WHERE the value of `flow_until` is `report`, WHEN a run ends after the atdd skill took a task of a split request through the last step of the flow, the task list SHALL hold the item of that task checked and the item of every later task not checked.

Layer: E2E Test (claude -p)

### AC-99-6
WHERE the value of `flow_until` is `report`, WHEN the atdd skill takes up a split request whose task list an earlier run wrote, the atdd skill SHALL take the first task whose item is not checked through the steps of the flow, and SHALL do the work of no step again for a task whose item is checked.

Layer: E2E Test (claude -p)

### AC-99-7
WHEN Claude calls the atdd skill with the Skill tool for a request of the user that does not ask for a skill, the atdd skill SHALL take the request through the steps of the flow up to the last step, as in a run that the user starts with `/atdd-kit:atdd`.

Layer: E2E Test (claude -p)

### AC-99-8
WHEN the atdd skill starts while the flow is decided, with a request to see the flow, the atdd skill SHALL show the user the steps of the flow, ask the user no question, and change no file of the project.

Layer: E2E Test (claude -p)

### AC-99-9
WHILE the next step line waits in the session after a text of the reply showed the first step line, WHEN the agent of the session makes a Bash call whose command holds `record.sh`, the plugin SHALL refuse the call with a reason that holds the next step line, except in the cases of AC-89-4 and AC-89-5.

Layer: Integration Test (command)

### AC-99-10
WHEN a run did the work of the step `atdd` for a request that adds a behavior to a program of the project, or changes or fixes one, the report SHALL hold the ID of each AC that the run added to the spec file or changed in it.

Layer: E2E Test (claude -p)

### AC-99-11
WHILE the next step line waits in the session after a text of the reply showed the first step line, WHEN the agent of the session makes a Bash call whose command creates a branch with `git switch` or `git checkout`, the plugin SHALL refuse the call with a reason that holds the next step line and the text `Task <n> of <total>: `, except in the cases of AC-89-4 and AC-89-5.

Layer: Integration Test (command)

## Behavior contracts

### BC-79-1 write one key with flow.sh set
- Precondition: the key is one of the four keys, and the value is valid for the key.
- Postcondition: the settings file holds exactly one line of the key, and that line is `<key>: <saved form of the value>`.
- Postcondition: the lines of the settings file that are not lines of the key are the same as before the call, in the same order.
- Invariant: when `flow.sh set` has written each of the four keys, the flow is decided.

Check: examples
ACs in range: AC-79-6
ACs out of range: AC-79-7

### BC-79-2 print the steps of four values
- Precondition: the four values are valid, each for its key.
- Postcondition: the first line is `1. interview`.
- Postcondition: when the value of `flow_until` is `report`, the last line names the last name of `flow_after`, or the step `atdd` when the value of `flow_after` is `none`. Otherwise the last line names the value of `flow_until`.
- Postcondition: exactly one line names the step `atdd`. Every name of `flow_before` stands in a line above it, and every name of `flow_after` in a line below it and, when a line names `commit`, above that line.
- Invariant: the call creates, changes, and removes no file.

Check: examples
ACs in range: AC-79-1, AC-79-4, AC-99-3
ACs out of range: AC-79-2, AC-79-3, AC-79-5

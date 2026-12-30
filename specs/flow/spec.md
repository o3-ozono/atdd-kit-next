# flow

## Definitions

- The settings file is the file `.atdd-kit/config.yml` in the current folder of a command. The script and the skills run in the root folder of the project.
- The four keys are `flow_before`, `flow_after`, `flow_issue`, and `flow_until`. The line of a key is a line of the settings file that starts with the key and a colon.
- A name of a skill is `<skill>` or `<plugin>:<skill>`. Each part holds one or more of the characters `a` to `z`, `A` to `Z`, `0` to `9`, `-`, and `_`, and no other character. The word `none` is not a name of a skill.
- A value is valid for `flow_before` and for `flow_after` when it is `none`, or one or more names of skills with a comma between each two names. Spaces around a name do not count.
- A value is valid for `flow_issue` when it is `create` or `none`.
- A value is valid for `flow_until` when it is `commit`, `pr`, `merge`, or `release`.
- The saved form of a valid value is the value without the spaces around it. For names of skills, it is the names without the spaces around them, in the given order, with a comma and one space between each two names.
- A key is missing when the settings file holds no line of it, or when the settings file does not exist.
- A key is not valid when the settings file holds two or more lines of it, or one line whose value is not valid for it.
- The flow is decided when none of the four keys is missing and none is not valid. Otherwise the flow is not decided.
- The steps of four valid values are lines of the form `<number>. <step>`, numbered from 1 without a gap, in this order: `interview`; `issue`, only when the value of `flow_issue` is `create`; one line `skill <name>` for each name in the value of `flow_before`, in the order of the value; `atdd`; one line `skill <name>` for each name in the value of `flow_after`, in the order of the value; `commit`; `pr`, only when the value of `flow_until` is `pr`, `merge`, or `release`; `merge`, only when it is `merge` or `release`; `release`, only when it is `release`.
- A proposal is four valid values, one for each of the four keys, that the setup skill suggests to the user.
- A question tool is a tool of the session with which the agent asks the user a question and receives the answer, such as `AskUserQuestion` in Claude Code.
- The session offers a skill of a name when Claude can call a skill by exactly that name in the session. A skill of a plugin has a name of the form `<plugin>:<skill>`.
- The rules of the project are the files that tell an agent how to work in the project, such as `CLAUDE.md`.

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
WHEN the setup skill starts while the flow is not decided, the setup skill SHALL show the user the steps of one proposal and ask the user one question: whether to start with the proposal, or what to change in it.

Layer: E2E Test (claude -p)

### AC-79-9
WHILE that question has no answer, the setup skill SHALL write none of the four keys to the settings file.

Layer: E2E Test (claude -p)

### AC-79-10
WHEN the user answers that question by accepting the proposal, the setup skill SHALL save the four values of the proposal with `flow.sh set`, so that the flow is decided, and show the user the steps that `flow.sh show` prints.

Layer: E2E Test (claude -p)

### AC-79-11
WHEN the user answers that question by saying in free text what to change in the proposal, such as "go on to the merge", the setup skill SHALL save the four values of the proposal with that change applied, without asking another question.

Layer: E2E Test (claude -p)

### AC-79-12
WHEN the setup skill builds a proposal, the setup skill SHALL write in the values of `flow_before` and `flow_after` only names of skills that the session offers.

Layer: E2E Test (claude -p)

### AC-79-13
IF the rules of the project say that a person merges the pull requests, THEN the setup skill SHALL propose for `flow_until` the value `commit` or the value `pr`.

Layer: E2E Test (claude -p)

### AC-79-14
WHEN the setup skill starts while the flow is decided, with arguments that say in free text what to change in the flow, the setup skill SHALL save the keys that the change names, leave the lines of the other keys and every other line of the settings file as they are, and show the user the steps after the change, without asking a question.

Layer: E2E Test (claude -p)

### AC-79-15
WHEN the setup skill starts without arguments while the flow is decided, the setup skill SHALL show the user the steps of the flow, ask the user one question about what to change, and leave the settings file as it is until the user answers.

Layer: E2E Test (claude -p)

### AC-79-16
WHEN the setup skill saves `merge` or `release` as the value of `flow_until`, the setup skill SHALL tell the user that Claude Code can stop the merge of a pull request that no person approved, and that the user can approve a stopped merge under `/permissions`.

Layer: E2E Test (claude -p)

### AC-79-17
IF a change asks for a skill of a name that the session does not offer, THEN the setup skill SHALL leave the settings file as it is and tell the user that the session offers no skill of that name.

Layer: E2E Test (claude -p)

### AC-79-18
WHERE the session offers a question tool, the setup skill SHALL ask each of its questions with that tool, give in the call of the tool the steps that the question is about, and write no question in the text of its reply.

Layer: E2E Test (claude -p)

### AC-79-19
WHERE the session offers no question tool, the setup skill SHALL ask its question in the text of its reply and end the turn.

Layer: E2E Test (claude -p)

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
- Postcondition: the first line is `1. interview`, and the last line names the value of `flow_until`.
- Postcondition: exactly one line names the step `atdd`. Every name of `flow_before` stands in a line above it, and every name of `flow_after` in a line below it and above the line of `commit`.
- Invariant: the call creates, changes, and removes no file.

Check: examples
ACs in range: AC-79-1, AC-79-4
ACs out of range: AC-79-2, AC-79-3, AC-79-5

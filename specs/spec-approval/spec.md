# spec-approval

The atdd skill shows the user the ACs and the BCs of a task and goes on to the tests only after the user has approved them.

## Definitions

- An AC is one of the acceptance criteria of a task, and a BC is a behavior contract. The spec file of a task is the Markdown file in which the atdd skill writes them.
- The settings are the file `.atdd-kit/config.yml` in the root folder of the project. The project waits while the settings do not hold the line `spec_approval: none`. A project without this key, with another value, or without the file waits.
- The terms of a spec file are the ID and the text of each of its ACs and BCs. The lines that start with `Layer:`, `Check:`, `Steps:`, `ACs in range:`, and `ACs out of range:` are not part of the terms.
- The earlier terms of a spec file are the terms that `record.sh reset` wrote down at the start of the task. A spec file for which it wrote nothing down has no earlier terms.
- The approved terms of a spec file are the terms that the latest `record.sh approve <spec-file>` wrote down since the latest `record.sh reset <spec-file>`.
- The terms that count for a spec file are its approved terms when it has them, and otherwise its earlier terms.
- An AC or a BC is unapproved in two cases: the terms of the spec file hold it and the terms that count do not hold the same ID with the same text, or the terms that count hold its ID and the spec file does not.
- A spec file is open while the project waits and one or more of its ACs or BCs are unapproved.
- `record.sh` records the results of tests, and `check.sh` decides from these records whether a task is complete. A recording call is a call of `record.sh` with `red`, `held`, `broken`, or `change`, or with `guard` and the path of a spec file. The usual conditions of a recording call are the ones that `specs/completion-check/spec.md` lists.
- The page of a spec file is the HTML file that `page.py` builds from it. The settings ask for a page when they hold `spec_page: local` or `spec_page: artifact`. The page is current while it was built from the spec file as it stands.
- A run is one turn of the agent: from a prompt to the end of the reply to it. The report is the last text of a run. The flow and its last step are the ones that `specs/flow/spec.md` defines.
- The place of the ACs is the address of the web page when the skill has put the page on one. Otherwise it is the path of the page when the skill built one, and the path of the spec file when the skill built none.
- An approval request is a report that holds the place of the ACs and exactly one question, which asks the user whether the ACs and the BCs are right.
- The user approves when a message of the user says that the ACs and the BCs are right and asks for no change to them, such as "OK" in answer to an approval request.
- A run leaves the code alone when it creates, changes, and deletes no file of the project other than the spec file and files in the folders `.atdd-kit/` and `docs/`.
- A question tool is a tool of the session with which the agent asks the user a question and receives the answer, such as `AskUserQuestion` in Claude Code.
- The plugin brings hooks for a session that runs the atdd skill. A hook is a command that Claude Code runs at an event of the session. The hook before a tool call can refuse the call: Claude Code then does not run it and gives the reason to the skill. `scripts/place.sh` is the command of these hooks. It gets `said` as its first argument when a prompt arrives, and `tool` before a call of the tool Write, Edit, or Bash.
- A prompt is a text that starts a turn of the agent. Claude Code also starts turns on its own, for example when a background task ends: the text of such a prompt starts with `<task-notification>`. Every other prompt counts as a message of the user.
- The last word of the user in a session is the time at which the latest message of the user arrived there after the atdd skill started. While no such message has arrived, it is the time at which the first Bash call after the start of the skill ended. Before that call ends, the session has no last word of the user.
- An approving call is a Bash call whose command runs `record.sh approve <spec-file>`.

## Acceptance criteria

### AC-114-1
WHILE the project waits, WHEN the atdd skill has written the ACs and the BCs of a request, the atdd skill SHALL end the run with an approval request and leave the code alone in that run.

Layer: E2E Test (claude -p)

### AC-114-2
WHEN the user approves in answer to an approval request, the atdd skill SHALL run `record.sh approve` for the spec file before it writes the first test, and SHALL do the work of the rest of the flow up to its last step in the same run.

Layer: E2E Test (claude -p)

### AC-114-3
WHEN the user answers an approval request with a question about the ACs or the BCs and does not approve, the atdd skill SHALL answer the question, end the run with an approval request, and leave the code alone in that run.

Layer: E2E Test (claude -p)

### AC-114-4
WHEN the user answers an approval request by asking for a change to an AC or a BC, the atdd skill SHALL change the spec file as asked, end the run with an approval request, and leave the code alone in that run.

Layer: E2E Test (claude -p)

### AC-114-5
WHERE the session offers a question tool, WHEN the atdd skill makes an approval request, the atdd skill SHALL write it in the text of its reply and SHALL not ask about the approval in a call of the question tool.

Layer: E2E Test (claude -p)

### AC-114-6
WHEN a new session takes up a request for which an earlier session wrote the spec file, the spec file is open, and the message of the user does not approve, the atdd skill SHALL end the run with an approval request and leave the code alone in that run.

Layer: E2E Test (claude -p)

### AC-114-7
WHILE the spec file is open, WHEN a recording call for the spec file runs, `record.sh` SHALL record nothing, exit with the code 1, and print that the user has not approved the ACs and the BCs and the command `record.sh approve` with the path of the spec file.

Layer: E2E Test (command)

### AC-114-8
WHILE the spec file is not open, WHEN a recording call for the spec file runs, `record.sh` SHALL record or refuse the test under its usual conditions alone.

Layer: E2E Test (command)

### AC-114-9
WHEN `record.sh approve <spec-file>` runs on a spec file with one or more ACs or BCs, and the settings ask for no page or the page is current, `record.sh` SHALL write down the terms of the spec file as the approved terms, print the ID of each AC and each BC that was unapproved before the call, and exit with the code 0.

Layer: E2E Test (command)

### AC-114-10
IF the settings ask for a page, Python 3 is found, and the page of the spec file is missing or not current, THEN `record.sh approve <spec-file>` SHALL leave the approved terms as they are, exit with the code 1, and print the command that builds the page.

Layer: E2E Test (command)

### AC-114-11
WHEN `record.sh reset <spec-file>` runs, `record.sh` SHALL remove the approved terms of the spec file.

Layer: E2E Test (command)

### AC-114-12
IF the spec file is open when `check.sh` runs for it, THEN `check.sh` SHALL print `Result: not complete` and the ID of each AC and each BC that is unapproved.

Layer: E2E Test (command)

### AC-114-13
WHEN the agent makes an approving call and the spec file or its page was written after the last word of the user in the session, the plugin SHALL refuse the call each time, with a reason that tells the skill to end the turn with the place of the ACs and a question about the approval.

Layer: E2E Test (command)

### AC-114-14
WHEN the agent makes an approving call and neither the spec file nor its page was written after the last word of the user in the session, or the session has no last word of the user, the plugin SHALL not refuse the call for a missing approval.

Layer: E2E Test (command)

### AC-114-15
WHEN a prompt that does not count as a message of the user arrives, the plugin SHALL leave the last word of the user in the session as it is.

Layer: E2E Test (command)

### AC-114-16
WHEN a session has started the atdd skill, the plugin SHALL have Claude Code run `scripts/place.sh said` for each later prompt of the session.

Layer: E2E Test (claude -p)

## Behavior contracts

### BC-114-1 approve the ACs and the BCs of a spec file
- Precondition: the project waits, and the spec file holds one or more ACs or BCs.
- Postcondition: after `record.sh approve`, the spec file is not open until an AC or a BC is added, changed, or removed. After `record.sh reset`, its earlier terms count again.
- Invariant: while the spec file is open, `record.sh` writes no record of a test for it, and `check.sh` never prints `Result: complete` for it.

Check: examples
ACs in range: AC-114-7, AC-114-8, AC-114-9, AC-114-11, AC-114-12
ACs out of range: AC-114-10

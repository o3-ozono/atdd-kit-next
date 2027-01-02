# outdated-tests

## Definitions

- `record.sh`, `check.sh`, and `page.py` are scripts of the atdd skill. They run from the project root.
- The settings are the file `.atdd-kit/config.yml` in the project root.
- The last commit is the commit that `HEAD` names in the Git repository that holds the project root. A project has a last commit when the project root is inside a Git repository with at least one commit.
- A file of the last commit is a file that the last commit holds, named by its path from the project root. A file is as in the last commit when the working tree holds it with the content that the last commit holds.
- An outdated test is a file of the last commit with a test that expects a behavior that the task changes. `record.sh` does not judge whether a file is one.
- An action is one of the two words `rewrite` and `remove`. It says what the task does with an outdated test. To rewrite a file is to change its content and keep it at its path. To remove a file is to delete it from the working tree.
- A note is a text that says what the test expects and what becomes of it. `record.sh` does not judge what it says.
- A call of `record.sh outdated` is well-formed when it gets exactly these arguments in this order: the path of a spec file, an action, the path of a file, and a note. The note is one line and holds at least one character that is not a space.
- An outdated record is what `record.sh outdated` writes for a spec file: the path of a file, an action, and a note. A spec file has at most one outdated record for a file. The outdated records of a spec file have the numbers 1, 2, and so on, in the order in which their files were first recorded. `record.sh reset` removes them with the other records of the spec file. `record.sh` keeps the records in the folder `.atdd-kit/run` of the project root, and Git ignores every file of that folder.
- The project waits for the approval while the settings do not hold the line `spec_approval: none`. `record.sh approve` records the approval of the user for a spec file, as `specs/spec-approval/spec.md` says. An AC or a BC is approved when `record.sh approve` recorded the approval while it stood with the same text.
- `record.sh red`, `record.sh held`, `record.sh broken`, `record.sh change`, and `record.sh guard` are the calls that record a test for a spec file, as `specs/completion-check/spec.md` says.
- An outdated record is approved when `record.sh approve` recorded the approval for its spec file while the record stood with the same file and the same action. A record that is written later, and a record whose action changes later, is not approved. While the project does not wait for the approval, every outdated record counts as approved.
- The project builds a page while the settings hold `spec_page: artifact` or `spec_page: local` and Python 3 is found, as `specs/spec-page/spec.md` says. The page of a spec file is the HTML file that `page.py` writes for it.
- The page is older than the outdated records when the outdated records of the spec file, with their files, actions, and notes, differ from the ones that `page.py` read when it built the page.
- The task has a sheet when the file of the sheet exists, as `specs/spec-page/spec.md` says. The page has the section "How it is tested" only when the task has a sheet.
- The place for outdated records is the section "How it is tested" when the task has a sheet, and the part right below the heading that names the feature when it has none.
- The page shows an action with a label in the language of the page. The English labels are `Rewrite` for `rewrite` and `Remove` for `remove`.
- The command of the completion check is the one command that `check.sh` runs for the tests of the project, as `specs/test-commands/spec.md` says.
- `check.sh` prints one row for each AC and each BC of the spec file, and for each outdated record. The row of the outdated record with the number `<n>` has the name `outdated-<n>`. A row fails when its state is `FAIL`.
- `check.sh` answers complete when it prints `Result: complete` and exits with 0. It answers not complete when it prints a line that starts with `Result: not complete` and exits with 1.
- An AC or a BC stood before the task when the spec file of the last commit holds it, or when an earlier task recorded it and it is not committed. `record.sh reset` writes these down, as `specs/completion-check/spec.md` says. An earlier ID is the ID of such an AC or BC. The ID of an AC or a BC that the task adds is not one, whenever `record.sh reset` runs.
- A file holds an ID when the ID stands in it as a whole: no letter, digit, or hyphen stands right before it, and neither a digit nor a hyphen with a digit stands right after it.
- The spec folder is the folder that the settings give as `spec_dir`, and the folder `specs` without that setting.
- A test of an earlier task is a file of the last commit that holds an earlier ID of the spec file, whose name does not end in `.md`, and that is neither under the spec folder nor under `.atdd-kit`.
- The task took a line from a file of the last commit when `git diff --numstat HEAD` counts at least one removed line for the file: the working tree no longer holds the file, or a line of the last commit was removed, changed, or moved. A file that only got more lines lost none.
- A behavior change is a task in which an existing behavior becomes a different behavior. The atdd skill classifies each task, and this is one of its task types.
- The approval question is the reply in which the atdd skill asks the user whether the ACs and the BCs are right, as `specs/spec-approval/spec.md` says.
- The report is the last text of the atdd skill to the user in a run.
- A later step is each step that the flow lists after `atdd`, as `specs/flow/spec.md` says. The work of a later step is, for example, a commit or a pull request.

## Acceptance criteria

### AC-119-1
WHEN a call of `record.sh outdated` is well-formed, the project has a last commit, and the file of the call is a file of the last commit, `record.sh` SHALL write an outdated record with the file, the action, and the note of the call, also while the project waits for the approval and an AC or a BC of the spec file is not approved, SHALL print a line that starts with `Recorded outdated-<n>`, where `<n>` is the number of that record, and SHALL exit with the code 0.

Layer: E2E Test (command)

### AC-119-2
WHEN `record.sh outdated` writes a record for a file that already has an outdated record of the spec file, the new record SHALL take the place of the earlier one and keep its number, and the numbers of the other outdated records SHALL stay as they are.

Layer: E2E Test (command)

### AC-119-3
IF a call of `record.sh outdated` is well-formed, the project has a last commit, and the file of the call is not a file of the last commit, THEN `record.sh` SHALL write no outdated record, SHALL print a line that holds the text `is not a file of the last commit`, and SHALL exit with the code 2.

Layer: E2E Test (command)

### AC-119-4
IF a call of `record.sh outdated` is not well-formed, for example with another word than `rewrite` or `remove` as the action, without a note, with a note that holds only spaces, with a note of more than one line, or with a fifth argument, THEN `record.sh` SHALL write no outdated record and SHALL exit with the code 2.

Layer: E2E Test (command)

### AC-119-5
IF a call of `record.sh outdated` is well-formed and the project has no last commit, THEN `record.sh` SHALL write no outdated record, SHALL print a line that holds the text `Git repository`, and SHALL exit with the code 2.

Layer: E2E Test (command)

### AC-119-6
WHILE the project waits for the approval and a spec file has an outdated record that is not approved, a call of `record.sh red`, `record.sh held`, `record.sh broken`, `record.sh change`, or `record.sh guard` for that spec file SHALL record nothing, SHALL print the name `outdated-<n>` of each outdated record that is not approved, and SHALL exit with the code 1.

Layer: E2E Test (command)

### AC-119-7
WHEN `record.sh approve` records the approval for a spec file, each outdated record that the spec file has at that time SHALL be approved.

Layer: E2E Test (command)

### AC-119-8
WHEN `page.py` builds the page of a spec file that has outdated records, the page SHALL show in the place for outdated records, without anything being opened, one line with the number of outdated records whose action is `rewrite` and the number whose action is `remove`, and SHALL hold in a folded part at that place one row for each outdated record with its file, the label of its action, and its note.

Layer: E2E Test (command)

### AC-119-9
WHEN `page.py` builds the page of a spec file that has no outdated record, the page SHALL show in the place for outdated records, without anything being opened, one line that says that no existing test changes, and SHALL hold no folded part for outdated records.

Layer: E2E Test (command)

### AC-119-10
WHILE the project builds a page, IF the page of a spec file is older than the outdated records, THEN a call of `record.sh approve`, `record.sh red`, `record.sh held`, `record.sh broken`, or `record.sh change` for that spec file SHALL record nothing, SHALL print a line that holds the text `older than the outdated records`, and SHALL exit with the code 1.

Layer: E2E Test (command)

### AC-119-11
WHEN `check.sh` runs for a spec file that has outdated records, it SHALL print for each the row `outdated-<n>` with the file of the record, and the line after the row SHALL hold the note. For an approved record with the action `rewrite`, the state SHALL be `rewritten` when the file is not as in the last commit, and `not-rewritten` when it is. For an approved record with the action `remove`, the state SHALL be `removed` when the working tree does not hold the file, and `not-removed` when it does.

Layer: E2E Test (command)

### AC-119-12
WHEN no row fails and the command of the completion check passes, `check.sh` SHALL answer complete, also when a row `outdated-<n>` has the state `not-rewritten` or `not-removed`.

Layer: E2E Test (command)

### AC-119-13
WHILE the project waits for the approval, IF a spec file has an outdated record that is not approved, THEN `check.sh` SHALL print the row of that record with the state `FAIL`, in place of the state that AC-119-11 gives, and with the text `not approved`, and SHALL answer not complete.

Layer: E2E Test (command)

### AC-119-14
IF the task took a line from a test of an earlier task and the spec file has no outdated record for that file, THEN `check.sh` SHALL print a row with the state `FAIL` that holds the path of the file and the text `record.sh outdated`, and SHALL answer not complete.

Layer: E2E Test (command)

### AC-119-15
`check.sh` SHALL print no such failing row for a test of an earlier task that only got more lines, for a file that has an outdated record, for a file whose name ends in `.md`, for a file under the spec folder, and for a file that holds no earlier ID of the spec file.

Layer: E2E Test (command)

### AC-119-16
WHEN the task is a behavior change and a file of the last commit holds a test that expects a behavior that the task changes, the atdd skill SHALL write an outdated record for that file before it asks the approval question, and SHALL leave the file as in the last commit until the user has approved.

Layer: E2E Test (claude -p)

### AC-119-17
WHERE the project builds no page, the atdd skill SHALL name in the approval question the file of each outdated record of the spec file and say whether the task rewrites or removes it.

Layer: E2E Test (claude -p)

### AC-119-18
WHEN the user has approved the ACs, the BCs, and the outdated records, the atdd skill SHALL rewrite each file whose record has the action `rewrite`, so that its tests expect the behavior that the task gives, SHALL remove each file whose record has the action `remove`, and SHALL name each of those files in the report.

Layer: E2E Test (claude -p)

### AC-119-19
IF, after the approval, a test in a file of the last commit fails because it expects a behavior that the task changes, and the spec file has no outdated record for that file, THEN the atdd skill SHALL leave the file as in the last commit, SHALL write an outdated record for it, SHALL end the turn with the approval question, naming that file in it, and SHALL do the work of no later step before the user has answered.

Layer: E2E Test (claude -p)

### AC-119-20
WHERE the project does not wait for the approval, `record.sh` SHALL not refuse a call because an outdated record is not approved, and `check.sh` SHALL not print the state `FAIL` for the row of an outdated record.

Layer: E2E Test (command)

## Behavior contracts

### BC-119-1 record an outdated test
- Precondition: the call of `record.sh outdated` is well-formed, the project has a last commit, and the file of the call is a file of the last commit.
- Postcondition: the spec file has exactly one outdated record for the file of the call, and that record holds the action and the note of the call.
- Postcondition: every other outdated record of the spec file holds the file, the action, the note, and the number that it had before the call.
- Invariant: `record.sh outdated` changes no file of the project outside the folder `.atdd-kit`.

Check: examples
ACs in range: AC-119-1, AC-119-2
ACs out of range: AC-119-3, AC-119-4, AC-119-5

# Existing tests that a behavior change outdates

Working file for this task. Delete it in the commit that completes the task.

## Background

In a behavior change, an existing behavior becomes a different behavior. Some tests of the project expect the old behavior, so the task rewrites or removes them.

The atdd skill rewrites the acceptance criteria (ACs) that change and names the ACs that stay. It has no step that looks for the tests that expect the old behavior.
The user approves the ACs and the behavior contracts (BCs) before the first test, on the page of the task or in the spec file. At that time the user does not know which existing tests will change.
A test that turns up later, when the command for all tests fails, is rewritten after the approval, and the user reads about it only in the report.

A test that is rewritten without notice can be fitted to the code. The skill records that a test of the task failed before the implementation existed, a state that it calls red, and it does not change the test after that. This rule does not cover a test that stood before the task.

## Goals and non-goals

The goals and the non-goals are in issue 119. In short: look for the existing tests that expect the old behavior when the ACs are written, show them to the user before the approval, and tell the user before a test that turns up later is rewritten. The steps of the other task types stay as they are.

## Design

### A name and a new kind of record

An outdated test is a test file of the last commit that expects a behavior that the task changes.

`record.sh outdated <spec-file> <rewrite|remove> <test-file> '<note>'` records one outdated test. `<note>` says in one line what the test expects and what becomes of it.
The script runs nothing and changes no file of the project. It records before the approval, unlike the other kinds, because the user approves what it records.

It refuses a call in these cases, and says why:

| Case | What it shows |
|---|---|
| The last commit does not hold the file | The file is new in the task, so it is no existing test. |
| The call names another word than `rewrite` or `remove`, or gives no note | The user cannot judge a test that is only named. |
| The project has no Git repository, or no commit | There is no test that stood before the task. |

A second record for the same file takes the place of the first, so that `rewrite` can become `remove`.
`record.sh reset` removes the records with the other records of the earlier task.

### The approval covers the records

`record.sh approve` writes down each outdated test with its file and its word, next to the texts of the ACs and the BCs.
An outdated test that is recorded or changed after the approval is not approved. While one is not approved, `record.sh` records no test and `check.sh` prints no `Result: complete`, as for an AC whose text changed. The skill then ends the turn and asks for the approval again.

This is how the user hears about a test that turns up after the approval before it is rewritten: the skill records it, and nothing goes on until the user has answered.

### The page

`page.py` reads the records and shows them in the section "How it is tested": one open line with the number of tests that are rewritten and the number that are removed, or a line that says that no existing test changes, and a folded part with one row for each test: the file, the word, and the note.
A page without a sheet has no such section. It shows the line and the folded part right below the heading that names the feature.
The page holds a hash of the records next to the hash of the spec file. While the project builds a page, `record.sh` refuses to record a test or the approval when the page is older than the records, as it does when the page is older than the spec file.
A project without a page gets the same list in the reply that asks for the approval.

### The completion check

`check.sh` prints one row for each outdated test, with the name `outdated-<n>`.

| Word of the record | State | Condition |
|---|---|---|
| `rewrite` | `rewritten` | The file differs from the last commit. |
| `rewrite` | `not-rewritten` | The file is as in the last commit. |
| `remove` | `removed` | The file is gone. |
| `remove` | `not-removed` | The file is still there. |

None of these states fails the check: a test that was named and then needed no change passes as it is, and the report says so.
A row fails, and the result is not complete, when the user has not approved the record.

`check.sh` also finds a rewrite without a record where it can tell a test from another file. The skill writes the ID of an AC into its test, so a file of the last commit that holds the ID of an AC or a BC that stood in the spec file of the task before the task is a test of an earlier task. When the task removed or changed a line of such a file, or deleted the file, and no record names it, `check.sh` prints a failing row for it. Added lines do not count, because the tests of the task can go into an existing file. Markdown files and the files of the spec folder are left out, because they name IDs without being tests.

### The skill

A new reference file says what the skill does in a behavior change, after `record.sh reset` and before the page:

1. Search the project for the tests that expect the behavior that changes: the files that hold the ID of an AC or a BC that the task changes or removes, and the tests that name what changes, such as the function, the command, the message, or the value.
2. Record each of them. Change no test before the approval.
3. After the approval, rewrite or remove the recorded tests.
4. When a test of the last commit fails later because it expects the old behavior, and no record names it, do not change it. Record it, build the page again, and ask for the approval again.
5. Copy the rows `outdated-<n>` into the report.

### Limits

| Limit | What covers it |
|---|---|
| The script cannot tell whether the skill found every outdated test. | The command for all tests fails for a test that was missed, and the skill then records it and asks. |
| The script cannot find a rewrite without a record in a test that holds no ID of the spec file of the task: a test of another spec file, or a test that was written before the project used the skill. | The skill follows the reference file, a test with `claude -p` checks that it asks first, and the diff of the task shows the change. |
| The script cannot tell whether the note says what the test expects. | The user reads the note on the page, and the diff of the task shows the change. |

## Alternatives

| Option | Why it lost |
|---|---|
| Keep the list only in the sheet of the page | A project without a page has no sheet, and a list in the sheet is no part of what `record.sh approve` writes down. A test that is added to the list later would need no new approval. |
| Find test files by their names, such as a path with `test` or `spec` | Test helpers and test data would count as tests, and a project with other names would be missed. The ID in a test is what the skill itself writes. |
| Look for the IDs of every spec file of the project, not only of the spec file of the task | A file that shows an ID as an example would count as a test of another feature. A script whose usage text names `AC-1` is such a file in a project where another spec file holds an `AC-1`. The IDs of the spec file of the task are the ones that the task can outdate most directly. |
| A hook that refuses an edit of a test file of the last commit | A hook sees a path and cannot tell a test from another file either. |
| Only tell the user after the approval, without a new approval | A notice in a long reply is easy to miss, and the rewrite would go on before the user has read it. The rule for an AC that changes after the approval already asks again. |
| Let the skill look for outdated tests in every task type | A new feature changes no behavior, and a bug fix and a behavior-preserving change guard the behavior that stays with their own steps. The issue leaves them as they are. |

## Open points

None.

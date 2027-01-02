# Existing tests that the task outdates

Read this file in a behavior change, after `record.sh reset` and before you build the page or give the path of the spec file.
Read it in every task type when a test that stood before the task has to change.
Write the folder of this skill in the place of `${CLAUDE_SKILL_DIR}`, and run the scripts from the project root.

An outdated test is a test file of the last commit that expects a behavior that the task changes.
A test that is rewritten during the implementation can be fitted to the code, and a user who reads about it only in the report can no longer stop it.
Show each outdated test to the user with the ACs and the BCs, and change none of them before the user has approved.

## Find the outdated tests

Search the project before you ask for the approval.

- Look for the files that hold the ID of an AC or a BC whose text the task changes, or that the task removes.
- Look for the tests that name what changes: the function, the command, the message, or a value of the old behavior.

Read each test that you find, and decide what the task does with its file.

| The file | Action |
|---|---|
| Holds a test that expects the old behavior, next to what stays | `rewrite` |
| Holds only tests of behavior that the task takes away | `remove` |
| Expects only behavior that stays | None. Write no record. |

## Record each outdated test

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" outdated <spec-file> <rewrite|remove> <test-file> '<note>'
```

- `<note>` says in one line what the test expects now and what becomes of it, such as "expects 500 yen for an order of 5000 yen, and will expect 0 yen". The user decides from it, so write it in the language of the conversation.
- The script runs nothing and changes no file of the project. It records before the approval, because the user approves what it records.
- The script refuses a file that the last commit does not hold. Such a file is new in the task and needs no record.
- A second call for the same file takes the place of the first, so a `rewrite` can become a `remove`.

## Show the records before the approval

| The project | Where the user sees the records |
|---|---|
| Builds a page | Build the page after the last record. Its section on the tests shows how many files the task rewrites and removes, and lists each file with its note. While the page is older than the records, `record.sh` records no approval and no test. |
| Builds no page | Name the file of each record in the reply that asks for the approval, before the question, and say whether the task rewrites or removes it. |

When you found no outdated test, the page says that no existing test changes. Without a page, say so in one sentence of that reply.

`record.sh approve` writes down the records with the ACs and the BCs. Until then, leave each recorded file as in the last commit.

## After the approval

- Rewrite each file whose record says `rewrite`, so that its tests expect the behavior that the task gives. Remove each file whose record says `remove`.
- Do this with the tests of the task, before the implementation. A rewritten test that is the acceptance test of an AC of the task is recorded as red like any other test.

## A test that turns up after the approval

A search can miss a test. When a test in a file of the last commit fails because it expects the behavior that the task changes, and no record names the file, take these steps.

1. Leave the file as in the last commit. When you changed it already, write the content of the last commit back into that one file.
2. Record the file with `record.sh outdated`.
3. Build the page again when the project builds one.
4. End the turn with the reply that the section "Wait for the approval" of `SKILL.md` describes. Like the first one, it gives the place of the page, or the path of the spec file when you built no page, and it ends with one question: whether the ACs and the BCs are right, with that file among the tests that change. Before the question, name the file, say whether the task rewrites or removes it, and say why it turned up only now. The output of `record.sh outdated` lists what the reply holds.
5. Do the work of no later step of the flow before the user has answered: no commit and no pull request.

The answer starts the next turn. After the user has approved, run `record.sh approve`, then rewrite or remove the file.
While a record is not approved, `record.sh` records no test, and `check.sh` prints no `Result: complete`.

## The completion check and the report

`check.sh` prints a row `outdated-<n>` for each record, and the note in the line after it.

| State | Meaning |
|---|---|
| `rewritten` | The file differs from the last commit. |
| `not-rewritten` | The file is as in the last commit. |
| `removed` | The working tree no longer holds the file. |
| `not-removed` | The working tree still holds the file. |
| `FAIL` | The user has not approved the record. |

- Only `FAIL` keeps the task from being complete. A test that you named and that needed no change passes as it is.
- `check.sh` also prints a failing row for a file of the last commit that holds the ID of an AC or a BC that stood in the spec file before the task, when the task removed or changed a line of it and no record names it. Take the steps of the section above for that file. Lines that you only add need no record.
- The states compare the working tree with the last commit, so run `check.sh` before the commit of the task.
- In the report, copy each row `outdated-<n>` and the line with its note. For `not-rewritten` and `not-removed`, say why the file stays as it is.

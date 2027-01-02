# Work of an earlier run

Read this file in the step `interview` when the project holds a task list, a branch, a commit, a pull request, or uncommitted files of the request.

A run can end before the last step of the flow: a task of a split request is left, the run stopped at a step, or the session ended.
The user then starts the skill again on the same request.
Take the request up where the earlier run left it.
A second issue, a second commit, or a second pull request for the same change is not what the user intended.

## Find how far the earlier run came

Only read while you look: change no file and no branch.

1. When the project has a remote, run `git fetch`, so that you see what was merged since the earlier run.
2. Look for the task list of the request, see the first table below.
3. Look for the branch of the request, or of the first task that is left. It is the current branch when that is not the base branch and holds the change. Otherwise it is a branch, in the project or in the remote, with the name that the rules of the project give for this work, or with a commit of the change.
4. Find how far the earlier run came, see the second table below.

| The request | Its task list |
|---|---|
| Names a file `tasks.md` | That file. The folder of the request is the folder of that file. |
| Names an issue | `docs/issues/<number>/tasks.md`, in the folder of the project as it is checked out, or in the last commit of a branch of the project or of the remote |
| Names neither | A file `tasks.md` under `docs/issues/` that holds the words of this request below its items |

The base branch is the branch from which you create the branch of the work: the default branch, unless the rules of the project name another.
When you create no branch and commit on the current branch, the base branch is that branch.

| You find | The steps that an earlier run did |
|---|---|
| The base branch holds the commit of the change | Every step after `interview`, up to `merge` |
| A pull request of that commit exists, as the rules of the project define a pull request | Every step after `interview`, up to `pr` |
| A branch holds a commit with the change, and no part of the change is uncommitted | Every step after `interview`, up to `commit` |
| None of these | No step |

## Take the steps that are left

Take the steps of the flow in their order.

- For a step that an earlier run did, write the line `Step <n> of <total>: <step>. Done in an earlier run.` and do no work: call no skill, write no AC, change no file, and create no issue, no commit, and no pull request. Write these lines as soon as you know how far the earlier run came, before the call that starts the first step that is left.
- Take the first step that no earlier run did, and the steps after it, as for any request. Write the line of each of them before its work. For the step `atdd` of a task that changes only documents, the work starts with the branch and the first change of a file.
- When an earlier run did no step but left files, take the steps from the first one. Create no second issue for a request that has one, and switch to the branch of the earlier run instead of creating another.
- When an earlier run left a spec file of the request and no test, the user may not have approved its ACs and BCs. Unless the message that started this run approves them or the settings say `spec_approval: none`, do not write the ACs again: build the page when the settings ask for one, and ask for the approval as the section "Wait for the approval" of `SKILL.md` says. For a behavior change, record the outdated tests first when the earlier run left no such record, as `outdated.md` says. The request itself, given once more, is no approval.
- A release exists once for a request. When the flow holds `release` and the release of the change exists, write the earlier-run line for `release` too.

## The task list of an earlier run

When the task list of the request exists, the request is a split request, and the list decides what is left.
Read `split.md` in the folder of this file for the steps of a task and for the report.

- Do not decide the tasks again. Write no other task list, add no item, remove none, and change the text of none. The mark of an item changes only with the work of its task.
- Read the request and the answers below the items. They hold the details of every task. Make the change that the item of a task names, with the details that those lines give for it, and no other change of the request.
- With a flow that ends with `report`, a task is done when its item is checked in the task list as it stands in the folder of the project. With every other flow, a task is done when it is merged: the base branch holds the task list with the item of that task checked.
- Do the work of no step for a task that is done, and write no line for it.
- Start with the first task that is not done. Find how far an earlier run took it, only by reading. Then write its task line, the earlier-run line of each step that is done, and the line of its next step when one is left, and take its steps as the list above says.
- Do the work of no step for a later task while a task is not done. With a flow that ends with `commit` or `pr`, a person merges a task. When the first task that is not done is through the last step of the flow, write these lines, change nothing, and end the turn with the report.
- When every task is done, the request is through its tasks. Take the step `release` when the flow holds it and no release of the request exists.

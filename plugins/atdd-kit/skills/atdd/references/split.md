# A request that does not fit in one task

Read this file in the step `interview` when the request does not fit in one task, or when an earlier run wrote a task list for it.

A request that asks for two or more changes that do not depend on each other is a split request, and its tasks are those changes.
It goes through the flow as tasks, one at a time.
Each task gets its own ACs, its own commit, and its own pull request, so that each change stays small enough to check.

## The task list

Write the task list in the step `interview`, when every open point has an answer.

- The file is `tasks.md` in the folder of the request. The folder is `docs/issues/<number>/` when the request names an issue of that number. Otherwise it is `docs/issues/<short-name>/`: choose a short name for the request from lowercase letters, digits, and hyphens, starting with a letter, such as `receipt-fixes`.
- Write one line for each task, in exactly this form: `- [ ] <task>`. `<task>` says in one phrase what the task changes. Write nothing else on the line, and no number before the phrase.
- Write the lines in the order in which you will take the tasks. Put a task first when a later task builds on it.
- Below the items, after one empty line, write the heading `## Request` and under it the request as the user gave it, word for word. When the user answered questions in this step, add the heading `## Answers` and under it each question with its answer. A later run has no conversation to read. It takes the details of the tasks that are left from these lines.
- Do not commit the file in this step. The commit of the first task holds it.

Then go on to the first task in the same turn.
Do not stop to show the list, and do not ask the user to approve it.
Each task waits for the approval of its own ACs and BCs in its step `atdd`, as `SKILL.md` says.

## Take the tasks

Take the tasks in the order of the list.
Take one task through every step of the flow after `interview`, other than `release`, before you start the next task.

When you start a task, write one line to the user in exactly this form, as plain text without bold and without backticks, before the line of its first step. Write both lines before you create the branch of the task or change a file for it.

```text
Task <n> of <total>: <task>
```

`<n>` is the place of the task in the list, `<total>` is the number of tasks, and `<task>` is the text of its item, character for character as the list holds it.
Then write the line of each step as for any request. The numbers of the steps are the same for every task: the second task starts again at step 2.

In the steps of a task, the task takes the place of the request.

| Step | For a task |
|---|---|
| The branch | Create the branch of the task from the default branch as it is after the earlier tasks. With a flow that ends with `report`, stay on the current branch. |
| `issue` | Create one issue for the task, also when the request names an issue. Name the issue of the request in it. |
| `skill <name>` | Give the skill the task, the request that the task is part of, and the answers of the interview. |
| `atdd` | Take the task as the request, with the details that the request and the answers give for it. |
| `commit` | In the task list, change the line of the task to `- [x] <task>`, and commit the list with the change of the task. Leave the lines of the later tasks as they are. |
| `pr` | Open one pull request for the task. It closes the issue of the task. |
| `merge` | Merge the pull request of the task. |

The issue that the request names stays open while a task is left.
Do not close it with a task other than the last one, and do not let the pull request of such a task close it.
With the last task, close it in the way that the rules of the project give, when they give one.

## After the last step of a task

| The last step of the flow | After that step of a task |
|---|---|
| `merge` or `release` | Go on to the next task in the same turn. Write the line of the merge of a task that is not the last one in this form: `Step <n> of <total>: merge. Next: task <m>.`, where `<m>` is the place of the next task in the list. After the merge of the last task, take the step `release` one time, for the whole request. |
| `commit` or `pr` | End the turn with the report after that step of the first task. Do the work of no step for a later task, and change no file for it. |
| `atdd` or a skill after it, which is the flow with `flow_until: report` | Change the line of the task in the task list to `- [x] <task>`, because no step `commit` does it. Then end the turn with the report. Do the work of no step for a later task, and change no file for it. |

A later task starts from code that holds the earlier tasks.
With a flow that ends with `commit` or `pr`, that code does not exist yet, so the later tasks wait for a person to merge the earlier one.
With a flow that ends with `report`, a person looks at the change of the task before the next one starts.

## The report of a split request

A task is left when it has not gone through every step of the flow after `interview`, other than `release`.
When a task is left at the end of the turn, add the path of the task list and the line of each task that is left, in the form `Task <n> of <total>: <task>`, one in each line.
Say when a task that is left starts: when the tasks before it are merged, or, with a flow that ends with `report`, when the user starts the skill again.

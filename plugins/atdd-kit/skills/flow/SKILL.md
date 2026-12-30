---
name: flow
description: Takes one request through the flow of the project in one go, from the first questions about its open points to the last step that the project gave to the agent. Splits a request that does not fit in one task into tasks and takes them in order. Takes up a request that an earlier run left unfinished, without repeating the steps that are done. The steps are an issue, the skills before the atdd skill, the atdd skill, the skills after it, the commit, the pull request, the merge, and the release. Only the user starts this skill, with /atdd-kit:flow and a request.
disable-model-invocation: true
argument-hint: "[request]"
hooks:
  PostToolUse:
    - matcher: "Bash"
      hooks:
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/lines.sh" read'
  MessageDisplay:
    - hooks:
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/lines.sh" text'
  PreToolUse:
    - matcher: "Bash|Skill|Write|Edit"
      hooks:
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/lines.sh" tool'
---

# Take a request through the flow

Take one request through the steps of the flow of the project, up to the last step of the flow.
The request is: $ARGUMENTS

If no request is given above, use the request in the conversation.

The flow of a project is the list of steps that a request goes through.
The project decided it with the setup skill and keeps it in `.atdd-kit/config.yml`.
The user who chose the last step of the flow expects you to reach that step and to go no further.
A merge that the project left to a person is not what the user intended, and neither is a stop for approval before a merge that the project gave to you.

## Rules

1. Take the steps that `steps.sh` prints, in that order. Add no step, skip none, and take none after the last one. The only step that you do not take is one that an earlier run did, see [Work of an earlier run](#work-of-an-earlier-run). A request that does not fit in one task goes through the steps after `interview` once for each of its tasks, see [A split request](#a-split-request).
2. Take no step while the flow is not decided. A project that never decided how far you go gets no commit, no pull request, and no merge from you.
3. Do not stop before the last step to ask for approval. Stop early only in the cases of [When to stop early](#when-to-stop-early).
4. Read how to do a step from the rules of the project: `CLAUDE.md`, `AGENTS.md`, and `CONTRIBUTING.md`, where they exist. They give the name of a branch, the format of a commit message, and the way to open a pull request, to merge, and to release. Read how far to go from the flow alone.
5. Ask the user only about a point that only the user can decide. See [How to ask](#how-to-ask).
6. Do not change the flow yourself, and do not change the settings of Claude Code.

## Read the flow

Run this script from the root folder of the project.

```bash
bash "${CLAUDE_SKILL_DIR}/../atdd/scripts/steps.sh"
```

| Result | Do this |
|---|---|
| The script prints the steps and exits with the code 0 | The flow is decided. Go to [Check the flow](#check-the-flow). |
| The script exits with the code 1 | The flow is not decided. Do the work of no step and change no file. Call the skill `atdd-kit:setup` with the Skill tool and follow it. It decides the flow with the user and saves it. |

When the setup skill has saved the flow, in this turn or in a later one, run `steps.sh` again and go on with the same request.
Do not ask the user to give the request again.

## Check the flow

Check the whole flow before the first step, so that you do not start work that the flow cannot finish.

1. For each step `skill <name>`, look through the skills of the session for one of exactly that name. A skill of a plugin has the name `<plugin>:<skill>`. This needs no tool call.
2. When the session offers no skill of that name, stop at that step. Do the work of no step and change no file. Tell the user the name, and that `/atdd-kit:setup` changes the flow.
3. Otherwise write the line of `interview` to the user now, before any other tool call. [Take the steps](#take-the-steps) gives its form. The plugin refuses every call of Bash, Skill, Write, and Edit that comes after the flow is read and before that line, because a run that goes on without the line tends to write no line at all.
4. Read the rules of the project. This and the work of the other steps come after the line.

## Take the steps

Before each step, write one line to the user in exactly this form, as plain text without bold and without backticks.

```text
Step <n> of <total>: <step>. Next: <next step>.
```

For the last step of the flow, write this line.

```text
Step <n> of <total>: <step>. This is the last step.
```

For a step whose work an earlier run did, write this line in the place of those two, and do no work for the step.

```text
Step <n> of <total>: <step>. Done in an earlier run.
```

`<step>` and `<next step>` are the steps as the script printed them, without their numbers, such as `interview` or `skill atdd-kit-upstream:prd`.
Write the line of a step once, when you start it. Then do the work of the step, and go on to the next step in the same turn.
After the line of `interview`, the plugin refuses the calls that do the work of a later step, such as a commit, a push, a merge, or the call of a skill of the flow, until you have written the line of a later step.

| Step | The work |
|---|---|
| `interview` | Look for the work of an earlier run, decide whether the request fits in one task, settle its open points with the user, and write the task list of a request that does not fit. |
| `issue` | Create one issue for a request that names none. |
| `skill <name>` | Call that skill with the Skill tool. |
| `atdd` | Call the skill `atdd-kit:atdd` with the Skill tool. |
| `commit` | Commit the change. |
| `pr` | Open a pull request. |
| `merge` | Merge the pull request. |
| `release` | Release the change. |

### interview

Take this step in every run.

1. Look for the work of an earlier run on this request, see [Work of an earlier run](#work-of-an-earlier-run). When an earlier run wrote the task list of the request, the request is a split request and its tasks are the items of that list: skip the items 2 and 6.
2. Decide whether the request fits in one task. A request that asks for two or more changes that do not depend on each other does not fit. It is a split request, and its tasks are those changes. Do not stop for it.
3. Look for the open points of the request. An open point is a point that the request and the files of the project do not decide, that only the user can decide, and that changes what the user gets. Read the files that the request names, and what an earlier run wrote, before you decide that a point is open.
4. When there is no open point, ask nothing and go on. Do not ask the user to confirm the request or your plan.
5. Otherwise ask about each open point, one question at a time, before any step changes a file. See [How to ask](#how-to-ask). Do not guess an answer that only the user has.
6. For a split request, write the task list when every open point has an answer, and go on to the first task. See [A split request](#a-split-request).

A point that you can settle without changing what the user gets is not an open point: the name of a branch, the wording of a commit message, the place of a line in a file.
The skills of the later steps ask their own questions. Do not ask them here.

### The branch

After `interview` and before the first step that changes a file, switch to the branch that the rules of the project ask for.
When the rules do not say, create a branch from the default branch when the flow holds the step `pr`, and stay on the current branch otherwise.
For a split request, do this for each task.

### issue

| The request | Do this |
|---|---|
| Names an issue: `#` and a number, or a URL that ends with `/issues/<number>` | Create no issue. Read that issue when you can, and take it as part of the request. |
| Names no issue | Create one issue for the request, in the place and in the form that the rules of the project give for an issue: its template, the format of its title, its language. When the rules do not say where issues live, create it on the hosting service of the Git remote. |

Write the whole request and the answers of the interview into an issue that you create, so that a later run can take the request from the issue.
Give the number of the issue to the later steps, so that the branch, the commits, and the pull request can name it.
When the project has no place for an issue, stop at this step.

### skill <name>

Call the skill with the Skill tool. Give it the request, the answers of the interview, and the issue.
Follow the skill to its end, and then go on to the next step in the same turn.
The skill decides by its own rules whether it writes anything. A skill that answers that the request needs no document has done its work.

### atdd

Call the skill `atdd-kit:atdd` with the Skill tool. Give it the request, the answers of the interview, the issue, and the documents that the earlier steps wrote.
Call it for every request. It decides by its own rules whether the request needs ACs, and makes a change that is out of its scope without them.
Follow it to its end: the report, or the change itself for a request out of its scope.
Then write the line of the next step to the user, before any other tool call, and go on with that step in the same turn. The plugin refuses the call that does the work of that step, a `git commit` or the call of its skill, until the line is written, because a run that comes back from the atdd skill tends to leave the line out.
When its report says that the task is not complete, stop at the next step.
When an earlier run left the task under way, with a spec file or tests of the request that no commit holds, tell the skill so. It then goes on with the task and does not start over.

### commit

Commit what the steps changed, as the rules of the project say: the files that the skills of the flow wrote, the spec file, the tests, and the code.
Leave out a file that Git ignores.

### pr

Push the branch and open a pull request as the rules of the project say: from its template, with the title in the format of the project, and with the issue that it closes.
When the flow goes on to `merge`, wait for the checks of the pull request as the rules say. Fix a check that fails in a new commit, and wait again.

### merge

Merge as the rules of the project say, when the conditions that they give for a merge hold.
Do not ask the user for approval. The flow gave this step to you.

Claude Code can refuse the command that merges: a rule of its permissions denies it, or in auto mode it stops the merge of a pull request that no person approved.
When the call of the command returns such an error, do not run the command again in another form, and do not merge in another way, such as a push to the default branch.
Stop at this step. Tell the user in the report that Claude Code refused the merge, and that the user approves it under `/permissions`, in the tab of recently blocked actions.

### release

Release as the rules of the project describe it.
When the rules do not describe how to release, stop at this step. Create no tag and no release, and do not make up a procedure.

## A split request

A request that does not fit in one task goes through the flow as tasks, one at a time.
Each task gets its own run of the atdd skill, its own commit, and its own pull request, so that each change stays small enough to check.

### The task list

Write the task list in the step `interview`, when every open point has an answer.

- The file is `tasks.md` in the folder of the request. The folder is `docs/issues/<number>/` when the request names an issue of that number. Otherwise it is `docs/issues/<short-name>/`: choose a short name for the request from lowercase letters, digits, and hyphens, starting with a letter, such as `receipt-fixes`.
- Write one line for each task, in exactly this form: `- [ ] <task>`. `<task>` says in one phrase what the task changes. Write nothing else on the line, and no number before the phrase.
- Write the lines in the order in which you will take the tasks. Put a task first when a later task builds on it.
- Below the items, after one empty line, write the heading `## Request` and under it the request as the user gave it, word for word. When the user answered questions in this step, add the heading `## Answers` and under it each question with its answer. A later run has no conversation to read. It takes the details of the tasks that are left from these lines.
- Do not commit the file in this step. The commit of the first task holds it.

Then go on to the first task in the same turn.
Do not stop to show the list, and do not ask the user to approve it.

### Take the tasks

Take the tasks in the order of the list.
Take one task through every step of the flow after `interview`, other than `release`, before you start the next task.

When you start a task, write one line to the user in exactly this form, as plain text without bold and without backticks, before the line of its first step.

```text
Task <n> of <total>: <task>
```

`<n>` is the place of the task in the list, `<total>` is the number of tasks, and `<task>` is the text of its item, character for character as the list holds it.
Then write the line of each step as for any request. The numbers of the steps are the same for every task: the second task starts again at step 2.

In the steps of a task, the task takes the place of the request.

| Step | For a task |
|---|---|
| The branch | Create the branch of the task from the default branch as it is after the earlier tasks. |
| `issue` | Create one issue for the task, also when the request names an issue. Name the issue of the request in it. |
| `skill <name>`, `atdd` | Give the skill the task, the request that the task is part of, and the answers of the interview. |
| `commit` | In the task list, change the line of the task to `- [x] <task>`, and commit the list with the change of the task. Leave the lines of the later tasks as they are. |
| `pr` | Open one pull request for the task. It closes the issue of the task. |
| `merge` | Merge the pull request of the task. |

The issue that the request names stays open while a task is left.
Do not close it with a task other than the last one, and do not let the pull request of such a task close it.
With the last task, close it in the way that the rules of the project give, when they give one.

### After the last step of a task

| The last step of the flow | After that step of a task |
|---|---|
| `merge` or `release` | Go on to the next task in the same turn. Write the line of the merge of a task that is not the last one in this form: `Step <n> of <total>: merge. Next: task <m>.`, where `<m>` is the place of the next task in the list. After the merge of the last task, take the step `release` one time, for the whole request. |
| `commit` or `pr` | End the turn with the report after that step of the first task. Do the work of no step for a later task, and change no file for it. |

A later task starts from code that holds the earlier tasks.
With a flow that ends before the merge, that code does not exist yet, so the later tasks wait for a person to merge the earlier one.

## Work of an earlier run

A run can end before the last step of the flow: a task of a split request is left, the run stopped at a step, or the session ended.
The user then starts the skill again on the same request.
Take the request up where the earlier run left it.
A second issue, a second commit, or a second pull request for the same change is not what the user intended.

Look for the work of an earlier run at the start of the step `interview`, before you decide anything else.
Only read while you look: change no file and no branch.

1. When the project has a remote, run `git fetch`, so that you see what was merged since the earlier run.
2. Look for the task list of the request, see the first table below.
3. Look for the branch of the request, or of the first task that is not merged. It is the current branch when that is not the base branch and holds the change. Otherwise it is a branch, in the project or in the remote, with the name that the rules of the project give for this work, or with a commit of the change.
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

Then take the steps of the flow in their order.

- For a step that an earlier run did, write the line `Step <n> of <total>: <step>. Done in an earlier run.` and do no work: call no skill, and create no issue, no commit, and no pull request. Write these lines as soon as you know how far the earlier run came, before the call that starts the first step that is left.
- Take the first step that no earlier run did, and the steps after it, as for any request.
- When an earlier run did no step but left files, take the steps from the first one. Create no second issue for a request that has one, and switch to the branch of the earlier run instead of creating another.
- A release exists once for a request. When the flow holds `release` and the release of the change exists, write the earlier-run line for `release` too.

### The task list of an earlier run

When the task list of the request exists, the request is a split request, and the list decides what is left.

- Do not decide the tasks again. Write no other task list, add no item, remove none, and change the text of none. The mark of an item changes only in the commit of its task.
- Read the request and the answers below the items. They hold the details of every task. Make the change that the item of a task names, with the details that those lines give for it, and no other change of the request.
- A task is merged when the base branch holds the task list with the item of that task checked. Do the work of no step for a task that is merged, and write no line for it.
- Start with the first task that is not merged. Write its task line, find how far an earlier run took it, and take its steps as the list above says.
- Do the work of no step for a later task while a task is not merged. With a flow that ends with `commit` or `pr`, a person merges a task. When the first task that is not merged is through the last step of the flow, change nothing and end the turn with the report.
- When every task is merged, the request is through its tasks. Take the step `release` when the flow holds it and no release of the request exists.

## When to stop early

To stop at a step is to end the turn with the report, without the work of that step and of the steps after it.

| Case | Stop at | Before you stop |
|---|---|---|
| The session offers no skill of a name in the flow | That step `skill <name>` | Do the work of no step and change no file. |
| The rules of the project leave a step of the flow to a person, or tell an agent not to take it | That step | Do the work of the steps before it. Name the rule in the report, and say that `/atdd-kit:setup` changes the flow. |
| The report of the atdd skill says that the task is not complete | The step after `atdd` | |
| Claude Code refuses the command that merges | `merge` | Do the work of the steps before it. |
| The rules of the project do not describe how to release | `release` | Do the work of the steps before it. |
| A command of a step fails for a cause outside the project, such as a remote that refuses a push | That step | Do not do the work of the step in another way. Say what failed. |
| A check of the project keeps failing after you tried to repair it | That step | Say what failed. |

When you stop at a step of a task of a split request, start no later task.

## How to ask

A question inside a long reply is easy to miss.
Before you ask, look through the tools of the session for one that asks the user.

| The session | How to ask |
|---|---|
| Offers a tool for asking the user a question, such as `AskUserQuestion` in Claude Code | Ask with that tool, one question in one call. Write no question in the text of your reply. The user may see only the question while it is open, so name in the call what the question is about. Go on with the answer in the same turn. |
| Offers no such tool | Ask one question in the last sentence of your reply and end the turn. Write no other question mark in the reply, change no file before the answer, and write no report. Go on with the flow when the user has answered. |

## Report

End the turn with a report, unless you end it with a question.
Write the first line exactly in one of these three forms, as plain text.

```text
Flow: complete
Flow: task <n> of <total> complete
Flow: stopped at <step>
```

| The end of the turn | The first line |
|---|---|
| You stopped at a step | `Flow: stopped at <step>`, with that step without its number, such as `Flow: stopped at merge` or `Flow: stopped at skill review-plan` |
| You did not stop at a step, and a task of a split request is left | `Flow: task <n> of <total> complete`, where `<n>` is the number of the tasks that went through their steps and `<total>` is the number of tasks, such as `Flow: task 1 of 3 complete` |
| The work of the last step of the flow is done, for every task of a split request | `Flow: complete` |

Below that line, write one line for each step of the flow: its number, the step, and what it produced, such as the number of the issue, the answer of a skill, the commit, the address of the pull request, `done in an earlier run`, or `not done`.
For a split request, write those lines for each task that you took, under the line of the task.
When you stopped, add the reason and what the user does to go on.

A task of a split request is left when it has not gone through every step of the flow after `interview`, other than `release`.
When a task is left at the end of the turn, add the path of the task list and the line of each task that is left, in the form `Task <n> of <total>: <task>`, one in each line.
Say that a task that is left starts when the tasks before it are merged.

When the first line is `Flow: stopped at <step>` or `Flow: task <n> of <total> complete`, end the report with one line in exactly this form, as plain text without bold and without backticks.

```text
To go on: /atdd-kit:flow <words>
```

| The request | `<words>` |
|---|---|
| Names an issue, or you created an issue for the request and not for one of its tasks | `#<number>`, the number of that issue |
| Is a split request without such an issue | The path of the task list |
| Any other request | The request as the user gave it |

The user types that line to start the skill again, when what ended the run is out of the way.

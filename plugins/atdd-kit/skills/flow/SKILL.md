---
name: flow
description: Takes one request through the flow of the project in one go, from the first questions about its open points to the last step that the project gave to the agent. The steps are an issue, the skills before the atdd skill, the atdd skill, the skills after it, the commit, the pull request, the merge, and the release. Only the user starts this skill, with /atdd-kit:flow and a request.
disable-model-invocation: true
argument-hint: "[request]"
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

1. Take the steps that `flow.sh show` prints, in that order. Add no step, skip none, and take none after the last one.
2. Take no step while the flow is not decided. A project that never decided how far you go gets no commit, no pull request, and no merge from you.
3. Do not stop before the last step to ask for approval. Stop early only in the cases of [When to stop early](#when-to-stop-early).
4. Read how to do a step from the rules of the project: `CLAUDE.md`, `AGENTS.md`, and `CONTRIBUTING.md`, where they exist. They give the name of a branch, the format of a commit message, and the way to open a pull request, to merge, and to release. Read how far to go from the flow alone.
5. Ask the user only about a point that only the user can decide. See [How to ask](#how-to-ask).
6. Do not change the flow yourself, and do not change the settings of Claude Code.

## Read the flow

Run the script of the setup skill from the root folder of the project.

```bash
bash "${CLAUDE_SKILL_DIR}/../setup/scripts/flow.sh" show
```

| Result | Do this |
|---|---|
| The script prints the steps and exits with the code 0 | The flow is decided. Go to [Check the flow](#check-the-flow). |
| The script exits with the code 1 | The flow is not decided. Do the work of no step and change no file. Call the skill `atdd-kit:setup` with the Skill tool and follow it. It decides the flow with the user and saves it. |

When the setup skill has saved the flow, in this turn or in a later one, run `flow.sh show` again and go on with the same request.
Do not ask the user to give the request again.

## Check the flow

Check the whole flow before the first step, so that you do not start work that the flow cannot finish.

1. For each step `skill <name>`, look through the skills of the session for one of exactly that name. A skill of a plugin has the name `<plugin>:<skill>`.
2. When the session offers no skill of that name, stop at that step. Do the work of no step and change no file. Tell the user the name, and that `/atdd-kit:setup` changes the flow.
3. Read the rules of the project.

## Take the steps

Before each step, write one line to the user in exactly this form, as plain text without bold and without backticks.

```text
Step <n> of <total>: <step>. Next: <next step>.
```

For the last step of the flow, write this line.

```text
Step <n> of <total>: <step>. This is the last step.
```

`<step>` and `<next step>` are the steps as the script printed them, without their numbers, such as `interview` or `skill atdd-kit-upstream:prd`.
Write the line of a step once, when you start it. Then do the work of the step, and go on to the next step in the same turn.

| Step | The work |
|---|---|
| `interview` | Check that the request fits in one task, and settle its open points with the user. |
| `issue` | Create one issue for a request that names none. |
| `skill <name>` | Call that skill with the Skill tool. |
| `atdd` | Call the skill `atdd-kit:atdd` with the Skill tool. |
| `commit` | Commit the change. |
| `pr` | Open a pull request. |
| `merge` | Merge the pull request. |
| `release` | Release the change. |

### interview

1. Decide whether the request fits in one task. A request that asks for two or more changes that do not depend on each other does not fit. Stop at this step, change no file, and show the user the tasks that the request splits into, one line for each. The user starts the flow again with one of them.
2. Look for the open points of the request. An open point is a point that the request and the files of the project do not decide, that only the user can decide, and that changes what the user gets. Read the files that the request names before you decide that a point is open.
3. When there is no open point, ask nothing and go on. Do not ask the user to confirm the request or your plan.
4. Otherwise ask about each open point, one question at a time, before any step changes a file. See [How to ask](#how-to-ask). Do not guess an answer that only the user has.

A point that you can settle without changing what the user gets is not an open point: the name of a branch, the wording of a commit message, the place of a line in a file.
The skills of the later steps ask their own questions. Do not ask them here.

### The branch

After `interview` and before the first step that changes a file, switch to the branch that the rules of the project ask for.
When the rules do not say, create a branch from the default branch when the flow holds the step `pr`, and stay on the current branch otherwise.

### issue

| The request | Do this |
|---|---|
| Names an issue: `#` and a number, or a URL that ends with `/issues/<number>` | Create no issue. Read that issue when you can, and take it as part of the request. |
| Names no issue | Create one issue for the request, in the place and in the form that the rules of the project give for an issue: its template, the format of its title, its language. When the rules do not say where issues live, create it on the hosting service of the Git remote. |

Give the number of the issue to the later steps, so that the branch, the commits, and the pull request can name it.
When the project has no place for an issue, stop at this step.

### skill <name>

Call the skill with the Skill tool. Give it the request, the answers of the interview, and the issue.
Follow the skill to its end, and then go on to the next step in the same turn.
The skill decides by its own rules whether it writes anything. A skill that answers that the request needs no document has done its work.

### atdd

Call the skill `atdd-kit:atdd` with the Skill tool. Give it the request, the answers of the interview, the issue, and the documents that the earlier steps wrote.
Call it for every request. It decides by its own rules whether the request needs ACs, and makes a change that is out of its scope without them.
Follow it to its end: the report, or the change itself for a request out of its scope. Then go on to the next step in the same turn.
When its report says that the task is not complete, stop at the next step.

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

## When to stop early

To stop at a step is to end the turn with the report, without the work of that step and of the steps after it.

| Case | Stop at | Before you stop |
|---|---|---|
| The request does not fit in one task | `interview` | Change no file. |
| The session offers no skill of a name in the flow | That step `skill <name>` | Do the work of no step and change no file. |
| The rules of the project leave a step of the flow to a person, or tell an agent not to take it | That step | Do the work of the steps before it. Name the rule in the report, and say that `/atdd-kit:setup` changes the flow. |
| The report of the atdd skill says that the task is not complete | The step after `atdd` | |
| Claude Code refuses the command that merges | `merge` | Do the work of the steps before it. |
| The rules of the project do not describe how to release | `release` | Do the work of the steps before it. |
| A step fails and you cannot repair it, such as a check that keeps failing | That step | Say what failed. |

## How to ask

A question inside a long reply is easy to miss.
Before you ask, look through the tools of the session for one that asks the user.

| The session | How to ask |
|---|---|
| Offers a tool for asking the user a question, such as `AskUserQuestion` in Claude Code | Ask with that tool, one question in one call. Write no question in the text of your reply. The user may see only the question while it is open, so name in the call what the question is about. Go on with the answer in the same turn. |
| Offers no such tool | Ask one question in the last sentence of your reply and end the turn. Write no other question mark in the reply, change no file before the answer, and write no report. Go on with the flow when the user has answered. |

## Report

End the turn with a report, unless you end it with a question.
Write the first line exactly in one of these two forms, as plain text.

```text
Flow: complete
Flow: stopped at <step>
```

Write `Flow: complete` only when the work of the last step of the flow is done.
Otherwise write `Flow: stopped at <step>` with the step at which you stopped, without its number, such as `Flow: stopped at merge` or `Flow: stopped at skill review-plan`.

Below that line, write one line for each step of the flow: its number, the step, and what it produced, such as the number of the issue, the answer of a skill, the commit, the address of the pull request, or `not done`.
When you stopped, add the reason and what the user does to go on.

# Take the steps of the flow

Read this file when `steps.sh` printed the steps of the flow.

The user who chose the last step of the flow expects you to reach that step and to go no further.
A merge that the project left to a person is not what the user intended, and neither is a stop for approval before a merge that the project gave to you.
The one approval that you wait for comes in the step `atdd`, before the first test: the approval of the ACs and the BCs.

## Rules

1. Take the steps that `steps.sh` printed, in that order. Add no step, skip none, and take none after the last one. The only step that you do not take is one that an earlier run did.
2. Do not stop before the last step to ask for approval, except for the approval of the ACs and the BCs in the step `atdd`. Stop early only in the cases of [When to stop early](#when-to-stop-early).
3. Read how to do a step from the rules of the project: `CLAUDE.md`, `AGENTS.md`, and `CONTRIBUTING.md`, where they exist. They give the name of a branch, the format of a commit message, and the way to open a pull request, to merge, and to release. Read how far to go from the flow alone.
4. Do not change the flow yourself, and do not change the settings of Claude Code.

## Check the flow

Check the whole flow before the first step, so that you do not start work that the flow cannot finish.

1. For each step `skill <name>`, look through the skills of the session for one of exactly that name. A skill of a plugin has the name `<plugin>:<skill>`. This needs no tool call.
2. When the session offers no skill of that name, stop at that step. Do the work of no step and change no file. Tell the user the name, and that `/atdd-kit:atdd change the flow` changes the flow.
3. Otherwise write the line of `interview` to the user now, before any other tool call. The hooks of the skill refuse every call of Bash, Skill, Write, and Edit that comes after the flow is read and before that line, because a run that goes on without the line tends to write no line at all.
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
After the line of `interview`, the hooks refuse the calls that do the work of a later step until you have written the line of a later step. Such calls are a new branch, a commit, a push, a merge, the call of a skill of the flow, and `record.sh`.
The hooks do not see every start of a step. A task that changes only documents runs no `record.sh`, and without a new branch nothing stops you there: write the line of its step `atdd` yourself, before you create its branch or change its first file.

### interview

Take this step in every run.

1. Look for the work of an earlier run on this request, only by reading. Look for a file `tasks.md` under `docs/issues/`, for a branch, a commit, or a pull request of the request, and for uncommitted files of it. When you find any of these, read `resume.md` in the folder of this file and follow it.
2. Decide whether the request fits in one task. A request that asks for two or more changes that do not depend on each other does not fit. When it does not fit, read `split.md` in the folder of this file and follow it. Do not stop for it.
3. Look for the open points of the request. An open point is a point that the request and the files of the project do not decide, that only the user can decide, and that changes what the user gets. Read the files that the request names, and what an earlier run wrote, before you decide that a point is open.
4. When there is no open point, ask nothing and go on. Do not ask the user to confirm the request or your plan.
5. Otherwise ask about each open point, one question at a time, before any step changes a file. Do not guess an answer that only the user has.

A point that you can settle without changing what the user gets is not an open point: the name of a branch, the wording of a commit message, the place of a line in a file.
The skills of the later steps ask their own questions. Do not ask them here.

### The branch

The branch belongs to the first step after `interview` that changes a file. Write the line of that step first, and then switch to the branch that the rules of the project ask for.
When the rules do not say, create a branch from the default branch when the flow holds the step `pr`, and stay on the current branch otherwise.

### issue

| The request | Do this |
|---|---|
| Names an issue: `#` and a number, or a URL that ends with `/issues/<number>` | Create no issue. Read that issue when you can, and take it as part of the request. |
| Names no issue | Create one issue for the request, in the place and in the form that the rules of the project give for an issue: its template, the format of its title, its language. When the rules do not say where issues live, create it on the hosting service of the Git remote. |

Write the whole request and the answers of the interview into an issue that you create, so that a later run can take the request from the issue.
Give the number of the issue to the later steps, so that the branch, the commits, and the pull request can name it.
When the project has no place for an issue, stop at this step.

### skill <name>

When `agent_skills` gives this skill a value other than `none`, a subagent calls it: follow the section "skill <name>" of `subagents.md` in the folder of this file.
Otherwise call the skill with the Skill tool. Give it the request, the answers of the interview, and the issue.
Follow the skill to its end, and then go on to the next step in the same turn.
The skill decides by its own rules whether it writes anything. A skill that answers that the request needs no document has done its work.

### atdd

Follow `SKILL.md` from the section "Classify the task" to its end, with the request, the answers of the interview, the issue, and the documents that the earlier steps wrote.
Unless the settings say `spec_approval: none`, a request that changes the behavior of code ends the turn here one time or more: the section "Wait for the approval" of `SKILL.md` says how. Write no report then, and no first line of a report, because the flow is under way. In the turn that starts with the answer, go on with this step and do not write its line again.
The step is done when the change is in the files and, for a request that changes the behavior of code, `check.sh` printed `Result: complete`.
Then write the line of the next step to the user, before any other tool call, and go on with that step in the same turn. The hooks refuse the call that does the work of that step until the line is written, because a run that comes out of this long step tends to leave the line out.
When `check.sh` cannot print `Result: complete`, stop at the step `atdd`.
There is one exception. When the only tests that still fail are tests that failed before the task, `before.md` in the folder of this file says how to record them and how to ask the user. After the answer to go on, write the line of the next step and go on with the steps that stand before the first step `merge` or `release`.
When an earlier run left the task under way, with a spec file or tests of the request that no commit holds, go on with that task and do not start over. Do not run `record.sh reset` then.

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

To stop at a step is to end the turn with the report, without the work of the steps after it.

| Case | Stop at | Before you stop |
|---|---|---|
| The session offers no skill of a name in the flow | That step `skill <name>` | Do the work of no step and change no file. |
| The rules of the project leave a step of the flow to a person, or tell an agent not to take it | That step | Do the work of the steps before it. Name the rule in the report, and say that `/atdd-kit:atdd change the flow` changes the flow. |
| `check.sh` cannot print `Result: complete`, or the request needs a spike first | `atdd` | Commit nothing. The one exception is the answer of the user to go on while tests that failed before the task still fail, see `before.md`. |
| The user chose to go on while a test that failed before the task still fails, and the next step is `merge` or `release` | That step | Do the work of the steps before it. Do not merge and do not release, also when the checks of the pull request pass. |
| Claude Code refuses the command that merges | `merge` | Do the work of the steps before it. |
| The rules of the project do not describe how to release | `release` | Do the work of the steps before it. |
| A command of a step fails for a cause outside the project, such as a remote that refuses a push | That step | Do not do the work of the step in another way. Say what failed. |
| A check of the project keeps failing after you tried to repair it | That step | Say what failed. |

When you stop at a step of a task of a split request, start no later task.

## Report

End the turn with a report, unless you end it with a question, such as the one for the approval of the ACs and the BCs.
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

Below that line, write these parts in this order.

1. One line for each step of the flow: its number, the step, and what it produced, such as the number of the issue, the answer of a skill, the commit, the address of the pull request, `done in an earlier run`, or `not done`. For a split request, write those lines for each task that you took, under the line of the task.
2. The result of the step `atdd`, when this run took it for a request that changes the behavior of code. Read `report.md` in the folder of this file for its form. It names the ID of each AC that the task added or changed.
3. When the settings give a scene to a subagent and no subagent did its work, one line for each such scene, in the form `No subagent did the work of <scene>: <reason>.` The scenes are `research`, `implementation`, and `skill <name>`. Leave out a scene whose work this run did not need.
4. When you stopped, the reason and what the user does to go on.
5. For a split request with a task left, the lines that `split.md` gives.

When the first line is `Flow: stopped at <step>` or `Flow: task <n> of <total> complete`, end the report with one line in exactly this form, as plain text without bold and without backticks.

```text
To go on: /atdd-kit:atdd <words>
```

| The request | `<words>` |
|---|---|
| Names an issue, or you created an issue for the request and not for one of its tasks | `#<number>`, the number of that issue |
| Is a split request without such an issue | The path of the task list |
| Any other request | The request as the user gave it |

The user types that line to start the skill again, when what ended the run is out of the way.

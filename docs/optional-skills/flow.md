# Flow

This file belongs to the [optional skills](README.md).
It defines the flow of a project, the settings that hold the flow, and how the atdd skill decides the flow with the user and takes a request through its steps.
The atdd skill splits a request that does not fit in one task into tasks and takes them in order.
It takes a request up where an earlier run left it.

Until 2026-12-31 two other skills did this work: the setup skill decided the flow, and the flow skill took a request through it.
The atdd skill replaced both. The decision is in an architecture decision record (ADR), [ADR 0002](../adr/0002-one-skill-for-the-flow.md).
The results of runs that name one of the two skills are from before that change.

- [What the flow is](#what-the-flow-is)
- [Flow settings](#flow-settings)
- [Work that goes to a subagent](#work-that-goes-to-a-subagent)
- [Deciding the flow](#deciding-the-flow)
- [Taking a request through the flow](#taking-a-request-through-the-flow)
- [Taking a request that does not fit in one task](#taking-a-request-that-does-not-fit-in-one-task)
- [Taking up a request that an earlier run left](#taking-up-a-request-that-an-earlier-run-left)
- [Asking the user](#asking-the-user)
- [Merge and release in Claude Code](#merge-and-release-in-claude-code)

## What the flow is

The flow of a project is the list of steps that a request goes through, from the first conversation about it to the last step that the agent takes without the user.

| Step | When it is in the flow |
|---|---|
| `interview` | Always. |
| `issue` | When the project creates an issue for a request that names none. |
| `skill <name>` | Once for each skill that the project calls before the step `atdd`. |
| `atdd` | Always. The skill writes the tests and implements the request. |
| `skill <name>` | Once for each skill that the project calls after the step `atdd`. |
| `commit` | When the agent goes on to the commit, the pull request, the merge, or the release. |
| `pr` | When the agent goes on to the pull request, the merge, or the release. |
| `merge` | When the agent goes on to the merge or the release. |
| `release` | When the agent goes on to the release. |

- Keep the steps in this order. A project chooses the skills, whether an issue is created, and the last step. It does not reorder the steps.
- Use the flow for every request that the atdd skill takes, whether the user or the agent started the skill. A project that wants no more than the change and its report ends its flow with the report.

Why: Projects differ in the documents they write and in how far an agent may go, so one fixed list of skills does not fit every project.
A fixed order with a few settings leaves few values to check, and a script can check them all.
A free list of steps would allow a merge before the implementation, and each such list would have to be detected.
The decision and the options that lost are in [ADR 0001](../adr/0001-flow-in-project-settings.md).
One skill for all requests leaves the user one command to know, and the setting says how far it goes.

Source: Original.

## Flow settings

The flow is four keys in `.atdd-kit/config.yml`, the file that also holds the [other settings of the atdd skill](../methodology/reference.md#project-settings).

| Key | Values | Meaning |
|---|---|---|
| `flow_before` | `none`, or names of skills with commas between them | The skills to call before the step `atdd`, in this order. |
| `flow_after` | `none`, or names of skills with commas between them | The skills to call after the step `atdd`, in this order. |
| `flow_issue` | `create` or `none` | Whether to create an issue for a request that names none. |
| `flow_until` | `report`, `commit`, `pr`, `merge`, or `release` | The last step that the agent takes without the user. With `report`, the agent changes the files, commits nothing, and ends with the report. |

A name of a skill is `<skill>`, or `<plugin>:<skill>` for a skill of a plugin.

- Give no key a default. The flow is decided only when all four keys hold a valid value.
- Do the work of no step while the flow is not decided, and decide the flow first.
- Read and write the four keys only with `flow.sh`, a script of the atdd skill. `flow.sh show` prints the steps of a decided flow. For a flow that is not decided, it prints no step and exits with the code 1.
- Read how far the agent goes from `flow_until` alone. Read how to do a step, such as the format of a commit message or the way to merge, from the rules of the project.
- When a rule of the project forbids a step that the settings include, stop before that step and tell the user.

Why: The PRD (product requirements document) of the flow names two outcomes that must not happen.
The agent does what the user did not intend, such as a merge that the project left to a person.
Or the agent goes on while the project has not decided what it does.
A default would let a skill go on in a project that never decided, so a missing key stops the skill.
A script that prints no step for such a project makes that stop independent of how a model reads the file.
One key for the last step keeps the answer in one place, where two readings of the same sentence in the rules of a project could differ.

Source: Original.
[GSD Core][gsd] takes the opposite default for the toggles of its workflow: "All workflow toggles follow the absent = enabled pattern. If a key is missing from config, it defaults to `true`."

## Work that goes to a subagent

A subagent is an agent that the main conversation starts for one piece of work. It does not see the conversation, and it returns only its result.
Four more keys in `.atdd-kit/config.yml` say which work of the atdd skill goes to a subagent, and on which model.

| Key | The work | Default |
|---|---|---|
| `agent_research` | Reading the code and the documents that the acceptance criteria (ACs) depend on, before the ACs are written | `none` |
| `agent_ac_reading` | Reading the ACs once without the conversation, see [Have one reader check what the sentences mean](../methodology/rules.md#have-one-reader-check-what-the-sentences-mean) | `haiku` |
| `agent_implementation` | Writing the code, from the failing tests of all ACs until these tests pass | `none` |
| `agent_skills` | Running a skill that `flow_before` or `flow_after` names, of any plugin | `none` |

| Value | Meaning |
|---|---|
| `none` | No subagent. The main conversation does the work. For `agent_ac_reading`, nobody does it. |
| `session` | A subagent on the model of the session. |
| `haiku`, `sonnet`, `opus`, or `fable` | A subagent on that model. |

The value of `agent_skills` is `none`, or one entry with a skill and a value for each skill that goes to a subagent, such as `atdd-kit-upstream:prd sonnet, my-review opus`. The main conversation runs a skill without an entry.

- Give each key a default, and let the defaults together be what the skill did before the keys existed. A project whose flow is decided gets no question about these keys.
- When the skill proposes a flow, show the four values with it, and ask one question about both.
- Start a subagent only for work that the settings give to one, on the model that the settings name. A hook refuses each other start in the name of the skill.
- Keep these parts in the main conversation, whatever the settings say: the records that a test failed before the implementation, the completion check, each question to the user, each change of an AC or a test after such a record, the commit, and the steps after it.
- When a subagent needs an answer that only the user can give, it returns the question. The main conversation asks the user, and gives the answer to a subagent that goes on with the work.
- When a subagent returns an implementation whose tests fail, the main conversation goes on with it.
- When a subagent returns an implementation whose tests pass, a question or a remark of it does not stop the task. The acceptance criteria decide what gets built. The report names the remark.
- When a session cannot start a subagent, the main conversation does the work, and the report says so.
- When a value is not valid, ask the user for the value before any work.
- Write the meaning, the values, and an example of each key as a comment into the settings file when the skill saves these keys.

Why: Projects differ in what they put first: the cost, the speed, or the room in the main conversation.
A subagent keeps what it reads out of the main conversation, and it can run on a model that costs less. It also has to read again what the main conversation already knows. Which of the two weighs more depends on the project, so the project decides.
A missing key of the flow stops the skill, because a wrong guess there can end in a merge that nobody wanted. A wrong guess about a subagent changes the cost and the speed, so a default is enough here.
The completion check and the records are what makes a result trustworthy, so they do not depend on the word of a subagent.
A user who gave the agent every step up to the merge expects no stop for a question that the acceptance criteria already answer.
A person who opens the settings file sees what else it can hold, without looking for this document.

Source: Original. The decision is in [ADR 0003](../adr/0003-subagent-settings-with-defaults.md).
The documentation of Claude Code names both reasons for a subagent: "Preserve context by keeping exploration and implementation out of your main conversation", and "Control costs by routing tasks to faster, lower-cost models like Haiku" ([Create custom subagents][ccsub]).
It also says that the call of the tool can name a model, and that this model comes before every other setting of the model. The hook therefore checks the model in the call.
A subagent cannot ask the user: the same page lists `AskUserQuestion` among the tools that a subagent does not get.
Whether another value than the default saves time or cost has not been measured.

## Deciding the flow

The atdd skill decides the flow with the user and changes it later.

| Situation | What the atdd skill does |
|---|---|
| The flow is not decided | Proposes one flow, shows its steps and which work goes to a subagent, and asks one question: start with this, or what to change in it. Saves the keys after the answer, and goes on with the request that the user gave. |
| The flow is decided, and the user names a change | Saves the keys that change and shows the steps after the change. Asks nothing. |
| The flow is decided, and the user asks to change it without naming a change | Shows the steps and asks what to change. |
| The flow is decided, and the user asks to see it | Shows the steps. Asks nothing and changes nothing. |
| The flow is decided, and the user gives a request for work | Takes the request through the flow. Says and asks nothing about the flow itself. |

- Read the settings with one command at the start of a run, and at no other time. Keep the text on how to decide a flow in a file of its own, and read that file only in the first four situations of the table.
- Build the proposal from what the session and the project already say, and ask only for the decision.

  | Key | The value to propose |
  |---|---|
  | `flow_before` | The skills of the session that write a document before the implementation. `none` when the session offers none. |
  | `flow_after` | The skills that the rules of the project tell the agent to run after the implementation. Otherwise `none`. |
  | `flow_issue` | `create` when the rules of the project say that work starts from an issue. Otherwise `none`. |
  | `flow_until` | The last step that the rules of the project let an agent take. A step before the one that the rules leave to a person. `pr` when the rules do not say, or `commit` in a project without a Git remote. |

- Write no key before the user has answered.
- Apply a change that the answer names, and save. Do not ask the user to confirm what was saved.
- Write the name of a skill into a key only when the session offers a skill of exactly that name. For another name, save nothing and tell the user.
- Do not change the settings of Claude Code.
- In a reply, show the steps in a code block, exactly as `flow.sh` printed them.

Why: Most of the four values follow from the skills that the session offers and from the rules of the project, so a question for each key would ask what is already known.
One question about a whole proposal lets the user see the flow before anything is saved.
A flow is decided once and used for every request after that, so the text on how to decide it would be read in vain in almost every run.
The script took 27 milliseconds (the median of 20 calls on 2026-12-31).
A name that the session does not offer would stop the flow at that step, on a later day and in the middle of a request.
The name of a step is a word that the user types and compares, and in a list the agent added backticks to some names. A code block leaves no room for that.

Source: Original, with two tools as the model for a proposal that the user confirms once.
The setup of [BMAD][bmad] tells the agent: "Ask once whether they want to change any values, and make clear they can ask for suggestions on any item."
The setup skill of [mattpocock/skills][pocock] "starts each section with the recommended answer, and skips any question its exploration already answered."
The same page quotes a complaint about such a skill: "the LLM is configuring its own skills."
This project answers that complaint with the script, which refuses a value that is not valid, and with the rule that nothing is written before the user answers.

## Taking a request through the flow

The atdd skill takes one request through the steps of the flow.
The user starts it with `/atdd-kit:atdd` and the request, or the agent starts it for a request that changes what code does.

- Take the request to the last step of the flow in both cases.
- While the flow is not decided, do the work of no step. Decide the flow with the user, and go on with the same request when the flow is saved.
- Before each step, write one line that names the step and the step after it, such as `Step 2 of 5: atdd. Next: commit.`
- Hold the line of the first step with hooks of the skill. After the skill has read the flow, refuse each call of the tools Bash, Skill, Write, and Edit until a text of the reply shows that line. Let a call run after two rounds of refusals, and when the hook itself fails.
- After the line of the first step, hold the line of the next step in the same way. Until a text of the reply shows the line of a later step, refuse a call that does the work of a later step: a `git switch` or `git checkout` that creates a branch, `git commit`, `git merge`, `git push`, a `gh` command that creates an issue, a pull request, or a release or that merges, a call of a skill that the flow names, and a call of `record.sh`, the script with which the step `atdd` starts its records. Refuse no other call. The line that says that an earlier run did a step counts as the line of a later step.
- Hold the line of the step after `atdd` in the same way. From the line of `atdd` on, refuse a call that does the work of the next step, which is a `git commit` or the call of its skill, until a text of the reply shows the line of another step. Refuse no other call.
- Go on to the last step of the flow. Do not stop to ask for approval before a step of the flow.
- Wait for one approval inside the step `atdd`: the one of the ACs and the BCs (behavior contracts), before the first test. A project turns it off with `spec_approval: none`. The answer of the user starts the next run, which goes on from there to the last step.
- Take no step after the last step of the flow.
- In the step `interview`, ask only about a point that the request and the files of the project do not decide, that only the user can decide, and that changes what the user gets. Ask nothing when there is no such point.
- Take the step `atdd` for every request. A request that does not change the behavior of code gets its change and no acceptance criteria (ACs).
- Stop before the last step only in the cases of the table below.
- End with a report that holds the line `Flow: complete` or the line `Flow: stopped at <step>`. For a request that was split, a third line is possible, see [Taking a request that does not fit in one task](#taking-a-request-that-does-not-fit-in-one-task).
- When the run did not reach the last step, end the report with the line that the user types to go on, see [Taking up a request that an earlier run left](#taking-up-a-request-that-an-earlier-run-left).

| Case | Where the run stops |
|---|---|
| The flow names a skill that the session does not offer | At that step, before the work of any step. |
| The rules of the project forbid a step of the flow | At that step, after the steps before it. |
| The completion check of the step `atdd` cannot become complete | At `atdd`, with nothing committed. |
| Claude Code refuses the command that merges | At `merge`. It does not merge in another way, and tells the user how to approve the merge. |
| The rules of the project do not describe how to release | At `release`, after the steps before it. It makes up no procedure. |
| A step fails and the agent cannot repair it, such as a push that the remote refuses or a check that keeps failing | At that step. It does not do the work of the step in another way. |

Why: The PRD rules out two outcomes: the agent does what the user did not intend, and the agent stops before a merge that the project gave to it.
A fixed list of the reasons to stop serves both. The agent does not stop for a reason outside the list, and each reason in the list names a step that it must not take.
The line before each step is the goal of the PRD that the skill says which step it is in and which step comes next.
A run that went past the first step without the line wrote no line of a step later either, so the user saw nothing before the report. A refused call stops the agent at that point, and the reason of the refusal holds the line to write.
The text of the skill also says that the hooks refuse the calls. In the runs of the table for the line of the first step below, that sentence was enough by itself, and the hook refused a call only where the sentence was taken out. The hook is there for a run that does not follow the sentence.
The hooks also hold the line of the step after `atdd`. The step `atdd` makes many calls, and in every measured run without the hook, the agent came out of it and went on to the commit without the line. A sentence at that place in the skill did not change this, see the last table of this section.
They refuse only the call that starts the next step, because the step `atdd` has to make its own calls first. A commit that a script makes is not recognized.
The hooks hold the line of the second step because of a run that took up the work of an earlier run. It wrote the line of `interview` and then merged, with no line for the steps that were done and none for the merge.
In the step `interview` they refuse only the calls that do the work of a later step, because the step reads the project and can write the task list of a split request.
They refuse a new branch because a task that changes only documents runs no script of the step `atdd`. The branch is then the first call that shows that its work starts. A run that changes a document without a new branch is not held, and the text of the skill asks it for the line.
The hooks do not hold the lines of the steps after those. The measured runs wrote them.
A fault in a hook must not stop a request, so the hooks give way after two rounds. The skill holds the place of its page in the same way, see [Tell the user where the ACs are and wait for the approval](../methodology/rules.md#tell-the-user-where-the-acs-are-and-wait-for-the-approval).
A flow that names a skill that the session does not offer is wrong as a whole, so the skill starts no work that it cannot finish.
A rule that forbids a late step leaves the earlier steps useful, such as a pull request that a person then merges.
The agent can start the skill on its own judgment, and it then goes as far as for a request of the user. The project named that last step for every request, and a run that stops earlier would leave a step undone that the project gave to the agent. A project that wants a person before a merge ends its flow with `pr`.

Source: Original, with a source for one rule and one that advises the opposite of another.
The documentation of Claude Code advises against a skill with side effects that the agent can start. It says about `disable-model-invocation: true`: "Use this for workflows with side effects or that you want to control timing, like `/commit`, `/deploy`, or `/send-slack-message`. You don't want Claude deciding to deploy because your code looks ready." ([Extend Claude with skills][ccskills])
The flow skill followed this advice. The atdd skill does not, because its flow holds only the steps that the user of the project accepted.
The skill executing-plans of [superpowers][spexec] also keeps a fixed set of stops and rejects a check-in between tasks: "Progress prompts spend their time instead. Only the four stops stop you."

Tried on 2026-12-30 with Claude Code 2.1.358 and the Sonnet model, one run for each case, without a person in the session (`claude -p`).

| Case | Result |
|---|---|
| The prompt is `/<plugin>:<skill>` and some words, for a skill of a test plugin whose file sets `disable-model-invocation: true` | The skill started, received the words, and called another skill of the same plugin with the Skill tool. |
| The agent calls that skill with the Skill tool | The call returned an error, and the skill did not run. |
| The run has the deny rule `Bash(git merge *)`, and the agent runs `git checkout main && git merge --no-ff <branch>` | Claude Code refused the whole command, and the merge did not happen. |

The tests of the flow use such a deny rule in place of the classifier of auto mode. A merge that the classifier stops was not tried.

Tried on the same day with the 13 tests that run the flow skill on a sample project.
The rules of the sample define a pull request, a merge, and a release with Git commands on a local repository.

| When | Runs that passed |
|---|---|
| Before the flow skill existed, with tests that looked only at the result | 3 of 13 runs |
| Before the flow skill existed, with tests that also check that the session offers the skill | 0 of 13 runs |
| With the flow skill, two runs of each test | 26 of 26 runs |

In the 3 runs of the first row, the agent took the command as a plain request, read the flow from the settings file, and did the same work on its own judgment.
A test of a skill therefore also checks that the session offers the skill.

Tried on the same day for the line of the first step.
The first request takes up a pull request that waits for its merge. The second one also says to write no text between the tool calls.
The sentence is the one that says that the plugin refuses the calls.

| Text and hooks of the skill | First request: runs that wrote the line before the work | Second request |
|---|---|---|
| Before the skill said to write the line right after the check of the flow | 2 of 5 runs | Not tried |
| Neither the sentence nor the hooks | 3 of 3 runs | 0 of 3 runs |
| The sentence and no hook | 3 of 3 runs | 3 of 3 runs |
| The hooks and no sentence | 3 of 3 runs | 3 of 3 runs. The hook refused one call in each run. |
| The sentence and the hooks | 6 of 6 runs | 4 of 4 runs. The hook refused no call. |

Tried on the same day for the line of the step after `atdd`.
The request changes a function, so the atdd skill writes ACs and tests before it changes the code.
The sentence stands at the end of the step `atdd` in the skill and says to write the line of the next step before any other tool call.
The table counts the runs that wrote the line of `commit` before the commit.

| Text and hooks of the skill | The flow ends with `commit` | The flow ends with `merge` |
|---|---|---|
| Neither the sentence nor the hook | 0 of 5 runs | 0 of 3 runs. The lines of `pr` and `merge` were there in each run. |
| The sentence and no hook | 0 of 3 runs | Not tried |
| The hook and no sentence | 2 of 2 runs. The hook refused no call. | Not tried |
| The sentence and the hook | 4 of 4 runs. The hook refused one call in 4 of them. | 3 of 3 runs. The hook refused one call in 3 of them. |

In the two runs of the third row, the agent wrote the line without a refusal, so a run without the hook can write it too.

Tried on the same day for the line of the second step.
The request takes up a pull request that waits for its merge, so the lines of `atdd`, `commit`, and `pr` say that an earlier run did the step, and the line of `merge` comes before the merge.
With the text of the skill as it stood, 1 of 17 runs without the hook wrote no line after the one of `interview` and merged.
To see the hook at work, the runs of the table used a copy of the skill whose text does not ask for the lines after the one of `interview`.

| Hook for the line of the second step | Runs that started the merge with no line of a later step | What followed in these runs |
|---|---|---|
| No | 3 of 6 runs | The merge ran, and the user saw no line before the report. |
| Yes | 4 of 6 runs | The hook refused the call. The agent wrote the four lines and merged. |

In the other 5 runs, 3 without the hook and 2 with it, the agent wrote a line for `merge` alone, in a form of its own. The hook accepts such a line, because it looks for the line of any later step.
With the full text of the skill and the hook, 6 of 6 runs wrote the four lines before the merge, and the hook refused no call. In 3 of them, the request also said to write no text between the tool calls.

Tried on 2026-12-31 for the line of the step `atdd` in a task that changes only documents.
The request takes up a task list whose first task is done, in two tests: one with a flow that ends with `report`, and one with a flow that ends with `pr`.
A run counts when it wrote the line of the task and the line of each step, with the line of `atdd` before the work.

| Text and hooks of the skill | Runs that wrote every line |
|---|---|
| The text asks for the line before the branch and before the first change of a file | 6 of 8 runs |
| The same text, and the reason of the first refusal repeats it | 3 of 10 runs |
| The hook refuses a new branch, and its reason asks for the line of the task without its form | 15 of 18 runs |
| The hook refuses a new branch, and its reason gives the form of the line of the task | 12 of 12 runs. The hook refused one call in 8 of them. |

In 10 of the 18 runs of the third row, the reason of the first refusal also repeated the rule.
In 2 of the 3 runs of the third row that left out a line, only the line of the task was missing. The other one created no branch, so the hook refused no call.

## Taking a request that does not fit in one task

A request that asks for two or more changes that do not depend on each other does not fit in one task.
The atdd skill splits such a request into tasks in the step `interview` and takes the tasks in order.

- Write the list of the tasks to `tasks.md` in the folder of the issue, as [Splitting a large request](requirements.md#splitting-a-large-request) says. When the request names no issue, give the folder a short name in place of the number.
- Below the items of the list, write the request word for word, and the answers of the user when the step `interview` asked.
- Go on to the first task without asking the user to approve the list. Each task waits for the approval of its own ACs and BCs.
- Take a task through every step after `interview`, other than `release`, before the next task starts. Each task gets its own ACs, its own branch, its own commit, and its own pull request, as far as the flow goes. It gets its own issue when the flow holds the step `issue`.
- Before the first step of a task, write one line that names the task, such as `Task 1 of 2: Fix the typo in the README`.
- Check the item of a task in the commit of that task. When the flow ends with the report, check it at the end of the task.
- Keep the issue that the request names open while a task is left, and close it with the last task.
- Let the last step of the flow decide how far one run goes, as the table below says.

| `flow_until` | One run of the atdd skill |
|---|---|
| `report` | Takes the first task whose item is not checked, up to its report, and ends. The report holds the line `Flow: task <n> of <total> complete` and names the tasks that are left. |
| `commit` | Takes one task to its commit and ends, with the same report. That task is the first task that is not merged. |
| `pr` | Takes one task to its pull request and ends, with the same report. |
| `merge` | Takes every task to its merge, one after the other. It waits at each task for the approval of the ACs and the BCs. |
| `release` | Takes every task to its merge, and then releases one time. |

With `commit` and `pr`, a later run takes the next task when the tasks before it are merged, see [Taking up a request that an earlier run left](#taking-up-a-request-that-an-earlier-run-left).

Why: The step `atdd` takes one task, so a request with two changes takes that step twice.
A pull request for each task keeps each change small enough to check.
A later task starts from code that holds the earlier tasks. With a flow that ends with the commit or the pull request, that code exists only after a person merges, so the run ends after the first task and does not build the next task on a branch that is not merged.
With a flow that ends with the report, the run ends after one task so that the user can look at each change before the next one is on top of it.
A release for each task would publish a request that is half done.
The issue of the request describes all of its tasks, so closing it with an earlier task would report work as done that is not.
The list needs no approval for the same reason as the steps: the user who chose the last step of the flow expects the run to reach it, and the list is in the first commit for the user to read.

Source: Original. The place of the list is the rule of [Splitting a large request](requirements.md#splitting-a-large-request).

Tried on 2026-12-30 with the three tests that run the flow skill on a sample project with a request for two changes that do not depend on each other.
The flows of the three tests end with `pr`, `merge`, and `release`.

| When | Runs that passed |
|---|---|
| Before the change, when the flow skill stopped at `interview` and showed the tasks | 0 of 3 runs |
| After the change, two runs of each test | 6 of 6 runs |

## Taking up a request that an earlier run left

A run can end before the last step of the flow: a task of a split request is left, the run stopped at a step, or the session ended.
The user starts the skill again on the same request, and the skill takes the request up where the earlier run left it.

- Take the step `interview` in every run. At its start, look for the work of an earlier run: the task list of the request, its branch, its commit, its pull request, and its merge. Change nothing while you look.
- Decide from that work which steps an earlier run did, as the first table below says. Keep no file of its own for the state of the flow.
- For a step that an earlier run did, write the line `Step <n> of <total>: <step>. Done in an earlier run.` in place of the line of the step, and do no work: call no skill, change no file, and create no issue, no commit, and no pull request.
- Take the first step that no earlier run did, and the steps after it, as for any request.
- When the task list of the request exists, do not decide the tasks again. Write no other list, and change the text of no item.
- Read the details of a task from the request that the task list holds below its items.
- Count a task as merged when the base branch holds the task list with the item of that task checked. Start no later task while a task is not merged. When the flow ends with the report, count a task as done when its item is checked.
- End a report that starts with `Flow: stopped at` or with `Flow: task <n> of <total> complete` with the line `To go on: /atdd-kit:atdd <words>`, as the second table says.

| What the skill finds | Steps that an earlier run did |
|---|---|
| The base branch holds the commit of the change | Every step after `interview`, up to `merge` |
| A pull request of that commit exists | Every step after `interview`, up to `pr` |
| A branch holds a commit with the change, and no part of the change is uncommitted | Every step after `interview`, up to `commit` |
| None of these | No step |

| The request | `<words>` in the last line of the report |
|---|---|
| Names an issue, or the skill created an issue for the request | `#<number>` |
| Is a split request without such an issue | The path of the task list |
| Any other request | The request as the user gave it |

Why: A second issue, a second commit, or a second pull request for the same change is an outcome that the user did not intend, and the PRD rules that out.
The later run often has no conversation of the earlier run, because the session was closed or its context was cleared.
The repository and the hosting service still hold what the earlier run produced, so the skill reads the state from them. A file for the state would be a second record, and it would be wrong as soon as a person merges a pull request by hand.
The task list holds the request for the same reason. An item names a task in one line, and the details of the task are in the words of the request.
A change that is not committed can be half done, so the commit is the first work that counts as done. With files and no commit, the skill takes the steps from the first one.
The last line of the report gives the user the words to type, so the user does not have to find the request again.
The look for earlier work is part of `interview`, and a request can have a new open point, so that step is taken in every run.

Source: Original.
Other workflows keep the state of the work in files of their own. The README of [GSD Core][gsdreadme] says: "structured artifacts like `STATE.md` and `CONTEXT.md` survive session boundaries".
This project keeps no such file and reads the state from Git, from the hosting service, and from the task list.

Tried on 2026-12-30 with the tests that run the flow skill on a sample project in which an earlier run left work.
The table gives what the runs did before the flow skill held the rules of this section.

| What the earlier run left | Before the change |
|---|---|
| A pushed branch with the commit of the change, and the flow ends with `merge` | In 3 of 3 runs the skill merged the branch without a second commit, and called the atdd skill again. It wrote no line for the steps that were done. |
| A task list of three tasks, with the first task merged, and the flow ends with `pr` | In 3 of 3 runs the skill took the second task and wrote no other list. The report did not say what to type for the third task. |
| A task list of two tasks, with the first task on a branch that is not merged, and the flow ends with `pr` | In 2 of 2 runs the skill changed nothing. The report did not say what to type after the merge. |

| When | Runs that passed |
|---|---|
| Before the change, the five tests that check the rules of this section | 0 of 10 runs |
| With the rules only in the text of the skill, two runs of each test | 9 of 10 runs |
| With the hooks too, two or more runs of each test | 14 of 14 runs |

In the run that failed, the skill did the right work and wrote no line of a step before the report. The hooks came after that run.

## Asking the user

- Ask as the methodology says: with the question tool of the session when it offers one, and in the text of the reply when it offers none, see [Use the question tool of the session for questions](../methodology/rules.md#use-the-question-tool-of-the-session-for-questions).
- For a flow, give the steps in the call of the tool, in one line.
- When the skill asks about the flow in its reply, end the reply with the question and its question mark. Do not write the question as a request, such as "Tell me what to change".
- In the interview for a PRD, the options of the tool carry no answer, see [Interview rules](requirements.md#interview-rules).

Why: The user may see only the question while it is open, so the call has to carry the steps that the question is about.
A reply that ends with a request reads like the end of a report, and the user can miss that the agent waits.

Source: Original.
In Claude Code the tool is `AskUserQuestion`. The [tools reference][cctools] describes it: "Asks multiple-choice questions to gather requirements or clarify ambiguity."
For a run with the flag `--permission-prompts none`, the documentation says: "Claude Code removes the tools that need an answer from a person, such as `AskUserQuestion`, so Claude can't call them" ([Run Claude Code programmatically][ccheadless]).
The runs below had no such flag, and their sessions offered no `AskUserQuestion` either.

Tried on 2026-12-30 with Claude Code 2.1.358 and the Sonnet model, one run for each case, without a person in the session (`claude -p`).

| Case | Result |
|---|---|
| The prompt asks for one question to the user, with the tool if the session offers one | `AskUserQuestion` was not among the tools of the session. The agent asked in its reply. |
| The same, with `AskUserQuestion` in `--allowedTools` | The same result. |
| The same, with an MCP server that offers a tool for asking the user and returns a prepared answer | The agent asked with that tool, received the answer, and went on in the same run. |

The tests of the skills use the third case to check that a skill asks with a tool.

Tried on the same day with those tests, before and after the rule was written into the skills.
The table counts the runs that passed: the skill asked with the tool, and no text of the run held a question mark.

| Skill | Before the rule | After the rule |
|---|---|---|
| prd | 0 of 2 runs | 3 of 3 runs |
| design | 2 of 3 runs | 3 of 3 runs |
| atdd | 12 of 13 runs | 2 of 2 runs |

For the prd skill, a run passed only when each call also held one question and no option other than `None` and `Not decided yet`.

Tried on the same day for the replies of the setup skill in a session without a question tool.
"After" is the text of the skill that asks for the code block and gives an example of the question.

| Reply | Before | After |
|---|---|---|
| Shows a decided flow, and holds one question mark | 31 of 34 runs | 35 of 35 runs |
| Shows a decided flow, and holds the steps in a code block | 23 of 34 runs | 35 of 35 runs |
| Shows a proposal, and holds the steps in a code block | 1 of 5 runs | 5 of 5 runs |
| Shows the flow after a change, and holds the steps in a code block | 1 of 8 runs | 5 of 5 runs |

## Merge and release in Claude Code

- When the skill saves `merge` or `release` as the last step, tell the user what Claude Code does with a merge and how the user allows it.
- Do not write the permission for the user. The skill changes no setting of Claude Code.

| Fact | Where the documentation says it |
|---|---|
| The list of what the classifier of auto mode blocks by default includes "Merging a pull request no human has approved". | [Choose a permission mode][ccperm] |
| In the terminal, the user approves a blocked action on the tab Recently blocked of `/permissions`. "Approving an action on the Recently blocked tab doesn't add a permission rule", so a later merge can be blocked again. | [Configure auto mode][ccauto] |
| An entry in `autoMode.allow` allows the action from then on. "The classifier doesn't read `autoMode` from project settings", so the entry goes into the settings of the user. | [Configure auto mode][ccauto] |

Why: A project that sets the flow to merge expects the merge to happen.
Without this note, the first merge stops for a reason that the settings of the flow do not show, which is one of the two outcomes that the PRD rules out.
The permission is the user's own decision about their machine, so a skill does not write it.

Source: Original. The facts are from the documentation of Claude Code, read on 2026-12-30.

[gsd]: https://github.com/open-gsd/gsd-core/blob/main/docs/CONFIGURATION.md "GSD Core, Configuration Reference"
[bmad]: https://github.com/bmad-code-org/BMAD-METHOD/blob/main/skills/core-tools/bmad/references/setup.md "BMAD Method, setup reference of the bmad skill"
[pocock]: https://github.com/mattpocock/skills/blob/main/docs/engineering/setup-matt-pocock-skills.md "Matt Pocock, skills, documentation of the skill setup-matt-pocock-skills"
[ccskills]: https://code.claude.com/docs/en/skills "Claude Code documentation, Extend Claude with skills"
[ccsub]: https://code.claude.com/docs/en/sub-agents "Claude Code documentation, Create custom subagents"
[gsdreadme]: https://github.com/open-gsd/gsd-core/blob/main/README.md "GSD Core, README, read on 2026-12-30"
[spexec]: https://github.com/obra/superpowers/blob/main/skills/executing-plans/SKILL.md "obra/superpowers, the skill executing-plans, read on 2026-12-30"
[cctools]: https://code.claude.com/docs/en/tools-reference "Claude Code documentation, Tools reference"
[ccheadless]: https://code.claude.com/docs/en/headless "Claude Code documentation, Run Claude Code programmatically"
[ccperm]: https://code.claude.com/docs/en/permission-modes "Claude Code documentation, Choose a permission mode"
[ccauto]: https://code.claude.com/docs/en/auto-mode-config "Claude Code documentation, Configure auto mode"

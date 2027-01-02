# A test that fails before the task

Read this file when the command of the completion check fails for a test that the change of the task does not explain.
Write the folder of this skill in the place of `${CLAUDE_SKILL_DIR}`, and run the scripts from the project root.

A way to go on while a test fails becomes the usual way when it is easy, and then a failing test is ignored.
Set a failing test aside only when the task cannot avoid the failure, and let the user decide each time.

## Find out whether the task can avoid the failure

Take these steps in this order for each failing test that the change of the task does not explain. Stop at the first step after which the test passes.

1. Run the test alone one more time. A test that passes in one run and fails in the next did not fail before the task: say in the report that its result changes from run to run.
2. Fetch the default branch of the remote. When it holds a repair of the test, take that branch in as the rules of the project say.
3. Set up what the documents of the project ask for before its tests. Install nothing without asking.

Do not repair the test, and do not change the code that it checks. A repair is a change of its own, and the user has not asked for it.
Do not change the test, skip it, or take it out of a command.

## Record the test

When the test still fails, record it.

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" before <spec-file> '<reason>' -- '<command that runs this test alone>'
```

For a behavior-preserving change, give the name of the change in the place of the spec file.

- `<reason>` says in one line why the task cannot make the test pass: a rule of the project that leaves the repair to a person, or a cause outside the project. The user reads it to decide, so name the cause. That the test does not belong to the task is no reason.
- The script runs the command in the working tree, in a copy of the last commit, and, when the repository knows the default branch of `origin`, in a copy of that branch. It records the test only when the command fails in every run.
- Read the last lines of the runs that the script prints. The record holds only when each run fails for the same cause. A copy holds no file that Git ignores, so a run there can fail for a missing file. Then give a command that sets that file up, or do not record.

| The script says | What it means | What to do |
|---|---|---|
| `passes in the working tree` | There is no failure to record. | Run the check again. |
| `passes against the last commit` | The change of the task causes the failure. | Fix the implementation. |
| `passes against the default branch of origin` | That branch holds a repair, or a commit that it does not hold brought the failure. | Take that branch in, or repair those commits. |
| `could not run` | The command does not run in that place. | Give a command that runs the test there too. |
| `no change since the last commit` | The last commit already holds the task. | Record nothing, and stop at the step `atdd`. |

## After the record

Run `check.sh` again. It prints a row `before-<n>` for the record, and the reason in the line after the row. Such a row never makes the task complete.

| `check.sh` prints | What to do |
|---|---|
| `Result: complete` | The command of the completion check passes now. Go on as `SKILL.md` says. |
| No line that starts with `Only the command fails:` | Something else is left. Fix it and run the check again. |
| A line that starts with `Only the command fails:` | Read the output of the command that failed. When a test fails there that has no row `before-<n>`, fix it, or take it through this file. When every failing test has such a row, ask the user. |

## Ask the user

Ask only when the flow has a step after `atdd`. When `atdd` is the last step, ask nothing and write the report.

Ask one question, in the way that the section "How to ask" of `SKILL.md` gives: whether you stop, so that the tests are repaired first, or go on with the next step while they still fail.
Copy the row `before-<n>` of each test that still fails, and the line with its reason, from the output of `check.sh` into the text with the question, or into the question of the call. Keep the command and the reason as they stand there.
Give exactly these two answers, in this order, in the language of the conversation. With a tool for asking, they are the labels of the two options, and the call holds no other option.

1. `Stop and repair the tests first (Recommended)`
2. `Go on while the tests fail`

Do the work of no later step before the user has answered. Ask again in each task: an answer of an earlier task does not hold for this one.

| The answer | What to do |
|---|---|
| To stop | Stop at the step `atdd`. Commit nothing. |
| To go on | Take the steps of the flow that stand before the first step `merge` or `release`, and write the step line of each. Then stop at that step: do not merge, and do not release. The checks of a pull request do not always run the test that fails, so a check that passes does not change this. When the flow holds neither step, take its steps to the last one. |

## The report

Never write that the task is complete. `report.md` gives the lines that the report holds for these tests.

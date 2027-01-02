# Give the work of a scene to a subagent

Read this file when `agents.sh show` printed another value than `none` for `agent_research`, `agent_implementation`, or `agent_skills`.

The user chose in the settings which work goes to a subagent and on which model, to save time, cost, or the context of the main conversation.
A subagent that the user did not choose, or one on another model, spends what the user did not intend to spend.

| Scene | Key | When |
|---|---|---|
| [`research`](#research) | `agent_research` | Before the ACs are written |
| [`implementation`](#implementation) | `agent_implementation` | After red is recorded for every AC and every BC |
| [`skill <name>`](#skill-name) | `agent_skills`, the entry of the skill | At the step `skill <name>` of the flow |

The scene `ac-reading` stands in `ac.md`, in the section "One reading without context".

## Start a subagent

1. Start a subagent only for a scene whose value is not `none`. Do the work of every other scene yourself.
2. Give the call these values.

   | Part of the call | Value |
   |---|---|
   | Description | `atdd-kit <scene>`, exactly in this form, such as `atdd-kit research` or `atdd-kit skill review-plan` |
   | Model | The value of the scene. Leave it out when the value is `session`. |
   | Type of agent | Leave it out |
   | Running in the background | No. Wait for the result before you go on. |

3. The subagent knows nothing of the conversation. Write everything that it needs into the prompt: the request, the answers of the interview, the issue, and the paths of the files.
4. Write into each prompt that the subagent cannot ask the user, and that it ends with the question when only the user can answer it.
5. Do not do the work of the subagent a second time. Go on from its result.

A hook compares each call with the settings and refuses one that does not agree. Read the reason and correct the call. Do not change the settings, and do not start a subagent under another description to get past the hook.

These parts stay with you, whatever the settings say: each call of `record.sh` and `check.sh`, the ACs and the BCs, the acceptance tests, each change after red, each question to the user, the commit, and the steps after it.

### When the subagent returns a question

First look for the answer in the request, the answers of the interview, the ACs, the BCs, and the documents of the project.
A question that one of them decides is not open: go on with that answer, and do not ask the user. A stop that nobody needs is what the user wanted to avoid by deciding the flow.

Otherwise ask the user the question, as the section "How to ask" of `SKILL.md` says.
Then start a subagent for the same scene again, with the same description and model. Give it the earlier prompt, what the first one did, the question, and the answer of the user.
Do not finish the work yourself, and do not answer an open question in the place of the user.

### When no subagent can start

When the session offers no tool that starts a subagent, or the call fails for another cause than the hook, do the work of the scene yourself, as if its value were `none`.
Say so in the report, in the form that the section "Report" of `flow.md` gives. The user who chose a model otherwise takes your work for the work of that model.

## research

Start it once for a task, before you write the ACs.
Start it already in the step `interview` when you cannot tell which points are open without reading more than the files that the request names.

Ask the subagent to find, only by reading:

- the code that the request changes, and the code that depends on it
- the spec file and the ACs that stand for this behavior already
- the tests of this code, and the command that runs every test of the project
- the rules and the documents of the project that decide a point of the request

Ask for a summary with paths and line numbers, and with what it looked for and did not find. It changes no file.
Then read the lines that you need for the ACs yourself. A summary can be wrong, and an AC that is written from a wrong one is wrong too.

## implementation

It applies to a new feature, a behavior change, and a bug fix. You do a behavior-preserving change yourself.

1. Write the acceptance test of every AC and the tests of every BC, and record red for each, as `SKILL.md` says. For a bug fix, write and record the guards too. Rewrite or remove the outdated tests that the user approved yourself, before you start the subagent.
2. Start the subagent right after the last record. Change no file between that record and the result of the subagent.
3. Read `test-commands.md` and save the test command of the project when it is missing. Give the subagent the request, the path of the spec file, the IDs, the test file and the command of each ID, and the command of the line `completion check:` that `tests.sh show` prints: with it the subagent sees that the other tests of the project still pass. While the settings hold a selection command, that line holds it, and you do not give the subagent the command of `test_command`. Write these rules into the prompt:
   - The ACs and the BCs decide what gets built, and the subagent decides how. Name no formula and no code in the prompt: the subagent otherwise asks about your idea in place of the request.
   - Make the tests of the IDs pass, and keep the command for the other tests passing. For each part, write a Unit Test first, see it fail, and then implement it.
   - Do not change a line of the acceptance tests, the spec file, or `.atdd-kit/`, and change no test that stood before the task. When a test seems wrong, or an existing test fails because it expects the old behavior, stop and say why.
   - Do not run `record.sh` or `check.sh`, and do not commit.
   - End with the files that you changed, the result of the tests, and what is not done.
4. When it returns, run the tests of the IDs yourself. When one fails, go on with the implementation yourself with the double loop of `SKILL.md`, and start no other subagent for it. The recorded tests stay as they are.
5. When a recorded line changed all the same, restore it. When the subagent says that a test, an AC, or a BC is wrong, decide with the rules for a change after red.
6. When the subagent says that the code does less than an AC or a BC asks, correct the code yourself. Any other remark or question that it returns with passing tests does not hold up the task. Write it as a statement, in one line below the result of the step `atdd` in the report, and do not ask the user about it.
7. Then check the completion conditions as `SKILL.md` says. The word of the subagent that the work is done does not count.

## skill <name>

Write the line of the step first, as for every step. Then start the subagent in the place of calling the skill yourself.

Ask it to call the skill `<name>` with the tool Skill and to follow it to its end, with the request, the answers of the interview, the issue, and the root folder of the project.
Ask it to return the answer of the skill and the path of each file that it wrote.
When the subagent did not call the skill, call it yourself, and say so in the report as for a subagent that could not start.

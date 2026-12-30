# Flow

This file belongs to the [optional skills](README.md).
It defines the flow of a project, the settings that hold the flow, and the setup skill that decides it.
The flow skill, which will take a request through the steps of the flow, is not built yet.

- [What the flow is](#what-the-flow-is)
- [Flow settings](#flow-settings)
- [Deciding the flow](#deciding-the-flow)
- [Asking the user](#asking-the-user)
- [Merge and release in Claude Code](#merge-and-release-in-claude-code)

## What the flow is

The flow of a project is the list of steps that a request goes through, from the first conversation about it to the last step that the agent takes without the user.

| Step | When it is in the flow |
|---|---|
| `interview` | Always. |
| `issue` | When the project creates an issue for a request that names none. |
| `skill <name>` | Once for each skill that the project calls before the atdd skill. |
| `atdd` | Always. |
| `skill <name>` | Once for each skill that the project calls after the atdd skill. |
| `commit` | Always. |
| `pr` | When the agent goes on to the pull request, the merge, or the release. |
| `merge` | When the agent goes on to the merge or the release. |
| `release` | When the agent goes on to the release. |

- Keep the steps in this order. A project chooses the skills, whether an issue is created, and the last step. It does not reorder the steps.
- Do not use the flow for a request that the user gives to the atdd skill directly.

Why: Projects differ in the documents they write and in how far an agent may go, so one fixed list of skills does not fit every project.
A fixed order with a few settings leaves few values to check, and a script can check them all.
A free list of steps would allow a merge before the implementation, and each such list would have to be detected.
The decision and the options that lost are in [ADR 0001](../adr/0001-flow-in-project-settings.md).

Source: Original.

## Flow settings

The flow is four keys in `.atdd-kit/config.yml`, the file that also holds the [settings of the atdd skill](../methodology/reference.md#project-settings).

| Key | Values | Meaning |
|---|---|---|
| `flow_before` | `none`, or names of skills with commas between them | The skills to call before the atdd skill, in this order. |
| `flow_after` | `none`, or names of skills with commas between them | The skills to call after the atdd skill, in this order. |
| `flow_issue` | `create` or `none` | Whether to create an issue for a request that names none. |
| `flow_until` | `commit`, `pr`, `merge`, or `release` | The last step that the agent takes without the user. |

A name of a skill is `<skill>`, or `<plugin>:<skill>` for a skill of a plugin.

- Give no key a default. The flow is decided only when all four keys hold a valid value.
- Stop a skill that follows the flow when the flow is not decided, and decide the flow first.
- Read and write the four keys only with `flow.sh`, the script of the setup skill. `flow.sh show` prints the steps of a decided flow. For a flow that is not decided, it prints no step and exits with the code 1.
- Read how far the agent goes from `flow_until` alone. Read how to do a step, such as the format of a commit message or the way to merge, from the rules of the project.
- When a rule of the project forbids a step that the settings include, stop before that step and tell the user.

Why: The PRD of the flow skill names two outcomes that must not happen.
The agent does what the user did not intend, such as a merge that the project left to a person.
Or the agent goes on while the project has not decided what it does.
A default would let a skill go on in a project that never decided, so a missing key stops the skill.
A script that prints no step for such a project makes that stop independent of how a model reads the file.
One key for the last step keeps the answer in one place, where two readings of the same sentence in the rules of a project could differ.

Source: Original.
[GSD Core][gsd] takes the opposite default for the toggles of its workflow: "All workflow toggles follow the absent = enabled pattern. If a key is missing from config, it defaults to `true`."

## Deciding the flow

The setup skill decides the flow with the user and changes it later.

| Situation | What the setup skill does |
|---|---|
| The flow is not decided | Proposes one flow, shows its steps, and asks one question: start with this flow, or what to change in it. Saves the four keys after the answer. |
| The flow is decided, and the user names a change | Saves the keys that change and shows the steps after the change. Asks nothing. |
| The flow is decided, and the user names no change | Shows the steps and asks what to change. |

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

Why: Most of the four values follow from the skills that the session offers and from the rules of the project, so a question for each key would ask what is already known.
One question about a whole proposal lets the user see the flow before anything is saved.
A name that the session does not offer would stop the flow at that step, on a later day and in the middle of a request.

Source: Original, with two tools as the model for a proposal that the user confirms once.
The setup of [BMAD][bmad] tells the agent: "Ask once whether they want to change any values, and make clear they can ask for suggestions on any item."
The setup skill of [mattpocock/skills][pocock] "starts each section with the recommended answer, and skips any question its exploration already answered."
The same page quotes a complaint about such a skill: "the LLM is configuring its own skills."
This project answers that complaint with the script, which refuses a value that is not valid, and with the rule that nothing is written before the user answers.

## Asking the user

- Ask as the methodology says: with the question tool of the session when it offers one, and in the text of the reply when it offers none, see [Use the question tool of the session for questions](../methodology/rules.md#use-the-question-tool-of-the-session-for-questions).
- For a flow, give the steps in the call of the tool, in one line.
- In the interview for a PRD, the options of the tool carry no answer, see [Interview rules](requirements.md#interview-rules).

Why: The user may see only the question while it is open, so the call has to carry the steps that the question is about.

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

## Merge and release in Claude Code

- When the setup skill saves `merge` or `release` as the last step, tell the user what Claude Code does with a merge and how the user allows it.
- Do not write the permission for the user. The setup skill changes no setting of Claude Code.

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
[cctools]: https://code.claude.com/docs/en/tools-reference "Claude Code documentation, Tools reference"
[ccheadless]: https://code.claude.com/docs/en/headless "Claude Code documentation, Run Claude Code programmatically"
[ccperm]: https://code.claude.com/docs/en/permission-modes "Claude Code documentation, Choose a permission mode"
[ccauto]: https://code.claude.com/docs/en/auto-mode-config "Claude Code documentation, Configure auto mode"

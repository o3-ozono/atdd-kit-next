---
name: setup
description: Decides or changes the flow of a project for atdd-kit, which is the skills that run before and after the atdd skill, whether an issue is created for a request, and the last step that the agent takes on its own (commit, pull request, merge, or release). Use this skill when the user asks to set up atdd-kit in a project, to see or change the flow, or to change how far the agent goes without the user. Other skills call it when a project has no flow yet.
argument-hint: "[change]"
---

# Set up the flow of a project

The flow of a project is the list of steps that a request goes through, from the first conversation about it to the last step that you take without the user.
Decide the flow with the user, or change it.
The change that the user asks for is: $ARGUMENTS

If no change is given above, the user named none.

The flow is four keys in `.atdd-kit/config.yml`.
No key has a default. The flow is decided only when all four keys hold a valid value.

| Key | Values | Meaning |
|---|---|---|
| `flow_before` | `none`, or names of skills with commas between them | The skills to call before the atdd skill, in this order. |
| `flow_after` | `none`, or names of skills with commas between them | The skills to call after the atdd skill, in this order. |
| `flow_issue` | `create` or `none` | Whether to create an issue for a request that names none. |
| `flow_until` | `commit`, `pr`, `merge`, or `release` | The last step to take without the user. |

The order of the steps is fixed: the interview, the issue, the skills of `flow_before`, the atdd skill, the skills of `flow_after`, the commit, the pull request, the merge, the release.

## Rules

1. Read and write the four keys only with `flow.sh`. Do not edit the settings file with another tool. The script checks each value and leaves the other lines of the file as they are.
2. Write no key before the user has answered your question. A flow that the user never saw makes you do what the user did not intend.
3. Ask one question, one time. Do not ask the user to confirm what you saved.
4. Write the name of a skill into a key only when the session offers a skill of exactly that name. A skill of a plugin has the name `<plugin>:<skill>`. A flow that names a skill that you cannot call stops at that step.
5. Do not change the settings of Claude Code.

Run the script from the root folder of the project.

```bash
bash "${CLAUDE_SKILL_DIR}/../atdd/scripts/flow.sh" show
bash "${CLAUDE_SKILL_DIR}/../atdd/scripts/flow.sh" steps <flow_before> <flow_after> <flow_issue> <flow_until>
bash "${CLAUDE_SKILL_DIR}/../atdd/scripts/flow.sh" set <key> <value>
```

| Command | What it does |
|---|---|
| `show` | Prints the steps of the saved flow. When the flow is not decided, it prints no step, names each key that is missing or not valid, and exits with the code 1. |
| `steps` | Prints the steps of four values and saves nothing. Quote a value that holds a space. |
| `set` | Saves one key. It refuses a value that is not valid. |

To show the user the steps in your reply, copy the lines that the script printed into a code block and change nothing in them.
The user compares these lines with the lines that they see later, so put no backticks around a name and leave no line out.

## Step 1: Read the flow

Run `flow.sh show`.

| Result | The user named a change | Do this |
|---|---|---|
| The flow is not decided | Yes or no | Go to step 2. |
| The flow is decided | Yes | Go to step 3. |
| The flow is decided | No | Show the steps as the script printed them, and ask the user one question: what to change in this flow. See [How to ask](#how-to-ask). Go to step 3 with the answer. |

## Step 2: Propose a flow

1. Read the rules of the project: `CLAUDE.md`, `AGENTS.md`, and `CONTRIBUTING.md`, where they exist.
2. Choose one value for each key. Keep the value of a key that is valid in the settings file already. Apply a change that the user named.

   | Key | The value to propose |
   |---|---|
   | `flow_before` | The skills of the session that write a document before the implementation, in the order requirements, screens, design. `atdd-kit-upstream:prd, atdd-kit-upstream:design-doc` is such a value in a session that offers those two skills. `none` when the session offers no such skill. |
   | `flow_after` | The skills that the rules of the project tell you to run after the implementation, such as a review. Otherwise `none`. |
   | `flow_issue` | `create` when the rules of the project say that work starts from an issue. Otherwise `none`. |
   | `flow_until` | The last step that the rules of the project let an agent take. When the rules leave a step to a person, propose a step before it. When the rules do not say, propose `pr`, or `commit` in a project without a Git remote. |

3. Run `flow.sh steps` with the four values.
4. Show the user the steps as the script printed them, and say in one line for each key why you chose its value. Ask one question: whether to start with this flow, or what to change in it. See [How to ask](#how-to-ask).
5. When the user has answered, apply each change that the answer names to the four values. For a skill that the session does not offer, follow step 3.
6. Save the four values with `flow.sh set`, one call for each key.
7. Run `flow.sh show` and show the user the steps as the script printed them. Then do [After you saved merge or release](#after-you-saved-merge-or-release) when it applies. Ask nothing more.

## Step 3: Change a decided flow

1. Work out which keys the change names and their new values.
2. If the change asks for a skill of a name that the session does not offer, save nothing. Tell the user that the session offers no skill of that name, and name the skills of the session with a similar name, if there are any. Stop here.
3. Save each key that changes with `flow.sh set`. Leave the other keys as they are.
4. Run `flow.sh show` and show the user the steps as the script printed them. Then do [After you saved merge or release](#after-you-saved-merge-or-release) when it applies. Ask nothing.

## How to ask

A question inside a long reply is easy to miss.

| The session | How to ask |
|---|---|
| Offers a tool for asking the user a question, such as `AskUserQuestion` in Claude Code | Ask with that tool. Write no question in the text of your reply. Put the steps into the call of the tool, in one line with arrows between them, such as `interview → skill atdd-kit-upstream:prd → atdd → commit → pr`. The user may see only the question while it is open. Give the answer that accepts the flow as the first option. The user writes a change in their own words. |
| Offers no such tool | Make the last sentence of your reply the question, with a question mark at its end, and end the turn. For a flow that you propose: "Shall I start with this flow, or what do you want to change in it?" For a flow that is decided: "What do you want to change in this flow?" Do not write the question as a request, such as "Tell me what to change". The user reads a request as the end of a report and does not see that you wait. Write no other question mark in the reply. |

## After you saved merge or release

When the value that you saved for `flow_until` is `merge` or `release`, tell the user these three points.

- In auto mode, Claude Code stops the merge of a pull request that no person approved.
- The user approves a stopped merge under `/permissions`, in the tab of recently blocked actions. That approval holds for one retry.
- To allow the merge from now on, the user adds a rule to `autoMode.allow` in their user settings of Claude Code. Claude Code does not read that rule from the settings of a project.

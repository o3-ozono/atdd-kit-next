# The settings for subagents have one key for each scene, and each key has a default

## Status

Accepted

## Context

The atdd skill gives one piece of work to a subagent: the reading of the acceptance criteria without context.
The text of the skill fixes this, so a project can neither turn it off, nor choose the model, nor give other work to a subagent.
Projects differ in what they put first: the cost, the speed, or the amount of context that the main conversation uses.

The keys in `.atdd-kit/config.yml` are a published format. Projects commit the file, so a key is hard to rename or to give another meaning later.

These options were compared.

| Question | Option | What it costs |
|---|---|---|
| How to name a model | The name that Claude Code accepts, such as `haiku` | A project that changes its models edits each key. |
| How to name a model | A name of a tier, with a second table from tiers to models | The reader looks in two places to learn which model runs. |
| What a missing key means | A default value | A project can run without knowing that the setting exists. |
| What a missing key means | An undecided setting that needs a question, as for the flow | Each project that has decided its flow gets one more question. |

The first decision record, `0001-flow-in-project-settings.md`, gives no default to the keys of the flow, because a wrong guess there can lead to a merge that nobody wanted.
A wrong guess about a subagent changes the cost and the speed, and not how far the agent goes.

## Decision

`.atdd-kit/config.yml` has one key for each scene in which the atdd skill can use a subagent: `agent_research`, `agent_ac_reading`, `agent_implementation`, and `agent_skills`.
A value says that the main conversation does the work, that a subagent on the model of the session does it, or that a subagent on a named model does it.
A model is named as Claude Code names it.
Each key has a default, and the defaults together are what the skill did before the keys existed.

## Consequences

- A project that has decided its flow gets no new question and no new behavior.
- The first proposal of the flow also shows the values for subagents, so a new project decides both with one answer.
- The names of the models stand in the settings and in one script, and not in the text of the skill.
- When Claude Code adds or removes a name of a model, the script that checks the values has to change.
- A new scene needs a new key with a default that keeps the behavior of existing projects.
- The keys of the flow still have no default.

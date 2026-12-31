# Settings for subagents and their models

Working file for this task. Delete it in the commit that completes the task.

## Background

The atdd skill starts a subagent in one place: `references/ac.md` tells the agent to have one reader without context read the acceptance criteria on a small and fast model.
All other work stays in the main conversation.

These facts about Claude Code shape the design.

- The Agent tool takes a `model` parameter with the values `haiku`, `sonnet`, `opus`, and `fable`. Without it, a general-purpose subagent runs on the model of the session.
- A hook before a call of the Agent tool receives the description and the model of the call.
- The hooks in the front matter of a skill did not run for the tool calls inside a subagent in a trial.
- A subagent cannot ask the user a question.

## Goals and non-goals

The goals and the rules that stay are in Issue #105.
Not in this task: one subagent for each acceptance criterion in parallel.

## Design

### Settings

The decision on the keys and their defaults is in `0003-subagent-settings-with-defaults.md`.

| Key | Scene | Default |
|---|---|---|
| `agent_research` | Reading code and documents before the acceptance criteria are written | `none` |
| `agent_ac_reading` | The reading of the acceptance criteria and the behavior contracts without context | `haiku` |
| `agent_implementation` | The work from the recorded failure of the tests to the passing tests | `none` |
| `agent_skills` | The skills in `flow_before` and `flow_after`, of any plugin | `none` |

The first three keys take `none`, `session`, or the name of a model.
`agent_skills` takes `none`, or a list of skills with a value for each, such as `my-plugin:review opus, my-plugin:audit session`. A skill that is not in the list runs in the main conversation.

### Scripts

- A new script `agents.sh` shows the values in effect, checks and saves one value, and writes the comments with the examples into the settings file.
- `flow.sh` keeps its commands, its output, and its four keys. The helpers that both scripts need move to a shared file.
- The start of the skill runs `steps.sh` and `agents.sh show` in one Bash call, so the settings cost no further call.

### Examples in the settings file

For each key that the file does not hold, `agents.sh examples` adds a comment with the meaning, the allowed values, and an example.
A comment does not decide a key, so the one-time questions and the question about the flow are still asked.

### The mark of a launch and the hook

The skill starts each of its subagents with a fixed description: `atdd-kit research`, `atdd-kit ac-reading`, `atdd-kit implementation`, or `atdd-kit skill <name>`.
A hook on the Agent tool reads the settings only for a call with such a description. It refuses the call when the scene is set to `none` or when the model of the call is not the one in the settings.
A launch without the mark passes, so the hook does not touch subagents that the user or another skill starts.

### What stays in the main conversation

- Recording that a test failed before the implementation, `check.sh`, every question to the user, and every change to a criterion or a test after that record.
- The step lines. The hook for the step lines treats the launch for a skill of the flow as the work of that step, because it cannot see the calls inside the subagent.
- The rest of an implementation that comes back without passing tests.

## Alternatives

- Agent definitions in the plugin, one for each scene: the model stands in the definition, so a project could not choose it without a copy of the file.
- An environment variable of Claude Code for the model of subagents: it sets one model for every subagent of the session, not one for each scene.
- The text of the skill alone, without a hook: nothing would stop a launch on another model.
- The values for subagents in the output of `steps.sh`: the criteria of the flow fix that output to the steps and nothing else.

## Open points

None.

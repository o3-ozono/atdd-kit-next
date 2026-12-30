# The flow settings, the script, and the setup skill

Working file for this task. Delete it in the commit that completes the task.

## Background

The flow skill of issue 78 follows the flow of a project.
This task builds what decides and stores the flow, before the flow skill exists.
`docs/adr/0001-flow-in-project-settings.md` holds the decision to keep the flow as four keys in `.atdd-kit/config.yml`.

## Goals and non-goals

See `docs/issues/78/prd.md`. This task does not build the flow skill.

## Design

### Settings

| Key | Valid values | Meaning |
|---|---|---|
| `flow_before` | `none`, or names of skills with commas between them | The skills that the flow calls before the atdd skill, in this order. |
| `flow_after` | The same | The skills that the flow calls after the atdd skill, in this order. |
| `flow_issue` | `create` or `none` | Whether the flow creates an issue for a request that names none. |
| `flow_until` | `commit`, `pr`, `merge`, or `release` | The last step that the flow takes on its own. |

A name of a skill is `<skill>` or `<plugin>:<skill>`, made of letters, digits, hyphens, and underscores.

### Script

`plugins/atdd-kit/skills/setup/scripts/flow.sh` is the only code that reads and writes the four keys. The flow skill will call the same script.

| Command | What it does | Exit code |
|---|---|---|
| `show` | Prints the steps of the flow that the settings file holds. | 0 when the flow is decided, 1 when a key is missing or holds a value that is not valid |
| `steps <flow_before> <flow_after> <flow_issue> <flow_until>` | Prints the steps for four values, and reads and writes no file. The setup skill shows a proposal with it. | 0, or 2 when a value is not valid |
| `set <key> <value>` | Checks the value and writes one key. Leaves every other line of the file as it is. | 0, or 2 when the key or the value is not valid |

The steps are printed one in each line as `<number>. <step>`, in this order: `interview`, `issue` when `flow_issue` is `create`, `skill <name>` for each name of `flow_before`, `atdd`, `skill <name>` for each name of `flow_after`, then `commit`, `pr`, `merge`, and `release` up to the one that `flow_until` names.

### Setup skill

`plugins/atdd-kit/skills/setup/SKILL.md`. Claude can start it, so that the flow skill can call it.

| Situation | What the skill does |
|---|---|
| The flow is not decided | Builds one proposal from the skills that the session offers and from the rules of the project, shows its steps, asks once whether to start with it or to change it, and saves the four keys after the answer. |
| The flow is decided, and the user names a change | Saves the keys that change and shows the steps after the change. |
| The flow is decided, and the user names no change | Shows the steps and asks what to change. |

The skill asks with the tool for asking the user a question when the session offers one, and in its reply otherwise.
When it saves `merge` or `release`, it says that Claude Code can stop the merge of a pull request that no person approved, and how the user allows it.
It does not write to the settings of Claude Code.

### Tests

The tests of the script run the script as a command. The tests of the skill run it with `claude -p` on a sample project.
`claude -p` offers no tool for asking the user, so a test gives the run a small MCP server with one tool that records the question and returns a prepared answer.

## Alternatives

- The setup skill writes the settings file itself, without a script. It lost because the rule that an undecided flow stops the flow skill would then depend on how a model reads a file.
- The setup skill asks one question for each key. It lost because most keys have an answer in the rules of the project or in the skills that the session offers, and a question whose answer is known wastes a turn.

## Open points

There is none.

# The atdd skill is the only skill of the plugin and carries the flow

## Status

Accepted

## Context

The plugin `atdd-kit` has three skills.
The atdd skill takes one task from its acceptance criteria to a report.
The flow skill calls the atdd skill and goes on to a commit, a pull request, a merge, or a release.
The setup skill decides how far the flow goes.

A user has to choose between the atdd skill and the flow skill for every request, although the project has already decided how far the agent goes.
Only the user can start the flow skill, so a run that Claude starts on its own ends with the report, also in a project whose flow goes on to the merge.

Three options were compared.

| Option | What it costs |
|---|---|
| Keep three skills | The user chooses a skill for every request, and the choice can contradict the settings of the project. |
| Move the flow skill and the setup skill to another plugin | The plugin holds one skill, but a user of the flow installs two plugins and still chooses between two commands. |
| Merge the two skills into the atdd skill | A run of the atdd skill needs a decided flow, so the first run in a project asks one question. The atdd skill has more to read. |

## Decision

The plugin holds one skill, `atdd`.
It takes every request through the flow in `.atdd-kit/config.yml`, up to the last step that `flow_until` names, and it decides or changes the flow with the user.
This also holds for a run that Claude starts on its own.

## Consequences

- One command, `/atdd-kit:atdd`, covers a request from the interview to the last step of the flow.
- `flow_until` gets the value `report`, for a project in which a person makes the commits. The other values keep their meaning.
- The commands `/atdd-kit:flow` and `/atdd-kit:setup` no longer exist. A rule or a script of a project that names them has to change.
- In a project whose flow goes on to the merge, a request for a change to code leads to a merge, also when the user did not type the command. The project controls this with `flow_until`.
- Nobody can use the atdd skill in a project without a decided flow. The first decision record, `0001-flow-in-project-settings.md`, gives the reason why no key has a default.
- The file of the skill must stay short. The parts that only some runs need stand in reference files that the skill reads in those runs.

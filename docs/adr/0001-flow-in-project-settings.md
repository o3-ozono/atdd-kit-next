# The flow of a project is four keys in the project settings

## Status

Accepted

## Context

The flow skill carries a request from a first conversation to a commit, a pull request, a merge, or a release.
Projects differ in the skills they call before and after the atdd skill, in whether they track work in issues, and in how far an agent may go on its own.
The PRD (product requirements document) of the flow skill (`docs/issues/78/prd.md`) names two outcomes that must not happen: the skill acts against what the project set, and the skill goes on while the project has not decided.

Three places could hold the flow.

| Option | What it costs |
|---|---|
| The rules of the project, such as `CLAUDE.md` | The flow skill reads prose and interprets it on every run. Two runs can read the same sentence in two ways, and a project whose rules are silent has no flow. |
| One setting with a free list of steps | A project can order the steps as it likes. Many lists are wrong, such as a merge before the implementation, and each must be detected. |
| A fixed order of built-in steps with a few settings | A project cannot reorder the built-in steps. Each setting has few valid values, so a script can check them. |

A missing setting could also stand for a default.
A default lets the skill go on in a project that never decided.

## Decision

Keep the flow in `.atdd-kit/config.yml` as the four keys `flow_before`, `flow_after`, `flow_issue`, and `flow_until`, with a fixed order of the built-in steps.
The flow is decided only when all four keys hold a valid value, and no key has a default.

## Consequences

- The flow skill learns how far to go from one file and does not interpret prose for that. The rules of the project still say how to commit, open a pull request, merge, and release.
- The flow skill cannot run in a project that never decided. The first run in a project costs one question.
- A project cannot reorder the built-in steps, for example to create the issue before the first conversation.
- The keys are a published format, because a project commits the file. A later change to a key needs a migration.
- The settings and the rules of the project can disagree. A rule that forbids a step must win, so that the skill stops before that step.

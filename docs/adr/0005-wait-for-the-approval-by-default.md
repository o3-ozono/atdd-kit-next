# The atdd skill waits for the approval of the acceptance criteria unless a project turns it off

## Status

Accepted

## Context

The atdd skill writes the acceptance criteria and the behavior contracts of a task, tells the user where they are, and goes on without an answer.
With `flow_until: merge`, a change whose criteria nobody read can reach the default branch.
The user compares the criteria with the request, and a wrong criterion costs least before the first test exists.

The keys in `.atdd-kit/config.yml` are a published format. Projects commit the file, so a key and the meaning of its absence are hard to change later.

These options were compared.

| Option | What it costs |
|---|---|
| Wait in every project, without a setting | A project that runs the skill without a person, such as a nightly job, cannot use it. |
| Wait only when a project sets a key | A project that never heard of the key keeps merging unread criteria. |
| Wait unless a project sets a key | Each request that changes behavior takes at least two turns. A project that ran without a stop has to add one line. |

The record `0001-flow-in-project-settings.md` gives no default to the keys of the flow, because a wrong guess there can lead to a merge that nobody wanted.
A default that waits cannot lead to such a merge.

## Decision

The key `spec_approval` in `.atdd-kit/config.yml` turns the wait off with the value `none`.
With every other value and without the key, the atdd skill writes no test and no code before the user has approved the acceptance criteria and the behavior contracts of the task.

## Consequences

- A project that updates the plugin gets the wait without a change to its settings.
- A project that wants a run without a stop adds the line `spec_approval: none`.
- A misspelled value waits, which is the side on which nothing is changed without the user.
- `flow_until` still says how far the agent goes after the approval.
- A request that has no acceptance criteria, such as a change to a document or a refactoring, does not wait.

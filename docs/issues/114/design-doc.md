# The atdd skill waits for the approval of the acceptance criteria

Working file for this task. Delete it in the commit that completes the task.

An AC (acceptance criterion) is one condition that the finished task must satisfy. A BC (behavior contract) holds the terms of one operation.

## Background

The atdd skill writes the spec file, builds its page, tells the user where the page is, and starts with the first test in the same turn.
The order is kept by two parts. `record.sh` refuses to record a test while the page is older than the spec file. The hooks of `place.sh` refuse tool calls until a text of the reply holds the place of the page.
No part looks at an answer of the user.

A text in the skill alone does not hold an agent back for certain: earlier tasks measured that a run leaves out a line that the skill asks for. A script or a hook that refuses the next call works.

The hooks of a skill stay registered for the later turns of the session, and they are gone after `/clear` and `/resume`. Measured with Claude Code 2.1.358 in one process with four turns: the hook `UserPromptSubmit` of a skill runs for each later message, and also for the notice of a background task, whose text starts with `<task-notification>`.

## Goals and non-goals

Issue #114 gives the problem and the goal.
The approval of a PRD (product requirements document) and of a Design Doc, and the review of a pull request, are not part of the task.

## Design

| Part | What changes |
|---|---|
| `.atdd-kit/config.yml` | The new key `spec_approval`. The decision is in `docs/adr/0005-wait-for-the-approval-by-default.md`. |
| `record.sh approve <spec-file>` | New. Writes the ID and the text of every AC and BC of the spec file to `.atdd-kit/run/<name>.approved`. It takes the texts in the form that `check.sh` already compares, so a change to a line `Layer:` or `Check:` needs no new approval. |
| `record.sh` with `red`, `held`, `broken`, `change`, and `guard` for a spec file | Refuses while the ACs and the BCs of the spec file differ from the approved ones. An AC that was added, changed, or removed is such a difference. |
| `record.sh reset` | Removes the approval of the earlier task. |
| `check.sh` | Prints `Result: not complete` while the ACs and the BCs differ from the approved ones, so that a change after the last record does not pass unseen. |
| `place.sh` | A new hook on `UserPromptSubmit` writes down when the user last wrote. The hook before a tool call refuses `record.sh approve` when the spec file or its page was changed after that moment. |
| `SKILL.md`, `flow.md`, `page.md`, `resume.md`, `split.md`, `setup.md` | The skill ends the turn with the place of the page and one question. It goes on with the answer. |

The data goes this way: the skill writes the spec file and builds the page, the turn ends, the user answers, the skill calls `record.sh approve`, and `record.sh red` accepts the first test.

The moment of the last message is kept for each session, in the folder in which `place.sh` keeps its state. When a session has none, because the message that started the skill came before the hooks, the first command of the skill in the session counts as that moment.
The notice of a background task does not count as a message of the user.

An answer that is no approval leads to an answer of the skill or to a change of the spec file, and to the same question again.

## Alternatives

| Option | Why it lost |
|---|---|
| Only a text in the skill | An agent that skips it goes on to the merge, and nobody notices. |
| Ask with the question tool in the same turn | The dialog can cover the text with the place of the page, so the user cannot open the page before the answer. |
| Take the approval from a comment on the page or on the issue | It needs a service outside the project, and a project without a page or without issues has no place for it. |
| Let the hook itself read the answer and record the approval | A script cannot tell an approval from a question about the ACs. |
| Compare the ID of the message in place of the time | A page that is built again in the turn of the approval would count as seen. |

## Open points

None.

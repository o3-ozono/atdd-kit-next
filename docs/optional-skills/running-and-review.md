# Running the app and review

This file belongs to the [optional skills](README.md).

This project ships no skill for running the app or for code review.
Claude Code bundles skills for both.

| Skill | What the Claude Code documentation says it does |
|---|---|
| `/run` | "Launch and drive your app to see a change working" |
| `/verify` | "Build and run your app to confirm a code change does what it should, without falling back to tests or type checks" |
| `/run-skill-generator` | "Teach `/run` and `/verify` how to build and launch your project" |
| `/code-review` | Reviews the changes on the branch and looks for correctness bugs. |

Rules:

- The atdd skill, which implements a task and reports the test results, calls none of these skills on its own. After the report, the user runs `/verify` and `/code-review`.
- To run a review before the commit, a project names a skill that Claude can call in the setting `flow_after`, see [Flow settings](flow.md#flow-settings).
- Use `/verify` for what tests verify poorly: whether the result is what was asked for, and defects that appear only in the real environment. An AC (one of the acceptance criteria) with an E2E (end-to-end) Test is already checked against the running app.
- When running the app exposes a hole in the ACs, add the AC in a new task.
- Record the launch steps once for each project with `/run-skill-generator`.
- Put the review rules of a project in its root `REVIEW.md`. This project ships none.
- Do not leave to the review the two checks that the atdd skill makes: that no test was rewritten after its failure before the implementation (red) was recorded, and that the test of every AC passed.
- This project has no tiers of human verification and no checklist in the pull request. How to open and to merge a pull request comes from the rules of each project.

Why: Claude cannot run the bundled `/verify` on its own, so a step in the atdd skill that calls it would not work.
The pre-commit instruction of Claude Code applies to a skill named `verify` at the enterprise, personal, or project level, and plugin skills do not count. A plugin therefore cannot ship that check.
Completion is decided by the test result of each AC, so the atdd skill does not need the result of a run or a review.

Source: External for the behavior of the bundled skills ([Claude Code skills][ccskills], [code review][ccreview], [subagents][ccsubagents]).
The subagents page writes "This includes the bundled `/verify` skill, which Claude can't run on its own."
The skills page writes that `/verify` records what worked in `.claude/skills/verify/SKILL.md` when it has no recorded recipe, and that a skill named `verify` or `simplify` is run right before each commit, except for changes to docs or tests, from Claude Code v2.1.286.
Whether the skill that `/verify` writes is then run before each commit has not been tried.
External for looking for holes after implementation: [Hendrickson 2008][h08] writes that manual exploratory testing "is essential to reveal holes in the acceptance criteria and discover risks that no one has thought about yet".
Not calling these skills from the atdd skill, and having no human verification steps, are original.

[h08]: https://curiousduck.io/assets/pdfs/atddexample.pdf "Elisabeth Hendrickson, Driving Development with Tests: ATDD and TDD, 2008"
[ccskills]: https://code.claude.com/docs/en/skills "Claude Code documentation, skills"
[ccreview]: https://code.claude.com/docs/en/code-review-local.md "Claude Code documentation, code review"
[ccsubagents]: https://code.claude.com/docs/en/sub-agents "Claude Code documentation, subagents"

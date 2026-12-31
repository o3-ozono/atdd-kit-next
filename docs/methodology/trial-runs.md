# Trial runs of the atdd skill

[日本語](trial-runs.ja.md)

This file belongs to the [methodology](README.md).

Tried on 2026-12-25 with Claude Code 2.1.358 and the Sonnet model, without a person in the session (`claude -p`), with the plugin loaded from its folder.
Each task was one small change to a sample project without a GUI.
In a complete check, the script of the skill found every completion condition met. [Terms](terms.md) gives the meaning of the terms, such as guard, page, and sheet.

| Case | Runs | Result |
|---|---|---|
| New feature in a command-line program (Node.js, the built-in test runner), with settings | 3 | Each run wrote the spec file with 3 to 5 acceptance criteria (ACs) and one behavior contract (BC), recorded for each that its test fails before implementing (red), and ended with a complete check. The report listed each AC, the BC that was checked with examples instead of property-based testing (PBT), and the assumptions. |
| Bug fix (Python, unittest), with the spec language set to Japanese | 1 | One AC from the steps to reproduce, written in Japanese with the keywords of EARS (Easy Approach to Requirements Syntax) in English. `record.sh`, the script that records the test runs, refused the first test file because it did not hold the ID. The agent added the ID, recorded red with the reported symptom, and fixed the bug. |
| Behavior-preserving change (Python) | 1 | The agent added tests for behavior that the existing tests did not guard, recorded the guard before the change, and ended with a complete check. It wrote no spec file. |
| New feature without a settings file | 1 | The agent asked the one-time questions about the spec language and a PBT library, together with one point that it could not decide, and stopped. After the answers it saved them to the settings file and finished. |

No run committed, opened a pull request, or waited for approval.

Tried on 2026-12-26 in the same way, after the guard for a bug fix was added. The requests did not mention the behavior next to the bug.

| Case | Runs | Result |
|---|---|---|
| Bug fix next to untested behavior (Node.js) | 1 | The agent named four behaviors, added a test for each, saw each test fail against code broken on purpose, restored the code, and recorded the guard before the fix. The report listed the four behaviors. |
| Bug fix next to untested behavior (Python) | 1 | The same with two added tests and one existing test. The report said which was which. |

Neither run wrote the ACs to the user before the spec file.

Tried on 2026-12-27 in the same way, after the page and the reader, a subagent that checks what the sentences of the ACs mean, were added. The settings gave `spec_page: local` and a command as the writing check, unless the row says otherwise.

| Case | Runs | Result |
|---|---|---|
| New feature (Node.js), two runs with Sonnet and one with Opus 5.6 | 3 | Each run had one reader read the ACs once, built the page before the first test, ran the writing check before each version of the page, and updated the page after the check. |
| New feature without `spec_page` (Python) | 1 | The agent asked where the page goes, saved the answer `artifact`, and built a local file because the session had no tool for web pages. It said so in the report. |
| A second task on the same spec file, a behavior change (Python) | 1 | The agent did not ask again. It built the page only after the check, not before the first test. The check ended as not complete: the AC for the amounts below a threshold became narrower when the threshold moved from 10000 to 8000, so its test passed before the implementation and red could not be recorded. The sixth task below added a record for such an AC. |

The reader took about 17,000 to 18,000 tokens and 9 to 12 seconds in the two runs that were read in detail, and found nothing in three or four short ACs.
No run told the user the ACs or the place of the page before the first test. A line at the end of the output of `page.py` that asked for it changed nothing in two runs, so the line was removed.

This project also uses the skill on its own scripts.
The first such task, on 2026-12-26, was a bug fix in `check.sh`, in an interactive session with the Opus 5.6 model and the plugin installed from the marketplace.
The installed copy of the scripts decided completion, so the scripts under change did not judge themselves.
The task ended with a complete check. Its spec file is `specs/completion-check/spec.md`.
The second task added the guard for a bug fix to the same spec file, and also ended with a complete check.
The third task, on 2026-12-27, added the page. Its spec file is `specs/spec-page/spec.md`.
The fourth task, on the same day, turned the page into a figure of the ACs and the BCs, on the same spec file. It ended with a complete check.
As part of that task, one run of the skill on the Python sample wrote the two lines that name the ACs inside and outside the range of its BC, with two ACs inside the range and two outside. The agent that changed the skill read the lines, and each AC was in the right place.
The fifth task, on the same day, limited the page to one purpose: comparing the ACs and the BCs with the request before the implementation. The page lost the states of the check, and the skill no longer updates it after the check.
The sixth task, on 2026-12-28, added `record.sh held` and the state held for an AC whose text changed and whose test passes before the implementation.
The seventh task, on the same day, let an ID carry the number of its issue in front. Its own ACs have no number, because they were recorded before the scripts could read one.
The eighth task, on the same day, made `record.sh` refuse a record of an AC or a BC without a current page. Four of its six ACs passed before the implementation, because they described what `record.sh` did already. Three of them stayed in the terms of the BC, whose test was red, and all four were recorded as guards.
A later task, on the same day, moved the number of the issue behind the letters of the ID, as in `AC-12-1`, so that every ID starts with its kind. The IDs that had the number in front were rewritten in the same task, and the scripts no longer read a name such as `12-AC-1` as an ID.
The task of issue 21, on the same day, added `record.sh broken`. In two of five runs the skill had recorded an AC as held although its test never ran against the broken code, because the shell did not find the command. `record.sh held` now needs a failing run that `record.sh broken` recorded with the same command and the same test files.
The task of issue 32, on 2026-12-29, made `record.sh guard` ask for a failing run that `record.sh broken` recorded before it records a guarding test that was added in the task. Until then only the procedure asked the agent to see such a test fail.
The task of issue 42, on the same day, added hooks to the skill that refuse the tool calls between the build of the page and the line with its place. Before it, the agent wrote the first test without that line in 2 of 9 runs of `tests/skill-page-place.sh`, and in 2 of 9 more runs after `page.py` printed the instruction as the last line of its output. With the hooks, in a run whose request asked for no text between the tool calls, a hook refused the next command of the agent, and its next output was the line with the place.
The task of issue 64, on the same day, rebuilt the page twice. The first rebuild left the ACs of earlier tasks off the page and put all 25 ACs and BCs of the task into six tables, with an ID in each cell. At review, that page was still too much to read for one decision. The page then showed at most 5 points to check and folded the full text, and `page.py` refused a sheet with more points.
The task of issue 81, on 2026-12-30, added the rule to ask with the question tool of the session. A run with `claude -p` offers no such tool, so the tests of the task give the session a stand-in for it. Before the rule, the skill asked where the page goes with the stand-in in 9 of 10 runs and in a text in 1 run. It asked about a point that the request does not decide with the stand-in in 3 of 3 runs. The skill asked with a tool in most runs already, so its two tests were recorded as regression tests. Before that, both tests failed against a skill that was told to ask in a text.
The task of issue 111, on 2026-12-31, replaced the points on the page with four sections: why, how it is built, what must hold, and how it is tested. The points came from the ACs only, so the page showed nothing of the reason, of the design, or of the tests. A first sample put the test of each row below the row. It got longer and hid what to look at, so the page now shows summaries and folds the details.
The task of issue 114, on 2027-01-01, made the skill wait until the user has approved the ACs and the BCs. Its main test gives one session four messages: the request, a question about an AC, a wish for another discount, and "OK". Before the change, the skill wrote the test and the code in the first of these turns. After it, the skill changed no file but the spec file in the first three turns, asked for the approval at the end of each, and went on to the commit in the fourth. Two facts about Claude Code 2.1.358 shaped the hook that refuses an approval: the hooks of a skill stay in the later turns of a session and are gone when a session is taken up again with `--resume`, and the hook for a message of the user also runs for the notice of a background task that ended.

Since 2026-12-28, tests of this project run the skill with `claude -p` on a sample project and judge the files and the order of the texts and the tool calls in the transcript. They cover the reader, the page before the first test, the writing check, the question about the place of the page, the guard for a bug fix, the range lines of a BC, and the question before an AC stays without a test.
In the runs of these tests with the Sonnet model, the agent wrote the place of the page to the user right after `page.py` and before the first test. The instruction that brought this names the next output: after the page is built, the next output is the line with the place, and no tool call comes before it. Earlier wordings that only gave the order did not.
In the same runs, the agent still wrote the spec file before it wrote the ACs to the user.

Tried on 2026-12-28 for the rule that asked for the ACs as text in the reply before the spec file. The step was worded in 10 ways, and the skill ran 36 times with `claude -p`. In no run did a text with the ACs come before the tool call that wrote the spec file. The rule and its form were removed from the skill.
In a project that builds no page, the agent now gives the path of the spec file before the first test. The instruction names the next output, as the one for the place of the page does. Before the change, the run of `tests/skill-spec-place.sh` wrote the spec file and the tests in one command and gave the path only in the report. After it, the run gave the path in a line between the command that wrote the spec file and the command that wrote the first test.

These points were not tried: a project with a GUI, a call to a skill for E2E (end-to-end) Tests, an AC that no test can verify, a change to a test after red, and whether the summaries that the agent writes for the page let a user notice a wrong turn.

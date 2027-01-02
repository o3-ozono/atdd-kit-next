# Reference

[日本語](reference.ja.md)

This file belongs to the [methodology](README.md).
It describes the spec file, the completion check, and the project settings of the atdd skill, which runs acceptance test-driven development (ATDD).

The spec file holds acceptance criteria (ACs) and behavior contracts (BCs).
An AC is one condition that the finished task must satisfy, written in a sentence pattern of EARS (Easy Approach to Requirements Syntax).
A BC gives the preconditions and postconditions of an operation, and the invariants of the object that the operation works on. Property-based testing (PBT) checks it with many generated inputs.
Red is the state in which a test fails before the implementation exists.
A guard is a regression test that is recorded before a change and must still pass after it.
The page is an HTML page that a script builds from the spec file and a sheet, which is the file in which the agent sums up the task for the user.
[Terms](terms.md) gives the meaning of the other terms.

## The spec file

| Item | Rule |
|---|---|
| Unit | One file for each feature. Keep the file after the task ends, and rewrite it at the next change. |
| Place | `specs/<feature>/spec.md`. The `spec_dir` setting changes the folder. |
| AC IDs | Each AC and each BC starts with a heading that begins with its ID, such as `### AC-1`, or `### AC-12-1` with the number of the issue that introduced it. Each test names the ID of the AC that it verifies. The completion check reads this mapping, and takes the whole ID as one name: `AC-12-1`, `AC-2-1`, `AC-12`, and `AC-1` are four IDs. |
| Definitions | The words that the ACs and the BCs use, and that the request, the code, and the documents of the project do not explain, are defined at the top of the file. The section holds no decision. |
| Layer | An AC that a test verifies carries a `Layer:` line with the name of the test layer. The line says so when the GUI is not verified. |
| Not verified | An AC that no test verifies carries a `Not verified:` line with the reason and a `Steps:` line with the steps for a person to verify it. The agent writes these lines only after the user agreed to leave the AC without a test. |
| BC check | A BC carries a `Check:` line: `PBT`, or `examples` in the two cases in [Check each BC with PBT](rules.md#check-each-bc-with-pbt). |
| BC range | A BC carries a line `ACs in range:`, and a line `ACs out of range:` when an AC describes a call that does not satisfy the preconditions. The lines are not a part of the terms, so a change to them needs no new red. |
| Language | Each project sets the language of the sentences. |
| Fixed parts | The headings, the IDs, the EARS keywords (WHEN, WHILE, IF, THEN, WHERE, SHALL), and the labels (`Layer:`, `Not verified:`, `Steps:`, `Check:`, `Precondition:`, `Postcondition:`, `Invariant:`, `ACs in range:`, `ACs out of range:`) stay in English, because the completion check and readers use them as markers. |
| No setting | Follow the language of the existing spec files. If there are none, ask once and save the answer. |

The file has this form.

```markdown
# <feature>

## Definitions

- <a word that the ACs or the BCs use, and what it means>

## Acceptance criteria

### AC-1
WHEN <trigger>, the system SHALL <response>.

Layer: <layer>

### AC-2
The system SHALL <response>.

Not verified: <reason>
Steps: <steps for a person to verify it>

## Behavior contracts

### BC-1 <operation>
- Precondition: <term>
- Postcondition: <term>
- Invariant: <term>

Check: PBT
ACs in range: <IDs>
ACs out of range: <IDs>
```

Why: The atdd skill accepts requests in any form, so it cannot key the files to an issue number.
A file for each feature always shows the current ACs of that feature.

Source: Original.
[Kiro][kiro] is a nearby practice: each of its specs has its own set of files.

## The completion check

Two scripts that ship with the atdd skill decide the completion conditions.
They keep their records in `.atdd-kit/run/`, which is not committed.

| Script | What it does |
|---|---|
| `record.sh reset` | Starts a task. Removes the records of the earlier task and writes down which ACs and BCs stood before this one, with their text. The sources are the last commit and the records of the earlier task. |
| `record.sh red` | Runs the command that runs the test of one AC. Records the AC, the command, and a hash and a copy of each test file, only when the command fails. Refuses a test file that does not hold the ID of the AC as a whole. |
| `record.sh red`, `held`, `broken`, `change` for an AC or a BC | While `spec_page` is `artifact` or `local`, refuse the record when the page of the spec file is missing or older than the spec file, and print the command that builds it. `page.py` writes the hash of the spec file into the page for this. They refuse in the same way while the page is older than the outdated records, whose hash the page holds too. Where Python 3 is missing, the record goes on. |
| `record.sh approve` | Writes down the text of every AC and BC of the spec file as approved by the user, and its outdated records. Refuses while `spec_page` is `artifact` or `local` and the page is missing, older than the spec file, or older than the outdated records. `record.sh reset` removes the approval. |
| `record.sh outdated` | Records an existing test that expects a behavior that the task changes: a file of the last commit, the word `rewrite` or `remove`, and a note in one line. Runs nothing and changes no file of the project. Records before the approval, because the user approves what it records. A second record for the same file takes the place of the first. Refuses a file that the last commit does not hold, and a project without a commit. `record.sh reset` removes the records. |
| `record.sh red`, `held`, `broken`, `change`, `guard` for a spec file | Refuse the record while the text of an AC or a BC differs from the approved one, or none was approved, and name the IDs. Refuse it too while an outdated record is not approved, and name that record as `outdated-<n>`. With `spec_approval: none` they do not look for an approval. |
| `record.sh change` | Records a test again after a change that the user allowed, when the implementation exists and the test can no longer fail. Takes the ID of an AC, a BC, or a guard. |
| `record.sh broken` | Runs the command that runs the test of one AC against code that the agent broke on purpose. Records the run only when the command fails. A command that could not run, with exit code 126 or 127, is not recorded. With the word `guard` in place of the ID of an AC, it records the run for the guards of the spec file. |
| `record.sh held` | Runs the command that runs the test of one AC whose text changed in the task. Records the test only when the command passes, the AC stood before the task with another text, `record.sh broken` recorded a run with the same command and the same test files, and the implementation is not in place: a test that was red in the task still fails, or none was recorded. |
| `record.sh guard` | Runs the guarding tests before the change and records them only when they pass. Takes a spec file for a bug fix, and a name for a behavior-preserving change. For a spec file it refuses when every test that was red passes already, because the fix is then in place. For a spec file it also refuses a test file that is new or changed since the last commit, unless `record.sh broken` recorded a run for the guards with the same command and the same test files. |
| `record.sh before` | Records a test that fails before the task and that the task cannot make pass. Takes a spec file or the name of a behavior-preserving change, a reason in one line, and the command that runs the test alone. Runs the command in the working tree, in a copy of the last commit, and, when the repository holds the ref `refs/remotes/origin/HEAD` with another commit, in a copy of that commit. Records the command, the reason, and the last commit only when the command fails in every run. Refuses a call without a reason, a command that could not run, a project without a commit, and a working tree without a change since the last commit. Changes no file of the working tree. |
| `tests.sh` | Shows and saves the two test commands of the settings, `test_command` and `test_select_command`, character for character. `tests.sh show` also prints the command that `check.sh` takes from the settings. |
| `check.sh` | Reads the spec file and the records, runs the recorded commands and the command for all tests, and prints one state for each ID and one result: complete or not complete. Without `--all` and `--no-all` it takes the command from the settings: the command of `test_select_command` when the project saved one, and the command of `test_command` otherwise. After a selection command it says that all tests were not run. While an AC, a BC, or an outdated record is not approved, it names the ID or the record and the result is not complete. |

`check.sh` gives each AC one of these states.

![What each state needs from the earlier task, before the implementation, and now](figures/check-states.svg)

| State | Condition |
|---|---|
| verified | A red record exists, the recorded command passes now, and each test file has the hash that was recorded. A file that only got more lines also counts, when its state now was recorded with another ID. |
| earlier | No red record exists in this task, the AC stood with the same text before this task, and the command for all tests passes. When `check.sh` ran a selection command of the settings, that command counts in its place. |
| held | No red record exists in this task, a held record exists, the recorded command passes now, and each test file has the hash that was recorded. |
| not-verified | The AC carries a `Not verified:` line and a `Steps:` line. |
| FAIL | Anything else: no record, a failing test, a test file that changed after it was recorded, an AC without a sentence that holds SHALL, or an ID that is used twice. |

`check.sh` lists each guard of a spec file as `guard-1`, `guard-2`, and so on. A guard is verified or FAIL, by the same conditions on the command and the test files. The row of a guard that was recorded after a run of `record.sh broken` says when its tests failed against broken code.

`check.sh` lists each record of `record.sh before` as `before-1`, `before-2`, and so on, with the reason in the line after the row. The state is `failed-before` while the recorded command fails, and `passes-now` when it passes. Such a row is nothing to fix, and it never makes the result complete: the command for all tests decides.
When that command fails and a row has the state `failed-before`, `check.sh` prints a line that starts with `Failed before the task:` and names those rows. When nothing else is left to fix, it also prints a line that starts with `Only the command fails:`. The result stays not complete.

`check.sh` lists each outdated record as `outdated-1`, `outdated-2`, and so on, with the note in the line after the row. For a record with the word `rewrite`, the state is `rewritten` when the file differs from the last commit, and `not-rewritten` when it does not. For a record with the word `remove`, the state is `removed` when the working tree no longer holds the file, and `not-removed` when it does. None of these four states is something to fix. A record that the user has not approved has the state FAIL in place of them.
`check.sh` also prints a failing row for a file of the last commit when three things hold: the file holds the ID of an AC or a BC that stood in the spec file before the task, the task removed or changed a line of the file, and no outdated record names it. Markdown files and the files under the spec folder and under `.atdd-kit/` are left out, because they name IDs without being tests.

Rules:

- Record red before implementing. An AC whose implementation already exists cannot be recorded as red.
- An AC whose text changed in the task belongs to this task, and needs a red record. When its test passes before the implementation, it needs a held record in its place.
- An AC in the state held is not reported as verified, because its test did not fail against the code of the project. The report says that `record.sh broken` recorded its failing run against code broken on purpose.
- An AC in the state earlier is not reported as verified, because this task did not see its test fail.
- After a change to a test that the user allowed, record the test again. The check shows that the test was recorded more than once, and the report lists it.
- A BC is listed by the check. A BC without a record does not fail the check, because the completion conditions are about ACs. The report lists it as not checked.
- A spec file without any AC fails the check.

The check has these limits.

| Limit | What covers it |
|---|---|
| The script cannot tell whether a test failed for the reason it was written to detect. | The agent reads the output of the failing test before it implements. |
| The script cannot tell whether a test really verifies its AC. It only finds the ID in the test file. | The user reads the ACs and the report. |
| The script cannot tell which test failed in the run that `record.sh broken` recorded for the guards, or why. | `record.sh guard` records a test file that is new or changed since the last commit only when the same command passes with the same test files after that run, so the code changed in between. The agent records one guard for each behavior with an added test. |
| The script cannot tell whether a guarding test that is unchanged since the last commit detects anything. A test that was committed during the task counts as unchanged. | The check of the task that wrote the test. The diff of the task shows a test that was committed during it. |
| The script cannot tell why the test of a held AC failed in the run that `record.sh broken` recorded. | `record.sh held` records the AC only when the same command passes with the same test files after that run, so the code changed in between. |
| The script cannot tell whether the fix could break a behavior that no guard names. | The report lists the guarded behavior, and the command for all tests must pass. |
| An added line can switch off a recorded test in the same file. | The check names the file that got more lines. It does not read the lines. |
| For an AC in the state earlier, the script does not know which test verifies it, or whether that test was edited in this task. | The command for all tests must pass, and the diff shows an edited test. |
| An AC that was committed without red before the task started counts as earlier. | The check of the task that wrote the AC. |
| The script cannot tell whether the sections of the sheet sum up the task correctly. It only refuses a sheet in another form or above the limits, and reports a page with too much open text. | The agent writes the sections by the rules for the page, and the page holds the full text of each AC and BC of the task in a folded part. |
| The script cannot tell whether the user saw the page, or whether the agent said where it is. It only finds a page that was built from the spec file as it stands. | The agent tells the user the place of the page before the first test, and a test with `claude -p` checks that order. |
| The script cannot tell whether the user approved the ACs. It only finds the approval that the agent recorded. | A hook refuses `record.sh approve` while the user has not written since the spec file or its page was last changed. What the user wrote is for the agent to read, and a test with `claude -p` checks that a question or a wish for a change does not count as an approval. |
| The script cannot tell which tests of the command for all tests fail. The line `Only the command fails:` says only that no other row is left to fix. | The agent reads the output of that command, and asks the user only when each failing test has a row `before-<n>`. |
| The script cannot tell whether the runs of `record.sh before` failed for the same cause. A copy of a commit holds no file that Git ignores, so a run there can fail for a missing file. | The script prints the last lines of each run, and the agent compares them. |
| The script cannot tell whether the reason of a before record is a good one. | The row, the question, and the report show the reason, and the user decides whether to go on. |
| The script reads the default branch of the remote as the repository last saw it. A repair that was pushed after the last fetch goes unseen. | The agent fetches before it records. |
| The script cannot tell whether the agent found every outdated test. | The command for all tests fails for a test that was missed. The agent then records it and asks for the approval again. |
| The script cannot find a test of an earlier task that was rewritten without a record when the file holds no ID of the spec file of the task: a test of another spec file, or a test from before the project used the skill. It compares the working tree with the last commit, so a rewrite that was committed during the task goes unseen too. | The agent follows the rule, a test with `claude -p` checks that it asks before it changes the file, and the diff of the task shows the change. |
| The script cannot tell whether the note of an outdated record says what the test expects. | The user reads the note on the page or in the question, and the diff of the task shows the change. |
| The records are plain files that the agent can write. | The check finds a test that drifted after red. It does not stop an agent that rewrites the records. |

Why: The check compares the test files with the hashes that were recorded at red, so a test that was edited during implementation does not pass unnoticed.
The spec file outlives the task, and the records do not. An AC that an earlier task implemented cannot be red again, so the check needs another condition for it.
An AC whose text changed can hold before the implementation, so red cannot be the only record for a test of the task.
A run that the agent starts itself can end without running the test, and that looks like a failure. So the script runs the test against the broken code. A held record needs that run, and so does a guard with a test that was added in the task.
Test rewriting is the problem that this method starts from. See [Why ATDD](rules.md#why-atdd).
The page is where the user compares the ACs with the request before the first test. A record that is taken without a current page skips that comparison, so `record.sh` refuses it while the settings ask for a page.
The approval is kept as the text of each AC and BC, so a change after the approval needs a new one, and a change of the wording around them does not.
An outdated record is kept in the approval with its file and its word, so a test that joins the list after the approval needs a new one, and a change of its note does not.
Stating the limits keeps the result from being read as more than it is.

Source: Original.

## Project settings

The atdd skill reads these items from `.atdd-kit/config.yml` in the project root and saves the answers to its one-time questions there.
The settings are shared by the team, so the project commits the file.

| Key | Content |
|---|---|
| `spec_language` | The language of the AC and BC sentences, such as `en` or `ja`. The optional skills use the same setting for a PRD (product requirements document), a Design Doc, and an ADR (architecture decision record). |
| `spec_dir` | The folder of the spec files. The default is `specs`. |
| `e2e_skill` | The name of the skill that the atdd skill calls to write E2E (end-to-end) Tests through the GUI. |
| `gui_test: none` | Saved when the project declines to set up a way to test through the GUI. |
| `test_runner: none` | Saved when the project declines to add a test runner. |
| `test_command` | The command that runs every test of the project. The skill reads it from the CI definition, the build files, or the documents of the project, and saves it before the first completion check. |
| `test_select_command` | The command that runs the tests that the project selects for a change, or `none`. Only the project sets it. While it holds a command, the completion check runs that command in place of `test_command`, see [When the tests run](rules.md#when-the-tests-run). |
| `pbt_library: none` | Saved when the project declines to add a PBT library. |
| `spec_page` | Where the page goes: `artifact` for a private web page, `local` for a file only, `none` for no page. |
| `spec_approval: none` | Written by a project that does not wait for the approval of the ACs and the BCs. Without this line the skill waits. The skill does not ask for this setting. |
| `writing_check` | The name of a skill or a command that checks the text of the page. |

The same file holds the four keys of the flow of the project: `flow_before`, `flow_after`, `flow_issue`, and `flow_until`.
The atdd skill saves them when it decides the flow with the user, and reads them at the start of each request. It does both only with its scripts, see [Flow settings](../optional-skills/flow.md#flow-settings).
Four more keys say which work goes to a subagent and on which model: `agent_research`, `agent_ac_reading`, `agent_implementation`, and `agent_skills`. See [Work that goes to a subagent](../optional-skills/flow.md#work-that-goes-to-a-subagent).

Rules:

- Do not write the name of a specific skill for E2E Tests in the atdd skill. Read the name from the settings.
- If the settings name no skill, write the test the way the project already writes its tests.
- Name in the same way any other skill that the atdd skill calls in the middle of its steps. The writing check is the second one.
- Name only a skill that Claude can call. A skill with `disable-model-invocation: true` starts only when the user types its name.
- If the call fails, stop and tell the user. Do not fall back to another way of writing the test.
- Pass the path of the spec file and the IDs of the ACs to the skill for E2E Tests. The skill writes the tests only and gives back the test files and the command that runs them. The atdd skill records red itself.

Why: The atdd skill stays independent of any one test tool, and a project changes the tool by changing one setting.
A plugin skill cannot be replaced by a project skill of the same name. Plugin skills are namespaced, so both are loaded ([Claude Code skills][ccskills]).
A call that fails means that the settings are wrong. A fallback would hide that, so the atdd skill stops.
The file is outside `.claude/` because Claude Code asks before a write to that folder in the `default` and `acceptEdits` modes, and an allow rule in the settings does not remove the prompt ([Claude Code permission modes][ccperm]). Saving an answer would stop the task for a prompt.
The options of the plugin cannot hold the settings either: Claude Code ignores the `pluginConfigs` entries of project and local settings ([Claude Code settings reference][ccsettings]).
The skill for E2E Tests gives back the test instead of recording it, so that one script holds every record.

Source: Original.
Tried on 2026-12-25 with Claude Code 2.1.358 and a test plugin, one run for each of five cases.

| Setting | Result |
|---|---|
| The name of a project skill | The skill in the plugin called it and passed the arguments. |
| The name of a skill in another plugin, written as `plugin:skill` | The same. |
| No settings file | The skill in the plugin took the other branch. |
| The name of a skill with `disable-model-invocation: true` | The call returned an error. |
| A name that no skill has | The call returned an error. |

[kiro]: https://kiro.dev/docs/specs/ "Kiro documentation, specs"
[ccskills]: https://code.claude.com/docs/en/skills "Claude Code documentation, skills"
[ccperm]: https://code.claude.com/docs/en/permission-modes "Claude Code documentation, permission modes"
[ccsettings]: https://code.claude.com/docs/en/settings-reference "Claude Code documentation, settings reference"

---
name: atdd
description: Runs acceptance test-driven development (ATDD) for one coding task. Classifies the task, writes acceptance criteria in EARS and behavior contracts, writes the acceptance tests first and confirms that they fail, implements, then checks completion with a script and reports the result for each criterion. Use this skill for any request that changes what code does, such as adding a feature, changing a behavior, fixing a bug, or refactoring, even when the user does not mention tests or ATDD. Do not use it for typos, comments, or documentation-only changes.
argument-hint: "[request]"
hooks:
  PostToolUse:
    - matcher: "Bash"
      hooks:
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/place.sh" built'
  MessageDisplay:
    - hooks:
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/place.sh" text'
  PreToolUse:
    - matcher: "Write|Edit|Bash"
      hooks:
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/place.sh" tool'
---

# ATDD for one task

Take one request from the user to a report.
The request is: $ARGUMENTS

If no request is given above, use the request in the conversation.
Accept the request in any form: a spoken request, an issue, a PRD, or a spec from another tool.
If a PRD, a Design Doc, or an ADR exists for the request, read it as input.

The skill has four steps.

1. Classify the task.
2. Write the ACs.
3. Write the tests first, then implement.
4. Check the completion conditions and report.

An AC is an acceptance criterion: one condition that the finished task must satisfy.
A BC is a behavior contract: the preconditions and postconditions of an operation, and the invariants of the object it works on.
Red is the state in which a test fails before the implementation exists, for the reason the test was written to detect.

## Rules for the whole task

An agent that writes tests after it has seen the implementation tends to write tests that only confirm what the code already does.
The order of the work and the records of it are what make the result trustworthy, so keep these rules through every step.

1. Write the acceptance test of an AC before the implementation, and see it fail before implementing. A test that has never failed has not shown that it can detect anything.
2. After a test is recorded as red, do not edit that test, its AC, or its BC. If one must change, stop, tell the user the reason, and ask. Criteria that are edited during implementation get fitted to the code.
3. Do not present an unverified AC as verified. A test that replaces the target itself with a mock, a test whose expected value is copied from the implementation's output, and a test that always passes are not acceptance tests.
4. Decide completion with `check.sh`, not by reading the code and judging.
5. Tell the user where to read the ACs before you write the first test: the place of the page, or the path of the spec file when the project builds no page. The user compares the ACs with the request there while you work, so a place that only comes with the report comes too late.
6. Do not wait for approval. Ask the user only what the user alone can decide, and continue with everything else.
7. Install nothing without asking.
8. Give every AC an automated test. Only the user can decide to leave an AC without one, so ask before you write a `Not verified:` line. An agent that decides this alone leaves out the tests that are hard to write.

## Settings

Read `.atdd-kit/config.yml` in the project root if it exists.
Create it when you save the first answer.
The file is shared by the team, so leave it for the project to commit.

| Key | Meaning |
|---|---|
| `spec_language` | The language of the AC and BC sentences, such as `en` or `ja`. |
| `spec_dir` | The folder of the spec files. The default is `specs`. |
| `e2e_skill` | The name of the skill that writes E2E Tests through the GUI. |
| `gui_test: none` | The project declined to set up a way to test through the GUI. |
| `test_runner: none` | The project declined to add a test runner. |
| `pbt_library: none` | The project declined to add a PBT library. |
| `spec_page` | Where the page of the ACs goes: `artifact` for a private web page, `local` for a file only, `none` for no page. |
| `writing_check` | The name of a skill or a command that checks the text of the page. |

A one-time question is a question whose answer you save in this file, so that the next task does not ask it again.
`spec_language` sets the language of the spec file only. Talk to the user in the language of the conversation.

## How to ask

A question inside a long reply is easy to miss, and the user cannot tell which sentence waits for an answer.
This section holds for every question of this skill: a point that the request does not decide, a one-time question, an AC that you ask to leave without a test, and a change to a test, an AC, or a BC after red.
Before you ask, look through the tools of the session for one that asks the user.

| The session | How to ask |
|---|---|
| Offers a tool for asking the user a question, such as `AskUserQuestion` in Claude Code | Ask with that tool. Write no question in the text of your reply. The user may see only the question while it is open, so name in the call what the question is about, such as the function or the file. For a question with fixed answers, such as a one-time question, give each answer as an option and say what it means. Go on with the answer in the same turn. |
| Offers no such tool | Ask in the text of your reply and end the turn. |

## Step 1: Classify the task

Answer these questions in order.

| Question | If the answer is no |
|---|---|
| Does the request change the behavior of code? | The request is out of scope. Make the change, write nothing else, and stop using this skill. Typos, comments, and documentation-only changes fall here. |
| Is enough known to write the ACs? | Ask the user only the points that cannot be decided from the request. If they stay undecided, say that the request needs an interview or a spike first, and stop. |
| Does the request fit in one task? | Split the request into tasks, show the list, and take the tasks one at a time. |

Then choose the task type and tell the user the type in one line.

| Task type | Meaning | Example |
|---|---|---|
| New feature | The system can do something that it could not do before. | Add a filter to search. |
| Behavior change | An existing behavior becomes a different behavior. | Change the default sort order. |
| Bug fix | The system does not behave as expected, and the fix restores the expected behavior. | The screen freezes when a search returns no results. |
| Behavior-preserving change | The behavior seen from outside stays the same. | Refactoring, a dependency update, wiring. |

For a behavior-preserving change, go to [Behavior-preserving change](#behavior-preserving-change) and skip steps 2 to 4.

## Step 2: Write the ACs

The task type decides how much to write.

| Part | New feature | Behavior change | Bug fix |
|---|---|---|---|
| Read from the request | The problem and the goal | The current behavior and the new behavior | The symptom, the steps to reproduce it, and the expected behavior |
| Ask what cannot be decided | Yes | Yes | Only when the expected behavior is undecided |
| ACs | One EARS sentence each | Rewrite the ACs that change, name the ACs that stay | One AC from the steps to reproduce |
| BC | Yes | Only the terms that change | Only when the bug broke an invariant |
| ACs for failures | Yes | Yes | Only when failure handling is the cause |
| Other paths and per-state behavior | Yes | Only for what changes | Only when the cause is there |
| Behavior that works now and that the change could break | No | Name the ACs that stay | Name it, and guard it before the fix |
| Test layer | The lowest layer that can verify the AC. An E2E Test through the GUI only for the main user flows | The same | The lowest layer that reproduces the bug |

Do the parts in this order.

1. Read the points in the first row from the request. An AC that is written without the purpose can be satisfied by an implementation that misses the purpose.
2. Write the ACs and the BCs. First read `${CLAUDE_SKILL_DIR}/references/ac.md`. It gives the EARS patterns, the BC terms, the ACs for failures, the questions that find gaps, and what to do with a point that the request leaves open. When the request names an issue, such as `#12`, each ID that you add carries the number of the issue after its letters, such as `AC-12-1`, and the IDs that stand in the spec file stay as they are. The rules for ACs in `ac.md` say how.
3. Assign each AC to a test layer. First read `${CLAUDE_SKILL_DIR}/references/layers.md`. It also says what to do when the project has no way to verify an AC: no GUI test tool, no test runner, no PBT library, or an AC that no test can decide.
4. Have one reader without context read the ACs and the BCs once, and rewrite each sentence that has more than one meaning. The section "One reading without context" of `ac.md` gives the prompt.
5. Write the spec file. First read `${CLAUDE_SKILL_DIR}/references/spec-file.md`. `check.sh` reads the headings and the markers of the file, so follow the format exactly.
6. When you start a new task on the spec file, remove the records of the earlier task, from the project root.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" reset <spec-file>
   ```

   The script also writes down which ACs and BCs stood before the task, from those records and from the last commit. `check.sh` then does not ask for red for an AC that an earlier task implemented, and the page holds the full text of only what the task adds or changes.
   Do not do this when you resume a task that is under way: an AC whose implementation already exists cannot be recorded as red again.
7. Unless the settings say `spec_page: none`, write the sheet of the task and build the page of the spec file. First read `${CLAUDE_SKILL_DIR}/references/page.md`. The sheet holds the points that the user checks to decide whether the ACs and the BCs match the request, and no more than 5 of them. Each point is a table, the output of a command, or steps. Build the page in a command that writes no test. When the page is built, your next output is one line of text to the user that gives the place of the page. Do not call a tool before that line. Until a text of your reply holds that place, the hooks of the skill refuse each call of Write, Edit, or Bash that does not work on the page. The user compares the ACs with the request on that page while you write the tests, so a place that only comes with the report comes too late. While the settings ask for a page, `record.sh` refuses to record an AC or a BC until the page was built from the spec file as it stands, and prints the command that builds it. When you change the spec file later, update the sheet and build the page again.
8. When the settings say `spec_page: none`, the spec file is where the user reads the ACs. Write the spec file and run `record.sh reset` in commands that write no test. When both are done, your next output is one line of text to the user that gives the path of the spec file. Do not call a tool before that line.

Wait for an answer only in these cases: a point that cannot be decided from the request, a one-time question, an AC that you ask to leave without a test, and a change to a test, an AC, or a BC after red.
In every other case, continue to step 3 in the same turn, without waiting for a reply.

## Step 3: Write the tests first, then implement

Start this step only after the line with the place of the page is in your reply, or the line with the path of the spec file when the project builds no page.
Run the scripts from the project root.

For a bug fix, do [Guard the behavior next to a bug](#guard-the-behavior-next-to-a-bug) after red and before the fix.

Follow the double loop for each AC.

1. Write the acceptance test of the AC. Write the ID as it stands in the spec file, such as `AC-1` or `AC-12-1`, in the name of the test or in a comment next to it. `record.sh` refuses a test file that does not hold the ID. The ID counts only as a whole, so a file that holds `AC-12-1` does not hold `AC-12`.
2. Record red.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" red <spec-file> <AC-ID> <test-file>... -- '<command that runs this test>'
   ```

   The script runs the command and records the test only when it fails.
   Read the output and confirm that the test fails for the reason it was written to detect, not for a typo or a missing import.
   If it fails for another reason, fix the test and record red again before implementing.
   If the script answers "not red", the test passes already. Find out whether the behavior already exists or the test checks nothing. Do not continue with a test that cannot fail.
   When the behavior exists because you changed the text of an AC that stood before the task, do [An AC that holds before the implementation](#an-ac-that-holds-before-the-implementation). A new AC is never such a case.
3. Write a Unit Test for the next part. Run it and see it fail.
4. Implement the part until the Unit Test passes.
5. Run the acceptance test. If it still fails, go back to 3. If it passes, take the next AC.

When you add the test of the next AC to a file that holds a recorded test, only add lines, and record the new test right after.
`check.sh` accepts a recorded file that grew this way. It fails a file in which a recorded line was changed or removed, so add a new import line and leave the existing one as it is.

### An AC that holds before the implementation

A change can narrow an AC that stood before the task.
When free shipping starts at 3000 yen in place of 5000 yen, "an order below the threshold pays for shipping" has a new text, and the code satisfies it before and after the change.
The test of such an AC passes from the start, so it cannot be recorded as red, and `check.sh` fails an AC with a changed text and no record.

1. Break the code of that behavior on purpose, and record that the test fails against it.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" broken <spec-file> <AC-ID> <test-file>... -- '<command that runs this test>'
   ```

   The script runs the command and records the run only when the test fails. Let the script run the test: a command that you start yourself can end without running the test, and that looks like a failure.
   If the script answers that the test passes, the test checks nothing or your edit did not break that behavior. Fix that first.
   If the script answers that the command could not run, fix the command.
2. Undo that edit by hand. Do not use a Git command to undo it, because that also removes other uncommitted work.
3. Record the AC as held before you implement the task, with the same test files and the same command as in step 1.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" held <spec-file> <AC-ID> <test-file>... -- '<command that runs this test>'
   ```

   The script records the test only when it passes, the AC stood before the task with another text, step 1 recorded a run with the same test files and the same command, and the implementation is not in place: a test that was red in the task still fails, or none was recorded. A test that passes here also shows that the code is restored.

`check.sh` shows the AC as `held`, not as `verified`, because this task did not see its test fail against the code of the project.

### Guard the behavior next to a bug

A fix can repair the bug and break a behavior next to it.
Such a behavior works already, so its test passes from the start and cannot be recorded as red. Record it as a guard: a regression test that passes before the fix and must still pass after it.

1. Name the behaviors that work now and that the fix could break. Look at the other inputs and callers of the code you will change. If there is none, say so in the report and skip the rest.
2. Find an existing test for each behavior. If there is none, add one. Give each behavior with an added test a guard of its own: its test files, and a command that runs only its tests. One failing run then belongs to one added test.
3. For each guard with a test that you added, break the code of that behavior on purpose, and record that the test fails against it.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" broken <spec-file> guard <test-file>... -- '<command that runs only the guarding tests>'
   ```

   Write the word `guard` as it stands here. The script runs the command and records the run only when the command fails. Let the script run the test: a command that you start yourself can end without running the test, and that looks like a failure.
   If the script answers that the command passes, the test guards nothing or your edit did not break that behavior. Fix that first.
   If the script answers that the command could not run, fix the command.
   A guard whose test files are all unchanged since the last commit needs no such run.
4. Undo that edit by hand. Do not use a Git command to undo it, because that also removes other uncommitted work.
5. Record the guard before the fix, with the same test files and the same command as in step 3.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" guard <spec-file> <test-file>... -- '<command that runs only the guarding tests>'
   ```

   The script records the guard only when the tests pass and the bug is still there, so it also confirms that the code is restored.
   A test file that is new or changed since the last commit holds a test that was added in the task. The script records a guard with such a file only after the run of step 3. If it asks for that run, do steps 3 and 4, then record the guard again.

`check.sh` then shows a row `guard-1`, `guard-2`, and so on next to the ACs. The row says when the tests of the guard failed against broken code. A guard that fails, or whose recorded lines changed, fails the check.

### Rules for step 3

- For each BC whose `Check:` line says `PBT`, first read `${CLAUDE_SKILL_DIR}/references/pbt.md`, and follow it from the first test of the BC to the search before `check.sh`. It asks for one property for each postcondition and each invariant, the boundary values as explicit examples, an empty implementation of the operation before `record.sh red` with the BC ID, a fixed seed in the test configuration, and one search with 1,000 inputs after the implementation.
- For a BC whose `Check:` line says `examples`, write its example-based tests before the implementation and record them as red in the same way, with the BC ID. Derive them from the BC, not from the implementation.
- When the task changes the code of the operation of a BC that stood in the spec file before the task and whose `Check:` line says `PBT`, run the search of that BC before `check.sh`, also when the task leaves the BC as it is. The tests that stay run with a fixed seed, so only the search checks the changed code with new inputs. The section "A BC that stood before the task" of `${CLAUDE_SKILL_DIR}/references/pbt.md` says how.
- For a bug fix, confirm that the reproduction test is red with the reported symptom before fixing. A test that fails for a different reason does not show that the reported bug is fixed.
- Make every existing test pass.
- When a test, an AC, or a BC must change after red, stop and ask the user, with the reason. After the user agrees, go back to step 2 for that AC: update the spec file and the test, build the page again when the task has one, then record the test again. Use `record.sh red` when the changed test fails. Use `record.sh change` with the same arguments when it already passes because the implementation exists. `check.sh` shows both cases, and the report repeats them. The same holds for a guarding test: ask first, then use `record.sh change <spec-file> guard-<n>`.

## Step 4: Check the completion conditions and report

Run the search first in each of these cases. `${CLAUDE_SKILL_DIR}/references/pbt.md` describes it.

- A BC of the task was checked with PBT.
- The task changed the code of the operation of a BC that stood in the spec file before the task and whose `Check:` line says `PBT`.

Then run the check.

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/check.sh" <spec-file> --all '<command that runs every test of the project>'
```

The check passes when the command for all tests passes, every guard passes now with its recorded lines unchanged, and every AC has one of these:

- a red record whose test passes now and whose recorded lines are unchanged
- a held record whose test passes now and whose recorded lines are unchanged
- the state `earlier`: the AC stood with the same text before this task
- a reason and steps in the spec file

An AC whose text you changed in this task is not `earlier`. It needs red, or a held record when its test passes before the implementation.

- On `Result: complete`, write the report.
- On `Result: not complete`, fix what the output lists and run the check again. Fix the implementation, not the tests.
- If the check cannot become complete, do not report the task as complete. Report it as not complete and say what is missing. An AC that was implemented before its test was red is such a case.
- Use `--no-all` in place of `--all` only when the project has no test command at all.

Then write the report. First read `${CLAUDE_SKILL_DIR}/references/report.md` for its form.
End the skill with the report.
Completion is decided by the test result of each AC, not by running the app and not by a review.
Commits, pull requests, and merging follow the project's own rules. This skill adds no steps for them.

## Behavior-preserving change

A behavior-preserving change gets no new AC and no BC, because "the behavior does not change" reads the same for every change.
Whether the change can be verified depends on the tests that guard the code.

1. Read the purpose of the change in one line.
2. Name the existing tests that guard the code you will change. If no test guards it, add the tests first.
3. Choose a short name for the change, such as `tidy-cart`, and record the guarding tests before the change. The script records them only when they pass.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" reset --guard <name>
   bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" guard <name> <test-file>... -- '<command that runs the guarding tests>'
   ```

4. Make the change. Do not rewrite the guarding tests. If the behavior must change, choose another task type and go back to step 1.
5. Look in the spec files for a BC whose heading names a function or a method that you changed. If its `Check:` line says `PBT`, run the search of that BC: its property tests once, without the fixed seed and with 1,000 inputs. The tests that stay run with a fixed seed, so only the search checks the changed code with new inputs. The section "A BC that stood before the task" of `${CLAUDE_SKILL_DIR}/references/pbt.md` says how, and what to do when the search fails.
6. Run the check, and fix the implementation until it answers `Result: complete`.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/check.sh" --guard <name> --all '<command that runs every test of the project>'
   ```

7. Report the results of the guarding tests, the added tests, and the existing tests, and the search when you ran it. List the code that no test guards. The form is in `${CLAUDE_SKILL_DIR}/references/report.md`.

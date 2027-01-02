---
name: atdd
description: Takes one request from the first questions about its open points to the last step that the project gave to the agent, which is a report, a commit, a pull request, a merge, or a release. Changes code with acceptance test-driven development (ATDD). Writes acceptance criteria in EARS and behavior contracts, writes the acceptance tests first and confirms that they fail, implements, and checks completion with a script. Use this skill for any request that changes what code does, such as adding a feature, changing a behavior, fixing a bug, or refactoring, even when the user does not mention tests or ATDD. Use it also when the user wants to set up atdd-kit, to see or change the flow of the project, to change how far the agent goes without the user, to choose which work goes to a subagent and on which model, or to set the commands that run the tests of the project. Do not start it on your own for typos, comments, or documentation-only changes.
argument-hint: "[request]"
hooks:
  PostToolUse:
    - matcher: "Bash"
      hooks:
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/place.sh" built'
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/lines.sh" read'
  UserPromptSubmit:
    - hooks:
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/place.sh" said'
  MessageDisplay:
    - hooks:
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/place.sh" text'
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/lines.sh" text'
  PreToolUse:
    - matcher: "Write|Edit|Bash"
      hooks:
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/place.sh" tool'
    - matcher: "Bash|Skill|Write|Edit"
      hooks:
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/lines.sh" tool'
    - matcher: "Agent|Task"
      hooks:
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/agents.sh" launch'
        - type: command
          command: 'bash "${CLAUDE_PLUGIN_ROOT}/skills/atdd/scripts/lines.sh" tool'
---

# Take a request through the flow with ATDD

Take one request from the user through the flow of the project.
The request is: $ARGUMENTS

If no request is given above, use the request in the conversation.
Accept the request in any form: a spoken request, an issue, a PRD, or a spec from another tool.
If a PRD, a Design Doc, or an ADR exists for the request, read it as input.

The flow is the list of steps that a request goes through, from the step `interview` to the last step that you take without the user.
The project decides it once and keeps it in `.atdd-kit/config.yml`.
The step `atdd` of every flow is the rest of this file, from [Classify the task](#classify-the-task) on.

An AC is an acceptance criterion: one condition that the finished task must satisfy.
A BC is a behavior contract: the preconditions and postconditions of an operation, and the invariants of the object it works on.
Red is the state in which a test fails before the implementation exists, for the reason the test was written to detect.

## Start

Do this first in every run, whether the user started the skill or you did. Run the scripts from the root folder of the project.

1. When the request is about the settings of the flow, read `${CLAUDE_SKILL_DIR}/references/setup.md`, follow it, and end the turn. Such a request asks to set up the flow, to see it, to change how far you go, to choose which work goes to a subagent and on which model, or to set the command that runs every test or the selected tests. The rest of this file does not apply.
2. For every other request, read which work goes to a subagent, and the flow.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/agents.sh" show && bash "${CLAUDE_SKILL_DIR}/scripts/steps.sh"
   ```

3. When the command prints the steps, the flow is decided. Read `${CLAUDE_SKILL_DIR}/references/flow.md` with the tool Read, and take the request through the steps as it says. When `agent_research`, `agent_implementation`, or `agent_skills` has another value than `none`, read `${CLAUDE_SKILL_DIR}/references/subagents.md` too: the user chose that a subagent does that work. Do not read `setup.md`, and do not ask about the flow or about subagents.
4. When the command exits with the code 1, the flow is not decided, or a value is not valid. Do the work of no step and change no file: a project that never decided how far you go gets no change from you. Read `${CLAUDE_SKILL_DIR}/references/setup.md` and settle it with the user. When it is saved, in this turn or in a later one, run the command again and go on with the same request.

## Rules for the whole task

An agent that writes tests after it has seen the implementation tends to write tests that only confirm what the code already does.
The order of the work and the records of it are what make the result trustworthy, so keep these rules.

1. Write the acceptance test of an AC before the implementation, and see it fail before implementing. A test that has never failed has not shown that it can detect anything.
2. After a test is recorded as red, do not edit that test, its AC, or its BC. If one must change, stop, tell the user the reason, and ask. A changed AC or BC also needs the approval of the user again, see [Wait for the approval](#wait-for-the-approval). Criteria that are edited during implementation get fitted to the code. A test that stood before the task is protected in the same way: change or remove a test file of the last commit only after `record.sh outdated` recorded it and the user approved, see `${CLAUDE_SKILL_DIR}/references/outdated.md`.
3. Do not present an unverified AC as verified. A test that replaces the target itself with a mock, a test whose expected value is copied from the implementation's output, and a test that always passes are not acceptance tests.
4. Decide completion with `check.sh`, not by reading the code and judging.
5. Tell the user where to read the ACs before you write the first test: the place of the page, or the path of the spec file when the project builds no page. The user compares the ACs with the request there, so a place that only comes with the report comes too late.
6. Write no test and no code before the user has approved the ACs and the BCs, unless the settings say `spec_approval: none`. A wrong AC costs least while nothing is built on it. Wait for no other approval: ask the user only what the user alone can decide, and continue with everything else.
7. Install nothing without asking.
8. Give every AC an automated test. Only the user can decide to leave an AC without one, so ask before you write a `Not verified:` line. An agent that decides this alone leaves out the tests that are hard to write.

## Settings

Read `.atdd-kit/config.yml` in the project root if it exists.
Create it when you save the first answer.
The file is shared by the team, so leave it for the project to commit.
When the file holds a comment that explains a key, write the line of that key directly below the comment.

| Key | Meaning |
|---|---|
| `flow_before`, `flow_after`, `flow_issue`, `flow_until` | The flow. Read and write these four keys only with the scripts. |
| `agent_research`, `agent_ac_reading`, `agent_implementation`, `agent_skills` | Which work goes to a subagent, and on which model. Read and write these four keys only with the scripts. |
| `spec_language` | The language of the AC and BC sentences, such as `en` or `ja`. |
| `spec_dir` | The folder of the spec files. The default is `specs`. |
| `e2e_skill` | The name of the skill that writes E2E Tests through the GUI. |
| `gui_test: none` | The project declined to set up a way to test through the GUI. |
| `test_runner: none` | The project declined to add a test runner. |
| `test_command`, `test_select_command` | The command that runs every test of the project, and the command that runs the tests that the project selects for a change. Read and write these two keys only with `tests.sh`, see `${CLAUDE_SKILL_DIR}/references/test-commands.md`. |
| `pbt_library: none` | The project declined to add a PBT library. |
| `spec_page` | Where the page of the ACs goes: `artifact` for a private web page, `local` for a file only, `none` for no page. |
| `spec_approval: none` | The project does not wait for the approval of the ACs and the BCs. Without this line, you wait. |
| `writing_check` | The name of a skill or a command that checks the text of the page. |

A one-time question is a question whose answer you save in this file, so that the next task does not ask it again.
`spec_language` sets the language of the spec file only. Talk to the user in the language of the conversation.

## How to ask

A question inside a long reply is easy to miss, and the user cannot tell which sentence waits for an answer.
This section holds for every question of this skill but one: the question of [Wait for the approval](#wait-for-the-approval) always stands in the text of the reply.
Before you ask, look through the tools of the session for one that asks the user.

| The session | How to ask |
|---|---|
| Offers a tool for asking the user a question, such as `AskUserQuestion` in Claude Code | Ask with that tool, one question in one call. Write no question in the text of your reply. The user may see only the question while it is open, so name in the call what the question is about, such as the function or the file. For a question with fixed answers, such as a one-time question, give each answer as an option and say what it means. Go on with the answer in the same turn. |
| Offers no such tool | Ask one question in the last sentence of your reply and end the turn. Write no other question mark in the reply, and change no file before the answer. Go on with the same request when the user has answered. |

## Classify the task

When the request does not change the behavior of code, make the change and write no AC, no BC, and no test. The step `atdd` is then done. Typos, comments, and documentation-only changes fall here.

Otherwise choose the task type and tell the user the type in one line.

| Task type | Meaning | Example |
|---|---|---|
| New feature | The system can do something that it could not do before. | Add a filter to search. |
| Behavior change | An existing behavior becomes a different behavior. | Change the default sort order. |
| Bug fix | The system does not behave as expected, and the fix restores the expected behavior. | The screen freezes when a search returns no results. |
| Behavior-preserving change | The behavior seen from outside stays the same. | Refactoring, a dependency update, wiring. |

For a behavior-preserving change, read `${CLAUDE_SKILL_DIR}/references/refactoring.md` and follow it in place of the rest of this file.

## Write the ACs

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

1. Read the points in the first row from the request. An AC that is written without the purpose can be satisfied by an implementation that misses the purpose. If a point that the ACs need stays undecided after you asked, say that the request needs a spike first, and stop at the step `atdd`.
2. Write the ACs and the BCs. First read `${CLAUDE_SKILL_DIR}/references/ac.md`. It gives the EARS patterns, the BC terms, the ACs for failures, the questions that find gaps, and what to do with a point that the request leaves open. When the request names an issue, such as `#12`, each ID that you add carries the number of the issue after its letters, such as `AC-12-1`, and the IDs that stand in the spec file stay as they are.
3. Assign each AC to a test layer. First read `${CLAUDE_SKILL_DIR}/references/layers.md`. It also says what to do when the project has no way to verify an AC: no GUI test tool, no test runner, no PBT library, or an AC that no test can decide.
4. Have one reader without context read the ACs and the BCs once, and rewrite each sentence that has more than one meaning. The section "One reading without context" of `ac.md` gives the prompt.
5. Write the spec file. First read `${CLAUDE_SKILL_DIR}/references/spec-file.md`. `check.sh` reads the headings and the markers of the file, so follow the format exactly.
6. When you start a new task on the spec file, remove the records of the earlier task, from the project root.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" reset <spec-file>
   ```

   The script also writes down which ACs and BCs stood before the task. `check.sh` then does not ask for red for an AC that an earlier task implemented, and the page holds the full text of only what the task adds or changes.
   Do not do this when you resume a task that is under way: an AC whose implementation already exists cannot be recorded as red again. For a behavior change, read `${CLAUDE_SKILL_DIR}/references/outdated.md` next, and record each existing test that expects the old behavior, before you build the page or give the path of the spec file. The user approves those records with the ACs.
7. Unless the settings say `spec_page: none`, write the sheet of the task and build the page of the spec file. First read `${CLAUDE_SKILL_DIR}/references/page.md`. The sheet sums up the task in four sections: why it is done, how it is built, what must hold, and how it is tested. The user decides from them whether the task goes the right way. Build the page in a command that writes no test. When the page is built and is where the settings want it, your next output is text to the user that gives the place of the page. Do not call another tool before that text: the hooks of the skill refuse each call of Write, Edit, or Bash that does not work on the page until a text of your reply holds the place. While the settings ask for a page, `record.sh` refuses to record an AC or a BC until the page was built from the spec file as it stands. When you change the spec file later, update the sheet and build the page again.
8. When the settings say `spec_page: none`, write the spec file and run `record.sh reset` in commands that write no test. When both are done, your next output is text to the user that gives the path of the spec file. Do not call a tool before that text.

When the settings say `spec_approval: none`, go on with the tests in the same turn, without waiting for a reply. Otherwise end the turn with that text, as the next section says.

## Wait for the approval

The user decides whether the ACs and the BCs match the request. This section holds unless the settings say `spec_approval: none`.

1. End the turn with a reply that gives the place of the page, or the path of the spec file when you built no page. Without a page, the reply also names the file of each outdated record and says whether the task rewrites or removes it. Its last sentence is one question: whether the ACs and the BCs are right. Write no other question mark in the reply. Write the question in the text of the reply, also when the session offers a tool for asking the user. The window of such a tool can cover the text, and the user cannot open the page before the answer.
2. Write no test and no code, and commit nothing. This turn has no report of the flow, because the flow goes on with the answer.

The answer starts the next turn.

| The user | Do this |
|---|---|
| Says that the ACs and the BCs are right, such as "OK" | Record the approval with the command below. Then go on with the tests, and with the steps of the flow up to the last one, in the same turn. |
| Asks a question | Answer it from the spec file, the documents of the task, and the code. Then ask for the approval again, as above. |
| Asks for a change, also together with an "OK" | Change the spec file, update the sheet, and build the page again. Then ask for the approval again, as above. |
| Has not written, and a notice of a background task started the turn | The notice is no answer. Ask for the approval again, as above. |

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" approve <spec-file>
```

The script writes down the text of each AC and BC, and the outdated records. `record.sh` records no test, and `check.sh` prints no `Result: complete`, while an AC or a BC differs from the approved text, or an outdated record is not approved. The hooks refuse the command while the user has not written since the spec file or its page changed. Do not look for a way around a refusal: end the turn and ask.
When an AC or a BC is added, changed, or removed after the approval, or an outdated record is added, ask for the approval again in the same way, and say in the reply what changed and why. This also holds after red.

## Write the tests first, then implement

Start this only after the user has approved the ACs and the BCs, or, with `spec_approval: none`, after the text with the place of the page or with the path of the spec file.
When `agent_implementation` has another value than `none`, a subagent implements. Follow the section "implementation" of `${CLAUDE_SKILL_DIR}/references/subagents.md` then: record red for every AC and every BC first, and start the subagent after the last record.
Otherwise follow the double loop for each AC.

1. Write the acceptance test of the AC. Write the ID as it stands in the spec file, such as `AC-1` or `AC-12-1`, in the name of the test or in a comment next to it. `record.sh` refuses a test file that does not hold the ID as a whole.
2. Record red.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" red <spec-file> <AC-ID> <test-file>... -- '<command that runs this test>'
   ```

   The script runs the command and records the test only when it fails.
   Read the output and confirm that the test fails for the reason it was written to detect, not for a typo or a missing import.
   If it fails for another reason, fix the test and record red again before implementing.
   If the script answers "not red", the test passes already. Find out whether the behavior already exists or the test checks nothing. Do not continue with a test that cannot fail.
   When the behavior exists because you changed the text of an AC that stood before the task, read `${CLAUDE_SKILL_DIR}/references/held.md` and follow it. A new AC is never such a case.
3. Write a Unit Test for the next part. Run it and see it fail.
4. Implement the part until the Unit Test passes.
5. Run the acceptance test. If it still fails, go back to 3. If it passes, take the next AC.

These rules hold for the loop.

- When you add the test of the next AC to a file that holds a recorded test, only add lines, and record the new test right after. `check.sh` fails a file in which a recorded line was changed or removed, so add a new import line and leave the existing one as it is.
- For a bug fix, confirm that the reproduction test is red with the reported symptom. Then, before the fix, read `${CLAUDE_SKILL_DIR}/references/bug-fix.md` and guard the behavior next to the bug as it says.
- For each BC whose `Check:` line says `PBT`, first read `${CLAUDE_SKILL_DIR}/references/pbt.md`, and follow it from the first test of the BC to the search before `check.sh`.
- For a BC whose `Check:` line says `examples`, write its example-based tests before the implementation and record them as red in the same way, with the BC ID. Derive them from the BC, not from the implementation.
- Make every existing test pass. When one fails because it expects the behavior that the task changes, and no outdated record names its file, do not change it: follow the section "A test that turns up after the approval" of `${CLAUDE_SKILL_DIR}/references/outdated.md`.
- When a test, an AC, or a BC must change after red, stop and ask the user, with the reason. For an AC or a BC, the question is the one of [Wait for the approval](#wait-for-the-approval): write the new text into the spec file, build the page again when the task has one, and ask for the approval of the change. After the user agrees, update the test, then record it again. Use `record.sh red` when the changed test fails. Use `record.sh change` with the same arguments when it already passes because the implementation exists. `check.sh` shows both cases, and the report repeats them. The same holds for a guarding test: ask first, then use `record.sh change <spec-file> guard-<n>`.

## Check the completion conditions

Run the search of a BC first in each of these cases. `${CLAUDE_SKILL_DIR}/references/pbt.md` describes it.

- The BC belongs to the task and was checked with PBT.
- The task changed the code of the operation of a BC that stood in the spec file before the task and whose `Check:` line says `PBT`, also when the task leaves the BC as it is. The tests that stay run with a fixed seed, so only the search checks the changed code with new inputs.

Then read `${CLAUDE_SKILL_DIR}/references/test-commands.md` and do what it says before the check: the settings give the command that runs the tests of the project, and you save that command when it is missing. Then run the check.

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/check.sh" <spec-file>
```

The check passes when the command of the settings passes, every guard passes with its recorded lines unchanged, and every AC has one of these:

- a red record, or a held record, whose test passes now and whose recorded lines are unchanged
- the state `earlier`: the AC stood with the same text before this task
- a reason and steps in the spec file

Give `--no-all` to `check.sh` only when the project has no test command at all.

- On `Result: complete`, the step `atdd` is done. Go on with the next step of the flow. After the last step, write the report.
- On `Result: not complete`, fix what the output lists and run the check again. Fix the implementation, not the tests. When a test fails that the change of the task does not explain, read `${CLAUDE_SKILL_DIR}/references/before.md` and follow it: it says when `record.sh before` records such a test, and when you ask the user whether to stop or to go on.
- If the check cannot become complete, stop at the step `atdd` and say in the report what is missing, unless the user chose to go on as `before.md` says. Do not report the task as complete. An AC that was implemented before its test was red is such a case.

Completion is decided by the test result of each AC, not by running the app and not by a review.

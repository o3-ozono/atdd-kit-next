# The report

Read this file before you write the report of the run.
The first line of the report and the line of each step of the flow come first, see `flow.md`. The parts below follow them. Write them in the language of the conversation.

A report that mixes verified and unverified items reads as if everything was verified.
Keep the two apart, and copy the states from the output of `check.sh` without raising any of them.

## Form

Use these parts in this order. Leave out a part that has nothing to say, except the first two.
Add no part for assumptions or for points that you decided yourself. A point that the request left open was settled with the user before the ACs were written.

1. Result. One or two lines: the task type, the feature, and the last line of `check.sh` (`complete` or `not complete`). If no AC was verified by a test, say so here.
2. Result for each AC. One row for each AC: the ID, the AC in a few words, the layer, and the state from `check.sh`.
3. Guarded behavior, for a bug fix. One line for each `guard-<n>`: the behavior, its state, and either "existing test" or "added, and `record.sh broken` recorded its failing run against code that you broke on purpose". Write the second only for a guard whose row in the output of `check.sh` says `failed against broken code`. If you found no behavior that the fix could break, say so.
4. The search, when the task ran it: a BC of the task was checked with PBT, or the task changed the code of the operation of a BC that stood before the task. One line: that the properties ran once with 1,000 inputs and without the fixed seed, and whether the run found a failure.
5. Not verified by tests. List each item with its reason:
   - each AC that is `not-verified`, with the steps for a person to verify it
   - each AC whose GUI layer was not verified, with the note that the wiring from the UI components and any logic in the UI layer are outside the check
   - each BC that is `no-record` or `not-verified`
   - the IDs that are `earlier`, in one line, with the note that this task did not see them red and that they count because the command of the completion check passes: every test, or the tests that the project selects
   - each ID that is `held`, with the note that its test passed before the implementation and that `record.sh broken` recorded its failing run against code that you broke on purpose
   - each BC that was checked with examples and not with PBT
   - that nobody read the ACs without context, or that the text of the page was not checked, when a step of the procedure could not run
6. Tests that changed after they were recorded. Each ID that `check.sh` marks with "red recorded N times", "changed after red", or "changed after it was recorded", the reason, and what the user answered.
7. The test commands. Copy each line of the table whose condition holds into the report, with the values of the run in the places of `<...>`. Keep the words of the line, in the language of the conversation, and do not put the line into other words.

   | Condition | Line of the report |
   |---|---|
   | You saved `test_command` in this task. | `Saved test_command: <command>` |
   | `check.sh` printed a line that starts with `All tests: not run (test_command:`. | `The completion check did not run every test. <command of test_command> is left to a later stage of the project: the pull request, or the main branch after the merge.` |
   | `check.sh` printed a line that starts with `Slow run:`. | `The run of every test took <seconds> seconds, longer than the limit of <limit> seconds. The project can set test_select_command to a command that selects the tests of the completion check, or to none to keep every test in it.` |

8. Tests that fail before the task, when `check.sh` printed a row `before-<n>`. Copy these from the output of `check.sh` as they stand, and do not put them into other words.
   - the line that starts with `Failed before the task:`, when `check.sh` printed one
   - each row `before-<n>`, and the line with its reason after it

   Then write one line with the answer of the user, when you asked the question of `before.md`: `The user chose to stop and to repair these tests first.` or `The user chose to go on while these tests fail.` Keep the words of the line, in the language of the conversation.

9. Existing tests that the task rewrote or removed, when `check.sh` printed a row `outdated-<n>`. Copy each such row and the line with its note from the output of `check.sh` as they stand. For a row with the state `not-rewritten` or `not-removed`, add one line that says why the file stays as it is.

For a task that is not complete, say what is missing and what would complete it.

## Behavior-preserving change

1. Result. The purpose of the change and the last line of `check.sh --guard`.
2. Tests. The guarding tests, the tests that were added before the change, and the result of the command that `check.sh` ran: every test, or the tests that the project selects. Add the lines of part 7, of part 8, and of part 9 of the form above.
3. The search, when the change edited the operation of a BC that is checked with PBT. One line: that the properties ran once with 1,000 inputs and without the fixed seed, and whether the run found a failure.
4. Code that no test guards. List the changed code that no test covers.

## Example

```markdown
New feature "bill-split": complete.

| ID | AC | Layer | State |
|---|---|---|---|
| AC-1 | Splits the total into shares that sum to the total | unit | verified |
| AC-2 | Rejects a count below 1 | unit | verified |
| AC-3 | Prints the shares from the command line | E2E Test (command) | verified |

Not verified by tests:
- BC-1 was checked with examples, not with PBT. The project has no PBT library (`pbt_library: none`).
```

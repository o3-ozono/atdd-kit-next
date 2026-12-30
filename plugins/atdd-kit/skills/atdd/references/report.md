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
   - the IDs that are `earlier`, in one line, with the note that this task did not see them red and that they count because all tests pass
   - each ID that is `held`, with the note that its test passed before the implementation and that `record.sh broken` recorded its failing run against code that you broke on purpose
   - each BC that was checked with examples and not with PBT
   - that nobody read the ACs without context, or that the text of the page was not checked, when a step of the procedure could not run
6. Tests that changed after they were recorded. Each ID that `check.sh` marks with "red recorded N times", "changed after red", or "changed after it was recorded", the reason, and what the user answered.

For a task that is not complete, say what is missing and what would complete it.

## Behavior-preserving change

1. Result. The purpose of the change and the last line of `check.sh --guard`.
2. Tests. The guarding tests, the tests that were added before the change, and the result of the command for all tests.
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

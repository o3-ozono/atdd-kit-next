# An AC that holds before the implementation

Read this file when `record.sh red` answers "not red" for an AC that stood before the task and whose text you changed.
Write the folder of this skill in the place of `${CLAUDE_SKILL_DIR}`, and run the scripts from the project root.

A change can narrow an AC that stood before the task.
When free shipping starts at 3000 yen in place of 5000 yen, "an order below the threshold pays for shipping" has a new text, and the code satisfies it before and after the change.
The test of such an AC passes from the start, so it cannot be recorded as red, and `check.sh` fails an AC with a changed text and no record.
Use the test as the last commit holds it. When its file has to change, record the file with `record.sh outdated` and get the approval of the user first, as `outdated.md` says: `check.sh` fails a test of an earlier task that lost a line without such a record.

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

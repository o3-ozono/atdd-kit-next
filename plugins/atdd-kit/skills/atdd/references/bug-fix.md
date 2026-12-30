# Guard the behavior next to a bug

Read this file for a bug fix, after the reproduction test is recorded as red and before the fix.
Write the folder of this skill in the place of `${CLAUDE_SKILL_DIR}`, and run the scripts from the project root.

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

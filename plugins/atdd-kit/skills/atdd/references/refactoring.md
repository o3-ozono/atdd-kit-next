# A behavior-preserving change

Read this file when the task type is a behavior-preserving change. It takes the place of the ACs, the double loop, and the check of `SKILL.md`.
Write the folder of this skill in the place of `${CLAUDE_SKILL_DIR}`, and run the scripts from the project root.

A behavior-preserving change gets no new AC and no BC, because "the behavior does not change" reads the same for every change.
Whether the change can be verified depends on the tests that guard the code.

1. Read the purpose of the change in one line.
2. Name the existing tests that guard the code you will change. If no test guards it, add the tests first.
3. Choose a short name for the change, such as `tidy-cart`, and record the guarding tests before the change. The script records them only when they pass.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" reset --guard <name>
   bash "${CLAUDE_SKILL_DIR}/scripts/record.sh" guard <name> <test-file>... -- '<command that runs the guarding tests>'
   ```

4. Make the change. Do not rewrite the guarding tests. If the behavior must change, choose another task type and go back to the section "Classify the task" of `SKILL.md`.
5. Look in the spec files for a BC whose heading names a function or a method that you changed. If its `Check:` line says `PBT`, run the search of that BC: its property tests once, without the fixed seed and with 1,000 inputs. The tests that stay run with a fixed seed, so only the search checks the changed code with new inputs. The section "A BC that stood before the task" of `pbt.md` says how, and what to do when the search fails.
6. Read `test-commands.md` and do what it says before the check. Then run the check, and fix the implementation until it answers `Result: complete`. When a test fails that the change does not explain, read `before.md` and follow it, with the name of the change in the place of the spec file.

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/check.sh" --guard <name>
   ```

7. Report the results of the guarding tests, the added tests, and the existing tests, and the search when you ran it. List the code that no test guards. The form is in `report.md`.

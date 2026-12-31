---
name: xcode-test
description: Runs the tests of an Xcode project or a Swift package with xcodebuild through a script that also checks whether the selected tests ran. xcodebuild exits with 0 when no test matches -only-testing, so its exit code alone does not show that a test passed. Use this skill each time you run tests with xcodebuild, such as XCTest, XCUITest, or Swift Testing for iOS or macOS, and each time another skill asks for the command that runs such a test, for example to record a failing test or to check that a task is complete. Do not use it to build without tests, to manage simulators, or to run swift test.
argument-hint: "[tests to run]"
---

# Run tests with xcodebuild

Run the tests that the user or the task asks for, and read the verdict from the script.
The request is: $ARGUMENTS

If no request is given above, take the tests from the conversation.

`xcodebuild` reports a success and exits with 0 when `-only-testing` matches no test.
A wrong name in the selection then looks like a passing test.
The script runs `xcodebuild`, reads the tests from the result bundle, and fails when a selected test did not run.

## Run the script

```bash
python3 "${CLAUDE_SKILL_DIR}/scripts/xcode_test.py" test -scheme <scheme> -destination '<destination>' '-only-testing:<target>/<suite>/<test>'
```

- Do not start `xcodebuild` with `test` or `test-without-building` yourself. Use the script for every test run, also for a single test and also when the rules of the project give a plain `xcodebuild` command. Keep the arguments of that command and replace the word `xcodebuild` with the script.
- The arguments are those of `xcodebuild`. Take the scheme, the destination, and the other options from the rules of the project. When the rules do not give the scheme, `xcodebuild -list` prints the schemes.
- Do not pass `-resultBundlePath`. The script gives each run a new path and prints it.
- Do not pipe the script into another command such as `tail`. The pipe hides the exit code, and the output is short.
- Use `test` after a change to the code. `test-without-building` runs the bundles of the last build, so it does not see the change. Use it only when nothing changed since a run of `test` or `build-for-testing`.
- When another skill asks for a test command, such as the command that `record.sh` or `check.sh` of the atdd skill runs, give the whole command with the script.

## Name the tests

| What to run | Value of `-only-testing` |
|---|---|
| A test target | `AppTests` |
| A class of XCTest or a suite of Swift Testing | `AppTests/CartTests` |
| A method of XCTest | `AppTests/CartTests/testTotal` |
| A function of Swift Testing | `AppTests/CartTests/total()` |
| A function of Swift Testing with parameters | `AppTests/CartTests/total(_:)`, with the labels of the parameters |
| A function of Swift Testing outside a suite | `AppTests/total()` |

- A function of Swift Testing needs its parentheses. Without them it matches nothing.
- Use the name of the function, not the name for display in `@Test("...")`.
- Put the option in single quotes, because the shell reads parentheses.
- Give the option once for each selection. The script checks each one.

## Read the output

| Line | Meaning |
|---|---|
| `Tests: <a> passed, <b> failed, <c> expected failures, <d> skipped` | The tests in the result bundle. |
| `Failed: <test>: <message>` | A test that failed, with its first message. |
| `Not run: <selection>` | No test of this selection ran: the name is wrong, each test of it was skipped, or the build failed. |
| `No test ran.` | The run says nothing about the code. |
| `xcodebuild exited with <code>.` | The exit code of `xcodebuild` when it is not 0. |
| A line with `error:` | The build failed at this place. |
| `Result bundle: <path>`, `Log: <path>` | The files of this run. Search the log for a detail, and do not print it as a whole. |
| `Result: passed` or `Result: failed` | The verdict. |

The script exits with 0 for `Result: passed` and with 1 for `Result: failed`.
It exits with 2 when it did not start `xcodebuild`, and says why.

- On `Not run:` with no build error, compare the selection with the table above and with the name in the test file, correct it, and run again. Do not report such a run as a pass.
- Do not take a run with `Not run:` as a test that fails before its implementation exists, unless the build failed because the test calls code that is still missing. A test with a wrong name fails in the same way after the implementation.
- A skipped test did not run. Tell the user which tests were skipped when they belong to the request.

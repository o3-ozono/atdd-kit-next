# Tests of an Xcode project

This file belongs to the [optional skills](README.md).

The skill `xcode-test` of the plugin `atdd-kit-ios` runs the tests of an Xcode project or a Swift package with `xcodebuild`.
Its script judges the result, because the exit code of `xcodebuild` does not say whether the selected tests ran.

## Contents

- [What the exit code hides](#what-the-exit-code-hides)
- [The verdict of the script](#the-verdict-of-the-script)
- [Connection to the atdd skill](#connection-to-the-atdd-skill)
- [How the script is tested](#how-the-script-is-tested)

## What the exit code hides

`xcodebuild` takes the tests to run with the option `-only-testing`.
The table shows runs of a small Swift package with Xcode 27.2 and the destination `platform=macOS`.

| Run | Exit code of `xcodebuild` | Tests in the result bundle |
|---|---|---|
| The selection names a class that does not exist | 0 | None |
| The selection names a function of Swift Testing without `()` | 0 | None |
| One of two selections matches nothing | 0 | The tests of the other one |
| The selected test skips itself | 0 | One skipped test |
| A test fails | 65 | The failed test |
| The code does not compile | 65 | None |

Source: Original, from runs made for this project. `tests/xcode-test-real.sh` repeats the second, the fifth, and the sixth run, and `tests/helpers/xcode-record.sh` records all but the first.

## The verdict of the script

- A run passes only when `xcodebuild` exits with 0, at least one test ran, no test failed, and a test ran for each selection.
- A skipped test did not run. A selection whose tests were all skipped fails the run.
- An expected failure ran. The script prints the number of expected failures apart from the passed tests.
- The result bundle and the log of a run go into a new folder in the folder for temporary files. The script does not take a path for the result bundle from the caller.
- The script prints the counts, the failed tests, and the selections that did not run. It leaves the output of `xcodebuild` in the log.
- The script does not start, copy, or remove a simulator.

Why: A wrong name in a selection looks like a pass otherwise, and each later run with the same command repeats the wrong pass.
A path that two runs share can show the result of the earlier run.
A long output invites the agent to shorten it with a pipe, and a pipe replaces the exit code.

Source: Original.
The manual page of `xcodebuild` (`man xcodebuild`, Xcode 27.2) gives the form `TestTarget[/TestClass[/TestMethod]]` for a selection, says that a list of selections can stand in a file given as `@` and a path, and says that `xcodebuild` exits with an error when the path of the result bundle already exists.
It does not say what happens when a selection matches nothing.

## Connection to the atdd skill

The atdd skill records a test as red, the state in which a test fails before the implementation exists, and later checks completion, both by the exit code of the test command.
It does not know this plugin. The agent gives the command with the script wherever the atdd skill needs a test command.

- A run with a selection that did not run also exits with 1. The skill tells the agent not to take such a run as red, unless the build failed because the test calls code that is still missing.

Why: The atdd skill serves projects in every language, so it holds no rule for one build tool.

Source: Original.

## How the script is tested

| Test | What stands in for Xcode | Where it runs |
|---|---|---|
| The verdict and the output of the script | A fake `xcodebuild` and a fake `xcrun` that print what the real ones printed | On each machine, and in CI |
| The same verdicts with the real commands | Nothing. The package builds for macOS and needs no simulator. | On a Mac with Xcode |
| The agent uses the script | Nothing. The test runs `claude -p`. | On a Mac with Xcode and Claude Code |

The fakes refuse each call that has no record, so a wrong argument fails the test.

Why: CI runs on Linux, which has no Xcode. The fakes alone would not show that a new Xcode changed its output, and the test with the real commands does.

Source: Original.

# Run the tests of an Xcode project and judge the result

Working file for this task. Delete it in the commit that completes the task.

## Background

`xcodebuild` takes the tests to run with `-only-testing`. When nothing matches, it runs no test, prints `** TEST EXECUTE SUCCEEDED **`, and exits with 0.
The atdd skill records and checks each acceptance test by the exit code of its command, so it takes such a run as a pass.

Measured with Xcode 27.2 on a Swift package with the destination `platform=macOS`:

| Run | Exit code of `xcodebuild` | Result bundle |
|---|---|---|
| `-only-testing` names a class that does not exist | 0 | 0 tests |
| `-only-testing` names a function of Swift Testing without `()` | 0 | 0 tests |
| Two selections, and one of them matches nothing | 0 | The tests of the other selection |
| `-only-testing` names a test that skips itself | 0 | 1 skipped test |
| A test fails, or the test process crashes | 65 | The test, with the result `Failed` |
| The code does not compile, or the scheme does not exist | 65 | 0 tests, and no list of tests |

`xcrun xcresulttool get test-results tests` prints the tests of a result bundle as a JSON tree.
Each test has a `nodeIdentifierURL`. The part of it from the test target on has the same form as the value of `-only-testing`, with percent-encoding.

## Goals and non-goals

The goal and the scope are in issue #107.
Starting, copying, and removing simulators, writing UI tests, tests for the web, and changes to `atdd-kit` are out of scope.

## Design

`docs/adr/0004-ios-parts-in-their-own-plugin.md` holds the decision to add the plugin.

```text
plugins/atdd-kit-ios/
  .claude-plugin/plugin.json
  skills/xcode-test/
    SKILL.md                 when to use the script, and how to read its output
    scripts/xcode_test.py    runs xcodebuild and judges the result
```

The script is the only part that touches Xcode. It has two connections to it.

| Connection | What passes |
|---|---|
| `xcodebuild` | The arguments of the caller, unchanged, and a `-resultBundlePath` that the script adds. |
| `xcrun xcresulttool get test-results tests` | The path of the result bundle in, the JSON tree out. |

Both are found through `PATH`, so a test can put a fake command in front of them.

The judgment is a function without any connection to Xcode. It takes the exit code of `xcodebuild`, the tests with their results, and the selections, and gives the verdict with its reasons.

The caller sees an exit code and a few lines.

| Exit code | Meaning |
|---|---|
| 0 | `xcodebuild` exited with 0, at least one test ran, no test failed, and a test ran for each selection. |
| 1 | Any other result of a run. |
| 2 | The script did not start `xcodebuild`, because its arguments cannot be used. |

The script writes the output of `xcodebuild` to a log file next to the result bundle, and prints the counts, the failed tests, the selections without a test that ran, and the places of both files.
Each run gets a new folder in the folder for temporary files of the system.

Tests on Linux use a fake `xcodebuild` and a fake `xcrun` that print output recorded from the real ones. The fakes refuse each call that they do not know.
One test runs the real commands on a small Swift package with the destination `platform=macOS`. It needs no simulator, and it prints SKIP where Xcode is missing.

## Alternatives

- A folder `bin/` in the plugin, which puts the script on the `PATH` of the Bash tool as a bare command. The [plugins reference](https://code.claude.com/docs/en/plugins-reference) says that claude.ai and Cowork do not install a plugin with this folder. The other plugins of this repository also call their scripts by the path of the skill.
- Reading the counts from the text that `xcodebuild` prints. XCTest and Swift Testing print their counts separately and in different forms, and the text does not say which selection matched nothing.
- `xcresulttool get test-results summary`. It gives the counts, but not the names of the tests that ran, so it cannot show a selection without a test.
- A script in Bash. It would need another tool to read JSON. Python 3 comes with the developer tools of Xcode.
- Passing the whole output of `xcodebuild` through. It is long, and an agent that shortens it with a pipe loses the exit code.

## Open points

There is none.

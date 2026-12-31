# xcode-test

The plugin `atdd-kit-ios` holds the skill `xcode-test`, which tells the agent how to run the tests of an Xcode project.
Its script runs the tests with `xcodebuild` and judges the result.
`xcodebuild` exits with 0 when no test matches the selection, so its exit code alone does not say whether the tests ran.

## Definitions

- The script is `plugins/atdd-kit-ios/skills/xcode-test/scripts/xcode_test.py`. A caller runs it as `python3 <path of the script> <arguments>`, where the arguments are those of `xcodebuild`, the command of Xcode that builds and tests a project.
- A run is one call of the script that starts `xcodebuild`. The script starts `xcodebuild` once in a run.
- The result bundle is the folder that `xcodebuild` writes to the path of its option `-resultBundlePath`. The command `xcrun xcresulttool get test-results tests --path <result bundle>` prints the tests of the bundle as JSON. The script can read the bundle when this command exits with 0 and prints JSON. A bundle that the script cannot read gives no test.
- The identifier of a test is the text that names the test in the option `-only-testing` of `xcodebuild`: the test target, the suites, and the test, joined with `/`. A test of XCTest has an identifier such as `AppTests/CartTests/testTotal`, and a test of Swift Testing has an identifier such as `AppTests/CartTests/total()` or `AppTests/CartTests/total(_:)`.
- A selection is one value that the arguments give to `-only-testing`, in the form `-only-testing:<value>` or in the form `-only-testing <value>`. When the value is `@` and a path, each line of that file that is not blank is a selection, and the value itself is none.
- A test belongs to a selection when its identifier is the selection, when its identifier starts with the selection followed by `/`, or when its identifier does not end with `)` and the selection is that identifier followed by `()`.
- The result of a test is the value that the result bundle gives for the test: `Passed`, `Failed`, `Skipped`, `Expected Failure`, or `unknown`. A test ran when its result is not `Skipped`. A test failed when its result is `Failed` or `unknown`.
- The output of the script is what it prints to standard output. The last line of the output is the last line that is not blank.
- `record.sh` is the script with which the atdd skill of the plugin `atdd-kit` records a test. `record.sh red <spec file> <ID> <test file> -- '<test command>'` runs the test command and records the test when the command exits with another code than 0.

## Acceptance criteria

### AC-107-1
WHEN `xcodebuild` exits with 0, one or more tests ran, no test failed, and for each selection a test that belongs to it ran, the script SHALL exit with 0 and print `Result: passed` as the last line of the output.

Layer: E2E Test (command)

### AC-107-2
IF `xcodebuild` exits with 0, the script can read the result bundle, and no test ran, THEN the script SHALL exit with 1, print the line `No test ran.`, and print `Result: failed` as the last line of the output.

Layer: E2E Test (command)

### AC-107-3
IF the script can read the result bundle and no test that belongs to a selection ran, THEN the script SHALL exit with 1 and print one line `Not run: <selection>` for each such selection, whatever the exit code of `xcodebuild` is and whether or not tests of other selections passed.

Layer: E2E Test (command)

### AC-107-4
IF one or more tests failed, THEN the script SHALL exit with 1 and print for each failed test one line `Failed: <identifier>: <message>`, where the message is the first line of the first failure message that the result bundle gives for the test, or one line `Failed: <identifier>` when the bundle gives no failure message for it.

Layer: E2E Test (command)

### AC-107-5
WHEN the script has read the result bundle, the script SHALL print the line `Tests: <a> passed, <b> failed, <c> expected failures, <d> skipped`, where `<a>` counts the tests with the result `Passed`, `<b>` the tests that failed, `<c>` the tests with the result `Expected Failure`, and `<d>` the tests with the result `Skipped`.

Layer: E2E Test (command)

### AC-107-6
WHEN the script starts `xcodebuild`, the script SHALL pass the arguments of the caller unchanged and in their order, followed by `-resultBundlePath` and a path in a folder that the script created for this run.

Layer: E2E Test (command)

### AC-107-7
WHEN `xcodebuild` has ended, the script SHALL print the lines `Result bundle: <path>` and `Log: <path>`, where the file at the path of the log holds everything that `xcodebuild` printed to standard output and to standard error.

Layer: E2E Test (command)

### AC-107-8
IF `xcodebuild` exits with a code other than 0, THEN the script SHALL exit with 1, print the line `xcodebuild exited with <code>.`, and print `Result: failed` as the last line of the output, also when no test failed.

Layer: E2E Test (command)

### AC-107-9
IF `xcodebuild` exits with a code other than 0 and the result bundle gives no test, THEN the script SHALL print each line of the log that contains the text `error:`, in the order of the log, and a line that stands in the log more than once only at its first place.

Layer: E2E Test (command)

### AC-107-10
IF `xcodebuild` exits with 0 and the script cannot read the result bundle, THEN the script SHALL exit with 1, print the line `The result bundle cannot be read.`, and print `Result: failed` as the last line of the output.

Layer: E2E Test (command)

### AC-107-11
IF no argument is exactly `test` or exactly `test-without-building`, or one argument is exactly `-resultBundlePath`, THEN the script SHALL exit with 2, start no `xcodebuild`, and print a message to standard error that names what is missing or what is not allowed.

Layer: E2E Test (command)

### AC-107-12
IF the arguments give `-only-testing` the value `@` and the path of a file that cannot be read, THEN the script SHALL exit with 2, start no `xcodebuild`, and print a message to standard error that holds that path.

Layer: E2E Test (command)

### AC-107-13
IF no folder of `PATH` holds a command `xcodebuild`, THEN the script SHALL exit with 2 and print a message to standard error that holds `xcodebuild`.

Layer: E2E Test (command)

### AC-107-14
WHERE Xcode is installed, WHEN the script runs the tests of a Swift package with the `xcodebuild` of Xcode, the script SHALL exit with 0 for selections whose tests pass, and with 1 for a selection that names no test, for a selection whose test fails, and for a package that does not compile.

Layer: E2E Test (command, with the `xcodebuild` of Xcode)

### AC-107-15
The marketplace definition `.claude-plugin/marketplace.json` SHALL list the plugin `atdd-kit-ios` with the source `./plugins/atdd-kit-ios`, and the folder `plugins/atdd-kit-ios/skills/` SHALL hold exactly one folder, `xcode-test`, with a file `SKILL.md` whose frontmatter gives the name `xcode-test`.

Layer: Unit Test

### AC-107-16
WHEN the user asks, in a session that has the plugin `atdd-kit-ios`, to run tests of a project whose `CLAUDE.md` says that its tests run with `xcodebuild`, the agent SHALL run the tests with the script and SHALL start no `xcodebuild` with the action `test` or `test-without-building` in another way.

Layer: E2E Test (claude -p)

### AC-107-17
WHEN the atdd skill of the plugin `atdd-kit` records a test as red, in a session that also has the plugin `atdd-kit-ios` and in a project whose `CLAUDE.md` says that its tests run with `xcodebuild`, the test command that the agent gives to `record.sh red` SHALL hold the path of the script.

Layer: E2E Test (claude -p)

## Behavior contracts

### BC-107-1 judge the result of a run
- Precondition: the exit code of `xcodebuild` is an integer, and each test has an identifier and a result.
- Postcondition: the last line of the output is `Result: passed` exactly when the exit code of `xcodebuild` is 0, one or more tests ran, no test failed, and for each selection a test that belongs to it ran. Otherwise it is `Result: failed`.
- Postcondition: the selections in the lines `Not run:` are exactly the selections to which no test that ran belongs, in the order of the arguments.
- Postcondition: the four counts of the line `Tests:` together equal the number of the tests in the result bundle.

Check: examples
ACs in range: AC-107-1, AC-107-2, AC-107-3, AC-107-4, AC-107-5, AC-107-8
ACs out of range: AC-107-10, AC-107-11, AC-107-12, AC-107-13

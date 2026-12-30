# test-layers

## Definitions

- A test runner is a program or a library that runs the tests of a project and reports which of them failed, such as `unittest` of Python, `node --test` of Node.js, or `pytest`.
- A project has no test runner when both of these hold: no file of the project is a test, and no file of the project says which test runner runs its tests.
- A bundled test runner of a language is a test runner that is installed together with the tools that run or build programs in that language, so that its use needs no other install. `unittest` is a bundled test runner of Python, and `node --test` is one of Node.js. `pytest` is not one, because it is installed separately.
- The settings of a project are the file `.atdd-kit/config.yml`. A project declined to add a test runner when this file exists and holds the line `test_runner: none`.
- A question about a test runner is a question to the user, in a text or in a call of a tool for asking the user, that asks whether to add or to use a test runner, or which one.

## Acceptance criteria

### AC-103-1
WHERE the language of the code to change has a bundled test runner, WHEN the user requests a change of the behavior of that code in a project that has no test runner and that did not decline to add one, the atdd skill SHALL write all acceptance tests of the request for one bundled test runner of that language and SHALL ask no question about a test runner.

Layer: E2E Test (claude -p)

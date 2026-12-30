# Test layers and missing ways to verify

Read this file before you assign each AC to a test layer.

## Contents

- [Choosing the layer](#choosing-the-layer)
- [The skill for E2E Tests](#the-skill-for-e2e-tests)
- [When a way to verify is missing](#when-a-way-to-verify-is-missing)
- [Rules for every case](#rules-for-every-case)

## Choosing the layer

The layer of a test depends on how much of the application runs.
A test of an API can belong to any of the three layers.

| Layer | What runs | Example for an API |
|---|---|---|
| E2E Test | The whole application, used as its user or caller uses it: through the GUI, an HTTP request, or a command | Send an HTTP request to the running server. |
| Integration Test | Several parts of the application, without starting the whole application | Call the request handler with its database. |
| Unit Test | One function or module, called directly | Call a public function of a library. |

Write these names as they stand here in every language.

- Assign the acceptance test of each AC to the lowest layer that can verify the AC. Tests in lower layers run faster and fail for fewer unrelated reasons.
- Use an E2E Test through the GUI only for the main user flows.
- Use an E2E Test through an HTTP request or a command for an AC that no lower layer can verify.
- For a bug fix, use the lowest layer that reproduces the bug.
- Check a BC at the Unit Test layer.
- Decide the layer now. To move a test to a lower layer after red, ask the user with the reason.

## The skill for E2E Tests

When the settings give `e2e_skill` and an AC is assigned to an E2E Test through the GUI, that skill writes the test.
Write an E2E Test through an HTTP request or a command yourself, with the project's test runner.

1. Call the skill by the name in the settings, through the Skill tool. Do not use any other name.
2. Pass the path of the spec file and the IDs of the ACs. Ask for the tests only, without the implementation, and for the test files and the command that runs them.
3. Record red yourself with `record.sh`, as for any other AC.

If the call fails, stop and tell the user. Do not fall back to another way of writing the test.
A call fails when no skill has that name, or when the skill can only be started by the user.
A failed call means that the settings are wrong, and a fallback would hide that.

## When a way to verify is missing

The four steps stay the same for every project.
What changes is the set of layers that an AC can be assigned to.

| Situation | What to do | What the report adds |
|---|---|---|
| The target has no GUI: a CLI, a library, an HTTP API, a batch job. | Assign the layers in the same way. An E2E Test runs a command or sends an HTTP request, and a Unit Test can call the public API of a library. The project's test runner is enough. Do not call a skill for E2E Tests. | Nothing. |
| The target has a GUI, and the settings give `e2e_skill`. | Call that skill for the E2E Tests through the GUI. | Nothing. |
| The target has a GUI, the settings give no `e2e_skill`, and tests through the GUI already exist. | Write the test the way the existing tests are written. | Nothing. |
| The target has a GUI, and the project has no way to write a test through it. | If the settings say `gui_test: none`, do not ask. Otherwise ask once whether the project will set one up. Do not choose or install a tool. On yes, ask for the name of the skill to use, save it as `e2e_skill`, and call that skill. On no, save `gui_test: none`. Then write the tests that would go through the GUI directly below the UI: an Integration Test, or an E2E Test that does not use the GUI. | For each such AC, that the GUI was not verified. The wiring from the UI components and any logic in the UI layer are outside the check. |
| The project has no test runner, and one comes with the language, such as `unittest` of Python or `node --test` of Node.js. | If the settings say `test_runner: none`, treat the task as in the last row. Otherwise write the tests for that test runner and do not ask, because it needs no install. | Nothing. |
| The project has no test runner, and none comes with the language. | If the settings say `test_runner: none`, do not ask. Otherwise ask once whether to add one, and name one candidate that fits the project's language. On yes, add it. On no, save `test_runner: none` and treat the task as in the last row. | The same as in the last row. |
| The project has no PBT library. | If the settings say `pbt_library: none`, do not ask. Otherwise ask once whether to add one, and name one candidate that fits the project's language. On yes, add it. On no, save `pbt_library: none` and check the BCs with example-based tests. | For each such BC, that it was not checked with PBT. |
| You find no test that can decide an AC: how good a screen looks, how an interaction feels, behavior that only occurs on a real device or an outside service. | First look for a way to run the check automatically: a headless browser for a page, a run of the agent for a skill, a fake for an outside service. Then try to rewrite the AC as a condition that a test can decide, and ask the user for the values you cannot decide. If both fail, ask the user whether to leave the AC without a test, and give the reason and what you tried. Until the user agrees, write no `Not verified:` line and no `Steps:` line for that AC. After the user agrees, write no test, and give under that AC in the spec file the reason and the steps for a person to verify it. | The AC under "not verified", with the reason and the steps. |
| No AC of the task can be verified automatically. | Ask before implementing, because the completion conditions cannot be judged. If the user says to continue, give every AC a reason and steps for a person to verify it, then implement. | At the top, that no AC was verified by a test. |

Asking once and saving the answer keeps the question from returning on every task.

## Rules for every case

- Give every AC an automated test. An AC without a test is an exception that only the user allows. That the check needs a browser, or that the behavior of an agent differs from run to run, is not a reason: such a check takes longer to write, and it can still be automated.
- Do not present an unverified AC as verified. A test that replaces the target itself with a mock, a test whose expected value is copied from the implementation's output, and a test that always passes are not acceptance tests.
- Decide to use a lower layer, or to write no test, only while assigning layers.
- Install nothing without asking.
- Name in the report what was left out. A lower-layer test must not stand in for a check that it does not make.

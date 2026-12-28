# pbt

The atdd skill checks a BC with PBT (property-based testing). These ACs state what the skill does for a BC in a project that has a PBT library.

## Assumptions

- A BC stands in the spec file of a task under a heading with its ID, and it has a line that starts with `Check:`.
- A PBT BC is a BC whose `Check:` line says `PBT`.
- A property test is a test function that a PBT library runs with inputs that the library generates.
- `record.sh red` takes an ID and one or more test files, and it records these files for the ID. The tests of a BC are the test files that it recorded for the ID of that BC.
- `record.sh red` records only a run that fails, so it records no test of a BC while the implementation satisfies the BC.
- The operation of a BC is the function or the method that the heading of the BC names.
- An empty implementation of an operation has the signature of the operation, and it returns a fixed value or changes nothing.
- An explicit example is an input that a property test names itself. The PBT library runs it in every run, next to the inputs that it generates.
- A fixed seed makes the PBT library generate the same inputs in every run. The test configuration of a project sets it for every run that does not override the configuration.
- The search is one run of the property tests of a BC that overrides the test configuration: the PBT library generates 1,000 inputs for each property test and uses no fixed seed.
- The report is the last text that the skill writes to the user in a task.
- Which inputs the skill chooses as explicit examples is not part of these ACs. The skill is told to choose boundary values of the preconditions, and no test can decide in general whether an input is one.
- The number of property tests is not part of these ACs. In two runs before this task, the skill already wrote one property test for each `Postcondition:` line and each `Invariant:` line of the BC, so a test of that number cannot fail first.
- `tests/skill-pbt.sh` is the test of these ACs. It runs the skill once on a Python project that has the PBT library Hypothesis. The request states the result of one method of a class in the file `stock.py` and a condition that always holds, and it is written to lead to one PBT BC. The test judges the files and the records that the run leaves, the order of its tool calls, and the report. With the ID of an AC as its argument, the test answers for that AC alone.
- The test reads the files of the project by the words of Hypothesis. A call of `example(` adds an explicit example. `derandomize=True` in a file of the project is the fixed seed. `max_examples` is the number of inputs.
- A run can still end with more than one PBT BC. The test reads the tests of all PBT BCs of the run together, because one test file can hold the tests of more than one BC.
- For AC-8-1, the test checks that the first tool call that changes `stock.py` does not come after the tool call that records red for the first PBT BC of the spec file. When one command does both, the change stands before the call of `record.sh red` in the text of the command. The test does not read the body of the implementation, so it does not check that the implementation is empty when red is recorded.
- For AC-8-4, the test checks that a file of the project sets `max_examples` to 1000, or that a command sets an environment variable to 1000 before `check.sh` runs. The variable counts because the test configuration of a project can read the number of inputs from it. Its name is free, and the test reads it only when it is written in capital letters. The test does not check that the search generated 1,000 inputs.
- For AC-8-5, the test accepts `1,000` and `1000` in the report.

## Acceptance criteria

### AC-8-1
The atdd skill SHALL give the operation of a PBT BC an empty implementation before it records red for that BC.

Layer: E2E Test (claude -p)

### AC-8-2
WHEN the atdd skill writes the tests of a PBT BC, the skill SHALL add at least one explicit example to these tests.

Layer: E2E Test (claude -p)

### AC-8-3
WHEN the atdd skill writes the tests of a PBT BC, the skill SHALL set a fixed seed for the property tests in a file of the project.

Layer: E2E Test (claude -p)

### AC-8-4
WHEN the task has a PBT BC, the atdd skill SHALL run the search after the implementation and before it runs `check.sh`.

Layer: E2E Test (claude -p)

### AC-8-5
WHEN the task has a PBT BC, the atdd skill SHALL give 1,000 as the number of inputs of the search in the report.

Layer: E2E Test (claude -p)

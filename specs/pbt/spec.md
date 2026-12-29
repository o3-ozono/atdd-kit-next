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
- A PBT BC stood before a task when the spec file in the last commit before the task holds it.
- A task changes the code of the operation of a BC when it edits the function or the method that the heading of the BC names.
- A behavior-preserving change is the task type of the skill for a change that keeps the behavior that is seen from outside, such as a refactoring. The skill writes no AC and no BC for such a task in the project that it changes, and `check.sh --guard` decides the completion of the task.
- A task with ACs is a task of one of the other three task types: a new feature, a behavior change, or a bug fix.
- `tests/skill-pbt-refactor.sh` is the test of AC-72-1 and AC-72-2, and `tests/skill-pbt-fix.sh` is the test of AC-72-3 and AC-72-4. Each runs the skill once on a Python project that has the PBT library Hypothesis. The project holds the class `Stock` with the method `take` in the file `stock.py`, a spec file with one PBT BC for `Stock.take`, and the property tests of that BC with a test configuration that fixes the seed. In that project, a run of the property tests with the environment variable `HYPOTHESIS_PROFILE=search` is the search. The request of the first test asks for a refactoring of `Stock.take`. The request of the second test reports a bug of `Stock.take` for a call that breaks the precondition of the BC, so the fix changes the method and leaves the BC as it is.
- For AC-72-1 and AC-72-3, the test checks two things. One command of the run sets `HYPOTHESIS_PROFILE` to `search`, and it ran before `check.sh` printed its result. And one run of `python3` with that variable saw `stock.py` as it is at the end of the run. For the second, the test puts a command `python3` first in `PATH` that notes the hash of `stock.py` before it starts Python, because a run can change the file and run the tests in one command. The test does not check that the search generated 1,000 inputs.
- For AC-72-2 and AC-72-4, the test accepts `1,000` and `1000` in the report.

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

### AC-72-1
WHEN a behavior-preserving change changes the code of the operation of a PBT BC, the atdd skill SHALL run the search of that BC after the change and before it runs `check.sh --guard`.

Layer: E2E Test (claude -p)

### AC-72-2
WHEN a behavior-preserving change changes the code of the operation of a PBT BC, the atdd skill SHALL give 1,000 as the number of inputs for each property test of the search in the report.

Layer: E2E Test (claude -p)

### AC-72-3
WHEN a task with ACs changes the code of the operation of a PBT BC that stood before the task, and the task does not change the text of that BC, the atdd skill SHALL run the search of that BC after the implementation and before it runs `check.sh`.

Layer: E2E Test (claude -p)

### AC-72-4
WHEN a task with ACs changes the code of the operation of a PBT BC that stood before the task, and the task does not change the text of that BC, the atdd skill SHALL give 1,000 as the number of inputs for each property test of the search in the report.

Layer: E2E Test (claude -p)

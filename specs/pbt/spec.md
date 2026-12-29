# pbt

The atdd skill checks a BC with PBT (property-based testing). These ACs state what the skill does for a BC in a project that has a PBT library.

## Definitions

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
- A PBT BC stood before a task when the spec file in the last commit before the task holds it.
- A task changes the code of the operation of a BC when it edits the function or the method that the heading of the BC names.
- A behavior-preserving change is the task type of the skill for a change that keeps the behavior that is seen from outside, such as a refactoring. The skill writes no AC and no BC for such a task in the project that it changes, and `check.sh --guard` decides the completion of the task.
- A task with ACs is a task of one of the other three task types: a new feature, a behavior change, or a bug fix.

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

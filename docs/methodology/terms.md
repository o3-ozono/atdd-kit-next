# Terms

[日本語](terms.ja.md)

This file belongs to the [methodology](README.md).

| Term | Meaning |
|---|---|
| ATDD | Acceptance test-driven development. The tests that decide completion are written before the implementation, and the implementation goes on until they pass. |
| Task | One unit of work that the atdd skill takes from a request to a report. |
| User | The person who asked for the task. |
| AC | Short for acceptance criteria. One AC is one condition that the finished task must satisfy, written as one sentence. |
| EARS | Easy Approach to Requirements Syntax. A set of sentence patterns for requirements. |
| BC | Behavior Contract. The preconditions and postconditions of an operation, and the invariants of the object that the operation works on. |
| PBT | Property-based testing. A test generates many inputs that satisfy a condition and checks that a property holds for every input. |
| Property | One statement about the result or the state that must hold for every input that satisfies the precondition. |
| Seed | The number that fixes the random choices of a PBT run. The same seed gives the same inputs. |
| Spec file | The file that holds the ACs and BCs of one feature. |
| Page | The HTML page that a script builds from a spec file and a sheet. It sums up a task for the user before the implementation: why, how it is built, what must hold, and how it is tested. |
| Section | One of the four parts of the page, with a number, a summary of 1 to 3 sentences, and folded details. |
| Sheet | The file in which the agent writes the sections of the page for one task. |
| Acceptance test | The test of one AC. It is the outer test of the double loop, and it can belong to any test layer. |
| Test layer | How much of the application a test runs. The layers are Unit Test, Integration Test, and E2E (end-to-end) Test, from low to high. |
| Unit Test | A test that calls one function or module directly. The inner test of the double loop is a Unit Test. |
| Integration Test | A test that runs several parts of the application together, such as a request handler and its database, without starting the whole application. |
| E2E Test | A test that starts the whole application and uses it as its user or caller does: through the GUI, an HTTP request, or a command. |
| Red | The state in which a test fails before the implementation exists, for the reason the test was written to detect. |
| Outdated test | A test file of the last commit that expects a behavior that the task changes. The task rewrites or removes it after the user has approved that. Commands and rows of the completion check say `outdated`. |
| Guard | A regression test that is recorded before a change. It passes before the change and must still pass after it. |
| Report | The message that ends the atdd skill. It gives the result for each AC. |
| PRD | Product requirements document. It gives the problem that a request solves, the goal, the non-goals, and what must not happen. |
| Design Doc | The document of the design of one task. It gives the boundaries that change and the options that lost. |
| ADR | Architecture decision record. It gives one decision, its context, and its consequences. |

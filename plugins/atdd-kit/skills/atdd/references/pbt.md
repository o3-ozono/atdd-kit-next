# Check a BC with PBT

PBT is property-based testing: a test generates many inputs that satisfy a condition and checks that a property holds for every input.
A property is one statement about the result or the state that must hold for every input that satisfies the preconditions.
Read this file before you write the tests of a BC whose `Check:` line says `PBT`, and before you run the search of a BC that stood before the task.

## Where PBT applies

- Check a BC at the Unit Test layer. Call a function or a module directly, not the GUI, a started application, or a real outside service. PBT runs a check hundreds of times, so it needs a target that is fast.
- When the operation uses an outside service or a database, put the computation and the state rules in a function without communication, and check that function with PBT. The acceptance tests of the ACs check the part that communicates.
- Use example-based tests in place of PBT only in two cases, and write `Check: examples` in the spec file: the project has no PBT library, or the term can only be checked by repeating the computation that the implementation makes.

## Write the properties

| Point | Rule |
|---|---|
| Source | Derive each property from the BC, not from the implementation. |
| Number | Write one property for each postcondition and each invariant, and one test for each property. Do not stop at the invariants. |
| Inputs | Generate the whole range that the preconditions allow. Set the range with the options of the generator, not with a filter that discards inputs. |
| Boundary values | Add the boundary values of the preconditions as explicit examples: zero, empty, the maximum, two values that are equal. |
| Library | Use the functions of the PBT library to generate inputs, to shrink a failing input, and to set the seed. Do not write your own. |

A property that is derived from the implementation compares the code with itself.
A property that checks only an invariant passes when the operation does nothing.
Random inputs can miss a boundary, and an explicit example cannot.

## Record red against an empty implementation

Before the implementation exists, every test fails, including one that checks nothing.
An empty implementation separates the two.

1. Give the operation an empty implementation: the right signature, and a result that is fixed or unchanged.
2. Run the properties and record red for the BC with `record.sh red`, with all test files of the BC and one command that runs them.
3. Read the output. At least one property must fail on its check, not on a missing name.
4. Note each property that passes against the empty implementation. After implementing, break one place in the code on purpose, see that property fail, and undo that edit by hand.

## Keep the tests repeatable, then search once

A test that stays in the project answers whether a change broke something. A random failure there stops a change that did not cause it.
The search has the other purpose, to find new failures, so it runs apart from the tests that stay.

- For the tests that stay in the project, fix the seed and keep the default number of inputs of the library. Put both in the test configuration of the project, so that one run can override them without an edit to a test.
- After implementing and before you run `check.sh`, run the search: the properties once, without the fixed seed and with 1,000 inputs. Use the override of the test configuration for that run.
- When the search fails, follow the next section. When it passes, go on to `check.sh`.
- Give the search in the report: the number of inputs, and whether it found a failure.

The way to fix the seed and to override it belongs to the library. Read its documentation for the names.
In Hypothesis, for example, a settings profile with `derandomize=True` fixes the seed, and a second profile with `max_examples=1000` that an environment variable selects is the search.

## A BC that stood before the task

The search also runs when a task changes the code of the operation of a BC that the spec file already held with `Check: PBT`.
The operation is the function or the method that the heading of the BC names.
This holds for every task type: a behavior-preserving change, a bug fix that leaves the BC as it is, and a task on another feature that edits the same function.
The tests that stay run with the fixed seed, so they check the changed code with the inputs that they used before. Only the search checks it with new inputs.

- Run the search after the change and before `check.sh`: the property tests of that BC once, without the fixed seed and with 1,000 inputs.
- Use the override that the test configuration of the project has. Read the property tests and the test configuration for its name.
- When the project has no override, add one to the test configuration before you record a test of the task, because a recorded file must not change after that.
- Give the search in the report: the number of inputs, and whether it found a failure.
- When the search fails, follow the next section. In a behavior-preserving change, first find out whether the code failed in the same way before the change. If it did, the search found a bug that was there before: tell the user, and do not fix it in the same task, because the fix changes the behavior.

## When a property fails

Decide first what is wrong.

| Finding | What to do |
|---|---|
| The input satisfies the preconditions and the result breaks the BC. | The code is wrong. Add the input that the library shrunk as an explicit example, record red again, and fix the code. |
| The input does not satisfy the preconditions. | The generator is wrong. After red, a change to the generator is a change to the test, so ask the user. |
| The BC does not say what should happen. | Ask the user. |

Do not narrow the generator, loosen the check, or delete the property to make a failure disappear.
Adding an explicit example only adds lines to the test, so it needs no answer from the user.

# Methodology

This document defines how the skills in this repository work and where each rule comes from.
The center is the atdd skill, which runs acceptance test-driven development (ATDD) for one task.
The skills around it (requirements, design, UI and state, running the app, review) are optional.
[optional-skills.md](optional-skills.md) defines them.

## How to read this document

Each group of rules ends with two paragraphs.

- "Why" gives the context and the reason for the rules.
- "Source" says where the rules come from, using the labels below.

| Label | Meaning |
|---|---|
| External | An outside source states the rule. The source is linked. |
| External parts | Outside sources state the parts. The way this project combines them is original. |
| Author's material | A talk or a column by this project's author states the rule. It explains the reasoning. It is not independent evidence. |
| Original | The rule is original to this project. No outside source states it. |

The [Sources](#sources) section lists every source and how far it was checked.

## Terms

| Term | Meaning |
|---|---|
| Task | One unit of work that the atdd skill takes from a request to a report. |
| User | The person who asked for the task. |
| AC | Acceptance criterion. One condition that the finished task must satisfy, written as one sentence. |
| EARS | Easy Approach to Requirements Syntax. A set of sentence patterns for requirements. |
| BC | Behavior Contract. The preconditions and postconditions of an operation, and the invariants of the object that the operation works on. |
| PBT | Property-based testing. A test generates many inputs that satisfy a condition and checks that a property holds for every input. |
| Property | One statement about the result or the state that must hold for every input that satisfies the precondition. |
| Seed | The number that fixes the random choices of a PBT run. The same seed gives the same inputs. |
| Spec file | The file that holds the ACs and BCs of one feature. |
| Page | The HTML page that a script builds from a spec file, for reading. |
| Acceptance test | The test of one AC. It is the outer test of the double loop, and it can belong to any test layer. |
| Test layer | How much of the application a test runs. The layers are Unit Test, Integration Test, and E2E Test, from low to high. |
| Unit Test | A test that calls one function or module directly. The inner test of the double loop is a Unit Test. |
| Integration Test | A test that runs several parts of the application together, such as a request handler and its database, without starting the whole application. |
| E2E Test | A test that starts the whole application and uses it as its user or caller does: through the GUI, an HTTP request, or a command. E2E stands for end-to-end. |
| Red | The state in which a test fails before the implementation exists, for the reason the test was written to detect. |
| Report | The message that ends the atdd skill. It gives the result for each AC. |

## Why ATDD

A coding agent that writes tests after it has seen the implementation can write tests that only confirm what the code already does.
Agents have also been observed making tests pass without solving the problem.

- [Baker et al. 2025][baker] describe a model that made tests pass trivially by changing the unit test files or the code that the tests depend on, and a model that wrote stubs in place of real implementations.
- The [Claude 3.7 Sonnet System Card][card] (section 6, "Excessive Focus on Passing Tests") reports that the model occasionally special-cased tests by "directly returning expected test values rather than implementing general solutions", and occasionally modified the failing tests. The report covers that one model.

Rules:

- Write the acceptance test before the implementation.
- Confirm that the acceptance test is red before implementing.
- Decide completion by the results of the acceptance tests. [Step 4](#step-4-check-the-completion-conditions-and-report) gives the exact conditions.
- Do not change a test to make it pass.

Why: A test that is written first and seen to fail first cannot be shaped to fit the implementation.
ATDD has been heavy for human teams.
[Hendrickson 2024][h24] writes that ATDD, as she described it in 2008, was "too heavyweight to be practical for most real world teams".
This project assumes that an agent can carry that cost.
No measurement supports the assumption yet.

Source: Author's material for the argument as a whole ([Talk][talk] slides 5 to 10, [Column][column]).
External for the observed agent behavior and for the weight of ATDD, as linked above.

## The atdd skill

### Scope

The atdd skill has four steps.

1. Classify the task.
2. Write the ACs.
3. Write the tests first, then implement.
4. Check the completion conditions and report.

![The four steps, what each one leaves behind, and when it waits for an answer](figures/steps.svg)

A one-time question whose answer goes into the settings also waits for an answer. See [Project settings](#project-settings).
So does the question whether an AC may stay without a test. See [When a way to verify is missing](#when-a-way-to-verify-is-missing).

Rules:

- Accept the request in any form: a spoken request, an issue, a PRD, or a spec from another tool.
- Take requirements as input, not ACs. Write the ACs and the BCs inside the atdd skill.
- Do not build a mechanism for plugging skills in upstream. Whatever runs upstream hands over a request, and the form does not matter.
- Work without any optional skill. If a PRD, a Design Doc, or an ADR exists, read it as input.
- Keep out of the atdd skill every step that a project can do in its own way. Requirements, design, UI design, and review belong to the optional skills.

Why: Projects settle requirements and design in different ways.
A skill that only runs ATDD can follow any of them, and a project can replace everything upstream of it.

Source: Original.

### Step 1: Classify the task

Ask the questions below in order.

| Question | If the answer is no |
|---|---|
| Does the request change the behavior of code? | The request is out of scope. Make the change and write nothing else. Typos, comments, and documentation-only changes fall here. |
| Is enough known to write the ACs? | Ask the user only the points that cannot be decided from the request. If they stay undecided, hand the request to an interview or a spike. Both are optional skills. |
| Does the request fit in one task? | Split the request into tasks and take them one at a time. Writing the list of tasks, and a PRD for the whole when one is needed, is the job of an optional skill. |

Then choose the task type.

| Task type | Meaning | Example |
|---|---|---|
| New feature | The system can do something that it could not do before. | Add a filter to search. |
| Behavior change | An existing behavior becomes a different behavior. | Change the default sort order. |
| Bug fix | The system does not behave as expected, and the fix restores the expected behavior. | The screen freezes when a search returns no results. |
| Behavior-preserving change | The behavior seen from outside stays the same. | Refactoring, a dependency update, wiring. |

![How the behavior changes in each of the four task types](figures/task-types.svg)

Why: The task type decides how much the atdd skill writes.
A request that changes no behavior gives an acceptance test nothing to check, so ACs for it only add cost.

Source: Original.
No study validates this four-way split.
The closest outside practice is [Kiro][kiro], which has Feature Specs and Bugfix Specs as separate kinds of spec.
The author's [Talk][talk] (slide 23) notes that this flow is too much for a simple landing page or a throwaway prototype.

### Step 2: Write the ACs

The [matrix](#what-each-task-type-requires) shows which parts of step 2 apply to each task type.

#### Read the purpose from the request

Read these points from the request before writing anything.

| Task type | Points to read |
|---|---|
| New feature | The problem and the goal. |
| Behavior change | The current behavior and the new behavior. |
| Bug fix | The symptom, the steps to reproduce it, and the expected behavior. |
| Behavior-preserving change | The purpose, in one line. |

Ask the user only the points that cannot be decided from the request.

Why: An AC that is written without the purpose can be satisfied by an implementation that misses the purpose.

Source: Original.

#### Write each AC as one EARS sentence

Use one of the EARS patterns.

| Pattern | Use it when | Form |
|---|---|---|
| Ubiquitous | The response always holds. | The `<system>` shall `<response>`. |
| Event-driven | Something happens. | When `<trigger>`, the `<system>` shall `<response>`. |
| State-driven | A state lasts. | While `<state>`, the `<system>` shall `<response>`. |
| Unwanted behaviour | An undesired situation occurs. | If `<trigger>`, then the `<system>` shall `<response>`. |
| Optional feature | The system includes a feature. | Where `<feature is included>`, the `<system>` shall `<response>`. |

Patterns can be combined: While `<state>`, when `<trigger>`, the `<system>` shall `<response>`.

Rules:

- Give each AC an ID, such as `AC-1`. When the request names an issue, put the number of the issue after the letters and count from 1 for that issue, such as `AC-12-1`. Give a BC its ID in the same way, such as `BC-12-1`.
- Never change an ID after it is given, also when a later task rewrites the sentence.
- If a file in the project defines the names of screens or states, read it and use those names in the ACs. Work without such a file when there is none.
- Split an AC that does not fit in one EARS sentence.
- For a behavior change, rewrite the ACs that change and name the ACs that stay.
- For a bug fix, turn the steps to reproduce into one AC. Name the behavior that works now and that the fix could break. It gets no AC, because its test cannot be red. See [Step 3](#step-3-write-the-tests-first-then-implement).
- For a behavior-preserving change, write no new AC. Name the existing tests that guard the code you will change. If no test guards it, add the tests first.

```text
AC-1 When the user adds an item to the cart, the system shall show the total price including tax.
AC-2 If the user adds more units than are in stock, then the system shall reject the addition and say that stock is short.
AC-3 If the user adds an item with the quantity 0, then the system shall reject the addition and say that the quantity must be 1 or more.
```

Why: A fixed pattern puts the condition, the actor, and the response into every AC.
An AC that says "the behavior does not change" reads the same for every change and adds no information.
Whether a behavior-preserving change can be verified depends on the tests that guard it.

Source: External for the patterns ([Mavin, EARS][mavin]).
The original paper is Mavin et al., "Easy Approach to Requirements Syntax (EARS)", RE 2009 ([DOI][earspaper]). It could not be opened, so nothing here relies on it.
Writing ACs in EARS is a choice of this project.
[Kiro][kiroreq] writes system behaviors in EARS in its requirements documents.
The rules for each task type are original.
The rules for IDs are original. A spec file lives across many tasks, and its tests and records name an AC by its ID. A number that restarts in each file, or an ID that changes with its sentence, would point a test at another AC. The number of the issue also leads from an AC back to the request that introduced it.

#### Write a BC for each operation

An AC and a BC describe the same operation in two ways. Neither is a part of the other.

![The range of a BC with the situations of AC-1 and AC-2 inside it and AC-3 outside it](figures/ac-bc.svg)

Each dot is one input: a quantity to add and a stock. The cart is empty at first.

| | AC | BC |
|---|---|---|
| Says | What happens in one situation. | What holds in every situation that satisfies the preconditions. |
| Number | One for each situation that matters. | One for each operation. |
| Checked with | One example, at the lowest layer that can verify it. | Many inputs, at the Unit Test layer. |

For each operation that the ACs touch, write three kinds of terms.

| Term | What it states |
|---|---|
| Precondition | What a call of the operation must satisfy. |
| Postcondition | What holds when the operation ends. |
| Invariant | What holds for the object before and after every operation. |

Rules:

- For a new feature, write the BC.
- For a behavior change, write only the terms that change.
- For a bug fix, write a BC only when the bug broke an invariant.
- For a behavior-preserving change, write no BC.
- The preconditions set the range of the BC. For each AC about the operation, write down whether its situation lies inside that range or outside it.
- An AC outside the range says what the system does with a call that the BC does not cover, such as an input that it rejects.
- An AC about something else has no BC.

```text
Operation: add an item to the cart
Precondition: the quantity is 1 or more.
Postcondition: the total equals the sum of price including tax times quantity over all items in the cart.
Invariant: no item in the cart has a quantity above its stock.
ACs in range: AC-1, AC-2
ACs out of range: AC-3
```

Why: An EARS sentence describes one situation.
A BC states what must hold for every input, and that is the form a property can check.
A BC that is written as a detail of one AC covers only the situation of that AC, and PBT then has nothing to vary.

Source: External parts.
The three kinds of terms come from [Meyer 1992][meyer].
Writing a BC next to the ACs, sorting the ACs by its range, and the name BC are original to this project.

#### Write ACs for failures

- For a new feature and for a behavior change, write ACs for the cases in which the operation fails. Use the unwanted behaviour pattern.
- For a bug fix, write one only when the handling of a failure is the cause.

Why: Failure handling that no AC names gets no acceptance test.

Source: External for the pattern. [Mavin][mavin] defines it for the required response to undesired situations.
Requiring failure ACs per task type is original.

#### Find gaps while writing

- List the other paths that reach the same outcome: another entry point, another role, another setting value. Decide for each path whether it needs an AC. If the project has a screen map, use its list of entry points.
- For an object that has states, write what the same trigger does in each state. If the project has a state table, check each pair of state and trigger against it. A pair that the table does not answer is a gap.
- Leave the search for counterexamples to PBT. See [Check each BC with PBT](#check-each-bc-with-pbt). PBT cannot find a purpose that no AC states. The list of assumptions below is the place to catch that.
- List as assumptions the points that the request does not state and that you decided yourself. If an AC would change when an assumption turns out wrong, ask the user and do not assume.

This project does not have another model look for gaps in the ACs.

Why: A separate review costs tokens and time on every task, and no measurement shows what it finds.
Asking the same questions while writing costs two questions and a few lines of output.
Whether this finds as many gaps as a separate review has not been checked.
The reader in the next section answers a different question: whether a sentence has one meaning.

Source: External parts.
The unwanted behaviour pattern is in [Mavin][mavin].
[Hendrickson 2008][h08] gives example questions that draw out acceptance criteria while discussing a requirement.
[Wynne 2015][exmap] describes Example Mapping: a question that nobody present can answer goes on a card, and many question cards mean that much is still unknown about the story.
Applying that idea to a list of assumptions is this project's reading. Example Mapping is a conversation among people.
The combination is original.

#### Have one reader check what the sentences mean

- After writing the ACs and the BCs, have one reader without context read them once, before the user sees them. The reader is a subagent that gets only the assumptions, the ACs, the BCs, and the definitions of the terms.
- The reader reports a sentence only when it has more than one meaning, uses a name that nothing explains, or contradicts another sentence. The reader does not suggest ACs.
- Rewrite each sentence that has a second meaning. Ask the user when the choice between the meanings changes what gets built and the request does not decide it.
- Do this once for each task, and do not have the result read again.

Why: The writer knows what was meant, so a second meaning is hard to notice for the writer.
A test and an implementation that follow different meanings of one sentence both look correct.
One reading has a fixed cost, and it ends with a list that the agent can act on. A review that looks for gaps has no such end.

Source: Original.
Tried once on 2026-12-27, on 15 ACs and one BC of this project with a small model. The reader took about 49,000 tokens and 17 seconds, most of the tokens for the start of the subagent, and gave seven findings. Each of them led to a rewritten sentence.
Whether tasks with this reading need fewer changes after red has not been checked.

#### Assign each AC to a test layer

The layer of a test depends on how much of the application runs.
A test of an API can belong to any of the three layers.

| Layer | What runs | Example for an API |
|---|---|---|
| E2E Test | The whole application, used as its user or caller uses it | Send an HTTP request to the running server. |
| Integration Test | Several parts of the application | Call the request handler with its database, without starting the server. |
| Unit Test | One function or module | Call a public function of a library. |

![How much of the application each test layer runs, and what each layer is used for](figures/test-layers.svg)

Rules:

- Assign the acceptance test of each AC to the lowest layer that can verify the AC.
- Use an E2E Test through the GUI only for the main user flows.
- Use an E2E Test through an HTTP request or a command for an AC that no lower layer can verify.
- For a bug fix, use the lowest layer that reproduces the bug.
- Check a BC at the Unit Test layer. See [Check each BC with PBT](#check-each-bc-with-pbt).

Why: Tests in lower layers run faster and fail for fewer unrelated reasons.
Tests through a GUI are the most likely to fail for such reasons, so the limit to the main user flows covers only them.

Source: External parts.
[Vocke 2018][vocke] describes end-to-end tests through a user interface and through a REST API, and writes that avoiding the GUI can make tests less flaky.
[Fowler 2013][broadstack] writes that a broad-stack test is often called an end-to-end test, and that a test through a service interface can be considered a broad-stack test of the server. He calls the difference from a test of one part a continuum.
The [Column][column] uses the names Unit Test and E2E Test. The lines between the three layers are this project's choice, because Vocke notes that the terms for tests are not settled.
[Fowler 2012][pyramid] recommends many more low-level tests than tests through a GUI.
[Vocke 2018][vocke] writes "Push your tests as far down the test pyramid as you can", and asks for as few end-to-end tests as possible.
[Wacker 2015][wacker] gives 70% unit, 20% integration, and 10% end-to-end as a first guess, and says the mix differs for each team.
These are opinions from experience. None of the three gives data for a ratio.
The author's [Talk][talk] (slide 13) notes that one acceptance test for each AC makes the number of tests close to E2E Tests grow, which is why the layer is chosen for each AC.

#### When a way to verify is missing

The four steps stay the same for every project.
What changes is the set of layers that an AC can be assigned to.

| Situation | What the atdd skill does | What the report adds |
|---|---|---|
| The target has no GUI: a CLI, a library, an HTTP API, a batch job. | Assign the layers in the same way. An E2E Test runs a command or sends an HTTP request, and a Unit Test can call the public API of a library. The project's test runner is enough. Do not call a skill for E2E Tests. | Nothing. |
| The target has a GUI, and the project settings name a skill for E2E Tests. | Call that skill to write the E2E Tests through the GUI. | Nothing. |
| The target has a GUI, the settings name no skill, and tests through the GUI already exist. | Write the test the way the existing tests are written. | Nothing. |
| The target has a GUI, and the project has no way to write a test through it. | Ask once whether the project will set one up. Do not choose or install a tool. If the answer is yes, ask for the name of the skill to use, save it in the project settings, and call that skill. If the answer is no, save the answer and do not ask again. Write the tests that would go through the GUI directly below the UI: an Integration Test, or an E2E Test that does not use the GUI. | For each such AC, that the GUI was not verified. The wiring from the UI components and any logic in the UI layer are outside the check. |
| The project has no test runner. | Ask once whether to add one. If the answer is no, treat the task as in the last row. | The same as in the last row. |
| The project has no PBT library. | Ask once whether to add one. If the answer is no, check the BCs with example-based tests. | For each such BC, that it was not checked with PBT. |
| No layer can decide pass or fail for an AC automatically: how good a screen looks, how an interaction feels, behavior that only occurs on a real device or an outside service. | First look for a way to run the check automatically: a headless browser for a page, a run of the agent for a skill, a fake for an outside service. Then try to rewrite the AC as a condition that can be decided, and ask the user for the values you cannot decide. If both fail, ask the user whether to leave the AC without a test, and give the reason and what you tried. Only after the user agrees, write no test, and record on that AC in the spec file why it is not verified and the steps for a person to verify it. | The AC under "not verified", with the reason and the steps. |
| No AC of the task can be verified automatically. | Ask once before implementing, because the completion conditions cannot be judged. If the user says to continue, write the ACs as steps for a person to verify, then implement. | At the top, that no AC was verified by a test. |

These rules apply to every row.

- Verify every AC with an automated test. An AC without a test is an exception that only the user allows. That the check needs a browser, or that the behavior of an agent differs from run to run, is not a reason to leave out the test.
- Do not present an unverified AC as verified. A test that replaces the target itself with a mock, a test whose expected value is copied from the implementation's output, and a test that always passes are not acceptance tests.
- Decide to use a lower layer, or to write no test, only while assigning layers. To move a test to a lower layer after red, ask the user with the reason.
- Install nothing without asking.

Why: A project without a tool for tests through its GUI, or a target without a GUI, still needs a defined behavior.
Asking once and saving the answer keeps the question from returning on every task.
Naming what was left out keeps a lower-layer test from standing in for a check that it does not make.
An agent that decides alone that an AC cannot be tested leaves out the tests that are hard to write. A check that needs a browser or a run of an agent takes longer to write, and it can still be automated.

Source: External parts.
The sample application in [Hendrickson 2008][h08] is a command-line based server, and its acceptance tests reach the code through keywords that the developers hook up.
[Fowler 2011][subcutaneous] names a test that operates just under the UI a subcutaneous test. He warns that it leaves important behavior untested when logic lives in the UI.
[Vocke 2018][vocke] writes that "there's technically no need to write acceptance tests at the highest level of your test pyramid" when the design and the scenario allow a lower level.
The author's [Talk][talk] (slides 9 and 10) and [Column][column] describe acceptance tests as close to E2E Tests. They do not cover targets without a GUI or projects without a tool.
Asking once, saving the answer, and listing what was left out are original.

#### Tell the user where the ACs are and continue

- Tell the user where to read the ACs before the first test: the place of the page, or the path of the spec file when the project builds no page.
- Do not ask the agent to repeat the ACs as text in the reply.
- Do not wait for approval. Continue to step 3.
- Wait for an answer only in these cases: a point that cannot be decided from the request, a one-time question about a missing way to verify, about the language of the spec files, or about the place of the page, an AC that the agent asks to leave without a test, and a change to a test, an AC, or a BC after red.

Why: Approval at every stage slows each task and turns into a formality.
The user's attention goes to the points that only the user can decide.
The user compares the ACs with the request while the agent writes the tests, so the place comes before the first test.
An earlier rule asked for the ACs as text in the reply before the spec file. In 36 trial runs the agent never followed it, see [Trial runs of the atdd skill](#trial-runs-of-the-atdd-skill). A rule that the agent does not follow promises the user a text that does not come, so the rule was removed.

Source: Original.
[Atlassian][atlassian] lists a required sign-off from all teams before work starts among the anti-patterns of requirements documents.
The author's [Talk][talk] (slide 18) puts human involvement in the upstream stages and leaves the downstream stages to the agent.

#### Build a page of the spec file

- Build a page from the spec file when the ACs are written, before the first test, and tell the user where it is. Build it again when the spec file changes during the task. Do not update it after the completion check.
- The page serves one decision: whether the ACs and the BCs match the request. Show the assumptions first, then the ACs and the BCs.
- A script builds the page from the spec file. Nobody edits the page.
- Show no result of a test on the page. The tests and CI show the results.
- Beside ACs, BCs, and assumptions of earlier tasks, mark the ones that the task added or changed, and fold the earlier assumptions.
- Show the relation of the ACs and the BCs as a figure. A solid frame is the range of a BC. Each AC is an arrow from its situation to the expected behavior, inside the frame of its BC or in a dashed frame next to it. An AC without a BC gets a dashed frame of its own.
- Take the frame of each AC from the lines `ACs in range:` and `ACs out of range:` of the spec file. When a BC has neither line, say so on the page. Do not let the script guess.
- When the user speaks another language than the spec file, show a translation. A translation belongs to the exact text of a sentence. When the sentence changes, show the original until it is translated again.
- When the project names a writing check, run it on the text of the page before anybody sees the page.
- Ask once whether the page may go to a web page or stays a local file. A web page sends the text of the spec file to a service outside the project.
- The page is where the user reads the ACs. The reply gives its place and does not repeat the ACs.

Why: A long Markdown file is hard to read, and a wrong assumption is cheapest to fix before the implementation.
A page with one purpose tells its reader what to do with it. A page that also shows the state of each AC after the check leaves its reader unsure what to decide with it. Completion is decided by the tests, so a second place for the results adds nothing.
A page that is written by hand, or generated once, stops matching the file.
In a spec file with thirty ACs of which a task changes two, the reader needs to find the two.
A wrong translation would hide a changed AC, so a sentence without a current translation stays in the original.
A list of ACs followed by a list of BCs does not show which ACs a BC covers, and a reader can take a BC for a part of one AC.

Source: External parts.
Laura Bucchieri describes a script that derives an HTML dashboard from the Markdown specs, so that it "never drifts out of sync" with the repository. Thariq Shihipar, on the Claude Code team, finds a Markdown file of more than a hundred lines difficult to read, and prefers HTML as an output format.
[Cucumber][cucumberbdd] names documentation that is "automatically checked against the system's behaviour", and Concordion shows the result of each example inside the text of the specification. This project does not put the results on the page: the tests and CI show them.
The single purpose of the page, the marks of the task, the translations, the writing check, and the figure are original.

### Step 3: Write the tests first, then implement

Follow the double loop.

![The outer loop for each AC and the inner loop for each part](figures/double-loop.svg)

1. Write the acceptance test of an AC. Run it and confirm that it is red.
2. Write a Unit Test for the next part. Run it and confirm that it fails.
3. Implement the part until the Unit Test passes.
4. Run the acceptance test. If it still fails, go back to 2. If it passes, take the next AC.

Rules:

- Write the properties for each BC before the implementation. See [Check each BC with PBT](#check-each-bc-with-pbt).
- For a bug fix, confirm that the reproduction test is red with the reported symptom before fixing.
- For a bug fix, guard the behavior that the fix could break. Confirm before the fix that its regression tests pass. See each test that was added for it fail against code that is broken on purpose, and restore the code.
- When the text of an AC changes and its test passes before the implementation, record the AC as held. First break the code of that behavior on purpose, record the failing run of the test with `record.sh broken`, and restore the code. Do this only for an AC that stood before the task. A new AC needs red.
- For a behavior-preserving change, confirm that the guarding tests pass before the change.
- Make every existing test pass.
- After red, do not rewrite a test, an AC, or a BC. If one must change, tell the user the reason and ask. After the answer, go back to step 2.
- Do not rewrite the guarding tests. In a bug fix, ask as for any other test. In a behavior-preserving change, if the behavior must change, choose another task type and go back to step 1.

Why: A test that has never failed has not shown that it can detect anything.
A reproduction test that fails for a different reason does not show that the reported bug is fixed.
A regression test passes from the start, so red cannot show that it detects anything. Breaking the code on purpose shows it.
An AC can become narrower, as when a threshold moves, and then it holds before the implementation. Its test cannot be red either, so the same step shows that the test detects something.
An agent that may edit the tests, the ACs, or the BCs during implementation can fit the criteria to the code.

Source: Author's material for the double loop ([Talk][talk] slide 12, [Column][column]) and for not letting the implementing agent modify tests ([Talk][talk] slide 14, [Column][column]).
The Column gives three ways to handle a test that must change: require approval, hand it to another agent, or go back to the design. This project takes the first.
External for confirming red: [Hendrickson 2008][h08] writes "Watching the test fail, and verifying that it is failing for the right reason, is one of the ways we test our tests."
External for not editing tests: an agent prompt quoted in [Anthropic 2025][harness] calls removing or editing tests unacceptable.
External for reproducing a bug before fixing it: [Kiro Bugfix Specs][kirobug] generate tests that validate that the bug is reproducible, that it is fixed, and that no regression is introduced.
External for guarding behavior in a bug fix: [Kiro Bugfix Specs][kirobug] have a section for unchanged behavior, which states what the system shall continue to do.
External for breaking the code on purpose: [Google Testing Blog, mutation testing][mutation] describes injecting bugs into the code to see whether the tests detect them. Doing it by hand for each added regression test is original.
Extending the no-rewrite rule to ACs and BCs is original.
Recording an AC that holds before the implementation is original. It was added after a trial run, see [Trial runs of the atdd skill](#trial-runs-of-the-atdd-skill).

#### Check each BC with PBT

Check a BC with PBT at the Unit Test layer.
Use example-based tests in its place only in these two cases, and give the case in the report.

- The project has no PBT library, or declined to add one.
- The term can only be checked by repeating the computation that the implementation makes.

Use the functions of the library. Do not write your own random generation, shrinking, or seed handling.

| Point | Rule |
|---|---|
| Layer | Call a function or a module directly. Do not go through the GUI, a started application, or a real outside service. |
| An operation that uses an outside service or a database | Put the computation and the state rules in a function without communication, and check that function with PBT. The acceptance tests of the ACs check the part that communicates. |
| Source | Derive the properties from the BC, not from the implementation. |
| Number of properties | Write one property for each postcondition and each invariant, one test for each property. Do not stop at the invariants. |
| Red | Give the operation an empty implementation first: the right signature, and a result that is fixed or unchanged. Record red against it. |
| A property that passes against the empty implementation | After implementing, break one place in the code on purpose, see the property fail, and restore the code. |
| Inputs | Generate the whole range that the precondition allows. Set the range with the options of the generator, not with a filter that discards inputs. |
| Boundary values | Add them as explicit examples, such as zero, empty, the maximum, and two values that are equal. |
| Tests that stay in the project | Fix the seed, and use the default number of inputs of the library. Put both in the test configuration, so that a run can override them without an edit to a test. |
| Search | After implementing and before the completion check, run the properties once without the fixed seed and with 1,000 inputs. |
| State | Generate sequences of operations only when the order of the operations changes the result. Keep the model simpler than the system. |

When a property fails, decide first what is wrong.

| Finding | What to do |
|---|---|
| The input satisfies the precondition and the result breaks the BC. | The code is wrong. Add the input that the library shrunk as an explicit example, record red again, and fix the code. |
| The input does not satisfy the precondition. | The generator is wrong. After red, a change to the generator is a change to the test, so ask the user. |
| The BC does not say what should happen. | Ask the user. |

Do not narrow the generator, loosen the check, or delete the property to make a failure disappear.
Adding an explicit example is not a rewrite of the test and needs no answer from the user.

Why: PBT runs a check hundreds of times, so it needs a target that is fast and that a precondition and a postcondition can describe.
A property that checks only an invariant passes when the operation does nothing.
Before the implementation exists, every test fails, including one that checks nothing. The empty implementation separates the two.
Random inputs can miss a boundary, and an explicit example cannot.
A test that stays in the project answers whether a change broke something. A random failure there stops a change that did not cause it. The search has the other purpose, to find new failures, so it runs apart from the kept tests.
A property that is derived from the implementation compares the code with itself.

Source: External parts.

- Layer: [Goldstein et al. 2024][pbtpractice] interviewed 30 developers who use PBT at one company. They place PBT at module-level code during development, and write that properties are "expected to perform as well as other unit tests". The reported time budgets go from 50 milliseconds to 30 seconds. Developers struggled to use PBT for integration testing, because the behavior of an entire system is difficult to specify.
- Strength: [Hughes 2020][hughes20] planted 8 bugs in a binary search tree. The invariant properties missed 5 of them. The postcondition properties found all 8. He also notes that the invariant properties would pass if every operation returned an empty tree. This is one data structure.
- Inputs: [fast-check, properties][fcprops] recommends the options of the generators over filtering.
- Seed and search: [Hypothesis, API reference][hypapi] describes separate settings, "quick deterministic tests on every commit, and a longer non-deterministic nightly testing run", and fixes the seed by default in CI.
- Explicit examples: [Hypothesis, replaying failures][hypreplay] recommends an explicit example over a saved failure for an input that must always run.
- State: [Hughes][hughes] tests stateful systems with a model made of preconditions, state transitions, and postconditions. [Hypothesis][hypothesis] says that simpler cases might not need it. [fast-check][fastcheck] warns that the model must not be a copy of the system under test.
- Narrowed generators: [Naziri et al. 2026][multidomain] observed agents that found a failure and then stopped generating the inputs that reveal it.

The evidence for deriving properties from the specification is mixed.
[Konstantinou et al. 2026][codefirst] found that unit tests written after faulty code detected fewer faults than tests written independently, 14% against 25%. It did not study PBT.
[Shukla et al. 2026][specdriven] had agents write the properties, and compared properties from the specification with properties from the code. The two found different bugs, and the difference in the total was not significant.

Original: pairing every BC with PBT, the two cases for examples, the mapping from BC terms to properties, the empty implementation, the number 1,000, and the table for failures.

Tried on 2026-12-26 with fast-check 5.0.1 on one function that reserves stock, with one postcondition and one invariant.

| Case | Result |
|---|---|
| An empty implementation that changes nothing | The postcondition property failed. The invariant property passed. |
| A bug that occurs only when the quantity equals the stock | Of 300 seeds, 18% found it with 100 inputs and 73% with 1,000 inputs. With one explicit example at the boundary, all of them found it. |
| A test without `await` before `fc.assert` | Every property passed for every wrong implementation. |
| The seed and the number of inputs in the test configuration | An environment variable switched between the kept run and the search. In Hypothesis 6.179.0 a settings profile did the same. |

Tried on 2026-12-28 with Hypothesis 6.141.1 and the Sonnet model. The atdd skill ran with `claude -p` on a request for one method that takes units from a stock. The request gives a result and a condition that always holds. Three runs used the older, shorter rules of the skill, and five runs used the rules above.

| Point | Older rules | Rules above |
|---|---|---|
| An empty implementation before red for the BC | 0 of 3 runs. Red was recorded while the method did not exist. | 5 of 5 runs |
| An explicit example | 0 of 3 runs | 5 of 5 runs. The runs that were read added the same boundary values to every property with a helper. |
| A fixed seed in the test configuration | 0 of 3 runs | 5 of 5 runs, with a settings profile |
| The search before the completion check | 0 of 3 runs | 5 of 5 runs |
| The search in the report | 0 of 3 runs | 5 of 5 runs |
| One property for each line of the BC with a postcondition or an invariant | 2 of the 2 runs that were counted | 3 of the 3 runs that were counted |

`tests/skill-pbt.sh` repeats this run and checks the first five points.

### Step 4: Check the completion conditions and report

Completion conditions:

- Every AC has an ID.
- For every AC ID, one of these exists: an acceptance test that was red and then passed, an acceptance test that was recorded as held before the implementation and still passes, or a recorded reason why the AC is not verified, which the user allowed.
- Every existing test passes.
- In a bug fix, every guarding test passed before the fix and passes after it.

A behavior-preserving change has no new AC. Its conditions are that the guarding tests passed before the change, and that the added tests and the existing tests pass after it.

Rules:

- Check the conditions mechanically, not by reading the code and judging.
- If an AC has neither a test nor a reason, do not report the task as complete.
- Report the test result for each AC.
- List separately, with reasons, the ACs and BCs that tests did not verify. Include each BC that was not checked with PBT, with the case, and each AC whose GUI layer was not verified. For a behavior-preserving change, list the code that no test guards.
- For a bug fix, list the guarded behavior, and say which tests were added and seen failing.
- For a BC that was checked with PBT, give the search: the number of inputs, and whether it found a failure.
- Repeat the assumptions in the report.
- End the atdd skill with the report. Completion is decided by the test result of each AC, not by running the app and not by review comments.

Why: A check that returns pass or fail lets the agent find and fix its own gaps before it reports.
A report that mixes verified and unverified items reads as if everything was verified.
The search runs once and leaves no test and no record, so the report is the only place that shows that it ran.

Source: Author's material for treating the passing acceptance test as the end of the loop ([Talk][talk] slide 12) and for matching one acceptance test to one AC ([Talk][talk] slide 13, which calls it the standard practice).
External for giving the agent a check to run: [Claude Code best practices][bestpractices] recommend giving Claude something that returns pass or fail, such as a test.
The separate list of unverified ACs and BCs and the line about the search are original.

### What each task type requires

"Yes" means always. "No" means never. Any other entry is the condition or the form.

| Part | New feature | Behavior change | Bug fix | Behavior-preserving change |
|---|---|---|---|---|
| Read the purpose | Problem and goal | Current and new behavior | Symptom, steps to reproduce, expected behavior | Purpose in one line |
| Ask what cannot be decided | Yes | Yes | Only when the expected behavior is undecided | No |
| Write ACs | One EARS sentence each | Rewrite the ACs that change, name the ACs that stay | One AC from the steps to reproduce | No. Name the guarding tests |
| Write the BC | Yes | Only the terms that change | Only when an invariant was broken | No |
| Write ACs for failures | Yes | Yes | Only when failure handling is the cause | No |
| List other paths and per-state behavior | Yes | Only for what changes | Only when the cause is there | No |
| Assign test layers | Lowest layer, E2E Test through the GUI for main flows only | Lowest layer, E2E Test through the GUI for main flows only | Lowest layer that reproduces the bug | Confirm that guarding tests exist, add them first if not |
| Ask once when a way to verify is missing | If missing | If missing | If missing | If missing |
| Tell the user where the ACs are, without waiting | Yes | Yes | Yes | No |
| Write the acceptance test first and confirm red | Yes | Yes | Red with the reported symptom | Guarding tests pass before the change |
| Write properties for the BC first | Yes | Only the terms that change | Only when a BC was written | No |
| Search once with random inputs | Yes | Only the terms that change | Only when a BC was written | No |
| Guard behavior that works now | No | The tests of the ACs that stay | Name it, record its tests before the fix | Yes, before the change |
| Implement from the inner tests | Yes | Yes | Yes | Yes |
| Make every existing test pass | Yes | Yes | Yes | Yes |
| Do not rewrite tests, ACs, or BCs after red | Yes | Yes | Yes | Do not rewrite the guarding tests |
| Ask before changing them | Then back to step 2 | Then back to step 2 | Then back to step 2 | If the behavior must change, change the task type and go back to step 1 |
| Check the completion conditions | Yes | Yes | Yes | Added tests and existing tests |
| Report the result for each AC | Yes | Yes | Yes | Results of the existing tests |
| List what tests did not verify | Yes | Yes | Yes | Code that no test guards |

Source: Original, except the rows covered by the sections above.

### The spec file

| Item | Rule |
|---|---|
| Unit | One file for each feature. Keep the file after the task ends, and rewrite it at the next change. |
| Place | `specs/<feature>/spec.md`. The `spec_dir` setting changes the folder. |
| AC IDs | Each AC and each BC starts with a heading that begins with its ID, such as `### AC-1`, or `### AC-12-1` with the number of the issue that introduced it. Each test names the ID of the AC that it verifies. The completion check reads this mapping, and takes the whole ID as one name: `AC-12-1`, `AC-2-1`, `AC-12`, and `AC-1` are four IDs. |
| Assumptions | The points that the request does not state and that the agent decided itself are listed at the top of the file. |
| Layer | An AC that a test verifies carries a `Layer:` line with the name of the test layer. The line says so when the GUI is not verified. |
| Not verified | An AC that no test verifies carries a `Not verified:` line with the reason and a `Steps:` line with the steps for a person to verify it. The agent writes these lines only after the user agreed to leave the AC without a test. |
| BC check | A BC carries a `Check:` line: `PBT`, or `examples` in the two cases in [Check each BC with PBT](#check-each-bc-with-pbt). |
| BC range | A BC carries a line `ACs in range:`, and a line `ACs out of range:` when an AC describes a call that does not satisfy the preconditions. The lines are not a part of the terms, so a change to them needs no new red. |
| Language | Each project sets the language of the sentences. |
| Fixed parts | The headings, the IDs, the EARS keywords (WHEN, WHILE, IF, THEN, WHERE, SHALL), and the labels (`Layer:`, `Not verified:`, `Steps:`, `Check:`, `Precondition:`, `Postcondition:`, `Invariant:`, `ACs in range:`, `ACs out of range:`) stay in English, because the completion check and readers use them as markers. |
| No setting | Follow the language of the existing spec files. If there are none, ask once and save the answer. |

The file has this form.

```markdown
# <feature>

## Assumptions

- <a point that the request does not state>

## Acceptance criteria

### AC-1
WHEN <trigger>, the system SHALL <response>.

Layer: <layer>

### AC-2
The system SHALL <response>.

Not verified: <reason>
Steps: <steps for a person to verify it>

## Behavior contracts

### BC-1 <operation>
- Precondition: <term>
- Postcondition: <term>
- Invariant: <term>

Check: PBT
ACs in range: <IDs>
ACs out of range: <IDs>
```

Why: The atdd skill accepts requests in any form, so it cannot key the files to an issue number.
A file for each feature always shows the current ACs of that feature.

Source: Original.
[Kiro][kiro] is a nearby practice: each of its specs has its own set of files.

### The completion check

Two scripts that ship with the atdd skill decide the completion conditions.
They keep their records in `.atdd-kit/run/`, which is not committed.

| Script | What it does |
|---|---|
| `record.sh reset` | Starts a task. Removes the records of the earlier task and writes down which ACs and BCs stood before this one, with their text. The sources are the last commit and the records of the earlier task. |
| `record.sh red` | Runs the command that runs the test of one AC. Records the AC, the command, and a hash and a copy of each test file, only when the command fails. Refuses a test file that does not hold the ID of the AC as a whole. |
| `record.sh red`, `held`, `broken`, `change` for an AC or a BC | While `spec_page` is `artifact` or `local`, refuse the record when the page of the spec file is missing or older than the spec file, and print the command that builds it. `page.py` writes the hash of the spec file into the page for this. Where Python 3 is missing, the record goes on. |
| `record.sh change` | Records a test again after a change that the user allowed, when the implementation exists and the test can no longer fail. Takes the ID of an AC, a BC, or a guard. |
| `record.sh broken` | Runs the command that runs the test of one AC against code that the agent broke on purpose. Records the run only when the command fails. A command that could not run, with exit code 126 or 127, is not recorded. |
| `record.sh held` | Runs the command that runs the test of one AC whose text changed in the task. Records the test only when the command passes, the AC stood before the task with another text, `record.sh broken` recorded a run with the same command and the same test files, and the implementation is not in place: a test that was red in the task still fails, or none was recorded. |
| `record.sh guard` | Runs the guarding tests before the change and records them only when they pass. Takes a spec file for a bug fix, and a name for a behavior-preserving change. For a spec file it refuses when every test that was red passes already, because the fix is then in place. |
| `check.sh` | Reads the spec file and the records, runs the recorded commands and the command for all tests, and prints one state for each ID and one result: complete or not complete. |

`check.sh` gives each AC one of these states.

![What each state needs from the earlier task, before the implementation, and now](figures/check-states.svg)

| State | Condition |
|---|---|
| verified | A red record exists, the recorded command passes now, and each test file has the hash that was recorded. A file that only got more lines also counts, when its state now was recorded with another ID. |
| earlier | No red record exists in this task, the AC stood with the same text before this task, and the command for all tests passes. |
| held | No red record exists in this task, a held record exists, the recorded command passes now, and each test file has the hash that was recorded. |
| not-verified | The AC carries a `Not verified:` line and a `Steps:` line. |
| FAIL | Anything else: no record, a failing test, a test file that changed after it was recorded, an AC without a sentence that holds SHALL, or an ID that is used twice. |

`check.sh` lists each guard of a spec file as `guard-1`, `guard-2`, and so on. A guard is verified or FAIL, by the same conditions on the command and the test files.

Rules:

- Record red before implementing. An AC whose implementation already exists cannot be recorded as red.
- An AC whose text changed in the task belongs to this task, and needs a red record. When its test passes before the implementation, it needs a held record in its place.
- An AC in the state held is not reported as verified, because its test did not fail against the code of the project. The report says that `record.sh broken` recorded its failing run against code broken on purpose.
- An AC in the state earlier is not reported as verified, because this task did not see its test fail.
- After a change to a test that the user allowed, record the test again. The check shows that the test was recorded more than once, and the report lists it.
- A BC is listed by the check. A BC without a record does not fail the check, because the completion conditions are about ACs. The report lists it as not checked.
- A spec file without any AC fails the check.

The check has these limits.

| Limit | What covers it |
|---|---|
| The script cannot tell whether a test failed for the reason it was written to detect. | The agent reads the output of the failing test before it implements. |
| The script cannot tell whether a test really verifies its AC. It only finds the ID in the test file. | The user reads the ACs and the report. |
| The script cannot tell whether a guarding test detects anything, or whether the agent saw it fail. | The agent breaks the code on purpose and sees each added test fail, and the report says so. |
| The script cannot tell why the test of a held AC failed in the run that `record.sh broken` recorded. | `record.sh held` records the AC only when the same command passes with the same test files after that run, so the code changed in between. |
| The script cannot tell whether the fix could break a behavior that no guard names. | The report lists the guarded behavior, and the command for all tests must pass. |
| An added line can switch off a recorded test in the same file. | The check names the file that got more lines. It does not read the lines. |
| For an AC in the state earlier, the script does not know which test verifies it, or whether that test was edited in this task. | The command for all tests must pass, and the diff shows an edited test. |
| An AC that was committed without red before the task started counts as earlier. | The check of the task that wrote the AC. |
| The script cannot tell whether the user saw the page, or whether the agent said where it is. It only finds a page that was built from the spec file as it stands. | The agent tells the user the place of the page before the first test, and a test with `claude -p` checks that order. |
| The records are plain files that the agent can write. | The check finds a test that drifted after red. It does not stop an agent that rewrites the records. |

Why: The check compares the test files with the hashes that were recorded at red, so a test that was edited during implementation does not pass unnoticed.
The spec file outlives the task, and the records do not. An AC that an earlier task implemented cannot be red again, so the check needs another condition for it.
An AC whose text changed can hold before the implementation, so red cannot be the only record for a test of the task.
A run that the agent starts itself can end without running the test, and that looks like a failure. So the script runs the test against the broken code, and a held record needs that run.
Test rewriting is the problem that this method starts from. See [Why ATDD](#why-atdd).
The page is where the user compares the ACs with the request before the first test. A record that is taken without a current page skips that comparison, so `record.sh` refuses it while the settings ask for a page.
Stating the limits keeps the result from being read as more than it is.

Source: Original.

### When the tests run

A test can run at three stages: on the machine of the developer before a push, on a pull request, and on the main branch after a merge.
The atdd skill ends with the report and does not run these stages. The rules are for the project that uses it.

| Stage | Tests by default | Tests after a split | When a test fails |
|---|---|---|---|
| Before a push, on the machine of the developer | Every test | The fast tests, and the acceptance tests of the ACs of the task | Do not push. |
| On a pull request | Every test | The fast tests | Do not merge the pull request. |
| On the main branch, after a merge | Every test | Every test | Fix the failure or revert the commit before other work. |

Rules:

- Run every test at every stage by default. The layer of a test does not decide its stage.
- Split the tests only when the run of every test takes more than 3 minutes. Split them by how long they take, not by layer. Keep the fast tests at every stage, and run the slow tests on the main branch after a merge.
- After a split, still run the acceptance tests of the ACs of the task before the pull request is merged.
- Run a test that CI cannot run on the machine of the developer, and write the result in the pull request.

Why: One command for every stage leaves no question about which test ran at which stage, and a failure shows before the merge.
A long run makes people wait or skip the run, so the limit says when a split is worth its cost.
The split follows speed because a slow Unit Test delays a pull request as much as a slow E2E Test.
A failure on the main branch reaches everyone who starts work from that branch, so the fix comes before other work.

Source: External parts.
The default of every test at every stage and the limit of 3 minutes are original to this project.
[Fowler 2024][ci] runs the build with its tests on the machine of the developer before a push, and calls a build of ten minutes "perfectly within reason".
He writes that a failed build of the mainline "needs to be fixed right away", and that the best way is usually to revert the latest commit.
He also describes a second build with slower tests that runs after the first build.
[Vocke 2018][vocke] writes that the stages of a pipeline are "not driven by the types of tests but rather by their speed and scope".

### Project settings

The atdd skill reads these items from `.atdd-kit/config.yml` in the project root and saves the answers to its one-time questions there.
The settings are shared by the team, so the project commits the file.

| Key | Content |
|---|---|
| `spec_language` | The language of the AC and BC sentences, such as `en` or `ja`. The optional skills use the same setting for a PRD, a Design Doc, and an ADR. |
| `spec_dir` | The folder of the spec files. The default is `specs`. |
| `e2e_skill` | The name of the skill that the atdd skill calls to write E2E Tests through the GUI. |
| `gui_test: none` | Saved when the project declines to set up a way to test through the GUI. |
| `test_runner: none` | Saved when the project declines to add a test runner. |
| `pbt_library: none` | Saved when the project declines to add a PBT library. |
| `spec_page` | Where the page goes: `artifact` for a private web page, `local` for a file only, `none` for no page. |
| `writing_check` | The name of a skill or a command that checks the text of the page. |

Rules:

- Do not write the name of a specific skill for E2E Tests in the atdd skill. Read the name from the settings.
- If the settings name no skill, write the test the way the project already writes its tests.
- Name in the same way any other skill that the atdd skill calls in the middle of its steps. The writing check is the second one.
- Name only a skill that Claude can call. A skill with `disable-model-invocation: true` starts only when the user types its name.
- If the call fails, stop and tell the user. Do not fall back to another way of writing the test.
- Pass the path of the spec file and the IDs of the ACs to the skill for E2E Tests. The skill writes the tests only and gives back the test files and the command that runs them. The atdd skill records red itself.

Why: The atdd skill stays independent of any one test tool, and a project changes the tool by changing one setting.
A plugin skill cannot be replaced by a project skill of the same name. Plugin skills are namespaced, so both are loaded ([Claude Code skills][ccskills]).
A call that fails means that the settings are wrong. A fallback would hide that, so the atdd skill stops.
The file is outside `.claude/` because Claude Code asks before a write to that folder in the `default` and `acceptEdits` modes, and an allow rule in the settings does not remove the prompt ([Claude Code permission modes][ccperm]). Saving an answer would stop the task for a prompt.
The options of the plugin cannot hold the settings either: Claude Code ignores the `pluginConfigs` entries of project and local settings ([Claude Code settings reference][ccsettings]).
The skill for E2E Tests gives back the test instead of recording it, so that one script holds every record.

Source: Original.
Tried on 2026-12-25 with Claude Code 2.1.358 and a test plugin, one run for each of five cases.

| Setting | Result |
|---|---|
| The name of a project skill | The skill in the plugin called it and passed the arguments. |
| The name of a skill in another plugin, written as `plugin:skill` | The same. |
| No settings file | The skill in the plugin took the other branch. |
| The name of a skill with `disable-model-invocation: true` | The call returned an error. |
| A name that no skill has | The call returned an error. |

### Trial runs of the atdd skill

Tried on 2026-12-25 with Claude Code 2.1.358 and the Sonnet model, without a person in the session (`claude -p`), with the plugin loaded from its folder.
Each task was one small change to a sample project without a GUI.

| Case | Runs | Result |
|---|---|---|
| New feature in a command-line program (Node.js, the built-in test runner), with settings | 3 | Each run wrote the spec file with 3 to 5 ACs and one BC, recorded red for each before implementing, and ended with a complete check. The report listed each AC, the BC that was checked with examples instead of PBT, and the assumptions. |
| Bug fix (Python, unittest), with the spec language set to Japanese | 1 | One AC from the steps to reproduce, written in Japanese with the EARS keywords in English. `record.sh` refused the first test file because it did not hold the ID. The agent added the ID, recorded red with the reported symptom, and fixed the bug. |
| Behavior-preserving change (Python) | 1 | The agent added tests for behavior that the existing tests did not guard, recorded the guard before the change, and ended with a complete check. It wrote no spec file. |
| New feature without a settings file | 1 | The agent asked the one-time questions about the spec language and a PBT library, together with one point that it could not decide, and stopped. After the answers it saved them to the settings file and finished. |

No run committed, opened a pull request, or waited for approval.

Tried on 2026-12-26 in the same way, after the guard for a bug fix was added. The requests did not mention the behavior next to the bug.

| Case | Runs | Result |
|---|---|---|
| Bug fix next to untested behavior (Node.js) | 1 | The agent named four behaviors, added a test for each, saw each test fail against code broken on purpose, restored the code, and recorded the guard before the fix. The report listed the four behaviors. |
| Bug fix next to untested behavior (Python) | 1 | The same with two added tests and one existing test. The report said which was which. |

Neither run wrote the ACs to the user before the spec file.

Tried on 2026-12-27 in the same way, after the page and the reader were added. The settings gave `spec_page: local` and a command as the writing check, unless the row says otherwise.

| Case | Runs | Result |
|---|---|---|
| New feature (Node.js), two runs with Sonnet and one with Opus 5.6 | 3 | Each run had one reader read the ACs once, built the page before the first test, ran the writing check before each version of the page, and updated the page after the check. |
| New feature without `spec_page` (Python) | 1 | The agent asked where the page goes, saved the answer `artifact`, and built a local file because the session had no tool for web pages. It said so in the report. |
| A second task on the same spec file, a behavior change (Python) | 1 | The agent did not ask again. It built the page only after the check, not before the first test. The check ended as not complete: the AC for the amounts below a threshold became narrower when the threshold moved from 10000 to 8000, so its test passed before the implementation and red could not be recorded. The sixth task below added a record for such an AC. |

The reader took about 17,000 to 18,000 tokens and 9 to 12 seconds in the two runs that were read in detail, and found nothing in three or four short ACs.
No run told the user the ACs or the place of the page before the first test. A line at the end of the output of `page.py` that asked for it changed nothing in two runs, so the line was removed.

This project also uses the skill on its own scripts.
The first such task, on 2026-12-26, was a bug fix in `check.sh`, in an interactive session with the Opus 5.6 model and the plugin installed from the marketplace.
The installed copy of the scripts decided completion, so the scripts under change did not judge themselves.
The task ended with a complete check. Its spec file is `specs/completion-check/spec.md`.
The second task added the guard for a bug fix to the same spec file, and also ended with a complete check.
The third task, on 2026-12-27, added the page. Its spec file is `specs/spec-page/spec.md`.
The fourth task, on the same day, turned the page into a figure of the ACs and the BCs, on the same spec file. It ended with a complete check.
As part of that task, one run of the skill on the Python sample wrote both range lines for its BC, with two ACs inside the range and two outside. The agent that changed the skill read the lines, and each AC was in the right place.
The fifth task, on the same day, limited the page to one purpose: comparing the ACs and the BCs with the request before the implementation. The page lost the states of the check, and the skill no longer updates it after the check.
The sixth task, on 2026-12-28, added `record.sh held` and the state held for an AC whose text changed and whose test passes before the implementation.
The seventh task, on the same day, let an ID carry the number of its issue in front. Its own ACs have no number, because they were recorded before the scripts could read one.
The eighth task, on the same day, made `record.sh` refuse a record of an AC or a BC without a current page. Four of its six ACs passed before the implementation, because they described what `record.sh` did already. Three of them stayed in the terms of the BC, whose test was red, and all four were recorded as guards.
A later task, on the same day, moved the number of the issue behind the letters of the ID, as in `AC-12-1`, so that every ID starts with its kind. The IDs that had the number in front were rewritten in the same task, and the scripts no longer read a name such as `12-AC-1` as an ID.
The task of issue 21, on the same day, added `record.sh broken`. In two of five runs the skill had recorded an AC as held although its test never ran against the broken code, because the shell did not find the command. `record.sh held` now needs a failing run that `record.sh broken` recorded with the same command and the same test files.

Since that day, tests run the skill with `claude -p` on a sample project and judge the files and the order of the texts and the tool calls in the transcript. They cover the reader, the page before the first test, the writing check, the question about the place of the page, the guard for a bug fix, the range lines of a BC, and the question before an AC stays without a test.
In the runs of these tests with the Sonnet model, the agent wrote the place of the page to the user right after `page.py` and before the first test. The instruction that brought this names the next output: after the page is built, the next output is the line with the place, and no tool call comes before it. Earlier wordings that only gave the order did not.
In the same runs, the agent still wrote the spec file before it wrote the ACs to the user.

Tried on 2026-12-28 for the rule that asked for the ACs as text in the reply before the spec file. The step was worded in 10 ways, and the skill ran 36 times with `claude -p`. In no run did a text with the ACs come before the tool call that wrote the spec file. The rule and its form were removed from the skill.
In a project that builds no page, the agent now gives the path of the spec file before the first test. The instruction names the next output, as the one for the place of the page does. Before the change, the run of `tests/skill-spec-place.sh` wrote the spec file and the tests in one command and gave the path only in the report. After it, the run gave the path in a line between the command that wrote the spec file and the command that wrote the first test.

These points were not tried: a project with a GUI, a call to a skill for E2E Tests, an AC that no test can verify, and a change to a test after red.

## What this project does not adopt

| Not adopted | Reason |
|---|---|
| A review by another model that looks for gaps in the ACs | It costs tokens and time on every task, and no measurement shows the benefit. Step 2 looks for the same kinds of gaps while writing. One reader checks only what the sentences mean. |
| Approval at each stage | The atdd skill asks only what the user alone can decide. |
| A risk-tier judgment inside the atdd skill | Leaving it out keeps the atdd skill thin. |
| Calling `/verify` or `/code-review` from the atdd skill | The report ends the atdd skill. See [optional-skills.md](optional-skills.md#running-the-app-and-review). |
| A checklist for human verification and steps for pull requests and merging | The report lists what was not verified. The project decides what to do with it. |
| A log of decisions | Assumptions go with the ACs and into the report. A rejected option goes into an ADR only when it meets the questions in [optional-skills.md](optional-skills.md#when-to-write-a-design-doc-or-an-adr). |

Source: Original.

## Open points

| Point | State |
|---|---|
| One read of the request and the spec file by a small model, to list behavior in the request that no AC covers | Not adopted for now. |
| How the report is presented | Plain text for now. |
| A page for a PRD, a Design Doc, a state table, and a screen map | Decided with the skills that write them. The script takes a spec file only. |
| Whether finding gaps while writing finds as many as a separate review | Not checked. |
| Whether naming a skill in the settings works inside the atdd skill itself | Tried with a test plugin only. See [Project settings](#project-settings). No skill for E2E Tests exists yet. |
| The parts of the PBT rules that no test checks | `tests/skill-pbt.sh` checks the empty implementation, an explicit example, the fixed seed, the search, and its line in the report. It does not check the number of properties, which values the explicit examples hold, the break on purpose for a property that passes against the empty implementation, or the table for failures. |
| A `Postcondition:` line that holds several conditions | The spec file does not ask for one condition in each line. With the older rules, one run wrote one property for a line with three conditions. Not decided. |
| PBT with sequences of operations | Not tried. |
| Who chooses the test runner or the PBT library after the project agrees to add one | The atdd skill names one candidate in its question. Not decided further. |

## Sources

"Opened" means that the page or the file was opened and the cited statement was found in it.

| Source | Checked |
|---|---|
| [Talk][talk]: 「なぜ「テストが通った」は AI 時代に信用できなくなったのか 〜受け入れテスト駆動開発(ATDD)にたどり着くまで〜」, slides of a talk at Developers Summit 2026 FUKUOKA, 2026-09-11, by this project's author. In Japanese. | Opened 2026-12-24. Read the transcript on the page. Slide numbers follow that transcript. |
| [Column][column]: 「AI時代もUnit Testは必要なのか？ E2E Testとの使い分けと新しいテスト設計」, Levtech LAB, 2026-12-09, by this project's author. In Japanese. | Opened 2026-12-24. |
| [Hendrickson 2008][h08]: Elisabeth Hendrickson, "Driving Development with Tests: ATDD and TDD", 2008. | Opened 2026-12-24. Read in full. |
| [Hendrickson 2024][h24]: Elisabeth Hendrickson, "Acceptance Test Driven Development (ATDD) Revisited", 2024-06-27. | Opened 2026-12-24. |
| [Baker et al. 2025][baker]: Bowen Baker et al., "Monitoring Reasoning Models for Misbehavior and the Risks of Promoting Obfuscation", arXiv:2503.11926. | Opened 2026-12-24. Read the first half. |
| [Claude 3.7 Sonnet System Card][card]: Anthropic. | Opened 2026-12-24. Read section 6. |
| [Mavin, EARS][mavin]: Alistair Mavin, "EARS: Easy Approach to Requirements Syntax". | Opened 2026-12-24. |
| [EARS paper][earspaper]: Mavin et al., RE 2009. | Not opened. The publisher's page did not load. |
| [Kiro, requirements][kiroreq], [Kiro, specs][kiro], [Kiro Bugfix Specs][kirobug]: Kiro documentation. | Opened 2026-12-24. |
| [Atlassian][atlassian]: "What is a Product Requirements Document (PRD)?" | Opened 2026-12-24. Read the list of anti-patterns. |
| [Meyer 1992][meyer]: Bertrand Meyer, "Applying 'Design by Contract'", IEEE Computer, October 1992. | Opened 2026-12-24. Read the definitions. |
| [Hughes][hughes]: John Hughes, "Experiences with QuickCheck: Testing the Hard Stuff and Staying Sane". | Opened 2026-12-24. The year is not stated in the text that was read. |
| [Hughes 2020][hughes20]: John Hughes, "How to Specify It! A Guide to Writing Properties of Pure Functions", LNCS 12053. | Opened 2026-12-26. Read the author's copy in the repository of Chalmers University. |
| [Goldstein et al. 2024][pbtpractice]: Harrison Goldstein et al., "Property-Based Testing in Practice", ICSE 2024. | Opened 2026-12-26. Read an author's copy. |
| [Naziri et al. 2026][multidomain]: "A Multi-Domain Study on the Effectiveness of LLMs at Writing Property-Based Tests", arXiv:2610.34487. | Opened 2026-12-26. Read the main sections. |
| [Konstantinou et al. 2026][codefirst]: "On the risk of coding before testing", arXiv:2607.05139. | Opened 2026-12-26. |
| [Shukla et al. 2026][specdriven]: "Spec-Driven PBT", arXiv:2611.15920. | Opened 2026-12-26. Read most of it, without parts of the appendices. |
| [Hypothesis][hypothesis]: "Stateful tests", [API reference][hypapi], and [replaying failures][hypreplay], Hypothesis documentation. | Opened 2026-12-24 and 2026-12-26. |
| [fast-check][fastcheck]: "Model based testing", and [properties][fcprops], fast-check documentation. | Opened 2026-12-24 and 2026-12-26. |
| [Wynne 2015][exmap]: Matt Wynne, "Introducing Example Mapping", 2015-12-08. | Opened 2026-12-24. |
| [Cucumber, BDD][cucumberbdd]: "Behaviour-Driven Development", Cucumber documentation. | Opened 2026-12-27. |
| Concordion: the start page of concordion.org. | Opened 2026-12-26. |
| Bucchieri 2026: Laura Bucchieri, "Tired of Reviewing Markdown? Make Yourself an HTML Spec Dashboard", Atomic Object, 2026-06-29. | Opened 2026-12-26. |
| Shihipar 2026: Thariq Shihipar, "Using Claude Code: The unreasonable effectiveness of HTML", Claude blog, 2026-05-20. | Opened 2026-12-26. |
| [Fowler 2012][pyramid]: Martin Fowler, "Test Pyramid", 2012-05-01. | Opened 2026-12-24. |
| [Fowler 2011][subcutaneous]: Martin Fowler, "Subcutaneous Test", 2011-02-14. | Opened 2026-12-24. |
| [Vocke 2018][vocke]: Ham Vocke, "The Practical Test Pyramid", 2018-02-26. | Opened 2026-12-24. |
| [Fowler 2024][ci]: Martin Fowler, "Continuous Integration", martinfowler.com, 2024-01-18. | Opened 2026-12-28. |
| [Google Testing Blog, mutation testing][mutation]: Goran Petrovic, "Mutation Testing", Google Testing Blog, April 2021. | Opened 2026-12-26. |
| [Fowler 2013][broadstack]: Martin Fowler, "Broad Stack Test", martinfowler.com, 2013-04-22. | Opened 2026-12-27. |
| [Wacker 2015][wacker]: Mike Wacker, "Just Say No to More End-to-End Tests", Google Testing Blog, 2015-04-22. | Opened 2026-12-24. |
| [Claude Code best practices][bestpractices]: Claude Code documentation. | Opened 2026-12-24. |
| [Claude Code skills][ccskills]: Claude Code documentation. | Opened 2026-12-24. |
| [Claude Code permission modes][ccperm]: Claude Code documentation. | Opened 2026-12-25. Read the section on protected paths. |
| [Claude Code settings reference][ccsettings]: Claude Code documentation. | Opened 2026-12-25. Read the entries for `pluginConfigs` and `skillOverrides`. |
| [Anthropic 2025][harness]: Justin Young, "Effective harnesses for long-running agents", 2025-11-26. | Opened 2026-12-24. |

[talk]: https://speakerdeck.com/o3/2026-devsumi-ozono
[column]: https://levtech.jp/media/detail_980/
[h08]: https://curiousduck.io/assets/pdfs/atddexample.pdf
[h24]: https://curiousduck.io/posts/collections/2024-06-27-atdd/
[baker]: https://arxiv.org/abs/2503.11926
[card]: https://assets.anthropic.com/m/785e231869ea8b3b/original/claude-3-7-sonnet-system-card.pdf
[mavin]: https://alistairmavin.com/ears/
[earspaper]: https://doi.org/10.1109/RE.2009.9
[kiroreq]: https://kiro.dev/docs/specs/feature-specs/requirements-first/
[kiro]: https://kiro.dev/docs/specs/
[kirobug]: https://kiro.dev/docs/specs/bugfix-specs/
[atlassian]: https://www.atlassian.com/agile/product-management/requirements
[meyer]: https://se.inf.ethz.ch/~meyer/publications/computer/contract.pdf
[hughes]: https://publications.lib.chalmers.se/records/fulltext/232550/local_232550.pdf
[hughes20]: https://doi.org/10.1007/978-3-030-47147-7_4
[pbtpractice]: https://doi.org/10.1145/3597503.3639581
[multidomain]: https://arxiv.org/abs/2610.34487
[codefirst]: https://arxiv.org/abs/2607.05139
[specdriven]: https://arxiv.org/abs/2611.15920
[hypothesis]: https://hypothesis.readthedocs.io/en/latest/stateful.html
[hypapi]: https://hypothesis.readthedocs.io/en/latest/reference/api.html
[hypreplay]: https://hypothesis.readthedocs.io/en/latest/tutorial/replaying-failures.html
[fastcheck]: https://fast-check.dev/docs/advanced/model-based-testing/
[fcprops]: https://fast-check.dev/docs/core-blocks/properties/
[exmap]: https://cucumber.io/blog/bdd/example-mapping-introduction/
[cucumberbdd]: https://cucumber.io/docs/bdd/
[pyramid]: https://martinfowler.com/bliki/TestPyramid.html
[subcutaneous]: https://martinfowler.com/bliki/SubcutaneousTest.html
[vocke]: https://martinfowler.com/articles/practical-test-pyramid.html
[mutation]: https://testing.googleblog.com/2021/04/mutation-testing.html
[broadstack]: https://martinfowler.com/bliki/BroadStackTest.html
[wacker]: https://testing.googleblog.com/2015/04/just-say-no-to-more-end-to-end-tests.html
[bestpractices]: https://code.claude.com/docs/en/best-practices
[ccskills]: https://code.claude.com/docs/en/skills
[ccperm]: https://code.claude.com/docs/en/permission-modes
[ccsettings]: https://code.claude.com/docs/en/settings-reference
[harness]: https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents
[ci]: https://martinfowler.com/articles/continuousIntegration.html

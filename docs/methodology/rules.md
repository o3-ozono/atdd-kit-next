# Rules of the atdd skill

[日本語](rules.ja.md)

This file belongs to the [methodology](README.md).
Each group of rules ends with "Why" and "Source". [README.md](README.md#how-to-read-these-documents) explains both.

The atdd skill runs acceptance test-driven development (ATDD): it writes the tests that decide completion before the implementation, and implements until they pass.

## Why ATDD

A coding agent that writes tests after it has seen the implementation can write tests that only confirm what the code already does.
Agents have also been observed making tests pass without solving the problem.

- [Baker et al. 2025][baker] describe a model that made tests pass trivially by changing the unit test files or the code that the tests depend on, and a model that wrote stubs in place of real implementations.
- The [Claude 3.7 Sonnet System Card][card] (section 6, "Excessive Focus on Passing Tests") reports that the model occasionally special-cased tests by "directly returning expected test values rather than implementing general solutions", and occasionally modified the failing tests. The report covers that one model.

Rules:

- Write the acceptance test before the implementation.
- Confirm that the acceptance test fails before implementing. This state is called red.
- Decide completion by the results of the acceptance tests. [Step 4](#step-4-check-the-completion-conditions-and-report) gives the exact conditions.
- Do not change a test to make it pass.

Why: A test that is written first and seen to fail first cannot be shaped to fit the implementation.
ATDD has been heavy for human teams.
[Hendrickson 2024][h24] writes that ATDD, as she described it in 2008, was "too heavyweight to be practical for most real world teams".
This project assumes that an agent can carry that cost.
No measurement supports the assumption yet.

Source: Author's material for the argument as a whole ([Talk][talk] slides 5 to 10, [Column][column]).
External for the observed agent behavior and for the weight of ATDD, as linked above.

## Scope

The atdd skill takes each task through four steps.

1. Classify the task.
2. Write the acceptance criteria (ACs) and the behavior contracts (BCs).
3. Write the tests first, then implement.
4. Check the completion conditions and report.

An AC is one condition that the finished task must satisfy.
A BC gives the preconditions and postconditions of an operation, and the invariants of the object that the operation works on.
Red is the state in which a test fails before the implementation exists, for the reason the test was written to detect.
The spec file holds the ACs and the BCs of one feature, and the page sums up the task for the user before the implementation.
[Terms](terms.md) gives the meaning of the other terms.

![The four steps, what each one leaves behind, and when it waits for an answer](figures/steps.svg)

A one-time question whose answer goes into the settings also waits for an answer. See [Project settings](reference.md#project-settings).
So does the question whether an AC may stay without a test. See [When a way to verify is missing](#when-a-way-to-verify-is-missing).

Rules:

- Accept the request in any form: a spoken request, an issue, a PRD (product requirements document), or a spec from another tool.
- Take requirements as input, not ACs. Write the ACs and the BCs inside the atdd skill.
- Do not build a mechanism for plugging skills in upstream. Whatever runs upstream hands over a request, and the form does not matter.
- Work without any optional skill. If a PRD, a Design Doc, or an ADR (architecture decision record) exists, read it as input.
- Keep out of the four steps everything that a project can do in its own way. Requirements, design, UI design, and review belong to the optional skills.
- Leave to the settings of the project what comes before and after the four steps, up to a merge or a release. The atdd skill reads there which skills to call and how far to go, see [Flow](../optional-skills/flow.md).

Why: Projects settle requirements and design in different ways.
The four steps take a request in any form, so they can follow any of these ways, and a project can replace everything upstream of them.
Projects also differ in how far an agent may go, so the four steps end with a report, and the settings say whether a commit or a merge follows.

Source: Original.

## Step 1: Classify the task

Ask the questions below in order.

| Question | If the answer is no |
|---|---|
| Does the request change the behavior of code? | Make the change and write no AC, no BC, and no test. The four steps end here. Typos, comments, and documentation-only changes fall here. |
| Is enough known to write the ACs? | Ask the user only the points that cannot be decided from the request. If they stay undecided, hand the request to an interview or a [spike](../optional-skills/requirements.md#spike). Both are optional skills. |
| Does the request fit in one task? | Split the request into tasks and take them one at a time, see [Taking a request that does not fit in one task](../optional-skills/flow.md#taking-a-request-that-does-not-fit-in-one-task). A PRD for the whole, when one is needed, is the job of an optional skill. |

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

## Step 2: Write the ACs

The [matrix](#what-each-task-type-requires) shows which parts of step 2 apply to each task type.

### Read the purpose from the request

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

### Write each AC as one EARS sentence

Use one of the patterns of EARS (Easy Approach to Requirements Syntax), a set of sentence patterns for requirements.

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
- Define in the spec file each word that an AC or a BC uses and that the request, the code, and the documents of the project do not explain. A definition says what the word means and holds no decision.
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
A reader who takes a word of an AC in another sense writes another test. A decision that stands among the definitions has no test.
Whether a behavior-preserving change can be verified depends on the tests that guard it.

Source: External for the patterns ([Mavin, EARS][mavin]).
The original paper is Mavin et al., "Easy Approach to Requirements Syntax (EARS)", RE 2009 ([DOI][earspaper]). It could not be opened, so nothing here relies on it.
Writing ACs in EARS is a choice of this project.
[Kiro][kiroreq] writes system behaviors in EARS in its requirements documents.
The rules for each task type are original.
The rule for definitions is original.
The rules for IDs are original. A spec file lives across many tasks, and its tests and records name an AC by its ID. A number that restarts in each file, or an ID that changes with its sentence, would point a test at another AC. The number of the issue also leads from an AC back to the request that introduced it.

### Write a BC for each operation

An AC and a BC describe the same operation in two ways. Neither is a part of the other.
An acceptance test checks an AC with one example.
As a rule, property-based testing (PBT) checks a BC: a test generates many inputs that satisfy a condition, and checks that a property holds for each of them.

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

### Write ACs for failures

- For a new feature and for a behavior change, write ACs for the cases in which the operation fails. Use the unwanted behaviour pattern.
- For a bug fix, write one only when the handling of a failure is the cause.

Why: Failure handling that no AC names gets no acceptance test.

Source: External for the pattern. [Mavin][mavin] defines it for the required response to undesired situations.
Requiring failure ACs per task type is original.

### Find gaps while writing

- List the other paths that reach the same outcome: another entry point, another role, another setting value. Decide for each path whether it needs an AC. If the project has a screen map, use its list of entry points.
- For an object that has states, write what the same trigger does in each state. If the project has a state table, check each pair of state and trigger against it. A pair that the table does not answer is a gap.
- Leave the search for counterexamples to PBT. See [Check each BC with PBT](#check-each-bc-with-pbt). PBT cannot find a purpose that no AC states. The questions to the user below are the place to catch that.
- Ask the user about each point that the request does not decide and whose answer changes what gets built. Ask before writing the ACs. Do not decide such a point yourself, and do not keep a list of assumptions.

This project does not have another model look for gaps in the ACs.

Why: A separate review costs tokens and time on every task, and no measurement shows what it finds.
Asking the same questions while writing costs two questions and a few lines of output.
Whether this finds as many gaps as a separate review has not been checked.
A point whose answer changes what gets built is a requirement, and only the user can decide it. A list of such points next to the ACs reads as settled, although the user decided none of them. A point whose answer changes nothing that gets built needs no record.
The reader in the next section answers a different question: whether a sentence has one meaning.

Source: External parts.
The unwanted behaviour pattern is in [Mavin][mavin].
[Hendrickson 2008][h08] gives example questions that draw out acceptance criteria while discussing a requirement.
[Wynne 2015][exmap] describes Example Mapping: a question that nobody present can answer goes on a card, and many question cards mean that much is still unknown about the story.
This project takes an open point as such a question: the agent asks the user and does not answer it itself. Example Mapping is a conversation among people, so applying it to an agent and a user is this project's reading.
The combination is original.

### Have one reader check what the sentences mean

- After writing the ACs and the BCs, have one reader without context read them once, before the user sees them. The reader is a subagent that gets only the definitions of the spec file, the ACs, and the BCs. The project settings choose its model, and can turn the reading off. See [Work that goes to a subagent](../optional-skills/flow.md#work-that-goes-to-a-subagent).
- The reader reports a sentence only when it has more than one meaning, uses a name that nothing explains, or contradicts another sentence. The reader does not suggest ACs.
- Rewrite each sentence that has a second meaning. Ask the user when the choice between the meanings changes what gets built and the request does not decide it.
- Do this once for each task, and do not have the result read again.

Why: The writer knows what was meant, so a second meaning is hard to notice for the writer.
A test and an implementation that follow different meanings of one sentence both look correct.
One reading has a fixed cost, and it ends with a list that the agent can act on. A review that looks for gaps has no such end.

Source: Original.
Tried once on 2026-12-27, on 15 ACs and one BC of this project with a small model. The reader took about 49,000 tokens and 17 seconds, most of the tokens for the start of the subagent, and gave seven findings. Each of them led to a rewritten sentence.
Whether tasks with this reading need fewer changes after red has not been checked.

### Assign each AC to a test layer

The layer of a test depends on how much of the application runs.
A test of an API can belong to any of the three layers.
E2E stands for end-to-end.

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
- In an Integration Test, choose for each part that the application depends on, such as a database or another service, whether the test runs the real part or a mock. A test that connects to one real service and replaces the others with mocks is an Integration Test.
- For a bug fix, use the lowest layer that reproduces the bug.
- Check a BC at the Unit Test layer. See [Check each BC with PBT](#check-each-bc-with-pbt).

Why: Tests in lower layers run faster and fail for fewer unrelated reasons.
Tests through a GUI are the most likely to fail for such reasons, so the limit to the main user flows covers only them.
For a part that the application depends on, running the real part checks the connection to it, and a mock keeps a failure of that part out of the test, so the choice is made for each part.

Source: External parts.
[Vocke 2018][vocke] describes end-to-end tests through a user interface and through a REST API, and writes that avoiding the GUI can make tests less flaky.
[Fowler 2013][broadstack] writes that a broad-stack test is often called an end-to-end test, and that a test through a service interface can be considered a broad-stack test of the server. He calls the difference from a test of one part a continuum.
The [Column][column] uses the names Unit Test and E2E Test. The lines between the three layers are this project's choice, because Vocke notes that the terms for tests are not settled.
[Vocke 2018][vocke] treats integration tests narrowly, and writes that he likes to "test one integration point at a time by replacing separate services and databases with test doubles". A mock in this document is what he calls a test double.
Leaving the choice to each test, without a limit of one real part, is original.
[Fowler 2012][pyramid] recommends many more low-level tests than tests through a GUI.
[Vocke 2018][vocke] writes "Push your tests as far down the test pyramid as you can", and asks for as few end-to-end tests as possible.
[Wacker 2015][wacker] gives 70% unit, 20% integration, and 10% end-to-end as a first guess, and says the mix differs for each team.
These are opinions from experience. None of the three gives data for a ratio.
The author's [Talk][talk] (slide 13) notes that one acceptance test for each AC makes the number of tests close to E2E Tests grow, which is why the layer is chosen for each AC.

### When a way to verify is missing

The four steps stay the same for every project.
What changes is the set of layers that an AC can be assigned to.

| Situation | What the atdd skill does | What the report adds |
|---|---|---|
| The target has no GUI: a CLI, a library, an HTTP API, a batch job. | Assign the layers in the same way. An E2E Test runs a command or sends an HTTP request, and a Unit Test can call the public API of a library. The project's test runner is enough. Do not call a skill for E2E Tests. | Nothing. |
| The target has a GUI, and the project settings name a skill for E2E Tests. | Call that skill to write the E2E Tests through the GUI. | Nothing. |
| The target has a GUI, the settings name no skill, and tests through the GUI already exist. | Write the test the way the existing tests are written. | Nothing. |
| The target has a GUI, and the project has no way to write a test through it. | Ask once whether the project will set one up. Do not choose or install a tool. If the answer is yes, ask for the name of the skill to use, save it in the project settings, and call that skill. If the answer is no, save the answer and do not ask again. Write the tests that would go through the GUI directly below the UI: an Integration Test, or an E2E Test that does not use the GUI. | For each such AC, that the GUI was not verified. The wiring from the UI components and any logic in the UI layer are outside the check. |
| The project has no test runner, and one comes with the language, such as `unittest` of Python or `node --test` of Node.js. | Write the tests for that test runner and do not ask, because it needs no install. If the project declined a test runner before, treat the task as in the last row. | Nothing. |
| The project has no test runner, and none comes with the language. | Ask once whether to add one. If the answer is no, treat the task as in the last row. | The same as in the last row. |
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
A test runner that comes with the language adds no dependency to the project, so a question about it stops the work and gives the user nothing to decide.
Naming what was left out keeps a lower-layer test from standing in for a check that it does not make.
An agent that decides alone that an AC cannot be tested leaves out the tests that are hard to write. A check that needs a browser or a run of an agent takes longer to write, and it can still be automated.

Source: External parts.
The sample application in [Hendrickson 2008][h08] is a command-line based server, and its acceptance tests reach the code through keywords that the developers hook up.
[Fowler 2011][subcutaneous] names a test that operates just under the UI a subcutaneous test. He warns that it leaves important behavior untested when logic lives in the UI.
[Vocke 2018][vocke] writes that "there's technically no need to write acceptance tests at the highest level of your test pyramid" when the design and the scenario allow a lower level.
The author's [Talk][talk] (slides 9 and 10) and [Column][column] describe acceptance tests as close to E2E Tests. They do not cover targets without a GUI or projects without a tool.
Asking once, saving the answer, using a test runner that comes with the language without a question, and listing what was left out are original.

### Tell the user where the ACs are and wait for the approval

- Tell the user where to read the ACs before the first test: the place of the page, or the path of the spec file when the project builds no page.
- Do not ask the agent to repeat the ACs as text in the reply.
- Hold the place of the page before the first test with hooks of the plugin, not with a sentence of the skill alone. After the page is built, the hooks refuse each tool call of the agent until a text of its reply gives the place. They let through the calls that translate, check, publish, or rebuild the page.
- Let a refused call through after two rounds of refusals, and when a hook cannot read its input.
- End the turn after the place with one question: whether the ACs and the BCs are right. Write no test and no code before the user has approved them.
- Write that question in the text of the reply, next to the place, also when the session offers a tool for asking the user.
- Answer a question about the ACs, or change them as the user asks, and then ask for the approval again. Ask again too when an AC or a BC changes later.
- Hold the wait with scripts, not with a sentence of the skill alone. `record.sh approve` writes down the approved texts. While an AC or a BC differs from its approved text, `record.sh` records no test and `check.sh` does not say that the task is complete.
- Refuse the record of an approval with a hook while the user has not written since the spec file or its page was last changed. This hook does not give way after two rounds.
- Wait in every project, unless its settings say `spec_approval: none`.
- Wait for no other approval, such as one of a PRD, a Design Doc, or a pull request.
- Wait for an answer only in these cases: the approval of the ACs and the BCs, a point that cannot be decided from the request, a one-time question about a missing way to verify, about the language of the spec files, or about the place of the page, an AC that the agent asks to leave without a test, and a change to a test, an AC, or a BC after red.

Why: Only the user knows whether the ACs match what they meant, and a wrong AC costs least while no test and no code is built on it.
An agent that goes on without the answer can merge a change whose ACs nobody read.
Approval at every stage slows each task and turns into a formality, so this is the only one. The user's other answers go to the points that only the user can decide.
The window of a question tool can cover the text of the reply, and the user cannot open the page before the answer.
An earlier rule asked for the ACs as text in the reply before the spec file. In 36 trial runs the agent never followed it, see [Trial runs of the atdd skill](trial-runs.md#trial-runs-of-the-atdd-skill). A rule that the agent does not follow promises the user a text that does not come, so the rule was removed.
A sentence did not hold the place of the page before the first test either. In 2 of 9 runs the agent wrote the first test without that line, and in 2 of 9 more runs after `page.py` printed the instruction as the last line of its output, see the same trial runs. A refused call stops the agent at the step where it skips the line, and the reason of the refusal tells it what to write.
A fault in a hook must not stop a task, so the hooks for the place give way after two rounds.
The hook for the approval does not, because an approval that the user never gave is worse than a task that stops.

Source: Original.
The hooks use what Claude Code gives a plugin: a hook that runs before a tool call can refuse the call with a reason that the agent reads (Claude Code documentation, "Hooks reference").
[Atlassian][atlassian] lists a required sign-off from all teams before work starts among the anti-patterns of requirements documents. This rule asks one person for one approval.
The author's [Talk][talk] (slide 18) puts human involvement in the upstream stages and leaves the downstream stages to the agent.

### Show the existing tests that the task outdates

An outdated test is a test file of the last commit that expects a behavior that the task changes.

- In a behavior change, look for the outdated tests when the ACs are written, before the user is asked for the approval.
- Record each of them with `record.sh outdated`: the file, whether the task rewrites or removes it, and a note that says what the test expects and what becomes of it.
- Show the records where the user reads the ACs: on the page, or in the reply that asks for the approval when the project builds no page. The approval of the ACs and the BCs covers them.
- Leave each recorded file as in the last commit until the user has approved.
- When an outdated test turns up after the approval, in any task type, leave its file as it is, record it, and ask for the approval again. Do the work of no later step before the answer.
- Hold this with scripts, not with a sentence of the skill alone. While a record is not approved, `record.sh` records no test and `check.sh` does not say that the task is complete.
- Let `check.sh` fail a test of an earlier task from which the task took a line without a record. It knows such a test by the ID of an AC or a BC of the spec file that the file held in the last commit.

Why: A test that is rewritten during the implementation can be fitted to the code, as an AC can.
The rule against rewriting after red covers the tests of the task. A test that stood before the task could change without notice, and the user read about it only in the report.
The user approves the ACs before the first test. Which existing tests change is part of what the user judges then: a test that the user expected to stay shows that the request was understood in another way.
A search can miss a test, so the rule also covers a test that turns up later. The command for all tests fails for such a test.
The script cannot tell a test from another file by its path, so it uses the ID that the skill writes into each test. A test without such an ID is left to the search of the agent.

Source: Original.
External for not editing tests: an agent prompt quoted in [Anthropic 2025][harness] calls removing or editing tests unacceptable. A record that the user approves before an existing test changes is original.

### Use the question tool of the session for questions

- When the session offers a tool for asking the user a question, ask with that tool, and write no question in the text of the reply.
- Say in the call of the tool what the question is about. For a question with fixed answers, give each answer as an option.
- When the session offers no such tool, ask in the text of the reply and end the turn.

Why: A question inside a long reply is easy to miss, and the user cannot tell which sentence waits for an answer.
A tool shows the question apart from the reply.
The user may see only the question while it is open, so the call has to carry what the question is about.
A session without a person has no such tool, so asking in the text of the reply stays.
Before the rule the agent chose the way itself. In 1 of 10 runs it asked where the page goes in a text although the session offered a tool, see [Trial runs of the atdd skill](trial-runs.md#trial-runs-of-the-atdd-skill).

Source: Original.
In Claude Code the tool is `AskUserQuestion`. The [tools reference][cctools] describes it: "Asks multiple-choice questions to gather requirements or clarify ambiguity."
The optional skills, such as the skills for a PRD and for design records, follow the same rule, see [Asking the user](../optional-skills/flow.md#asking-the-user).

### Build a page of the flow of the task

- Build a page when the ACs are written, before the first test, and tell the user where it is. Build it again when the spec file changes during the task. Do not update it after the completion check.
- The page serves one decision: whether the task goes the right way, from the request to the tests. Build it so that the user can make that decision in three minutes.
- Show the request in one sentence, and then four sections, always in the same order: why the task is done, how it is built, what must hold when it is done, and how it is tested. Take the first from the PRD (product requirements document) and the second from the Design Doc when the task has them, and name the source next to the heading.
- Sum up each section in 1 to 3 sentences. Do not cover every AC and BC of the task, and do not list the tests one by one.
- In the section on the tests, say what is real and what a stand-in replaces, and always say what no test checks.
- Fold the details of a section, at most 2 parts for each: a table with one row for one situation, the output of a command before and after the task, or a numbered list of steps. The title of a part names what the user finds there. Keep it within two lines on a phone. The script reports a title that is wider than 60 columns, where a full-width character counts as 2 columns.
- Give each section a number, and tell the user on the page to ask the agent about a section by its number. The agent answers from the code, the spec file, and the documents of the task.
- At the end of the section on what must hold, fold the full text of the ACs and the BCs that the task adds or changes. Show their IDs and their counts only there. Leave the other ACs and BCs of the spec file off the page, and its definitions too.
- The agent writes the sections in a sheet. A script builds the page from the sheet and the spec file. It refuses a summary with more than 3 sentences and details with more than 2 parts, and reports a page whose open text is wider than 1,200 columns. Nobody edits the page.
- Show no result of a test on the page. The tests and CI show the results.
- When the user speaks another language than the spec file, write the sections in the language of the user, and show a translation of each sentence in the folded part. A translation belongs to the exact text of a sentence. When the sentence changes, show the original until it is translated again.
- When the project names a writing check, run it on the text of the page before anybody sees the page.
- Ask once whether the page may go to a web page or stays a local file. A web page sends the text of the spec file to a service outside the project.
- The page is where the user reads the ACs. The reply gives its place and does not repeat the ACs.

Why: A long Markdown file is hard to read, and an AC that misses the request is cheapest to fix before the implementation.
A page with one purpose tells its reader what to do with it. A page that also shows the state of each AC after the check leaves its reader unsure what to decide with it. Completion is decided by the tests, so a second place for the results adds nothing.
The ACs alone do not show a wrong reason, a wrong design, or a test that replaces the part that matters. The user can only notice these with the whole flow in view.
A page that shows every AC or every test of the task gives the user the spec file again in another form, and hides what to look at. The user looks for the place that feels wrong, and reads the details only there.
The order never changes, so the user finds a section at the same place on every page.
An agent that writes the sheet leans toward adding text, so the script holds the limits.
In a table, the reader finds the row of one situation without reading the other rows. A printed output shows the change as the user will see it.
A folded part shows only its title, so the title has to say what is inside. The script reports a long title because an agent tends to write a sentence as the title.
A list of what no test checks lets the user object before the implementation. An empty list is a statement too, so the page always shows it.
An ID helps to find an AC in the spec file and says nothing about the behavior, so it stays with the full text.
The page has no list of points that the agent decided itself. A point that the request leaves open is a question to the user before the ACs are written (see [Find gaps while writing](#find-gaps-while-writing)).
A page that is written by hand, or generated once, stops matching the file.
In a spec file with thirty ACs of which a task changes two, the reader needs to find the two.
A wrong translation would hide a changed AC, so a sentence without a current translation stays in the original.

Source: External parts.
Laura Bucchieri ("Tired of Reviewing Markdown? Make Yourself an HTML Spec Dashboard", Atomic Object, 2026-06-29) describes a script that derives an HTML dashboard from the Markdown specs, so that it "never drifts out of sync" with the repository. Thariq Shihipar, on the Claude Code team, finds a Markdown file of more than a hundred lines difficult to read, and prefers HTML as an output format ("Using Claude Code: The unreasonable effectiveness of HTML", Claude blog, 2026-05-20).
[Cucumber][cucumberbdd] names documentation that is "automatically checked against the system's behaviour", and Concordion (the start page of concordion.org) shows the result of each example inside the text of the specification. This project does not put the results on the page: the tests and CI show them.
The table follows Kelley et al. ("A 'Nutrition Label' for Privacy", SOUPS 2009). In their laboratory study with 24 participants, a label in the form of a table let the participants find information more quickly and accurately than policies in natural language.
A page that is checked before the work goes on follows the pattern "Check answers" of the GOV.UK Design System, which gives users "a second chance to notice and correct errors before submitting data".
The counts of what the task adds, changes, and removes follow the last line that `terraform plan` prints, such as "Plan: 4 to add, 0 to change, 0 to destroy" (HashiCorp, the Terraform tutorial on the plan).
The single purpose of the page, the four sections and their order, the limits of 3 sentences, 2 parts, and 1,200 columns, the list of what no test checks, the questions by number, the limit of 60 columns for a title, the folded full text with the IDs, the translations, and the writing check are original.

## Step 3: Write the tests first, then implement

Follow the double loop.

![The outer loop for each AC and the inner loop for each part](figures/double-loop.svg)

1. Write the acceptance test of an AC. Run it and confirm that it is red.
2. Write a Unit Test for the next part. Run it and confirm that it fails.
3. Implement the part until the Unit Test passes.
4. Run the acceptance test. If it still fails, go back to 2. If it passes, take the next AC.

Rules:

- Write the properties for each BC before the implementation. See [Check each BC with PBT](#check-each-bc-with-pbt).
- For a bug fix, confirm that the reproduction test is red with the reported symptom before fixing.
- For a bug fix, guard the behavior that the fix could break. Confirm before the fix that its regression tests pass. For each test that was added for it, break the code of that behavior on purpose, record the failing run of the test with `record.sh broken`, and restore the code. `record.sh` is the [script that records the test runs](reference.md#the-completion-check). `record.sh guard` records an added test only after that run.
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
Recording an AC that holds before the implementation is original. It was added after a trial run, see [Trial runs of the atdd skill](trial-runs.md#trial-runs-of-the-atdd-skill).

### Check each BC with PBT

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
| Search | After implementing and before the completion check, run the properties once without the fixed seed and with 1,000 inputs. [After the pull request that added a test](#after-the-pull-request-that-added-a-test) says when a later pull request runs the search again. |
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

## Step 4: Check the completion conditions and report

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
- For a bug fix, list the guarded behavior, and say for which added tests `record.sh broken` recorded a failing run against code broken on purpose.
- For a BC that was checked with PBT, give the search: the number of inputs, and whether it found a failure.
- End the atdd skill with the report. Completion is decided by the test result of each AC, not by running the app and not by review comments.

Why: A check that returns pass or fail lets the agent find and fix its own gaps before it reports.
A report that mixes verified and unverified items reads as if everything was verified.
The search runs once and leaves no test and no record, so the report is the only place that shows that it ran.

Source: Author's material for treating the passing acceptance test as the end of the loop ([Talk][talk] slide 12) and for matching one acceptance test to one AC ([Talk][talk] slide 13, which calls it the standard practice).
External for giving the agent a check to run: [Claude Code best practices][bestpractices] recommend giving Claude something that returns pass or fail, such as a test.
The separate list of unverified ACs and BCs and the line about the search are original.

### When a test failed before the task

The command for all tests can fail for a test that the task did not touch, because that test already failed in the last commit.
The task is then not complete, and the agent cannot complete it by its own work.

Rules:

- Do not count the task as complete while such a test fails. The passing run of the command for all tests is what shows that the ACs of earlier tasks still hold.
- First try what removes the failure without a change to the code or the tests: take in the default branch of the remote when it holds a repair, and set up what the documents of the project ask for.
- Do not repair the test in the task, and do not change it, skip it, or take it out of a command. A repair is a change of its own, and the user has not asked for it.
- Record the test with `record.sh before` only when its command fails in the working tree, against the last commit, and against the default branch of the remote when the repository knows it. Give the reason why the task cannot make the test pass.
- When such tests are all that is left, ask the user whether to stop and repair them first, or to go on. Recommend to stop. Ask in every task.
- After the answer to go on, take the steps up to the pull request. Do not merge and do not release while such a test fails, also when the checks of the pull request pass.
- In the report, list each such test with its command and its reason, and say what the user answered.

Why: A way to go on while a test fails becomes the usual way when it is easy, and then a failing test is ignored like a test that does not exist.
These limits keep that way to the failures that the task cannot avoid.
The runs against the last commit and against the default branch of the remote show that neither the task nor a commit of its branch brought the failure.
The reason and the question put the decision before the user each time.
The merge stays with a person, because the checks of a project do not always run the test that fails.

Source: Original to this project.

## What each task type requires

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
| Tell the user where the ACs are, and wait for the approval | Yes | Yes | Yes | No |
| Record the existing tests that the task outdates, and show them before the approval | Only a test that turns up later | Yes | Only a test that turns up later | No |
| Write the acceptance test first and confirm red | Yes | Yes | Red with the reported symptom | Guarding tests pass before the change |
| Write properties for the BC first | Yes | Only the terms that change | Only when a BC was written | No |
| Search once with random inputs | Yes | Only the terms that change, and when the code of the operation of a BC changes | Only when a BC was written or the code of the operation of a BC changes | Only when the code of the operation of a BC changes |
| Guard behavior that works now | No | The tests of the ACs that stay | Name it, record its tests before the fix | Yes, before the change |
| Implement from the inner tests | Yes | Yes | Yes | Yes |
| Make every existing test pass | Yes | Yes | Yes | Yes |
| Do not rewrite tests, ACs, or BCs after red | Yes | Yes | Yes | Do not rewrite the guarding tests |
| Ask before changing them | Then back to step 2 | Then back to step 2 | Then back to step 2 | If the behavior must change, change the task type and go back to step 1 |
| Check the completion conditions | Yes | Yes | Yes | Added tests and existing tests |
| Report the result for each AC | Yes | Yes | Yes | Results of the existing tests |
| List what tests did not verify | Yes | Yes | Yes | Code that no test guards |

Source: Original, except the rows covered by the sections above.

## When the tests run

A test can run at three stages: on the machine of the developer before a push, on a pull request, and on the main branch after a merge.
The four steps of the atdd skill end before these stages. Its completion check is a run on the machine of the developer before a push: it runs the command that the project saved for every test, or for the selected tests after a split. The rules are for the project that uses the skill. When the flow of the project goes on to a push or a merge, the skill does it as the project says in its own rules.

| Stage | Tests by default | Tests after a split | When a test fails |
|---|---|---|---|
| Before a push, on the machine of the developer | Every test | The selected tests, and the acceptance tests of the ACs of the task | Do not push. |
| On a pull request | Every test | The selected tests | Do not merge the pull request. |
| On the main branch, after a merge | Every test | Every test | Fix the failure or revert the commit before other work. |

Rules:

- Run every test at every stage by default. The layer of a test does not decide its stage.
- Split the tests only when the run of every test takes more than 3 minutes. After a split, the project selects the tests of the first two stages, and runs every test on the main branch after a merge.
- Select the tests that the change touches. A project that cannot tell which tests a change touches selects the tests that take little time. The layer of a test does not decide the selection.
- Give the selection as one command of the project. The atdd skill runs that command at the completion check and selects no test itself.
- After a split, still run the acceptance tests of the ACs of the task before the pull request is merged.
- Run a test that CI cannot run on the machine of the developer, and write the result in the pull request.
- Leave this default only for the two kinds of run that [After the pull request that added a test](#after-the-pull-request-that-added-a-test) names.

Why: One command for every stage leaves no question about which test ran at which stage, and a failure shows before the merge.
A long run makes people wait or skip the run, so the limit says when a split is worth its cost.
The selection follows the change because a test of the code that changed is the one most likely to fail, whether it is fast or slow. A selection by time alone leaves out a slow test of that code, and its failure shows only after the merge.
Time stays as the second way because not every project can tell which tests a change touches, and a slow Unit Test delays a pull request as much as a slow E2E Test.
The selection is a command of the project because the way from a changed file to its tests depends on the language and the tools, and a selection can miss a test. The run of every test on the main branch finds what it missed.
A failure on the main branch reaches everyone who starts work from that branch, so the fix comes before other work.

Source: External parts.
The default of every test at every stage, the limit of 3 minutes, and the selection by time as the second way are original to this project.
[Fowler 2024][ci] runs the build with its tests on the machine of the developer before a push, and calls a build of ten minutes "perfectly within reason".
He writes that a failed build of the mainline "needs to be fixed right away", and that the best way is usually to revert the latest commit.
He also describes a second build with slower tests that runs after the first build.
[Vocke 2018][vocke] writes that the stages of a pipeline are "not driven by the types of tests but rather by their speed and scope".
[Hammant 2017][tia] calls the selection by the change test impact analysis, a way to work out "which tests should be run after a change to production code". Of one implementation he reports that "it would miss identifying impacted tests in some cases".

### After the pull request that added a test

The acceptance test of an AC and the properties of a BC stay in the project after the pull request that added them is merged.
From then on they run at the stages of every other test, with two exceptions: a one-time check and the search.

| Test | On a later pull request | On the main branch, after a merge |
|---|---|---|
| An acceptance test | Run it. After a split, run it only when the selection holds it. | Run it. |
| A one-time check | Do not run it. | Do not run it. |
| The properties of a BC, with the fixed seed | Run them. After a split, run them only when the selection holds them. | Run them. |
| The search with the properties of a BC | Run it once when the pull request changes the code of the operation of the BC. | Do not run it. |

A one-time check is the acceptance test of an AC that states a change that happens once, such as a data migration, and not a behavior that the code keeps.
After the change is in place, no later change to the code can make the test fail for the reason it was written to detect.

Rules:

- Keep an acceptance test in the runs after its task is complete. From then on it is the regression test of the behavior of its AC.
- Name a test as a one-time check in the pull request that adds it, and give the reason there. Do not take a test out of the runs after it failed at a later stage. Fix the failure.
- Do not name a test as a one-time check when the code that it checks can run again, such as a migration that ships to other installations.
- Let the project choose how the later stages leave out a one-time check. These rules do not decide whether the test file stays in the repository.
- Run the search once before the merge of each later pull request that changes the code of the operation of a BC, without the fixed seed and with 1,000 inputs.
- When the search finds a failing input, follow the table for failures in [Check each BC with PBT](#check-each-bc-with-pbt). An input that is added as an explicit example runs at every stage from then on.
- Do not move a test to a later stage because it fails at random. Take it out of the runs, fix it, and put it back. Set a limit on how long it stays out.
- Do not move an acceptance test to a later stage because a test at a lower layer checks the same behavior. Keep it at its stage, or replace it with the test at the lower layer.
- Do not add a run on a schedule for the search or for the slow tests by default.

Why: A later change can break the behavior of an AC, and the acceptance test of that AC is the test that shows it.
A one-time check cannot fail in that way. A run of it takes time, and a failure of it comes from something else, such as a schema that changed since then.
A test that is taken out after it failed hides what it found, so the name is given when the test is added.
The search uses random inputs, so it can fail on a pull request that did not cause the failure.
On a pull request that changes the code of the operation, the failure reaches the person who changes that code.
A test that fails at random says nothing at a later stage either.
A test at a lower layer that checks the same behavior makes the upper test a candidate for replacement, and a later stage would only delay what the upper test finds.
A run on a schedule is one more stage to set up and to watch, and the rules above place every test without it.

Source: External parts.

- Acceptance tests after the task: Jez Humble and David Farley ("Continuous Delivery: Anatomy of the Deployment Pipeline", InformIT, 2010-09-07) write that "The acceptance test stage also serves as a regression test suite, verifying that no bugs are introduced into existing behavior by new changes."
- One-time checks: Alberto Vena ("Testing Database Migrations in Ruby on Rails", Nebulab, 2019-03-20) writes of the tests of a data migration that "they can be removed once the migration has been pushed since they do not provide any regression value". He names projects where "that migration could run in the future" as a case for such tests. The GitLab documentation ("Testing Rails migrations at GitLab" and "Migration Squashing", no date shown) lists "Removes associated migration specs" among the steps of the task that squashes old migrations, so such tests can stay until then. It notes that "Migration tests are slow, and they add time to every pipeline that runs them." Both sources are about database migrations in one framework.
- Fixed seed and search: [Hypothesis, API reference][hypapi] separates "quick deterministic tests on every commit" from "a longer non-deterministic nightly testing run". [Goldstein et al. 2024][pbtpractice] report that fuzz testing at the company they studied is treated "as a separate step and run outside of the standard testing workflow".
- A search on a change to the code: the ClusterFuzzLite documentation ("Running ClusterFuzzLite", no date shown) describes fuzzing on a code change that is "designed to be fast", and writes "If code change fuzzing can determine which fuzzers are affected, it will run only those fuzzers." This is fuzzing, not PBT, so the rule for the search is an analogy.
- Tests that fail at random: [Fowler 2011][nondeterminism] writes "Place any non-deterministic test in a quarantined area", and adds "fix quarantined tests quickly". He gives two limits as examples: at most 8 tests in quarantine, and no longer than a week.

Original: the one-time check as a test that runs at no later stage, the rule to name it when it is added, the search on each pull request that changes the code of the operation, and no run on a schedule by default.
No source that was read takes an acceptance test out of every later stage when the test is added.

[talk]: https://speakerdeck.com/o3/2026-devsumi-ozono "「なぜ「テストが通った」は AI 時代に信用できなくなったのか 〜受け入れテスト駆動開発(ATDD)にたどり着くまで〜」, slides of a talk at Developers Summit 2026 FUKUOKA, 2026-09-11"
[column]: https://levtech.jp/media/detail_980/ "「AI時代もUnit Testは必要なのか？ E2E Testとの使い分けと新しいテスト設計」, Levtech LAB, 2026-12-09"
[h08]: https://curiousduck.io/assets/pdfs/atddexample.pdf "Elisabeth Hendrickson, Driving Development with Tests: ATDD and TDD, 2008"
[h24]: https://curiousduck.io/posts/collections/2024-06-27-atdd/ "Elisabeth Hendrickson, Acceptance Test Driven Development (ATDD) Revisited, 2024-06-27"
[baker]: https://arxiv.org/abs/2503.11926 "Bowen Baker et al., Monitoring Reasoning Models for Misbehavior and the Risks of Promoting Obfuscation, arXiv:2503.11926"
[card]: https://assets.anthropic.com/m/785e231869ea8b3b/original/claude-3-7-sonnet-system-card.pdf "Anthropic, Claude 3.7 Sonnet System Card"
[mavin]: https://alistairmavin.com/ears/ "Alistair Mavin, EARS: Easy Approach to Requirements Syntax"
[earspaper]: https://doi.org/10.1109/RE.2009.9 "Mavin et al., Easy Approach to Requirements Syntax (EARS), RE 2009"
[kiroreq]: https://kiro.dev/docs/specs/feature-specs/requirements-first/ "Kiro documentation, requirements"
[kiro]: https://kiro.dev/docs/specs/ "Kiro documentation, specs"
[kirobug]: https://kiro.dev/docs/specs/bugfix-specs/ "Kiro documentation, Bugfix Specs"
[atlassian]: https://www.atlassian.com/agile/product-management/requirements "Atlassian, What is a Product Requirements Document (PRD)?"
[meyer]: https://se.inf.ethz.ch/~meyer/publications/computer/contract.pdf "Bertrand Meyer, Applying 'Design by Contract', IEEE Computer, October 1992"
[hughes]: https://publications.lib.chalmers.se/records/fulltext/232550/local_232550.pdf "John Hughes, Experiences with QuickCheck: Testing the Hard Stuff and Staying Sane"
[hughes20]: https://doi.org/10.1007/978-3-030-47147-7_4 "John Hughes, How to Specify It! A Guide to Writing Properties of Pure Functions, LNCS 12053"
[pbtpractice]: https://doi.org/10.1145/3597503.3639581 "Harrison Goldstein et al., Property-Based Testing in Practice, ICSE 2024"
[multidomain]: https://arxiv.org/abs/2610.34487 "Naziri et al., A Multi-Domain Study on the Effectiveness of LLMs at Writing Property-Based Tests, arXiv:2610.34487"
[codefirst]: https://arxiv.org/abs/2607.05139 "Konstantinou et al., On the risk of coding before testing, arXiv:2607.05139"
[specdriven]: https://arxiv.org/abs/2611.15920 "Shukla et al., Spec-Driven PBT, arXiv:2611.15920"
[hypothesis]: https://hypothesis.readthedocs.io/en/latest/stateful.html "Hypothesis documentation, Stateful tests"
[hypapi]: https://hypothesis.readthedocs.io/en/latest/reference/api.html "Hypothesis documentation, API reference"
[hypreplay]: https://hypothesis.readthedocs.io/en/latest/tutorial/replaying-failures.html "Hypothesis documentation, replaying failures"
[fastcheck]: https://fast-check.dev/docs/advanced/model-based-testing/ "fast-check documentation, Model based testing"
[fcprops]: https://fast-check.dev/docs/core-blocks/properties/ "fast-check documentation, properties"
[exmap]: https://cucumber.io/blog/bdd/example-mapping-introduction/ "Matt Wynne, Introducing Example Mapping, 2015-12-08"
[cucumberbdd]: https://cucumber.io/docs/bdd/ "Cucumber documentation, Behaviour-Driven Development"
[pyramid]: https://martinfowler.com/bliki/TestPyramid.html "Martin Fowler, Test Pyramid, 2012-05-01"
[subcutaneous]: https://martinfowler.com/bliki/SubcutaneousTest.html "Martin Fowler, Subcutaneous Test, 2011-02-14"
[vocke]: https://martinfowler.com/articles/practical-test-pyramid.html "Ham Vocke, The Practical Test Pyramid, 2018-02-26"
[mutation]: https://testing.googleblog.com/2021/04/mutation-testing.html "Goran Petrovic, Mutation Testing, Google Testing Blog, April 2021"
[broadstack]: https://martinfowler.com/bliki/BroadStackTest.html "Martin Fowler, Broad Stack Test, 2013-04-22"
[wacker]: https://testing.googleblog.com/2015/04/just-say-no-to-more-end-to-end-tests.html "Mike Wacker, Just Say No to More End-to-End Tests, Google Testing Blog, 2015-04-22"
[cctools]: https://code.claude.com/docs/en/tools-reference "Claude Code documentation, Tools reference"
[bestpractices]: https://code.claude.com/docs/en/best-practices "Claude Code documentation, best practices"
[harness]: https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents "Justin Young, Effective harnesses for long-running agents, Anthropic, 2025-11-26"
[ci]: https://martinfowler.com/articles/continuousIntegration.html "Martin Fowler, Continuous Integration, 2024-01-18"
[tia]: https://martinfowler.com/articles/rise-test-impact-analysis.html "Paul Hammant, The Rise of Test Impact Analysis, 2017-08-22"
[nondeterminism]: https://martinfowler.com/articles/nonDeterminism.html "Martin Fowler, Eradicating Non-Determinism in Tests, 2011-04-14"

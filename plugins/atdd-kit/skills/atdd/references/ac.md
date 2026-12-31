# Writing ACs and BCs

Read this file before you write the ACs.

## Contents

- [EARS patterns](#ears-patterns)
- [Rules for ACs](#rules-for-acs)
- [BC](#bc)
- [ACs for failures](#acs-for-failures)
- [Finding gaps](#finding-gaps)
- [Open points and definitions](#open-points-and-definitions)
- [One reading without context](#one-reading-without-context)

## EARS patterns

Write each AC as one sentence in one of these patterns.

| Pattern | Use it when | Form |
|---|---|---|
| Ubiquitous | The response always holds. | The `<system>` SHALL `<response>`. |
| Event-driven | Something happens. | WHEN `<trigger>`, the `<system>` SHALL `<response>`. |
| State-driven | A state lasts. | WHILE `<state>`, the `<system>` SHALL `<response>`. |
| Unwanted behaviour | An undesired situation occurs. | IF `<trigger>`, THEN the `<system>` SHALL `<response>`. |
| Optional feature | The system includes a feature. | WHERE `<feature is included>`, the `<system>` SHALL `<response>`. |

Patterns can be combined: WHILE `<state>`, WHEN `<trigger>`, the `<system>` SHALL `<response>`.

A fixed pattern puts the condition, the actor, and the response into every AC.

## Rules for ACs

- Give each AC an ID. When the request names an issue, put the number of the issue after the letters and count from 1 for that issue: `AC-12-1`, `AC-12-2`, and so on for issue 12. When the task adds ACs to more than one spec file, continue the count across the files. An ID then stays unique when later tasks add ACs.
- Without an issue, continue the numbers of the spec file: `AC-1`, `AC-2`, and so on.
- Keep the ID of an AC that stands in the spec file, also when you rewrite its sentence and also when its ID has no issue number. The tests and the records name an AC by its ID, so a changed ID points them at nothing.
- Write the keywords WHEN, WHILE, IF, THEN, WHERE, and SHALL in English capitals, whatever the language of the sentence. Every AC needs SHALL. `check.sh` looks for it.
- Split an AC that does not fit in one EARS sentence.
- State a response that a test can decide. Prefer "shows the message 'Stock is short'" to "handles the error well".
- If a file in the project defines the names of screens or states, read it and use those names. Work without such a file when there is none.
- For a behavior change, rewrite the ACs that change and name the ACs that stay.
- For a bug fix, turn the steps to reproduce into one AC.

```text
AC-1 WHEN the user adds an item to the cart, the system SHALL show the total price including tax.
AC-2 IF the user adds more units than are in stock, THEN the system SHALL reject the addition and say that stock is short.
```

## BC

An EARS sentence describes one situation.
A BC states what must hold for every input, and that is the form a property test can check.

An AC and a BC describe the same operation in two ways, and neither is a part of the other.

| | AC | BC |
|---|---|---|
| Says | What happens in one situation. | What holds in every situation that satisfies the preconditions. |
| Number | One for each situation that matters. | One for each operation. |
| Checked with | One example. | Many inputs, or several examples without a PBT library. |

The preconditions set the range of a BC.
The situation of an AC lies inside that range or outside it, and an AC about something else has no BC.
Write down which one it is in the lines `ACs in range:` and `ACs out of range:` of the BC. The format is in `spec-file.md`.
An AC outside the range says what the system does with a call that the BC does not cover, such as an input that it rejects.

For each operation that the ACs touch, write three kinds of terms.

| Term | What it states |
|---|---|
| Precondition | What a call of the operation must satisfy. |
| Postcondition | What holds when the operation ends. |
| Invariant | What holds for the object before and after every operation. |

- For a new feature, write the BC.
- For a behavior change, write only the terms that change.
- For a bug fix, write a BC only when the bug broke an invariant.
- Give each BC an ID in the same way as an AC: `BC-12-1` when the request names issue 12, and `BC-1` without an issue.

```text
BC-1 add an item to the cart
Precondition: the quantity is 1 or more.
Postcondition: the total equals the sum of price including tax times quantity over all items in the cart.
Invariant: no item in the cart has a quantity above its stock.
```

Write terms that do not repeat the implementation.
"The total equals what `computeTotal` returns" compares the code with itself.

## ACs for failures

Failure handling that no AC names gets no acceptance test.

- For a new feature and for a behavior change, write ACs for the cases in which the operation fails. Use the unwanted behaviour pattern.
- For a bug fix, write one only when the handling of a failure is the cause.

## Finding gaps

Ask these questions while writing. The reader in the last section checks only what the sentences mean, so this is the place where gaps are found.

- Which other paths reach the same outcome? Think of another entry point, another role, and another setting value. Decide for each path whether it needs an AC. If the project has a screen map, use its list of entry points.
- For an object that has states, what does the same trigger do in each state? If the project has a state table, check each pair of state and trigger against it. A pair that the table does not answer is a gap.

Leave the search for counterexamples to the property tests of the BCs.
A property test cannot find a purpose that no AC states. The questions to the user are the place to catch that.

## Open points and definitions

- A point is open when the request, the code, and the documents of the project do not decide it. Read them first.
- Ask the user about each open point whose answer changes what gets built. Ask before you write the ACs, and do not decide such a point yourself.
- Do not list assumptions, in the spec file or in the report. An open point whose answer changes nothing that gets built needs no record.
- Define under the heading "Definitions" of the spec file each word that an AC or a BC uses and that the request, the code, and the documents of the project do not explain. Write what the word means, and no decision.

## One reading without context

You know what you meant, so you do not notice a sentence that means something else to others.
Before you write the spec file, have one subagent without the conversation read them.
The key `agent_ac_reading` of the settings, as `agents.sh show` printed it, decides the model.

| Value of `agent_ac_reading` | Do this |
|---|---|
| `none` | Start no subagent, and have nobody else read the text. Say in the report that nobody read the ACs without context. |
| `session` | Start one subagent and give the call no model. |
| The name of a model | Start one subagent on that model. |

- Give the call the description `atdd-kit ac-reading`, exactly in this form, and no type of agent. Wait for its result. A hook compares the call with the settings and refuses one that does not agree.
- Give the subagent only the prompt below with the text of the definitions, the ACs, and the BCs.
- Rewrite a sentence when a finding shows a second meaning. When the choice between the meanings changes what gets built and the request does not decide it, ask the user.
- Ignore a finding that gives no second meaning.
- Do this once for each task. Do not have the rewritten sentences read again.
- Where the agent cannot start a subagent, skip this and say in the report that nobody read the ACs without context.

```text
Read the text at the end once, as a reader who sees it for the first time.
You know only what this message says. Do not open files and do not search.

You will use the text to write tests and code, and the writer cannot answer questions.
An AC is an acceptance criterion in one EARS sentence.
A BC is a behavior contract with preconditions, postconditions, and invariants.

Report a sentence only for one of these reasons:
1. Two readers could write different tests from it, because a word, a condition, or a reference has more than one meaning.
2. It uses a name that this message does not explain, and the test depends on what the name means.
3. It contradicts another sentence of the text.

Do not report style, grammar, missing features, or ideas for more ACs.
If nothing qualifies, answer "none".

Answer with one table and nothing else:
| ID | Quote | Reason (1, 2, or 3) | The possible meanings | A sentence with one meaning |

Text:
<the definitions, the ACs, and the BCs>
```

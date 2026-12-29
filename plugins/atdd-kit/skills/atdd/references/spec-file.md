# The spec file

Read this file in step 2 before writing the spec file.

## Where it lives

- One file for each feature: `<spec_dir>/<feature>/spec.md`. `spec_dir` comes from the settings and defaults to `specs`.
- `<feature>` is a short name in lowercase letters, digits, and hyphens, such as `cart` or `bill-split`.
- Look for an existing spec file of the feature first. If one exists, rewrite it. Do not start a second file for the same feature.
- Keep the file after the task ends. It always shows the current ACs of the feature.

## Language

- Write the sentences in the language that `spec_language` gives.
- Without that setting, follow the language of the existing spec files.
- If there are none, ask once which language to use and save the answer as `spec_language`.

These parts stay in English in every language, because `check.sh` and readers use them as markers:

- the headings below
- the IDs: `AC-1`, `BC-1`, and with the number of an issue `AC-12-1`, `BC-12-1`
- the EARS keywords: WHEN, WHILE, IF, THEN, WHERE, SHALL
- the labels: `Layer:`, `Not verified:`, `Steps:`, `Check:`, `Precondition:`, `Postcondition:`, `Invariant:`, `ACs in range:`, `ACs out of range:`

## Format

```markdown
# <feature>

## Definitions

- <a word that the ACs or the BCs use, and what it means>

## Acceptance criteria

### AC-1
WHEN the user adds an item to the cart, the system SHALL show the total price including tax.

Layer: Unit Test

### AC-2
IF the user adds more units than are in stock, THEN the system SHALL reject the addition and say that stock is short.

Layer: Integration Test. The GUI is not verified.

### AC-3
The system SHALL show the total in a size that is easy to read on a phone.

Not verified: No test can decide whether the size is easy to read.
Steps: Open the cart on a phone and read the total at arm's length.

### AC-4
IF the user adds an item with the quantity 0, THEN the system SHALL reject the addition and say that the quantity must be 1 or more.

Layer: Unit Test

## Behavior contracts

### BC-1 add an item to the cart
- Precondition: the quantity is 1 or more.
- Postcondition: the total equals the sum of price including tax times quantity over all items in the cart.
- Invariant: no item in the cart has a quantity above its stock.

Check: PBT
ACs in range: AC-1, AC-2
ACs out of range: AC-4
```

In Japanese, the same AC reads like this.

```markdown
### AC-1
WHEN ユーザーが商品をカートに追加する、システムは SHALL 税込の合計金額を表示する。

Layer: Unit Test
```

## Rules

- Start each AC with a heading that begins with its ID, such as `### AC-1` or `### AC-12-1`. Start each BC the same way, followed by the name of the operation.
- Use each ID once in the file. A file can hold IDs with and without an issue number: `AC-12-1`, `AC-2-1`, `AC-12`, and `AC-1` are four different IDs.
- Write one EARS sentence with SHALL under each AC heading.
- Give each AC that a test verifies a `Layer:` line with `E2E Test`, `Integration Test`, or `Unit Test`. For an E2E Test, add what the test uses, such as `E2E Test (command)`. Say there when the GUI is not verified.
- Only after the user agreed to leave an AC without a test, give that AC a `Not verified:` line with the reason and a `Steps:` line with the steps for a person to verify it. An AC needs both lines. Keep each on one line.
- Give each BC a `Check:` line: `PBT`, or `examples` when the project has no PBT library. A BC that no test checks gets a `Not verified:` line with the reason.
- Give each BC a line `ACs in range:`, and a line `ACs out of range:` when an AC describes a call that does not satisfy the preconditions. Write AC IDs with commas between them. No script can tell from the sentences which BC an AC belongs to, so these lines say it.
- List an AC once, under the BC whose operation it describes. Leave out an AC that describes no operation with a BC, such as one about the size of a text.
- Update these lines when you add or remove an AC. They are not part of the terms, so a change to them needs no new red.
- Write no level-2 heading other than "Definitions", "Acceptance criteria", and "Behavior contracts".
- Under "Definitions", write what a word of the ACs or the BCs means, and nothing else. Write no assumption and no decision there: ask the user about a point that the request leaves open, as `ac.md` says. Leave out the section when no word needs a definition.
- Leave out the "Behavior contracts" section when the task type needs no BC.
- Do not put headings that begin with an ID inside the text for any other purpose.

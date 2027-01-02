# The page of a spec file

Read this file before you build the page.

The page serves one decision: whether the task goes the right way, from the request to the tests. The user makes it right after the ACs are written, before the implementation, and should need no more than three minutes for it.
The page shows the request and four sections, always in the same order: why the task is done, how it is built, what must hold when it is done, and how it is tested. Each section is a summary of at most 3 sentences. The user reads the four summaries, notices what looks wrong, opens the details there, and asks you about it by the number of the section.
You write the sections in a sheet for the task. A script builds the page from the sheet and the spec file. Do not write or edit the HTML yourself.
At the end of the section "What must hold", one folded part holds the full text of the ACs and the BCs that the task adds or changes, with their IDs. The page shows no other AC or BC, and no definition of the spec file.
It shows no result of a test. The tests and CI show the results, so do not update the page after the completion check.

## Contents

- [Where the page goes](#where-the-page-goes)
- [Write the sheet](#write-the-sheet)
- [Build the page](#build-the-page)
- [Translate the sentences](#translate-the-sentences)
- [Check the text](#check-the-text)
- [Show the page](#show-the-page)
- [Build the page again](#build-the-page-again)

## Where the page goes

Read `spec_page` in the settings.

| Value | What to do |
|---|---|
| `artifact` | Build the page and put it on a private web page with the artifact tool of the session. Without such a tool, do what `local` says and tell the user. |
| `local` | Build the page and give the user the path of the HTML file. |
| `none` | Build no page. Skip the rest of this file. |
| Not set | Ask once which of the three to use, and save the answer. Say that `artifact` sends the text of the spec file to the service that hosts the page. |

`page.py` needs Python 3. Where `python3` is missing, tell the user and continue without a page. Do not install it.

## Write the sheet

The sheet is one JSON file for one task. Write it after `record.sh reset` and before you build the page.
Its path is `.atdd-kit/page/<name>.sheet.json`. `<name>` is the path of the spec file from the project root, without `.md` and with `__` in place of each `/`: `specs/cart/spec.md` gives `.atdd-kit/page/specs__cart__spec.sheet.json`.
A sheet of an earlier task shows that task. Replace it.

```json
{
  "kind": "Bug fix #12",
  "title": "The cart keeps its items after a failed payment",
  "request": "Keep the items in the cart when a payment fails.",
  "why": {
    "from": "Issue #12",
    "summary": ["A failed payment empties the cart.", "The user has to collect every item again."],
    "details": [
      {"output": "What the user sees", "now": "$ cart pay\nPayment failed. The cart is empty.",
       "after": "$ cart pay\nPayment failed. [[3 items are still in the cart.]]"}
    ]
  },
  "how": {
    "from": "Plan",
    "summary": ["The cart is emptied after the payment, and no longer before it."],
    "path": ["Cart", "Stock", "Payment"],
    "details": [
      {"steps": "The order of a payment", "items": [
        "Reserve the stock",
        "Take the payment",
        {"text": "Empty the cart", "change": "changed", "note": "It was the first step"}
      ]}
    ]
  },
  "what": {
    "summary": ["The cart changes only after a payment that succeeds."],
    "all": ["The items stay", "The amounts stay", "The stock is released"],
    "details": [
      {"table": "Each result of a payment", "columns": ["Result", "Before", "After"], "rows": [
        ["The payment fails", "Empties the cart", "Keeps the items"],
        ["The payment succeeds", {"same": true}, {"same": true}]
      ]}
    ]
  },
  "test": {
    "summary": ["A test pays with a card that is refused and reads the cart.", "A stand-in takes the place of the payment service."],
    "untested": ["The real payment service"]
  }
}
```

Every key of the sheet is required, and so are the keys of a section that the table marks.

| Key | Required | Value |
|---|---|---|
| `kind` | Yes | The task type and the number of the issue. The page shows it above the title. |
| `title` | Yes | What the task changes for the user, in one sentence. |
| `request` | Yes | What the user asked for, in one sentence and in the words of the user. |
| `why`, `how`, `what`, `test` | Yes | The four sections. |
| `summary` | In each section | A list of 1 to 3 sentences. The page shows them open. |
| `from` | In `why` and `how` | Where the section comes from. The table below gives the value. |
| `path` | No, only in `how` | The parts that work together, in the order in which they run. The page shows them in one row with arrows. |
| `all` | No, only in `what` | Conditions that must all hold, in a few words each. The page shows them side by side. |
| `untested` | In `test` | What no test checks. Write an empty list when there is nothing: the page then says so. |
| `details` | No | At most 2 parts that the user opens when the summary raises a question. |

A part of the details has one of the keys `table`, `output`, and `steps`. The value of that key is the title of the part. It is the only text of the part that shows before the user opens it. A part can have a `note`.

| Key | Value |
|---|---|
| `columns`, `rows` | The columns of a table, and its rows. A row has one cell for each column. A cell is a text, or an object with the keys below. |
| `text`, `note` | The text of a cell or of a step, and a smaller line under it. |
| `same` | In a cell: `true` when the task does not change it. The page shows the label "Unchanged", and marks the last cell of the other rows as changed. |
| `not` | In a cell: what does not happen. The page shows it after the sign `✕`. |
| `now`, `after` | In an output: what the command prints now, and what it prints after the task. Give one or both. The page shows them under the labels "Before the change" and "After the change". Put `[[` and `]]` around the part to mark. |
| `items` | The steps of a list of steps. A step is a text, or an object with `text`, `note`, and `change`. |
| `change` | In a step: `added` or `changed`. |

The script refuses a sheet with another key, a summary with no sentence or with more than 3, and details with more than 2 parts.

### What each section says

| Section | What to write | Where to take it from |
|---|---|---|
| `why` | The problem of the user, and what is better after the task. | The PRD, when the task has one in `docs/issues/<issue>/prd.md`: write `PRD` in `from`. Otherwise the issue or the request: write `Issue #12` or `Request`. |
| `how` | Which parts change and how they work together, and the choice that decides the most. | The Design Doc, when the task has one in `docs/issues/<issue>/design-doc.md`: write `Design Doc` in `from`. Otherwise an ADR, or your plan after you read the code: write the name of the ADR, or `Plan`. |
| `what` | The rule that the ACs and the BCs follow, what stays as it is, and what happens when something goes wrong. | The spec file. |
| `test` | What the tests run and how far that is from real use: what is real, and what a stand-in replaces. Do not list the tests one by one. | The `Layer:` and `Check:` lines of the spec file, and your plan for the tests. |

Write the sections for a user who has three minutes, who does not read the ACs one by one, and who has not seen the code.

- Say how the task goes as a whole, so that a wrong turn shows. A reader who gets every detail no longer sees what to look at.
- Write the sheet in the language of the page, in the words that a person uses in that language for a screen or a document.
- Write short sentences that say one thing each. The script prints `long:` for a phrase of more than 80 characters.
- Say in `untested` what you know that the tests leave out. The user can then decide whether that is acceptable.
- Put into the details what answers the next question: the goal and what is left out, the options that lost and the reasons, the behavior before and after, the cases that go wrong, and the parts of the tests. Leave the details out when the summary says it all.
- Use a table when something depends on the situation, with one row for one situation. Use an output when the task changes what a command prints or a screen shows, and copy the text as the ACs give it. Use steps when the task adds or changes a step of a procedure. Keep a table to a few rows.
- Write the title of a part as the name of what the user finds there. Aim for one line on a phone: about 16 full-width characters, or about 30 letters. The script prints `long:` for a title that is wider than 60 columns. A full-width character counts as 2 columns, and every other character as 1.
- Write no ID of an AC or a BC in the sheet. An ID says nothing about the behavior, and the full text of every AC and BC of the task stands in its folded part.
- Say nothing that the request, the documents of the task, and the spec file do not support. Do not list assumptions or points that you decided yourself. Settle an open point with the user before you write the ACs.

## Build the page

Run the script from the project root, after `record.sh reset` and before you write the first test. `<language>` is the language of the conversation, such as `ja`.
The script reads from the records of `reset` which ACs and BCs stood before the task.

```bash
python3 "${CLAUDE_SKILL_DIR}/scripts/page.py" <spec-file> --lang <language>
```

The script prints the paths of the page, of its text, and of the translation file.
All of them are in `.atdd-kit/page/`, which Git ignores.

The script exits with an error and leaves the page as it is when the sheet has another form than the one above. Fix the sheet and run the script again.

| Line of the output | Meaning | What to do |
|---|---|---|
| `long: <phrase>` | A phrase of the sheet is longer than 80 characters, or the title of a part is wider than 60 columns. | Shorten the phrase, or split it. |
| `long page: <width>` | The text that shows before the user opens anything is wider than 1,200 columns. | Shorten the summaries, or move text into the details. |

Run the script again until it prints no such line.

The script writes the hash of the spec file into the page. While `spec_page` is `artifact` or `local`, `record.sh` reads that hash and refuses to record an AC or a BC when the page is missing or older than the spec file. Run the script again after each change to the spec file, also after a change to a `Layer:` line.
The script also reads the outdated records of the spec file, which `record.sh outdated` wrote: the existing tests that the task rewrites or removes, see `outdated.md`. The page shows them in the section on the tests without an entry in the sheet: one open line with their numbers, and a folded list with each file and its note. `record.sh` refuses in the same way while the page is older than those records, so run the script again after each call of `record.sh outdated`.
Where `python3` is missing, `record.sh` does not look for the page. Set `ATDD_KIT_PYTHON` when Python 3 has another command name.

## Translate the sentences

The full text of an AC or a BC comes from the spec file. When the language of the page differs from `spec_language`, the script prints a line `untranslated: <sentence>` for each sentence of an AC or a BC of the task without a translation, and adds it to the translation file.
The sheet needs no translation, because you write it in the language of the page.

1. Fill in the empty entries of that file. Leave the keys as they are, because the script finds a translation by the exact text of the original.
2. Write what the sentence means in the way a person writes in that language. A word-for-word translation of an EARS sentence is hard to read.
3. Keep the numbers, the names, the conditions, and the strength of the original. Keep names in backticks as they are.
4. Keep `{n}`, `{v}`, and the other names in braces in the labels.
5. Write every sentence in the same style as the labels of the page. The Japanese labels use the plain form, not the polite form.
6. Run the script again. It must print no `untranslated:` line.

A sentence that changes in the spec file is shown in the original until you translate it again.

## Check the text

When the settings give `writing_check`, run that check on the text file before anybody sees the page. It is the name of a skill or a command.

- Fix a phrase in the sheet, a translation in the translation file, and an original sentence in the spec file. After red, an AC or a BC changes only with the agreement of the user.
- Build the page again after a fix.
- If the check cannot run, tell the user, and do not say that the text was checked.

## Show the page

With `artifact`, publish the HTML file as it is.
Write the address to a file next to the page, with the ending `.url` in place of `.html`.
When that file exists, update the page at that address, so that the user keeps one link for each feature.
If the page at that address is gone, create a new one and replace the address in the file.

Then write a text to the user that gives the place of the page: the address, or the path of the HTML file.
Write that text before you call the next tool, and before the first test exists.
Unless the settings say `spec_approval: none`, this text ends the turn and asks for the approval, as the section "Wait for the approval" of `SKILL.md` says. With `spec_approval: none`, go on without waiting for an answer.

The hooks of the skill hold you to this order. After `page.py` has built a page, they refuse each call of Write, Edit, or Bash until a text of your reply holds the place of that page.
They do not refuse a call that translates, checks, publishes, or rebuilds a page: a call of Write or Edit on a file under `.atdd-kit` or on the spec file of the page, and a Bash command that holds `page.py` or `.atdd-kit/page/`.
When a call is refused, write the line with the place and make the call again.

The page tells the user to ask about a section by its number, such as "Why this way in 2?". Answer from the code, the spec file, and the documents of the task, and say so when you do not know. When the answer changes the task, change the spec file and the sheet and build the page again. A page that you build after an answer of the user needs a new approval, also when only its wording changed.

## Build the page again

Build the page again each time the spec file or an outdated record changes during the task, so that the page never shows an older AC or an older list of the tests that change.
Update the sheet first when the change touches what a section says.
Translate, check the text, and show the page at the same address, as above.

# The page of a spec file

Read this file in step 2 before you build the page.

The page serves one decision: whether the ACs and the BCs match the request. The user makes it right after the ACs are written, before the implementation, and should need no more than three minutes for it.
The page shows the points that the user checks for that decision, and no more than 5 of them. You choose them and write them in a sheet for the task: each point as a table, as the output of a command, or as steps.
Below the points, one folded part holds the full text of the ACs and the BCs that the task adds or changes, with their IDs. The page shows no other AC or BC, and no definition of the spec file.
It shows no result of a test. The tests and CI show the results, so do not update the page after the completion check.
A script builds the page from the spec file and the sheet, and refuses a sheet with more than 5 points.
Do not write or edit the HTML yourself.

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
A sheet of an earlier task shows the points of that task. Replace it.

```json
{
  "kind": "Bug fix #12",
  "title": "The cart keeps its items after a failed payment",
  "parts": [
    {"table": "A failed payment no longer empties the cart", "columns": ["Situation", "Before", "After"], "rows": [
      ["The payment fails", "Empties the cart", "Keeps the items"],
      ["The payment succeeds", {"same": true}, {"same": true}]
    ]},
    {"output": "The message says how many items are left",
     "now": "$ cart pay\nPayment failed. The cart is empty.",
     "after": "$ cart pay\nPayment failed. [[3 items are still in the cart.]]"},
    {"steps": "The cart is emptied only after the payment", "items": [
      "Reserve the stock",
      "Take the payment",
      {"text": "Empty the cart", "change": "changed", "note": "It was the first step"}
    ]}
  ]
}
```

| Key | Value |
|---|---|
| `kind` | The task type and the number of the issue. The page shows it above the title. |
| `title` | What the task changes for the user, in one sentence. |
| `parts` | The points to check, in the order of the page, and no more than 5. Each part has one of the keys `table`, `output`, and `steps`. The value of that key is the title of the point: what the user checks there, in one phrase. The page shows it under the label "Point to check" with the number of the point. A part can have a `note`. |
| `columns`, `rows` | The columns of a table, and its rows. A row has one cell for each column. A cell is a text, or an object with the keys below. The page marks the last column. |
| `text`, `note` | The text of a cell or of a step, and a smaller line under it. |
| `same` | In a cell: `true` when the task does not change it. The page shows the label "Unchanged". |
| `not` | In a cell: what does not happen. The page shows it after the sign `✕`. |
| `now`, `after` | In an output: what the command prints now, and what it prints after the task. Give one or both. The page shows them under the labels "Before the change" and "After the change". Put `[[` and `]]` around the part to mark. |
| `items` | The steps of a list of steps. A step is a text, or an object with `text`, `note`, and `change`. |
| `change` | In a step: `added` or `changed`. |

The script refuses a sheet with another key, and a sheet with more than 5 parts.

Choose the points for a user who has three minutes and who does not read the ACs one by one.

- Ask what the user would most regret finding wrong after the implementation, and make each answer a point. These are the usual ones: what the user sees or gets that differs from now, what the task removes or stops doing, a case next to the change that stays as it is, and what happens when something goes wrong.
- Leave out what the user does not decide with: how the code is built, the names inside it, the test layers, and an AC that only repeats the request. The full text of every AC and BC of the task stands in the folded part, so the points do not have to cover them.
- Write no ID of an AC or a BC in the sheet.
- Do not list assumptions or points that you decided yourself. Settle an open point with the user before you write the ACs.

Write each point so that it can be checked at a glance.

- Write the sheet in the language of the page, in the words that a person uses in that language for a screen or a document.
- Choose the part by what the point says. Use a table when the behavior depends on the situation, with one row for one situation and, for a change, a column for before and a column for after. Use an output when the task changes what a command prints or a screen shows, and copy the text as the ACs give it. Use steps when the task adds or changes a step of a procedure.
- Write phrases, not sentences. Leave out the subject where the point gives it. The script prints `long:` for a phrase of more than 80 characters, and most phrases should be far shorter.
- Write the title of a point as the name of what the user checks, or as one short statement with one clause. A title that runs over several lines reads as a paragraph, and the user no longer sees where a point starts. Aim for one line on a phone: about 16 full-width characters, or about 30 letters. The script prints `long:` for a title that is wider than 60 columns. A full-width character counts as 2 columns, and every other character as 1.
- Keep a table to a few rows. A table that needs more rows holds more than one point, or a point that the user does not need.
- Put nothing on the sheet that the ACs and the BCs do not say, except what happens now.
- Put the point that matters most first.

## Build the page

Run the script from the project root, after `record.sh reset` and before you write the first test. `<language>` is the language of the conversation, such as `ja`.
The script reads from the records of `reset` which ACs and BCs stood before the task.

```bash
python3 "${CLAUDE_SKILL_DIR}/scripts/page.py" <spec-file> --lang <language>
```

The script prints the paths of the page, of its text, and of the translation file.
All of them are in `.atdd-kit/page/`, which Git ignores.

The script exits with an error and leaves the page as it is when the sheet has another form than the one above, or more than 5 parts. Fix the sheet and run the script again.
For each phrase of the sheet that is longer than 80 characters, and for each title of a point that is wider than 60 columns, the script prints a line `long: <phrase>`. Shorten the phrase, or split the row, and run the script again until it prints no such line.

The script writes the hash of the spec file into the page. While `spec_page` is `artifact` or `local`, `record.sh` reads that hash and refuses to record an AC or a BC when the page is missing or older than the spec file. Run the script again after each change to the spec file, also after a change to a `Layer:` line.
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

Then write one line of text to the user that gives the place of the page: the address, or the path of the HTML file.
Write that line before you call the next tool, and before the first test exists. Then go on without waiting for an answer.

The hooks of the skill hold you to this order. After `page.py` has built a page, they refuse each call of Write, Edit, or Bash until a text of your reply holds the place of that page.
They do not refuse a call that translates, checks, publishes, or rebuilds a page: a call of Write or Edit on a file under `.atdd-kit` or on the spec file of the page, and a Bash command that holds `page.py` or `.atdd-kit/page/`.
When a call is refused, write the line with the place and make the call again.

## Build the page again

Build the page again each time the spec file changes during the task, so that the page never shows an older AC.
Update the sheet first when the change touches a point that it shows.
Translate, check the text, and show the page at the same address, as above.

# The page of a spec file

Read this file in step 2 before you build the page.

The page serves one decision: whether the ACs and the BCs match the request. The user makes it right after the ACs are written, before the implementation.
The page shows the assumptions first, then the ACs and the BCs. Beside ACs and BCs of earlier tasks, it marks the ones that this task added or changed.
It shows no result of a test. The tests and CI show the results, so do not update the page after the completion check.
A script builds the page from the spec file, so the page and the file cannot say different things.
A solid frame shows the range of a BC, and each AC is an arrow from its situation to the expected behavior. The lines `ACs in range:` and `ACs out of range:` of the spec file decide the frame of each AC.
Do not write or edit the HTML yourself.

## Contents

- [Where the page goes](#where-the-page-goes)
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

## Build the page

Run the script from the project root, after `record.sh reset` and before you write the first test. `<language>` is the language of the conversation, such as `ja`.
The script reads from the records of `reset` which ACs, BCs, and assumptions stood before the task.

```bash
python3 "${CLAUDE_SKILL_DIR}/scripts/page.py" <spec-file> --lang <language>
```

The script prints the paths of the page, of its text, and of the translation file.
All of them are in `.atdd-kit/page/`, which Git ignores.

The script writes the hash of the spec file into the page. While `spec_page` is `artifact` or `local`, `record.sh` reads that hash and refuses to record an AC or a BC when the page is missing or older than the spec file. Run the script again after each change to the spec file, also after a change to a `Layer:` line.
Where `python3` is missing, `record.sh` does not look for the page. Set `ATDD_KIT_PYTHON` when Python 3 has another command name.

## Translate the sentences

When the language of the page differs from `spec_language`, the script prints a line `untranslated: <sentence>` for each sentence without a translation, and adds it to the translation file.

1. Fill in the empty entries of that file. Leave the keys as they are, because the script finds a translation by the exact text of the original.
2. Write what the sentence means in the way a person writes in that language. A word-for-word translation of an EARS sentence is hard to read.
3. Write the translation of an AC as `<condition> → <response>`, with one space on each side of the arrow. The page shows the two parts on the two sides of the ID. For an AC without a condition, write the response only.
4. Keep the numbers, the names, the conditions, and the strength of the original. Keep names in backticks as they are.
5. Keep `{n}`, `{v}`, and the other names in braces in the labels.
6. Write every sentence in the same style as the labels of the page. The Japanese labels use the plain form, not the polite form.
7. Run the script again. It must print no `untranslated:` line and no `undivided:` line. The second one names an AC whose translation has no arrow.

A sentence that changes in the spec file is shown in the original until you translate it again.

## Check the text

When the settings give `writing_check`, run that check on the text file before anybody sees the page. It is the name of a skill or a command.

- Fix a translation in the translation file, and an original sentence in the spec file. After red, an AC or a BC changes only with the agreement of the user.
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
Translate, check the text, and show the page at the same address, as above.

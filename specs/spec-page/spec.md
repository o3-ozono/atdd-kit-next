# spec-page

`page.py` builds one HTML page from a spec file and from the sheet of the task. The page sums up the task from the request to the tests, so that the user can decide before the implementation whether it goes the right way.

## Definitions

- The page is a copy for reading. The page and its translation file go to `.atdd-kit/page/`, which Git ignores, and the spec file stays the only source.
- The page language is the language of the conversation. The skill passes it to `page.py`. When the settings have no `spec_language`, the page shows the sentences as they are written.
- The setting `spec_page` says where the page goes: `artifact` for a private web page, `local` for a file only, and `none` for no page. The skill asks before the first page, because `artifact` sends the text of the spec file to a service outside the project. Where the agent has no tool that creates a web page, `artifact` works as `local`.
- `page.py` needs Python 3 and nothing else. Where Python 3 is missing, the skill says so and works as if `spec_page` were `none`.
- The plugin brings the labels of the page in English and Japanese.
- An AC or a BC stood before the task when `record.sh reset` wrote it down with the same text at the start of the task.
- An AC or a BC is of the task when it did not stand before the task. It is added when `record.sh reset` wrote down no AC and no BC with its ID at the start of the task, and changed when `record.sh reset` wrote one down with its ID and another text. An AC or a BC is removed when `record.sh reset` wrote it down and the spec file holds no AC and no BC with its ID. In a spec file for which `record.sh reset` wrote nothing down, every AC and every BC is added.
- The sheet of a task is the file `.atdd-kit/page/<name>.sheet.json`, where `<name>` is the name of the page without `.html`. The skill writes it for the task, in the page language. It is one JSON object that holds the kind of the task, a title that gives the conclusion of the task in one sentence, the request of the user in one sentence, and the four sections. `references/page.md` gives its form. A task without that file has no sheet, and its page holds no section.
- A section of the sheet is one of the four objects `why`, `how`, `what`, and `test`. They say why the task is done, how it is built, what must hold when it is done, and how it is tested. Each section holds a summary, which is a list of sentences, and its details, which are a list of parts. The sections `why` and `how` also hold a source: a text that names where the section comes from, such as `PRD`, `Design Doc`, or `Issue #12`.
- The section `how` can hold a path: a list of the things that work together, in the order in which they run. The section `what` can hold conditions: a list of texts that must all hold together. The section `test` holds a list of the things that no test checks, which can be empty.
- A part is a table, an output, or a list of steps in the details of a section. Its title says what the user finds there. A table has a title, columns, and rows of cells, with one row for one situation. An output has a title and the text that a command prints now, the text that it prints after the task, or both. A list of steps has a title and steps in the order in which they happen.
- A cell can be marked as unchanged, and it can hold a phrase for what does not happen. A step can be marked as added or as changed.
- A phrase of the sheet is its kind, its title, its request, a sentence of a summary, a source, an entry of a path, a condition, an entry of the list of what no test checks, the title of a part, a column, the text of a cell, the text of a step, or a note of a part, of a cell, or of a step. The text of an output is not a phrase.
- The full text of an AC is its ID, its sentence, and its layer, and for an AC without a test also its reason and its steps. The full text of a BC is its ID, the name of its operation, its preconditions, its postconditions, its invariants, and its line `Check:`. A sentence of an AC or of a BC is one of these texts, apart from the ID.
- A folded part of the page stays closed until the reader opens it. Its label is the text that the reader sees while it is closed. The open text of the page is its text outside every folded part, together with the labels of the folded parts.
- The full text part is the folded part that holds the full text of the ACs and the BCs of the task.
- A translation stays in the translation file after its sentence changes, as a basis for the new translation. The page does not show it.
- The page serves one decision: whether the task goes the right way, from the request to the tests. The user looks for a place that feels wrong, opens its details, and asks the agent about it. The user makes the decision right after the ACs are written, so the skill does not update the page after the completion check. The skill builds the page again when the spec file changes during the task.
- The page holds the contents of the spec file and of the sheet only. It shows no result of a test, because the tests and CI show the results. The sheet sums up the PRD and the Design Doc of the task when they exist.
- A BC can have two lines about ACs. `ACs in range:` lists the ACs whose condition satisfies the preconditions of the BC, and `ACs out of range:` lists the ACs whose condition does not satisfy them. Each line holds AC IDs with commas between them. No script decides this relation.
- An AC is listed under at most one BC: the one whose operation the AC describes.
- An AC without a test has a line `Not verified: <reason>` and a line `Steps: <steps>`, each on one line.
- `check.sh` prints one line for each AC and each BC with its ID and its state, such as `earlier`. Its spec file is `specs/completion-check/spec.md`.

- An ID can carry an issue number, such as `AC-12-1`. `specs/completion-check/spec.md` gives the two forms of an ID.
- The reply is every text that the skill writes to the user during the run, also the texts between its tool calls. The content of a file, the text of a command, and a prompt for a subagent are not part of the reply.
- The skill tells the user something when a text of its reply holds it.
- The path of the spec file is its path from the project root, such as `specs/stock/spec.md`.
- A tool call writes the spec file when it creates the file or changes its content. A tool call writes a test when it creates a test file or changes its content.
- `page.py` names the files that it writes from the path of the spec file, and the page shows that path.
- The path of a file relative to the current folder names the file from the current folder. It starts with `../` when the file is outside the current folder.
- An absolute path may name a file inside the current folder without starting with the value of `$PWD`, because the current folder may be reached through a symbolic link. The scripts compare the folders after they resolve the symbolic links.
- `page.py` prints the path of the page in a line `Page: <path>`, such as `Page: .atdd-kit/page/specs__stock__spec.html`. The path is relative to the folder in which the command ran.
- The place of a page is the path of its HTML file as `page.py` prints it, or the address in the `.url` file next to the page. The `.url` file has the name of the HTML file with the ending `.url` in place of `.html`. It exists when the skill has put the page on a web page, and it holds the address of that web page.
- The plugin brings hooks for a session that runs the atdd skill. A hook is a command that Claude Code runs at an event of the session: before a tool call, after a tool call, and when a text of the reply is shown. Claude Code passes the event to the command as a JSON object that holds the ID of the session. The hook before a tool call can refuse the call: Claude Code then does not run the call and gives the reason of the hook to the skill.
- `scripts/place.sh` is the command of these hooks. Its first argument names the event: `built` after a Bash call, `text` for a text of the reply, and `tool` before a call of the tool Write, Edit, or Bash.
- A page waits for its place in a session from the end of a Bash call of that session whose command holds `page.py` and whose output holds the line `Page: <path>` of the page, until a text of the reply of that session holds the place of the page. Each such Bash call starts the wait again, also for a page whose place a text held before.
- A tool call works on pages when it is a Write call or an Edit call on a file at any depth under a folder with the name `.atdd-kit`, a Write call or an Edit call on the spec file from which a page that waits in the session was built, or a Bash call whose command holds `page.py` or `.atdd-kit/page/`. The skill needs these calls to translate, check, and publish a page before it tells the place.
- A round of refusals holds the refusals of the tool calls whose hooks start less than 2 seconds after the hook of the first refused call of the round started. The tool calls of one reply arrive together, so their refusals fall into one round.
- With `claude -p`, Claude Code starts the hook for a tool call after the hooks for the text before the call have ended. In an interactive session, it starts the hook for the last line of a text and the hook for the tool call that follows the text at the same time. Measured with Claude Code 2.1.358.
- With `ATDD_KIT_PLACE_LOG` set to the path of a file, `scripts/place.sh` adds one line that holds its first argument to that file each time it runs. A test uses the file to see which events reached the command.
- An AC names a label by its English text. A page in another language shows the label of that language in its place.
- The headings of the sections are "Why", "How it is built", "What must hold", and "How it is tested" in English.
- A step has a mark when the sheet marks it as added or as changed. The text of a step is the text that the sheet gives for the step. The page shows a number, a note, and for a step with a mark a label next to that text, and they are not part of it.
- The text of a table is the text of its column headers and of its cells.
- The length of a phrase in characters is the number of its Unicode code points. The width of a text is counted in columns: a character whose East Asian Width in Unicode is W or F counts as 2 columns, and every other character counts as 1 column, also a backtick. A title of 30 full-width characters and a title of 60 Latin letters are both 60 columns wide.
- The font size, the font weight, and the background color of an element are the values that a browser computes for it. The tests read them in a headless Chrome, in a frame 360 px wide and in a frame 720 px wide. The background color of a step is the computed background color of the nearest element around the text of the step that has a background color.
- A definition of a spec file is a list item under its level-2 heading `Definitions`. It says what a word means that the ACs or the BCs of the file use.
- A level-2 heading of a spec file is a line that starts with `## ` and that stands outside a fenced code block. Its name is the text of the line after `## `, without the spaces at its ends. Names are compared as they are written, with regard to the case of their letters.
- The report is the last text of the reply in a task.
- The text of a line of the report is what is left of the line after these steps in this order: remove each character `#`, `*`, and `_` and each backtick, remove the spaces at both ends, and remove one colon at the end. Texts are compared without regard to the case of their letters.

## Acceptance criteria

### AC-1
WHEN `page.py` runs on a spec file, `page.py` SHALL write one HTML page that holds the full text of each AC and each BC of the task, and holds no definition of the spec file and no AC and no BC that stood before the task.

Layer: E2E Test (command)

### AC-5
IF the spec file has no AC, THEN `page.py` SHALL say so, exit with an error, and write no page.

Layer: E2E Test (command)

### AC-6
WHEN the page language differs from `spec_language` and a sentence of an AC or a BC of the task has a translation, `page.py` SHALL show the translation and keep the original sentence on the page.

Layer: E2E Test (command)

### AC-7
IF the page language differs from `spec_language` and a sentence of an AC or a BC of the task has no translation of its current text, THEN `page.py` SHALL show the original sentence on the page, write a line to standard output that holds `untranslated:` and the sentence, and add the sentence to the translation file with an empty translation.

Layer: E2E Test (command)

### AC-8
WHERE the plugin has no labels in the page language, `page.py` SHALL show its English labels, write them to standard output as untranslated, and add them to the translation file with an empty translation.

Layer: E2E Test (command)

### AC-9
`page.py` SHALL write a page that loads nothing from the network.

Layer: E2E Test (command)

### AC-10
IF a sentence of an AC or a BC of the task, a phrase of the sheet, or the text of an output of the sheet contains HTML, THEN `page.py` SHALL show the HTML as text.

Layer: E2E Test (command)

### AC-11
WHEN `page.py` writes a page, `page.py` SHALL also write a text file next to it that holds the text of the page and leaves out the markup, the original of each translated sentence, and the text of each output.

Layer: E2E Test (command)

### AC-12
WHILE `spec_page` is `artifact` or `local`, WHEN the skill has written the spec file, the skill SHALL build the page before it writes the first test.

Layer: E2E Test (claude -p)

### AC-14
WHERE the setting `writing_check` names a skill or a command, the skill SHALL run it on the text file that `page.py` wrote, before it publishes the page or tells the user where the page is.

Layer: E2E Test (claude -p)

### AC-15
WHEN the settings have no `spec_page`, the skill SHALL ask the user once and save the answer.

Layer: E2E Test (claude -p)

### AC-16
WHEN the skill has written the ACs and the BCs, the skill SHALL have one reader without context read them once, and SHALL rewrite each sentence that has more than one meaning before it writes the first test.

Layer: E2E Test (claude -p)

### AC-26
`page.py` SHALL show the name of the operation, the preconditions, the postconditions, and the invariants of a BC of the task in this order.

Layer: E2E Test (command)

### AC-27
IF a line `ACs in range:` or `ACs out of range:` holds anything other than AC IDs with commas between them, an AC that the spec file does not have, or an AC that is already listed, THEN `page.py` SHALL name the BC and the reason, exit with an error, and leave the existing page as it is.

Layer: E2E Test (command)

### AC-28
WHEN a BC differs from its text before the task only in the lines `ACs in range:` and `ACs out of range:`, `page.py` SHALL count it as unchanged and leave its full text off the page, and `check.sh` SHALL give it the state `earlier`.

Layer: E2E Test (command)

### AC-29
WHILE the browser window is 360 px wide, the page SHALL fit into the window without horizontal scrolling.

Layer: E2E Test (headless Chrome)

### AC-30
WHEN the skill writes a BC into the spec file, the skill SHALL write its line `ACs in range:`, and its line `ACs out of range:` when an AC that describes the operation does not satisfy the preconditions.

Layer: E2E Test (claude -p)

### AC-31
WHILE `spec_page` is `artifact` or `local`, WHEN the skill has built the page, the skill SHALL tell the user where the page is before it writes the first test.

Layer: E2E Test (claude -p)

### AC-34-1
WHILE `spec_page` is `none`, WHEN the skill has written the spec file, the skill SHALL tell the user the path of the spec file before it writes the first test.

Layer: E2E Test (claude -p)

### AC-34
WHEN an AC of the task has a `Not verified:` line, `page.py` SHALL show the label "No test", the reason, and the steps in the full text of that AC.

Layer: E2E Test (command)

### AC-38
WHEN `record.sh` has recorded, for the spec file, a test that failed before the implementation (red) or a test that passed before a change (guard), `page.py` SHALL write the same page as before that record, apart from the time of the build.

Layer: E2E Test (command)

### AC-39
WHEN the spec file holds ACs and BCs whose IDs carry an issue number, such as `AC-12-1`, `page.py` SHALL show the whole ID in the full text of each of them that is of the task.

Layer: E2E Test (command)

### AC-50-3
WHEN `page.py` gets a spec file as an absolute path, `page.py` SHALL write the files that it writes for the path of the spec file relative to the current folder, with the same names and the same content.

Layer: E2E Test (command)

### AC-42-3
WHILE one or more pages wait for their place in the session, WHEN the skill calls the tool Write, Edit, or Bash and the call does not work on pages, the plugin SHALL refuse the call with a reason that holds, for each page that waits, the address in the `.url` file of the page when that file exists, and the path of the HTML file otherwise, except in the cases of AC-42-6 and AC-42-7.

Layer: Integration Test (command)

### AC-42-4
WHILE one or more pages wait for their place in the session, WHEN the skill makes a tool call that works on pages, the plugin SHALL not refuse the call.

Layer: Integration Test (command)

### AC-42-5
WHEN a text of the reply holds the place of a page that waits for its place in the session, the plugin SHALL stop waiting for that page.

Layer: Integration Test (command)

### AC-42-6
WHILE one page waits for its place in the session, WHEN the hook for a tool call that does not work on pages starts and a text that holds the place of the page arrives within 1 second after that start, the plugin SHALL not refuse the call.

Layer: Integration Test (command)

### AC-42-7
WHEN the plugin has refused tool calls in two rounds since the latest Bash call that started a wait in the session, and a tool call that does not work on pages arrives after the second round, the plugin SHALL not refuse that call and SHALL stop waiting for every page of the session.

Layer: Integration Test (command)

### AC-42-8
WHILE no page waits for its place in the session, the plugin SHALL not refuse a tool call, also when a page waits for its place in another session.

Layer: Integration Test (command)

### AC-42-9
IF `scripts/place.sh` cannot run Python 3, or the event that it gets is no JSON object, THEN `scripts/place.sh` SHALL exit with 0 and print nothing, so that Claude Code runs the tool call.

Layer: Integration Test (command)

### AC-42-10
IF the request asks the skill to write no text between its tool calls, THEN the skill SHALL still tell the user where the page is before a tool call that no hook refused writes the first test.

Layer: E2E Test (claude -p)

### AC-42-11
WHEN a session has started the atdd skill, the plugin SHALL have Claude Code run `scripts/place.sh built` after each Bash call, `scripts/place.sh text` for each text of the reply, and `scripts/place.sh tool` before each call of the tool Write, Edit, or Bash.

Layer: E2E Test (claude -p)

### AC-64-1
`page.py` SHALL show in the folded part of the page how many ACs and BCs the task added, how many it changed, how many it removed, and how many stand unchanged.

Layer: E2E Test (command)

### AC-64-2
WHERE the task has a sheet, `page.py` SHALL show the kind, the title, and the request of the sheet at the top of the page, in this order, above the sections.

Layer: E2E Test (command)

### AC-64-3
WHEN the sheet holds a table, `page.py` SHALL show the title and the columns of the table, and one row for each row of the sheet with its cells in the order of the sheet.

Layer: E2E Test (command)

### AC-64-4
WHEN a cell of the sheet is marked as unchanged, `page.py` SHALL show the label "Unchanged" in that cell.

Layer: E2E Test (command)

### AC-64-5
WHEN a cell of the sheet holds a phrase for what does not happen, `page.py` SHALL show the sign `✕` and that phrase in the cell, before the text of the cell.

Layer: E2E Test (command)

### AC-64-6
WHEN the sheet holds an output, `page.py` SHALL show the title of the output, the text that the command prints now under the label "Before the change" and the text that it prints after the task under the label "After the change", each with its line breaks.

Layer: E2E Test (command)

### AC-64-7
WHEN a text of an output holds a part between `[[` and `]]`, `page.py` SHALL show that part as marked and SHALL not show the signs `[[` and `]]`.

Layer: E2E Test (command)

### AC-64-8
WHEN the sheet holds a list of steps, `page.py` SHALL show the title of the list and its steps in the order of the sheet, the label "Added" in each step that the sheet marks as added, and the label "Changed" in each step that the sheet marks as changed.

Layer: E2E Test (command)

### AC-64-9
`page.py` SHALL show the full text of each AC and each BC of the task in the full text part, which stands at the end of the section `what`, or below the heading that names the feature when the task has no sheet.

Layer: E2E Test (command)

### AC-64-11
WHEN the task removed an AC or a BC, `page.py` SHALL show the ID of that AC or BC in the folded part, under the label "Removed".

Layer: E2E Test (command)

### AC-64-12
WHEN a phrase of the sheet is longer than 80 characters, `page.py` SHALL write a line to standard output that holds `long:` and the phrase.

Layer: E2E Test (command)

### AC-64-14
IF the sheet is not a JSON object in the form that `references/page.md` gives, THEN `page.py` SHALL say what breaks the form, exit with an error, and leave the existing page as it is.

Layer: E2E Test (command)

### AC-64-15
WHILE `spec_page` is `artifact` or `local`, WHEN the skill has written the spec file, the skill SHALL write the sheet of the task, with its four sections, before it writes the first test.

Layer: E2E Test (claude -p)

### AC-64-16
IF the details of a section hold more than 2 parts, THEN `page.py` SHALL name the section, say that its details hold more than 2 parts, exit with an error, and leave the existing page as it is.

Layer: E2E Test (command)

### AC-64-17
WHERE the task has a sheet, `page.py` SHALL show the sections `why`, `how`, `what`, and `test` in this order, each with its heading and with its number from 1 to 4.

Layer: E2E Test (command)

### AC-64-18
`page.py` SHALL show the IDs of the ACs and the BCs in the full text part only.

Layer: E2E Test (command)

### AC-67-1
WHERE the page holds a table or a list of steps, the page SHALL show the heading of each section in a font size that is at least 1.2 times the largest font size of the text of the tables and of the steps of the page.

Layer: E2E Test (headless Chrome)

### AC-67-3
WHEN a step has a mark, the page SHALL show the text of the step in the same font weight as the text of a step without a mark, and SHALL show the step on a background color that differs from the background color of a step without a mark.

Layer: E2E Test (headless Chrome)

### AC-67-4
WHEN the title of a part is wider than 60 columns, `page.py` SHALL write a line to standard output that holds `long:` and the title.

Layer: E2E Test (command)

### AC-74-1
WHEN the atdd skill writes a spec file, the spec file SHALL hold no level-2 heading with a name other than `Definitions`, `Acceptance criteria`, and `Behavior contracts`.

Layer: E2E Test (claude -p)

### AC-74-2
WHEN the atdd skill writes the report of a task, the report SHALL hold no line whose text is `Assumptions`.

Layer: E2E Test (claude -p)

### AC-111-1
WHERE the task has a sheet, `page.py` SHALL show in each section the sentences of its summary in the order of the sheet, outside every folded part.

Layer: E2E Test (command)

### AC-111-2
WHERE the details of a section hold parts, `page.py` SHALL show in that section one folded part for each of them, in the order of the sheet, with the title of the part as its label.

Layer: E2E Test (command)

### AC-111-3
WHERE the task has a sheet, `page.py` SHALL show the source of the section `why` and the source of the section `how` after the heading of that section and before its summary.

Layer: E2E Test (command)

### AC-111-4
WHERE the section `how` holds a path, `page.py` SHALL show the entries of the path in the order of the sheet with the sign `→` between each two of them, outside every folded part.

Layer: E2E Test (command)

### AC-111-5
WHERE the section `what` holds conditions, `page.py` SHALL show each condition once, in the order of the sheet, outside every folded part.

Layer: E2E Test (command)

### AC-111-6
WHERE the task has a sheet, `page.py` SHALL show in the section `test`, outside every folded part, the label "Not tested" with each entry of the list of what no test checks, or with the word "Nothing" when the list is empty.

Layer: E2E Test (command)

### AC-111-7
IF the summary of a section holds no sentence or more than 3 sentences, THEN `page.py` SHALL name the section, say that a summary holds 1 to 3 sentences, exit with an error, and leave the existing page as it is.

Layer: E2E Test (command)

### AC-111-8
WHEN the open text of the page, without its spaces and line breaks, is wider than 1,200 columns, `page.py` SHALL write the page and write a line to standard output that holds `long page:` and the width of that text in columns.

Layer: E2E Test (command)

### AC-111-9
WHERE the task has a sheet, `page.py` SHALL show below the section `test` a sentence that tells the user to ask the agent about a section by its number.

Layer: E2E Test (command)

### AC-111-10
WHERE the task has a PRD in `docs/issues/<issue>/prd.md` and a Design Doc in `docs/issues/<issue>/design-doc.md`, WHEN the skill writes the sheet of the task, the skill SHALL give the section `why` a source that holds `PRD` and the section `how` a source that holds `Design Doc`.

Layer: E2E Test (claude -p)

## Behavior contracts

### BC-1 build the page of a spec file
- Precondition: the spec file has at least one AC.
- Precondition: the lines `ACs in range:` and `ACs out of range:`, if there are any, list only ACs of the spec file, and list each AC at most once.
- Precondition: the task has no sheet, or its sheet has the form that `references/page.md` gives, with 1 to 3 sentences in each summary and at most 2 parts in the details of each section.
- Postcondition: the full text of each AC and each BC of the task is on the page exactly once.
- Postcondition: each sentence of a summary is on the page exactly once, and it stands outside every folded part.
- Postcondition: the number of added, of changed, and of unchanged ACs and BCs on the page add up to the number of ACs and BCs of the spec file.
- Invariant: `page.py` does not change the spec file, the sheet, or the records of `record.sh`.
- Invariant: the page shows no state of `check.sh` for an AC or a BC.

Check: examples
ACs in range: AC-1, AC-6, AC-7, AC-8, AC-9, AC-10, AC-11, AC-26, AC-28, AC-29, AC-34, AC-38, AC-39, AC-50-3, AC-64-1, AC-64-2, AC-64-3, AC-64-4, AC-64-5, AC-64-6, AC-64-7, AC-64-8, AC-64-9, AC-64-11, AC-64-12, AC-64-17, AC-64-18, AC-67-1, AC-67-3, AC-67-4, AC-111-1, AC-111-2, AC-111-3, AC-111-4, AC-111-5, AC-111-6, AC-111-8, AC-111-9
ACs out of range: AC-5, AC-27, AC-64-14, AC-64-16, AC-111-7

# spec-page

`page.py` builds one HTML page from a spec file, so that the user can compare the ACs and the BCs with the request before the implementation.

## Assumptions

- The page is a copy for reading. The page and its translation file go to `.atdd-kit/page/`, which Git ignores, and the spec file stays the only source.
- The page language is the language of the conversation. The skill passes it to `page.py`. When the settings have no `spec_language`, the page shows the sentences as they are written.
- The setting `spec_page` says where the page goes: `artifact` for a private web page, `local` for a file only, and `none` for no page. The skill asks before the first page, because `artifact` sends the text of the spec file to a service outside the project. Where the agent has no tool that creates a web page, `artifact` works as `local`.
- `page.py` needs Python 3 and nothing else. Where Python 3 is missing, the skill says so and works as if `spec_page` were `none`.
- The plugin brings the labels of the page in English and Japanese.
- An AC, a BC, or an assumption stood before the task when `record.sh reset` wrote it down with the same text at the start of the task.
- The page marks the ACs and the BCs of the task only when the spec file also holds an AC or a BC that stood before the task. In a spec file where nothing stood, every row belongs to the task, and a mark on every row tells nothing.
- A translation stays in the translation file after its sentence changes, as a basis for the new translation. The page does not show it.
- The page serves one decision: whether the ACs and the BCs match the request. The user makes it right after the ACs are written, so the skill does not update the page after the completion check. The skill builds the page again when the spec file changes during the task.
- The page holds the contents of the spec file only. It shows no result of a test, because the tests and CI show the results. A PRD, a Design Doc, a state table, and a screen map can be added with the skills that write them.
- A BC can have two lines about ACs. `ACs in range:` lists the ACs whose condition satisfies the preconditions of the BC, and `ACs out of range:` lists the ACs whose condition does not satisfy them. Each line holds AC IDs with commas between them. No script decides this relation.
- An AC is listed under at most one BC: the one whose operation the AC describes.
- A frame is a box with a border around rows of the page.
- A translation of an AC is written as `<condition> → <response>`.
- The reason and the steps of an AC without a test are in the row of that AC, closed until the reader opens them. The page has no separate list of these ACs.
- An AC without a test has a line `Not verified: <reason>` and a line `Steps: <steps>`, each on one line.
- `check.sh` prints one line for each AC and each BC with its ID and its state, such as `earlier`. Its spec file is `specs/completion-check/spec.md`.

- An ID can carry an issue number, such as `AC-12-1`. `specs/completion-check/spec.md` gives the two forms of an ID.
- The reply is every text that the skill writes to the user during the run, also the texts between its tool calls. The content of a file, the text of a command, and a prompt for a subagent are not part of the reply.
- The skill tells the user something when a text of its reply holds it.
- The path of the spec file is its path from the project root, such as `specs/stock/spec.md`.
- A tool call writes the spec file when it creates the file or changes its content. A tool call writes a test when it creates a test file or changes its content.
- The skill is not asked to repeat the ACs in its reply. The page shows them, or the spec file where the project builds no page.
- `tests/skill-spec-place.sh` runs the skill once on a project whose settings say `spec_page: none`. It checks that a text of the reply holds the path of the spec file of the run, after the first tool call that writes the spec file and before the first tool call that writes a test.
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

## Acceptance criteria

### AC-1
WHEN `page.py` runs on a spec file, `page.py` SHALL write one HTML page that holds every assumption, AC, and BC of that file.

Layer: E2E Test (command)

### AC-2
WHILE at least one AC or BC of the spec file stood before the task, `page.py` SHALL mark each AC and each BC that did not stand before the task as "This task".

Layer: E2E Test (command)

### AC-5
IF the spec file has no AC, THEN `page.py` SHALL say so, exit with an error, and write no page.

Layer: E2E Test (command)

### AC-6
WHEN the page language differs from `spec_language` and a sentence of the spec file has a translation, `page.py` SHALL show the translation and keep the original sentence on the page.

Layer: E2E Test (command)

### AC-7
IF the page language differs from `spec_language` and a sentence of the spec file has no translation of its current text, THEN `page.py` SHALL show the original sentence on the page, write the sentence to standard output as untranslated, and add it to the translation file with an empty translation.

Layer: E2E Test (command)

### AC-8
WHERE the plugin has no labels in the page language, `page.py` SHALL show its English labels, write them to standard output as untranslated, and add them to the translation file with an empty translation.

Layer: E2E Test (command)

### AC-9
`page.py` SHALL write a page that loads nothing from the network.

Layer: E2E Test (command)

### AC-10
IF a sentence of the spec file contains HTML, THEN `page.py` SHALL show the HTML as text.

Layer: E2E Test (command)

### AC-11
WHEN `page.py` writes a page, `page.py` SHALL also write a text file next to it that holds the text of the page and leaves out the markup and the original of each translated sentence.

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

### AC-17
WHEN a BC has a line `ACs in range:`, `page.py` SHALL place the rows of the ACs in that line inside the frame that holds the row of that BC.

Layer: E2E Test (command)

### AC-18
WHEN a BC has a line `ACs out of range:`, `page.py` SHALL place the rows of the ACs in that line inside a separate frame, whose title gives the ID of the BC and says that these ACs do not satisfy its preconditions.

Layer: E2E Test (command)

### AC-19
WHILE every BC of the spec file has at least one of the lines `ACs in range:` and `ACs out of range:`, `page.py` SHALL place the row of each AC that no line lists inside a frame with the title "ACs without a BC".

Layer: E2E Test (command)

### AC-20
IF a BC of the spec file has neither a line `ACs in range:` nor a line `ACs out of range:`, THEN `page.py` SHALL place the row of each AC that no line lists inside a frame with the title "ACs whose BC is not given in the spec file".

Layer: E2E Test (command)

### AC-21
WHEN the page shows an AC in the language of the spec file, `page.py` SHALL show the condition and the response of the AC as two parts of the row, with the ID of the AC and its marks "This task" and "No test", when it has them, between the two parts.

Layer: E2E Test (command)

### AC-22
WHEN the translation of an AC holds ` → `, `page.py` SHALL show the text before the first ` → ` as the condition and the text after it as the response.

Layer: E2E Test (command)

### AC-23
IF the translation of an AC that has a condition holds no ` → `, THEN `page.py` SHALL show the translation as one part and write a line to standard output that holds `undivided:` and the sentence of the AC in the spec file.

Layer: E2E Test (command)

### AC-24
WHERE an AC has no condition and its translation, if there is one, holds no ` → `, `page.py` SHALL show "In every situation" as the condition of the AC.

Layer: E2E Test (command)

### AC-25
WHILE at least one AC or BC of the spec file stood before the task, `page.py` SHALL show, above all rows, one link to the row of each AC and each BC that it marks as "This task".

Layer: E2E Test (command)

### AC-26
`page.py` SHALL show the preconditions, the name of the operation, and the postconditions of a BC in this order, and the invariants after them.

Layer: E2E Test (command)

### AC-27
IF a line `ACs in range:` or `ACs out of range:` holds anything other than AC IDs with commas between them, an AC that the spec file does not have, or an AC that is already listed, THEN `page.py` SHALL name the BC and the reason, exit with an error, and leave the existing page as it is.

Layer: E2E Test (command)

### AC-28
WHEN a BC differs from its text before the task only in the lines `ACs in range:` and `ACs out of range:`, `page.py` SHALL not mark it as "This task", and `check.sh` SHALL give it the state `earlier`.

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

### AC-32
`page.py` SHALL show, above all rows, one sentence that asks the reader to compare the ACs and the BCs with the request and to point out what differs.

Layer: E2E Test (command)

### AC-33
`page.py` SHALL show the assumptions above the rows of the ACs and the BCs.

Layer: E2E Test (command)

### AC-34
WHEN an AC has a `Not verified:` line, `page.py` SHALL mark the AC as "No test" and show the reason and the steps inside the row of that AC.

Layer: E2E Test (command)

### AC-35
WHILE at least one assumption of the spec file stood before the task, `page.py` SHALL show the assumptions that did not stand before the task first, and the other assumptions in a part that stays closed until the reader opens it.

Layer: E2E Test (command)

### AC-36
WHEN `record.sh reset` runs on a spec file, `record.sh` SHALL write down each assumption that the spec file holds in the last commit as an assumption that stood before the task.

Layer: E2E Test (command)

### AC-37
WHILE no AC and no BC of the spec file stood before the task, `page.py` SHALL mark no AC and no BC as "This task".

Layer: E2E Test (command)

### AC-38
WHEN `record.sh` has recorded, for the spec file, a test that failed before the implementation (red) or a test that passed before a change (guard), `page.py` SHALL write the same page as before that record, apart from the time of the build.

Layer: E2E Test (command)

### AC-39
WHEN the spec file holds ACs and BCs whose IDs carry an issue number, such as `AC-12-1`, `page.py` SHALL show each of them with its whole ID, and SHALL put an AC that a line `ACs in range:` or `ACs out of range:` of a BC names by such an ID into the same frame as an AC that the line names by an ID without an issue number.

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

## Behavior contracts

### BC-1 build the page of a spec file
- Precondition: the spec file has at least one AC.
- Precondition: the lines `ACs in range:` and `ACs out of range:`, if there are any, list only ACs of the spec file, and list each AC at most once.
- Postcondition: each AC and each BC of the spec file has exactly one row on the page.
- Postcondition: the row of each AC is inside exactly one frame.
- Invariant: `page.py` does not change the spec file or the records of `record.sh`.
- Invariant: the page shows no state of `check.sh` for an AC or a BC.

Check: examples
ACs in range: AC-1, AC-2, AC-6, AC-7, AC-8, AC-9, AC-10, AC-11, AC-17, AC-18, AC-19, AC-20, AC-21, AC-22, AC-23, AC-24, AC-25, AC-26, AC-28, AC-29, AC-32, AC-33, AC-34, AC-35, AC-37, AC-38, AC-39, AC-50-3
ACs out of range: AC-5, AC-27

# atdd-kit-next development rules

## Workflow

- Work on one issue at a time. Create the issue, then a branch, then a pull request that closes the issue.
- Merge the pull request when CI passes. Ask the user only what the user alone can decide.
- Format commit messages as `<type>: <description>`. `type` is one of `feat`, `fix`, `docs`, `ci`, `chore`, `test`.
- Make one change per commit.

## Tests

- Put tests directly under `tests/` as `*.sh` files. Exit 0 on success and non-zero on failure.
- Run every test locally with `bash ci/test.sh`. CI runs the same script on each pull request and on each push to `main`.
- Run the tests before each push and confirm that they pass.
- A test whose name starts with `skill-` runs a skill of a plugin with `claude -p` on a sample project and judges the files and the transcript of the run. It reuses the verdict of its last run while the plugin, the test, the helpers, and the model are unchanged. Set `ATDD_TEST_FRESH=1` to run it again. Where the `claude` command is missing, as in CI, it prints SKIP and passes, so run these tests locally after a change to the plugin.
- `tests/skill-pbt.sh`, `tests/skill-pbt-refactor.sh`, and `tests/skill-pbt-fix.sh` also need Hypothesis, a library for property-based testing (PBT) in Python. Each looks for Hypothesis in `python3` and then in `tests/.live-cache/venv`, which Git ignores. Without Hypothesis it prints SKIP and passes. To install it, run `python3 -m venv tests/.live-cache/venv && tests/.live-cache/venv/bin/pip install hypothesis`.
- `tests/page-narrow.sh` opens a page in headless Chrome. Set `CHROME_BIN` when Chrome or Chromium has another command name.

## Language

- Write files that Claude reads (skills, rules, docs, commands, agents, and this file) in English only. Do not add `*.ja.md` translations of them, except for the documents in `docs/methodology/`.
- Keep the documents in `docs/methodology/` in English (`.md`) and Japanese (`.ja.md`). Edit the English file first, then update the Japanese file to match. Follow `docs/japanese-versions.md`.
- Keep files that people read first (`README.md`, `DEVELOPMENT.md`) in English (`.md`) and Japanese (`.ja.md`). Edit the Japanese file first, then update the English file to match.
- In a document, give the full name and the meaning of an abbreviation where the document first uses it, and explain the terms of a figure before the figure. `tests/doc-abbreviations.sh` checks this for the abbreviations of this project, such as AC (acceptance criteria) and PRD (product requirements document). Leave out abbreviations that developers use every day, such as API and CI.
- Write each term, and the full name of each abbreviation, as the list of terms in `docs/methodology/terms.md` gives it. When a document introduces a new term of this project, add the term to that list in the same pull request.
- Write commit messages, code comments, and script output in English.
- Write issues and pull requests in Japanese, in the plain style (da/dearu, not desu/masu).
- Start an issue or a pull request from its template in `.github/`. Format the title as `<type>: <description>`, with the types of commit messages.
- Keep the headings of an issue or a pull request in English, as its template has them. The Japanese templates and the English templates have the same headings.
- The templates whose names end in `en.md` are for people who write in English. When you change a Japanese template, change its English template to match.

## English style

- Give instructions as imperatives: "Run X", not "You should run X".
- Put sets of items in a list or a table.
- Use one term for one thing throughout a file.
- Do not use em dashes. Use a comma, a colon, or a second sentence.
- Use bold only for a warning the reader must not miss. Do not bold list labels.
- Before committing an English file that people read, run the detector below and review each finding. A finding is a candidate, not a verdict, and the score is not a pass mark.

```bash
npx -y -p avoid-ai-writing-detector@3.42.0 avoid-ai-writing --context general --source-mode rendered-markdown <file>
```

## Methodology docs

- State where each rule comes from. Cite the source with a link, or mark the rule as original to this project.
- Give the context and the reason for each rule in one or two sentences.
- Cite only sources you have opened. Mark a claim as unverified when you could not check it.
- Link a source at the place that cites it, and put its author, title, and date in the title of the link definition. Do not keep a separate page that lists the sources.

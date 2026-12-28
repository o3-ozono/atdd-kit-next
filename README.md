# Working files for the Japanese versions

This branch holds working files only. Do not push it and do not merge it.

- `extract.py` splits an English Markdown file into units.
- `tool.py` builds the Japanese file from the `.tr` files. Its first lines describe the commands and the format.
- `req.py` writes the requirements of one file.
- `apply.py` applies reviewed changes of sentences to the `.tr` files and to the record.
- `methodology/<name>/*.tr` hold the Japanese sentences of `docs/methodology/<name>.md`.

State: issue 39 is merged. `cold-reader-findings.md` lists the findings that were left because the English files are written in the same way.

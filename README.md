# Working files for the Japanese versions

This branch holds working files only. Do not merge it.

- `extract.py` splits an English Markdown file into units.
- `tool.py` builds the Japanese file from the `.tr` files. Its first lines describe the commands and the format.
- `req.py` writes the requirements of one file.
- `apply.py` applies reviewed changes of sentences to the `.tr` files and to the record.
- `renum.py` shifts the unit numbers of `.tr` files after a unit was added to or removed from the English file.
- `sync_tr.py` updates the `.tr` files after the Japanese files in the repository were edited directly. Write an intent for each sentence that it adds.
- `ja_compare.py` compares the files that `tool.py build` makes with the files in the repository, without the link targets. Make the record of all six documents first, because a document can take a heading from another one.
- `methodology/<name>/*.tr` hold the Japanese sentences of `docs/methodology/<name>.md`.

State: issue 39 is merged. The `.tr` files follow the English files as changed for issues 42, 63, 64, 67, 72, 74, 81, 83, 97, 99, 103, 105, 111, 114, 117, 118, 119, and 125. Issue 44 removed the page of sources, so the work folder `methodology/sources` is gone. `cold-reader-findings.md` lists the findings that were left because the English files are written in the same way.

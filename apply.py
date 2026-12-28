"""Apply reviewed changes of sentences to the .tr files and to the record.

usage: apply.py <work> <aspect> <pairs.tsv>
Each line of <pairs.tsv> is: <old sentence> TAB <new sentence> TAB <title of the change>
The old sentence must be the whole text of a sentence or a heading.
It is replaced in every .tr line that holds it and in every sentence of the record that holds it.
"""
import glob
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tool  # noqa: E402


def latest_texts(rec):
    out = {}
    for d in sorted(glob.glob(f"{rec}/sentences/s*") + glob.glob(f"{rec}/blocks/b*")):
        vs = sorted(glob.glob(d + "/v???.json"))
        if vs:
            out[os.path.basename(d)] = json.load(open(vs[-1], encoding="utf-8"))["text"]
    return out


def main(work, aspect, pairs):
    work = os.path.abspath(work)
    rec = os.path.join(work, tool.REC)
    bad = 0
    rows = [ln.split("\t") for ln in open(pairs, encoding="utf-8").read().split("\n") if ln.strip()]
    long = [t for _, _, t in rows if len(t) > 40]
    if long:
        sys.exit(f"title over 40 characters: {long}")
    for old, new, title in rows:
        n_tr = 0
        for path in sorted(glob.glob(os.path.join(work, "*.tr"))):
            lines = open(path, encoding="utf-8").read().split("\n")
            for i, row in enumerate(lines):
                if row.startswith("p: ") or " | " not in row:
                    continue
                head, text = row.rsplit(" | ", 1)
                if text.strip() == old:
                    lines[i] = head + " | " + new
                    n_tr += 1
            open(path, "w", encoding="utf-8").write("\n".join(lines))
        sids = [i for i, t in latest_texts(rec).items() if t == old]
        for sid in sids:
            tool.fix(work, sid, aspect, title, new)
        if not n_tr or not sids:
            bad += 1
            print("NOT FOUND:", n_tr, len(sids), old[:40])
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:4]))

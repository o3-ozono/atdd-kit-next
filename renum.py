"""Shift the unit numbers of .tr files.

usage: renum.py <from> <delta> <file.tr>...
Every unit number that is <from> or more gets <delta> added, at the start of a line and after "= ".
"""
import re
import sys

start, delta = int(sys.argv[1]), int(sys.argv[2])


def shift(m):
    n = int(m.group(1))
    return f"u{n + delta:03d}" if n >= start else m.group(0)


for path in sys.argv[3:]:
    out = []
    for ln in open(path, encoding="utf-8").read().split("\n"):
        ln = re.sub(r"^u(\d+)(?= )", shift, ln)
        ln = re.sub(r"(?<== )u(\d+)$", shift, ln)
        out.append(ln)
    open(path, "w", encoding="utf-8").write("\n".join(out))

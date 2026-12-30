"""Bring the .tr files in line with the .ja.md files that were edited directly.

usage: sync_tr.py <ja work dir> <old repo> <new repo> <name>...
Run it once for each file: a second run would shift the numbers again.
"""
import difflib
import glob
import os
import re
import sys

J, OLD, NEW = sys.argv[1:4]
sys.path.insert(0, J)
from extract import units

MEMO = "このドキュメントから読み始めた読み手に、用語の意味を伝える"


def flat(path):
    return [t for _, _, row in units(open(path, encoding="utf-8").read()) for _, t in row or []
            if not re.match(r"^\[English\]\([^)]+\)$", t)]


def sentences(t):
    return [x for x in re.split(r"(?<=。)", t) if x]


def en_links(ja, en):
    """Give the Japanese text the link targets of the English text."""
    a = re.findall(r"\]\(([^)]*)\)", ja)
    b = re.findall(r"\]\(([^)]*)\)", en)
    if len(a) != len(b):
        print("  links differ in number:", ja[:60])
        return ja
    # Match by file name first, because the order can differ between the languages.
    left = list(b)
    for x in a:
        f = x.split("#")[0].replace(".ja.md", ".md")
        same = [y for y in left if y.split("#")[0] == f] or left
        y = same[0]
        left.remove(y)
        ja = ja.replace(f"]({x})", f"]\x00{y})", 1)
    return ja.replace("\x00", "(")


gone_total = 0
for name in sys.argv[4:]:
    m = f"docs/methodology/{name}"
    eo, en = flat(f"{OLD}/{m}.md"), flat(f"{NEW}/{m}.md")
    jo, jn = flat(f"{OLD}/{m}.ja.md"), flat(f"{NEW}/{m}.ja.md")
    assert len(eo) == len(jo) and len(en) == len(jn), (name, len(eo), len(jo), len(en), len(jn))
    to, new, gone = {}, [], set()
    # Compare the Japanese and the English of each unit together.
    sm = difflib.SequenceMatcher(None, list(zip(eo, jo)), list(zip(en, jn)), autojunk=False)
    changed = []
    for op, a1, a2, b1, b2 in sm.get_opcodes():
        if op == "equal":
            to.update({a1 + k: b1 + k for k in range(a2 - a1)})
            continue
        olds, news = list(range(a1, a2)), list(range(b1, b2))
        while olds:
            o = olds.pop(0)
            if not news:
                gone.add(o)
                print("  removed", o + 1, jo[o][:60])
                continue
            best = max(news, key=lambda k: difflib.SequenceMatcher(None, eo[o], en[k]).ratio())
            while news and news[0] != best:
                new.append(news.pop(0))
            news.pop(0)
            to[o] = best
            changed.append((o, best))
        new += news
    print(name, "changed", len(changed), "new", len(new))
    uid = lambda i: f"u{i + 1:03d}"
    files = sorted(glob.glob(f"{J}/methodology/{name}/*.tr"))
    # Read the entries as groups of lines: the first line has the ID and the next lines start with "+ ".
    groups = []
    for f in files:
        for ln in open(f, encoding="utf-8").read().split("\n"):
            mm = re.match(r"^u(\d+) ", ln)
            if mm:
                groups.append([f, int(mm.group(1)) - 1, [ln]])
            elif ln.startswith("+ ") and groups and groups[-1][0] == f:
                groups[-1][2].append(ln)
            else:
                groups.append([f, None, [ln]])
    done = {o: b for o, b in changed}
    seen = set()
    groups = [g for g in groups if g[1] not in gone or g[1] is None]
    refs = [g[2][0] for g in groups if g[1] is not None and re.search(r"(?<== )u(\d+)$", g[2][0])]
    assert not [r for r in refs if int(r.rsplit("u", 1)[1]) - 1 in gone], "an entry points to a removed unit"
    for g in groups:
        if g[1] is None:
            continue
        o = g[1]
        seen.add(o)
        g[2][0] = re.sub(r"^u\d+", uid(to[o]), g[2][0])
        g[2][0] = re.sub(r"(?<== )u(\d+)$", lambda x: uid(to[int(x.group(1)) - 1]), g[2][0])
        g[1] = to[o]
        if o not in done:
            continue
        b = done[o]
        want = sentences(en_links(jn[b], en[b]))
        have = [ln.split(" | ", 2) if ln[0] == "u" else ln.split(" | ", 2) for ln in g[2]]
        if any(len(h) != 3 for h in have):
            print("  not a sentence entry:", g[2][0][:60])
            continue
        texts = [h[2] for h in have]
        out = []
        for op, a1, a2, b1, b2 in difflib.SequenceMatcher(None, texts, want, autojunk=False).get_opcodes():
            for k in range(b1, b2):
                src = a1 + (k - b1)
                if src < a2:
                    out.append(have[src][:2] + [want[k]])
                else:
                    out.append(["+ 添核解", MEMO, want[k]])
        if out[0][0][0] == "+":
            print("  the first sentence is new:", want[0][:60])
        g[2] = [" | ".join(x) for x in out]
    for o in done:
        if o not in seen:
            print("  changed unit without an entry:", uid(o), eo[o][:70])
    # Insert the new units before the first entry with a higher number.
    for b in sorted(new):
        s = sentences(en_links(jn[b], en[b]))
        lines = [f"{uid(b)} 添核解 | {MEMO} | {s[0]}"] + [f"+ 添核解 | {MEMO} | {x}" for x in s[1:]]
        prev = max((i for i, g in enumerate(groups) if g[1] is not None and g[1] < b))
        groups.insert(prev + 1, [groups[prev][0], b, lines])
        print("  new", uid(b), s[0][:60])
    for f in files:
        body = [ln for g in groups if g[0] == f for ln in g[2]]
        open(f, "w", encoding="utf-8").write("\n".join(body))

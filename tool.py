"""Translate an English Markdown file sentence by sentence, with a record of each sentence.

Set RECORD_CLI to the script that keeps the record, and RECORD_SUFFIX to the
suffix that it adds to the name of the document for the folder of the record.

usage:
  tool.py units  <en.md>                      list the units of the English file
  tool.py record <work>                       make the record of <work>/doc.md from <work>/*.tr
  tool.py build  <work> <en.md> <out.ja.md>   write the Japanese file from the latest sentences
  tool.py fix    <work> <sid> <aspect> <title> <text> [--memo <intent>]

A .tr file holds one line for each sentence:
  p: <claim of the paragraph> [| <relation to the paragraph before> [| <item of the requirements>]]
  <uid> <code> | <intent> | <Japanese sentence>      first sentence of a unit
  + <code> | <intent> | <Japanese sentence>          next sentence of the same unit
  <uid> H | <intent> | <Japanese heading>            heading
  <uid> = <uid2>                                     same Japanese as another unit
  <uid> ~                                            keep the English text
<code> is relation, importance, role, and an optional digit for the item of the requirements.
A unit without a line takes the Japanese of an earlier unit with the same English text.
"""
import glob
import json
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from extract import units  # noqa: E402

T = ["python3", os.environ.get("RECORD_CLI", "")]
REC = "doc.md" + os.environ.get("RECORD_SUFFIX", "")
REL = {"始": "段落の始まり", "順": "順接", "逆": "逆接", "添": "添加", "対": "対比", "転": "転換", "同": "同列", "補": "補足", "連": "連鎖"}
IMP = {"核": "核", "衛": "衛星"}
ROLE = {"主": "主張", "評": "評価", "理": "理由", "根": "根拠", "解": "解説", "報": "報告"}
PLACE = {"1": "1. 依頼", "2": "2. 書く理由", "3": "3. 公開する場所と読み手", "4": "4. 範囲と範囲外", "5": "5. 制約",
         "6": "6. 読んだあと", "7": "7. 書き手の立場", "8": "8. 言いたいこと", "9": "9. 文章の形"}


def run(*a):
    p = subprocess.run(T + list(a), capture_output=True, text=True)
    if p.returncode:
        sys.exit(f"{a[:5]}: {p.stdout}{p.stderr}")
    if p.stderr.strip():
        print(a[0], a[2:4], p.stderr.strip()[:300])
    return p.stdout.strip()


def read_tr(work):
    """Return (paragraphs, entries). entries: uid -> ('s', [(code, memo, text, para)]) | ('=', uid2) | ('~',)"""
    paras, entries, order, last = [], {}, [], None
    for path in sorted(glob.glob(os.path.join(work, "*.tr"))):
        for n, ln in enumerate(open(path, encoding="utf-8").read().split("\n"), 1):
            if not ln.strip() or ln.startswith("#"):
                continue
            where = f"{os.path.basename(path)}:{n}"
            if ln.startswith("p: "):
                f = [x.strip() for x in ln[3:].split("|")]
                paras.append((f[0], f[1] if len(f) > 1 else "前の段落に続く。", f[2] if len(f) > 2 else "6. 読んだあと"))
                continue
            assert paras, (where, "no paragraph yet")
            para = f"p{len(paras)}"
            if ln.startswith("+ "):
                code, memo, text = [x.strip() for x in ln[2:].split("|", 2)]
                entries[last][1].append((code, memo, text, para))
                continue
            m = re.match(r"^(u\d+) (= (u\d+)|~)$", ln)
            if m:
                entries[m.group(1)] = ("=", m.group(3)) if m.group(3) else ("~",)
                order.append(m.group(1))
                continue
            m = re.match(r"^(u\d+) (\S+) \| (.+?) \| (.+)$", ln)
            assert m, (where, ln[:60])
            last = m.group(1)
            assert last not in entries, (where, "twice", last)
            entries[last] = ("s", [(m.group(2), m.group(3).strip(), m.group(4).strip(), para)])
            order.append(last)
    return paras, entries, order


def tags(code):
    m = re.match(r"^(.)(.)(.)(\d?)$", code)
    assert m and m.group(1) in REL and m.group(2) in IMP and m.group(3) in ROLE, code
    return {"relation": REL[m.group(1)], "importance": IMP[m.group(2)], "role": [ROLE[m.group(3)]], "technique": [],
            "place": PLACE[m.group(4) or "6"]}


def record(work):
    paras, entries, order = read_tr(work)
    os.chdir(work)
    with open("設計.md", "w", encoding="utf-8") as f:
        f.write("要件定義書: r001\n")
        for i, (claim, rel, item) in enumerate(paras, 1):
            f.write(f"\n## p{i} {claim}\n{rel}{item}\n")
    R = REC
    run("init", "doc.md")
    run("req", R, "--file", "要件.md")
    run("design", R, "--file", "設計.md")
    ids = {}
    count = 0
    for uid in order:
        e = entries[uid]
        if e[0] != "s":
            continue
        ids[uid] = []
        for code, memo, text, para in e[1]:
            if code == "H":
                o = run("memo", R, "--block", "--text", memo)
                bid, ver = re.search(r"(b\d+)\s+(v\d+)", o).groups()
                run("write", R, "--sid", bid, "--ver", ver, "--para", para, "--block", json.dumps({"kind": "heading", "level": 2}),
                    "--text", text, "--tags", json.dumps({"place": "6. 読んだあと"}, ensure_ascii=False))
                ids[uid].append(bid)
            else:
                o = run("memo", R, "--text", memo)
                sid, ver = re.search(r"(s\d+)\s+(v\d+)", o).groups()
                run("write", R, "--sid", sid, "--ver", ver, "--para", para, "--text", text, "--tags", json.dumps(tags(code), ensure_ascii=False))
                ids[uid].append(sid)
            count += 1
    json.dump({"ids": ids, "same": {u: e[1] for u, e in entries.items() if e[0] == "="}, "keep": [u for u, e in entries.items() if e[0] == "~"]},
              open("ids.json", "w"), ensure_ascii=False, indent=0)
    print(count, "sentences and headings,", len(paras), "paragraphs")


def latest(R, i):
    d = f"{R}/{'blocks' if i[0] == 'b' else 'sentences'}/{i}"
    return json.load(open(sorted(glob.glob(d + "/v???.json"))[-1], encoding="utf-8"))["text"]


def slug(title):
    s = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", title)
    s = s.replace("`", "").strip().lower()
    s = re.sub(r"[^\w\- ]", "", s)
    return s.replace(" ", "-")


def japanese_of(work, en_path):
    """Return the units of the English file with the Japanese text of each: [(kind, pre, [(uid, en, ja)])]."""
    meta = json.load(open(os.path.join(work, "ids.json"), encoding="utf-8"))
    R = os.path.join(work, REC)
    us = units(open(en_path, encoding="utf-8").read())
    en_of = {uid: text for _, _, row in us for uid, text in row or []}
    first = {}
    out, missing = [], []

    def ja(uid, depth=0):
        if uid in meta["ids"]:
            return "".join(latest(R, i) for i in meta["ids"][uid])
        if uid in meta["same"]:
            return ja(meta["same"][uid], depth + 1)
        if uid in meta["keep"]:
            return en_of[uid]
        other = first.get(en_of[uid])
        if other and other != uid:
            return ja(other, depth + 1)
        if not re.search(r"[A-Za-z]", re.sub(r"`[^`]*`", "", en_of[uid])):
            return en_of[uid]
        m = re.match(r"^\[(.+)\]\(([\w-]+)\.md#([^)]+)\)$", en_of[uid])
        if m and slug(m.group(1)) == m.group(3):
            other_work = os.path.join(os.path.dirname(os.path.abspath(work)), m.group(2))
            other_en = os.path.join(os.path.dirname(en_path), m.group(2) + ".md")
            rows, _ = japanese_of(other_work, other_en)
            for kind, pre, cells in rows:
                if kind == "heading" and slug(cells[0][1]) == m.group(3):
                    return f"[{cells[0][2]}]({m.group(2)}.md#{m.group(3)})"
        return None

    for kind, pre, row in us:
        if row is None:
            out.append((kind, pre, None))
            continue
        cells = []
        for uid, text in row:
            j = text if kind == "image" and uid not in meta["ids"] else ja(uid)
            if j is None:
                missing.append((uid, text[:70]))
                j = text
            elif uid in meta["ids"] or uid in meta["keep"]:
                first.setdefault(text, uid)
            cells.append((uid, text, j))
        out.append((kind, pre, cells))
    return out, missing


def build(work, en_path, out_path):
    rows, missing = japanese_of(work, en_path)
    for uid, text in missing:
        print("no Japanese:", uid, text)
    warn = 0
    lines = []
    for kind, pre, cells in rows:
        if cells is None:
            lines.append(pre)
            continue
        for uid, en, ja in cells:
            code = lambda s: sorted(re.findall(r"`[^`]+`", s))
            words = {"one": "1", "two": "2", "three": "3", "four": "4", "five": "5", "six": "6", "seven": "7", "eight": "8", "nine": "9", "ten": "10", "once": "1", "twice": "2"}
            plain = lambda s: re.sub(r"\b(" + "|".join(words) + r")\b", lambda m: words[m.group(1).lower()], re.sub(r"`[^`]+`|\]\([^)]*\)|\]\[[^\]]*\]", "", s), flags=re.I)
            nums = lambda s: sorted(set(re.findall(r"\d+", plain(s))))
            if code(en) != code(ja):
                warn += 1
                print("code spans differ:", uid, set(code(en)) ^ set(code(ja)))
            if nums(en) != nums(ja):
                warn += 1
                print("numbers differ:", uid, nums(en), nums(ja))
            links = lambda s: sorted(re.findall(r"\]\(([^)]*)\)|\]\[([^\]]*)\]", s))
            if links(en) != links(ja):
                warn += 1
                print("links differ:", uid, links(en), links(ja))
        if kind == "heading":
            lines.append(pre + cells[0][2])
        elif kind == "image":
            lines.append(f"![{cells[0][2]}]({pre})")
        elif kind == "row":
            lines.append("| " + " | ".join(c[2] for c in cells) + " |")
        elif kind == "item":
            lines.append(pre + cells[0][2])
        else:
            lines.append(cells[0][2])
    open(out_path, "w", encoding="utf-8").write("\n".join(lines))
    print(f"{out_path}: {len(lines)} lines, {len(missing)} units without Japanese, {warn} warnings")
    return 1 if missing else 0


def link(en_dir, ja_root, names):
    """Point the links of the Japanese files at the Japanese files and their headings."""
    heads = {}
    for name in names:
        rows, _ = japanese_of(os.path.join(ja_root, name), os.path.join(en_dir, name + ".md"))
        heads[name] = {slug(c[0][1]): slug(c[0][2]) for kind, pre, c in rows if kind == "heading"}
        assert len(set(heads[name].values())) == len(heads[name]), ("two headings with one anchor", name)
    for name in names:
        p = os.path.join(en_dir, name + ".ja.md")
        text = open(p, encoding="utf-8").read()

        def target(m):
            file, frag = m.group(1), m.group(2)
            other = file[:-3] if file else name
            if other not in heads:
                return m.group(0)
            if frag:
                assert frag[1:] in heads[other], ("no heading", name, m.group(0))
                frag = "#" + heads[other][frag[1:]]
            return "](" + (other + ".ja.md" if file else "") + (frag or "") + ")"

        keep = f"[English]({name}.md)"  # the link to the English file stays as it is
        text = "\n".join(
            row if row == keep else re.sub(r"\]\(([\w-]+\.md)?(#[^)]+)?\)", target, row)
            for row in text.split("\n")
        )
        open(p, "w", encoding="utf-8").write(text)
        print("linked", p)


def fix(work, sid, aspect, title, text, memo=None):
    os.chdir(work)
    R = REC
    d = f"{R}/{'blocks' if sid[0] == 'b' else 'sentences'}/{sid}"
    cur = json.load(open(sorted(glob.glob(d + "/v???.json"))[-1], encoding="utf-8"))
    m = json.load(open(f"{d}/{cur['ver']}-memo.json", encoding="utf-8"))
    run("review", R, "--sid", sid, "--ver", cur["ver"], "--aspect", aspect, "--text", f"{title}。直した文: {text}")
    new = run("memo", R, "--sid", sid, "--text", memo or m["text"], *(["--block"] if sid[0] == "b" else [])).split()[1]
    a = ["write", R, "--sid", sid, "--ver", new, "--text", text, "--tags", json.dumps(cur["tags"], ensure_ascii=False), "--title", title]
    if cur.get("para"):
        a += ["--para", cur["para"]]
    if cur.get("block"):
        a += ["--block", json.dumps(cur["block"])]
    print(sid, run(*a)[:40])


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "units":
        for kind, pre, row in units(open(sys.argv[2], encoding="utf-8").read()):
            for uid, text in row or []:
                print(f"{uid}\t{kind}\t{text}")
    elif cmd == "record":
        record(sys.argv[2])
    elif cmd == "build":
        sys.exit(build(*sys.argv[2:5]))
    elif cmd == "link":
        link(sys.argv[2], sys.argv[3], sys.argv[4:])
    elif cmd == "fix":
        memo = sys.argv[8] if len(sys.argv) > 8 and sys.argv[7] == "--memo" else None
        fix(sys.argv[2], *sys.argv[3:7], memo=memo)

#!/usr/bin/env python3
"""Build a page with the points that the user checks to decide whether the ACs and the BCs of a task match the request.

Usage:
  page.py <spec-file> [--lang <language>]

Run it from the project root. The files are in .atdd-kit/page/, which Git ignores:
  <name>.html         the page, one file that loads nothing else
  <name>.txt          the text of the page, for a writing check
  <name>.sheet.json   the sheet of the task, which the skill writes before it runs this script
  <name>.<lang>.json  the translations, when the page needs some

The sheet holds at most 5 parts. Each part is one point that the user checks,
shown as a table with one row for one situation, as the output that a command
prints before and after the task, or as a list of steps. references/page.md
gives its form. The script refuses a sheet in another form or with more parts,
and prints "long: <phrase>" for each phrase of the sheet that is longer than 80
characters, and for the title of a part that is wider than 60 columns.

Below the points, one folded part holds the full text of the ACs and the BCs of
the task: the ones that record.sh reset did not write down with the same text
at the start of the task. It also counts the added, the changed, the removed,
and the unchanged ones. The IDs of the ACs and the BCs stand in that part only.

--lang is the language of the page, such as ja. The default is spec_language of
.atdd-kit/config.yml. Write the sheet in the language of the page. A sentence
of the spec file is translated when the translations hold its exact text, so a
sentence that changes is shown in the original again. The script prints each
sentence that has no translation. Fill it in in the translation file and run
the script again.

The page shows no result of a test.
"""
import argparse
import datetime
import hashlib
import html
import json
import os
import re
import subprocess
import sys
import unicodedata
from html.parser import HTMLParser

HERE = os.path.dirname(os.path.abspath(__file__))
PAGE_DIR = os.path.join(".atdd-kit", "page")
FIELDS = "Layer|Check|Not verified|Steps|Precondition|Postcondition|Invariant"
TERMS = ("Precondition", "Postcondition", "Invariant")
LISTS = ("ACs in range", "ACs out of range")
# An ID is AC-<n> or BC-<n>, or carries the number of an issue between its
# letters and its own number, such as AC-12-1. The scripts in lib.sh read an ID
# in the same way.
AC_ID = r"AC-\d+(?:-\d+)?"
ANY_ID = r"(?:AC|BC)-\d+(?:-\d+)?"
# A phrase of the sheet that is longer than this is reported.
LONG = 80
# The title of a part that is wider than this, in columns, is reported: the
# title of a point should stay within two lines in a window 360 px wide.
WIDE = 60
# A sheet with more parts than this is refused: the page is for a few points.
MOST = 5
KINDS = ("table", "output", "steps")
KEYS = {
    "sheet": {"kind", "title", "parts"},
    "table": {"table", "columns", "rows", "note"},
    "output": {"output", "now", "after", "note"},
    "steps": {"steps", "items", "note"},
    "cell": {"text", "not", "same", "note"},
    "step": {"text", "change", "note"},
}
CHANGES = ("added", "changed")


def is_ac(found):
    """Tell an AC from a BC by the letters of its ID."""
    return re.fullmatch(AC_ID, found) is not None


def die(message):
    print(f"page.py: {message}", file=sys.stderr)
    sys.exit(2)


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except (OSError, UnicodeDecodeError) as e:
        die(f"cannot read '{path}': {e}")


def write(path, text):
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


# ---- Input

def parse_spec(text):
    """Return the feature and the ACs and BCs of a spec file."""
    spec = {"feature": "", "items": []}
    item, fence = None, False
    for line in text.splitlines():
        s = line.strip()
        if re.match(r"```|~~~", s):
            fence = not fence
            continue
        if fence or not s:
            continue
        heading = re.match(r"(#+)\s+(.*)", s)
        if heading:
            item = None
            found = re.match(rf"({ANY_ID})(?![0-9A-Za-z_-])\s*(.*)", heading[2])
            if found:
                item = {"id": found[1], "name": found[2], "text": "", "fields": {}}
                spec["items"].append(item)
            elif len(heading[1]) == 1:
                spec["feature"] = heading[2]
            continue
        if item is not None:
            listed = re.match(rf"(?:[-*]\s+)?({'|'.join(LISTS)}):\s*(.*)", s)
            if listed and not is_ac(item["id"]):
                item["fields"].setdefault(listed[1], []).append(listed[2])
                continue
            field = re.match(rf"(?:[-*]\s+)?({FIELDS}):\s*(.+)", s)
            if field:
                item["fields"].setdefault(field[1], []).append(field[2])
            else:
                item["text"] = f"{item['text']} {s}".strip()
    return spec


def check_lists(items):
    """Refuse a line `ACs in range:` or `ACs out of range:` that lists something else than ACs of the spec file, each once."""
    acs = {i["id"] for i in items if is_ac(i["id"])}
    placed = set()
    for bc in (i for i in items if not is_ac(i["id"])):
        for name in LISTS:
            for value in bc["fields"].get(name, []):
                line = f"{bc['id']}: the line '{name}: {value}'"
                if not re.fullmatch(rf"{AC_ID}(\s*,\s*{AC_ID})*", value):
                    die(f"{line} must hold AC IDs with commas between them, such as 'AC-1, AC-2'.")
                for ac in re.findall(AC_ID, value):
                    if ac not in acs:
                        die(f"{line} lists {ac}, which the spec file does not have.")
                    if ac in placed:
                        die(f"{line} lists {ac} again. List an AC once, under one BC.")
                    placed.add(ac)


def shell(function, path):
    """Call a function of lib.sh, so that both scripts read a spec file the same way."""
    command = '. "$1/lib.sh"; "$2" "$3"'
    done = subprocess.run(["bash", "-c", command, "page", HERE, function, path], stdout=subprocess.PIPE, check=True)
    return done.stdout.decode("utf-8")


def before_task(path):
    """Return the IDs that stood with the same text before the task, and every ID that record.sh reset wrote down, in its order."""
    base = shell("base_file_for", path)
    if not os.path.isfile(base):
        return set(), []
    lines = read(base).splitlines()
    stood = set(lines)
    known = [line.split("\t")[0] for line in lines if re.fullmatch(ANY_ID, line.split("\t")[0])]
    same = {line.split("\t")[0] for line in shell("spec_texts", path).splitlines() if line in stood}
    return same, list(dict.fromkeys(known))


class Words:
    """The labels and the translations of one page."""

    def __init__(self, lang, spec_lang, path):
        labels = json.loads(read(os.path.join(HERE, "labels.json")))
        self.english = labels["en"]
        self.labels = labels.get(lang, {})
        self.spec_lang = spec_lang
        self.translate = bool(spec_lang) and lang != spec_lang
        self.known = {}
        self.missing = {}
        if os.path.exists(path):
            try:
                self.known = json.loads(read(path))
            except ValueError as e:
                die(f"'{path}' is not valid JSON: {e}")
            if not isinstance(self.known, dict):
                die(f"'{path}' must hold one JSON object: the original sentences and their translations.")
        for key in self.english:
            self.label(key)

    def look_up(self, text):
        found = self.known.get(text)
        if isinstance(found, str) and found.strip():
            return found
        self.missing[text] = ""
        return None

    def label(self, key, **values):
        text = self.labels.get(key) or self.look_up(self.english[key]) or self.english[key]
        for name, value in values.items():
            text = text.replace("{" + name + "}", str(value))
        return text

    def translation(self, text):
        return self.look_up(text) if self.translate and text else None


class Sheet:
    """The sheet of a task: its kind, its title, and its parts, as references/page.md gives them."""

    def __init__(self, path):
        self.path = path
        self.kind = self.title = ""
        self.parts, self.phrases, self.titles = [], [], set()
        if not os.path.exists(path):
            return
        try:
            sheet = json.loads(read(path))
        except ValueError as e:
            self.wrong(f"it is not valid JSON: {e}")
        if not isinstance(sheet, dict):
            self.wrong("it must hold one JSON object with the keys `kind`, `title`, and `parts`.")
        self.keys(sheet, "sheet", "the sheet")
        self.kind = self.phrase(sheet, "kind", "the sheet")
        self.title = self.phrase(sheet, "title", "the sheet")
        parts = sheet.get("parts", [])
        if not isinstance(parts, list):
            self.wrong("`parts` must be a list of tables, outputs, and lists of steps.")
        if len(parts) > MOST:
            self.wrong(f"it holds {len(parts)} parts. A sheet with more than {MOST} parts is refused: keep the points that the user most needs to check.")
        self.parts = [self.part(p, f"part {n}") for n, p in enumerate(parts, 1)]

    def wrong(self, problem):
        die(f"the sheet '{self.path}': {' '.join(str(problem).split())}")

    def keys(self, found, kind, where):
        for key in found:
            if key not in KEYS[kind]:
                self.wrong(f"{where} has the unknown key `{key}`. The keys are: {', '.join(sorted(KEYS[kind]))}.")

    def text(self, found, key, where, needed=False):
        value = found.get(key)
        if value is None and not needed:
            return ""
        if not isinstance(value, str) or (needed and not value.strip()):
            self.wrong(f"{where} needs `{key}` as a text." if needed else f"{where}: `{key}` must be a text.")
        return value

    def phrase(self, found, key, where, needed=False):
        value = self.text(found, key, where, needed)
        if value:
            self.phrases.append(value)
        return value

    def part(self, found, where):
        if not isinstance(found, dict) or sum(k in found for k in KINDS) != 1:
            self.wrong(f"{where} must be an object with one of the keys `table`, `output`, and `steps`.")
        kind = next(k for k in KINDS if k in found)
        self.keys(found, kind, where)
        part = {"kind": kind, "title": self.phrase(found, kind, where, needed=True), "note": self.phrase(found, "note", where)}
        self.titles.add(part["title"])
        if kind == "table":
            columns = found.get("columns")
            if not isinstance(columns, list) or len(columns) < 2 or not all(isinstance(c, str) for c in columns):
                self.wrong(f"{where} needs `columns` as a list of two or more texts.")
            self.phrases += columns
            rows = found.get("rows")
            if not isinstance(rows, list):
                self.wrong(f"{where} needs `rows` as a list of rows.")
            part["columns"] = columns
            part["rows"] = [self.row(r, len(columns), f"{where}, row {n}") for n, r in enumerate(rows, 1)]
        elif kind == "output":
            part["now"] = self.text(found, "now", where)
            part["after"] = self.text(found, "after", where)
            if not part["now"] and not part["after"]:
                self.wrong(f"{where}: an output needs `now`, `after`, or both.")
        else:
            items = found.get("items")
            if not isinstance(items, list):
                self.wrong(f"{where} needs `items` as a list of steps.")
            part["items"] = [self.step(s, f"{where}, step {n}") for n, s in enumerate(items, 1)]
        return part

    def row(self, found, width, where):
        if not isinstance(found, list) or len(found) != width:
            count = len(found) if isinstance(found, list) else 0
            self.wrong(f"{where} has {count} cells, and the table has {width} columns.")
        return [self.cell(c, f"{where}, cell {n}") for n, c in enumerate(found, 1)]

    def cell(self, found, where):
        if isinstance(found, str):
            found = {"text": found}
        if not isinstance(found, dict):
            self.wrong(f"{where} must be a text or an object.")
        self.keys(found, "cell", where)
        if found.get("same", False) not in (True, False):
            self.wrong(f"{where}: `same` must be true or false.")
        return {
            "text": self.phrase(found, "text", where),
            "not": self.phrase(found, "not", where),
            "note": self.phrase(found, "note", where),
            "same": bool(found.get("same", False)),
        }

    def step(self, found, where):
        if isinstance(found, str):
            found = {"text": found}
        if not isinstance(found, dict):
            self.wrong(f"{where} must be a text or an object.")
        self.keys(found, "step", where)
        change = found.get("change")
        if change is not None and change not in CHANGES:
            self.wrong(f"{where}: `change` must be `added` or `changed`.")
        return {
            "text": self.phrase(found, "text", where, needed=True),
            "note": self.phrase(found, "note", where),
            "change": change,
        }

    def long(self):
        """The phrases to shorten: each phrase that is too long, and each title of a part that is too wide."""
        return [p for p in dict.fromkeys(self.phrases) if len(p) > LONG or (p in self.titles and columns(p) > WIDE)]


def columns(text):
    """The width of a text in columns: 2 for a wide or a full-width character, 1 for any other."""
    return sum(2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in text)


# ---- Page

def rich(text):
    """Escape a text and mark the parts in backticks as code."""
    return re.sub(r"`([^`]+)`", r"<code>\1</code>", html.escape(text))


def printed(text):
    """Escape the text of an output and mark the parts between [[ and ]]."""
    return re.sub(r"\[\[(.+?)\]\]", r"<mark>\1</mark>", html.escape(text), flags=re.S)


class Builder:
    def __init__(self, spec, spec_path, words, lang, sheet, task, counts, removed):
        self.spec, self.path, self.words, self.lang = spec, spec_path, words, lang
        self.sheet, self.task, self.counts, self.removed = sheet, task, counts, removed
        # record.sh compares this hash with the spec file to tell an older page.
        with open(spec_path, "rb") as f:
            self.spec_hash = hashlib.sha256(f.read()).hexdigest()

    def label(self, key, **values):
        return html.escape(self.words.label(key, **values))

    def original(self, text):
        """A sentence as the spec file has it."""
        if not self.words.translate:
            return rich(text)
        return f'<span lang="{html.escape(self.words.spec_lang)}">{rich(text)}</span>'

    def say(self, text, tag="p", kind=""):
        """A sentence of the spec file: its translation with the original after it, or the original alone."""
        attr = f' class="{kind}"' if kind else ""
        translated = self.words.translation(text)
        if not translated:
            return f"<{tag}{attr}>{self.original(text)}</{tag}>"
        return f'<{tag}{attr}>{rich(translated)}</{tag}><{tag} class="orig" data-skip>{self.original(text)}</{tag}>'

    def fact(self, key, text, sentence):
        """A label with a value of the spec file in it, such as the layer. A translated sentence keeps its original."""
        translated = self.words.translation(text)
        line = self.label(key).replace("{v}", rich(translated) if translated else self.original(text))
        kept = f'<p class="orig" data-skip>{self.original(text)}</p>' if translated and sentence else ""
        return f'<p class="fact">{line}</p>{kept}'

    # -- The parts of the sheet

    def table(self, part, anchor):
        width = len(part["columns"])
        shares = {2: (42, 58), 3: (28, 28, 44)}.get(width, [100 // width] * width)
        cols = "".join(f'<col style="width:{share}%">' for share in shares)
        head = "".join(f"<th>{rich(c)}</th>" for c in part["columns"])
        rows = "".join(
            f'<tr id="{anchor}-row-{n}">{"".join(self.cell(c, m == 0, m == width - 1) for m, c in enumerate(row))}</tr>'
            for n, row in enumerate(part["rows"], 1)
        )
        return f"<table><colgroup>{cols}</colgroup><thead><tr>{head}</tr></thead><tbody>{rows}</tbody></table>"

    def cell(self, cell, first, last):
        """A cell. The last column is what the user checks, so it carries the color unless the task leaves it as it is."""
        parts = []
        if cell["not"]:
            parts.append(f'<span class="tag no">✕ {rich(cell["not"])}</span>')
        if cell["text"]:
            parts.append(rich(cell["text"]))
        if cell["same"]:
            parts.append(f'<span class="tag same">{self.label("unchanged")}</span>')
        note = f'<small>{rich(cell["note"])}</small>' if cell["note"] else ""
        kind = "same" if cell["same"] else ("new" if last else "")
        tag = "th" if first else "td"
        return f'<{tag} class="{kind}">{" ".join(parts)}{note}</{tag}>'

    def output(self, part, anchor):
        panes = []
        for key in ("now", "after"):
            if part[key]:
                panes.append(f'<div class="pane {key}"><p class="when">{self.label(key)}</p><pre data-skip>{printed(part[key])}</pre></div>')
        return "".join(panes)

    def steps(self, part, anchor):
        items = []
        for n, step in enumerate(part["items"], 1):
            tag = f' <span class="tag {step["change"]}">{self.label(step["change"])}</span>' if step["change"] else ""
            note = f'<small>{rich(step["note"])}</small>' if step["note"] else ""
            kind = ' class="new"' if step["change"] else ""
            items.append(f'<li id="{anchor}-step-{n}"{kind}><div>{rich(step["text"])}{tag}{note}</div></li>')
        return f'<ol>{"".join(items)}</ol>'

    def part(self, part, n):
        anchor = f"part-{n}"
        body = getattr(self, part["kind"])(part, anchor)
        note = f'<p class="note">{rich(part["note"])}</p>' if part["note"] else ""
        # The label with the number stands above the title, so that a title does not look like a numbered step.
        label = self.label("point").replace("{n}", f'<span id="{anchor}-number">{n}</span>')
        return f'<section class="part" id="{anchor}"><p class="point">{label}</p><h3>{rich(part["title"])}</h3>{body}{note}</section>'

    # -- The full text of an AC or a BC

    def facts(self, item):
        """How the item is checked: the layer, or the reason and the steps for a person."""
        lines = []
        for field, key in (("Not verified", "why"), ("Steps", "steps"), ("Layer", "layer"), ("Check", "check")):
            lines += [self.fact(key, x, sentence=key in ("why", "steps")) for x in item["fields"].get(field, [])]
        return "".join(lines)

    def terms(self, bc):
        groups = []
        for term in TERMS:
            texts = bc["fields"].get(term)
            if texts:
                groups.append(f'<dt>{self.label(term)}</dt>{"".join(self.say(t, "dd") for t in texts)}')
        return f'<dl>{"".join(groups)}</dl>' if groups else ""

    def entry(self, item):
        no_test = is_ac(item["id"]) and item["fields"].get("Not verified")
        mark = f' <span class="tag no">{self.label("no_test")}</span>' if no_test else ""
        head = f'<p class="eid">{item["id"]}{mark}</p>'
        if is_ac(item["id"]):
            body = self.say(item["text"] or item["name"])
        else:
            body = (self.say(item["name"], kind="op") if item["name"] else "") + (self.say(item["text"]) if item["text"] else "") + self.terms(item)
        return f'<div class="entry" id="full-{item["id"].lower()}">{head}{body}{self.facts(item)}</div>'

    # -- The page

    def top(self, feature):
        kind = f'<p class="kind" id="kind">{rich(self.sheet.kind)}</p>' if self.sheet.kind else ""
        headline = f'<h2 id="headline">{rich(self.sheet.title)}</h2>' if self.sheet.title else ""
        return f'<header id="top"><h1>{self.label("title", feature=feature)}</h1>{kind}{headline}</header>'

    def points(self):
        """The parts of the sheet: the points that the user checks."""
        if not self.sheet.parts:
            return ""
        parts = "".join(self.part(p, n) for n, p in enumerate(self.sheet.parts, 1))
        return f'<section id="points">{parts}</section>'

    def full(self):
        """The folded part: the counts, the full text of each AC and BC of the task, and the IDs that the task removed."""
        counts = "".join(
            f'<span class="count" id="count-{key}">{self.label(key)} <span class="n">{n}</span></span>' for key, n in self.counts
        )
        removed = ""
        if self.removed:
            ids = "".join(f'<span class="acid">{html.escape(i)}</span>' for i in self.removed)
            removed = f'<p id="removed"><span class="lead">{self.label("removed")}</span>{ids}</p>'
        return (
            f'<details id="full"><summary>{self.label("full", n=len(self.task))}</summary>'
            f'<p class="counts" id="counts">{counts}</p>{"".join(self.entry(i) for i in self.task)}{removed}</details>'
        )

    def footer(self):
        now = f"{datetime.datetime.now():%Y-%m-%d %H:%M}"
        source = self.label("source").replace("{path}", f"<code>{html.escape(self.path)}</code>")
        return f'<footer><p>{source}</p><p>{self.label("built", time=now)}</p></footer>'

    def page(self):
        feature = self.spec["feature"] or os.path.basename(os.path.dirname(self.path))
        about = (
            f"The points to check in the acceptance criteria and behavior contracts that a task adds or changes in the feature {feature}, "
            "for comparing them with the request before the implementation."
        )
        return f"""<!DOCTYPE html>
<html lang="{html.escape(self.lang)}"><head><meta charset="utf-8"><title>{self.label("title", feature=feature)}</title>
<meta name="claude:search" content="{html.escape(about)}">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="atdd-kit:spec-hash" content="{self.spec_hash}">
<style>
{read(os.path.join(HERE, "page.css"))}</style></head><body>
<main>{self.top(feature)}{self.points()}{self.full()}{self.footer()}</main>
</body></html>
"""


class Text(HTMLParser):
    """The text of a page, one block on each line, without the parts marked data-skip."""

    BLOCKS = {"p", "h1", "h2", "h3", "li", "div", "section", "small", "details", "summary", "header", "footer", "th", "td", "dt", "dd", "pre"}
    VOID = {"meta", "br", "col"}

    def __init__(self, page):
        super().__init__(convert_charrefs=True)
        self.lines, self.stack = [""], []
        self.feed(page)

    def handle_starttag(self, tag, attrs):
        if tag not in self.VOID:
            self.stack.append(tag in ("head", "style") or "data-skip" in dict(attrs))
        if tag in self.BLOCKS:
            self.lines.append("")

    def handle_endtag(self, tag):
        self.stack.pop()
        if tag in self.BLOCKS:
            self.lines.append("")

    def handle_data(self, data):
        if not any(self.stack):
            self.lines[-1] += data

    def __str__(self):
        lines = (" ".join(line.split()) for line in self.lines)
        return "".join(line + "\n" for line in lines if line)


def spec_language():
    path = os.path.join(".atdd-kit", "config.yml")
    if not os.path.isfile(path):
        return ""
    found = re.search(r"^spec_language:\s*[\"']?([A-Za-z0-9_-]+)", read(path), re.M)
    return found[1] if found else ""


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("spec")
    parser.add_argument("--lang")
    args = parser.parse_args()
    spec_lang = spec_language()
    lang = args.lang or spec_lang or "en"
    if not re.fullmatch(r"[A-Za-z0-9_-]+", lang):
        die(f"bad language '{lang}'. Use a code such as en or ja.")
    if not os.path.isfile(args.spec):
        die(f"no spec file at '{args.spec}'")
    spec = parse_spec(read(args.spec))
    items = spec["items"]
    if not any(is_ac(i["id"]) for i in items):
        die(f"'{args.spec}' has no AC. Write a heading such as '### AC-1' first.")
    check_lists(items)

    path = shell("norm_path", args.spec)
    stem = os.path.join(PAGE_DIR, os.path.splitext(path.replace("/", "__"))[0])
    words_path = f"{stem}.{lang}.json"
    words = Words(lang, spec_lang, words_path)

    # The ACs and the BCs of the task did not stand with the same text before it.
    same, known = before_task(args.spec)
    task = [i for i in items if i["id"] not in same]
    added = sum(i["id"] not in known for i in task)
    held = {i["id"] for i in items}
    removed = [i for i in known if i not in held]
    counts = (("added", added), ("changed", len(task) - added), ("removed", len(removed)), ("unchanged", len(items) - len(task)))

    sheet = Sheet(f"{stem}.sheet.json")
    builder = Builder(spec, path, words, lang, sheet, task, counts, removed)
    page = builder.page()

    os.makedirs(PAGE_DIR, exist_ok=True)
    ignore = os.path.join(PAGE_DIR, ".gitignore")
    if not os.path.exists(ignore):
        write(ignore, "*\n")
    write(f"{stem}.html", page)
    write(f"{stem}.txt", str(Text(page)))
    if words.missing:
        new = {text: "" for text in words.missing if text not in words.known}
        write(words_path, json.dumps({**words.known, **new}, ensure_ascii=False, indent=2) + "\n")
    print(f"Page: {stem}.html")
    print(f"Text: {stem}.txt")
    if os.path.exists(words_path):
        print(f"Translations: {words_path}")
    for phrase in sheet.long():
        print(f"long: {phrase}")
    for text in words.missing:
        print(f"untranslated: {text}")


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    main()

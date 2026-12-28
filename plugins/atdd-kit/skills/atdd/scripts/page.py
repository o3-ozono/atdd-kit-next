#!/usr/bin/env python3
"""Build a page that shows the ACs and the BCs of a spec file, for comparing them with the request.

Usage:
  page.py <spec-file> [--lang <language>]

Run it from the project root. The files go to .atdd-kit/page/, which Git ignores:
  <name>.html         the page, one file that loads nothing else
  <name>.txt          the text of the page, for a writing check
  <name>.<lang>.json  the translations, when the page needs some

--lang is the language of the page, such as ja. The default is spec_language of
.atdd-kit/config.yml. A sentence is translated when the translations hold its
exact text, so a sentence that changes is shown in the original again.
The script prints each sentence that has no translation. Fill it in in the
translation file and run the script again. Write the translation of an AC as
"<condition> → <response>", because the page shows the two parts side by side.

A BC lists its ACs in the lines "ACs in range:" and "ACs out of range:" of the
spec file. The page places each AC in the frame that these lines give.

The page shows no result of a test. It marks the ACs and the BCs that the task
added or changed, beside those that stood before the task.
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
ARROW = " → "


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
    """Return the feature, the description, the assumptions, and the ACs and BCs."""
    spec = {"feature": "", "description": "", "assumptions": [], "items": []}
    section, item, fence = "", None, False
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
            else:
                section = heading[2]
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
        elif section == "Assumptions":
            if re.match(r"[-*]\s", s):
                spec["assumptions"].append(s[1:].strip())
            elif spec["assumptions"]:
                spec["assumptions"][-1] += f" {s}"
        elif not section:
            spec["description"] = f"{spec['description']} {s}".strip()
    return spec


def frames(items):
    """Return the ACs of each BC as (BC, ACs in range, ACs out of range), and the ACs that no BC lists."""
    acs = {i["id"]: i for i in items if is_ac(i["id"])}
    groups, placed = [], set()
    for bc in (i for i in items if not is_ac(i["id"])):
        found = {name: set() for name in LISTS}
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
                    found[name].add(ac)
        groups.append((bc, *([acs[i] for i in acs if i in found[name]] for name in LISTS)))
    return groups, [ac for i, ac in acs.items() if i not in placed]


def divide(text):
    """Return the condition and the response of an EARS sentence.

    The condition is empty when the sentence has none, and None when the sentence
    has one that cannot be told from the response.
    """
    if not re.match(r"(WHEN|WHILE|IF|WHERE)(?![A-Za-z])", text):
        return "", text
    shall = re.search(r"(?<![A-Za-z])SHALL(?![A-Za-z])", text)
    head = text[:shall.start()] if shall else ""
    then = re.search(r"[,、]?\s*(?<![A-Za-z])THEN(?![A-Za-z])\s*", head)
    if then:
        return text[:then.start()], text[then.end():]
    comma = max(head.rfind(","), head.rfind("、"))
    return (text[:comma], text[comma + 1:].strip()) if comma > 0 else (None, text)


def shell(function, path):
    """Call a function of lib.sh, so that both scripts read a spec file the same way."""
    command = '. "$1/lib.sh"; "$2" "$3"'
    done = subprocess.run(["bash", "-c", command, "page", HERE, function, path], stdout=subprocess.PIPE, check=True)
    return done.stdout.decode("utf-8")


def before_task(path, assumptions):
    """Return what stood with the same text before the task: the IDs of the ACs and BCs, and the assumptions."""
    base = shell("base_file_for", path)
    if not os.path.isfile(base):
        return set(), set()
    stood = set(read(base).splitlines())
    ids = {line.split("\t")[0] for line in shell("spec_texts", path).splitlines() if line in stood}
    return ids, {text for text in assumptions if f"assumption\t{text}" in stood}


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


# ---- Page

def rich(text):
    """Escape a text and mark the parts in backticks as code."""
    return re.sub(r"`([^`]+)`", r"<code>\1</code>", html.escape(text))


class Builder:
    def __init__(self, spec, spec_path, words, lang, stood, assumed, placed):
        self.spec, self.path, self.words, self.lang = spec, spec_path, words, lang
        self.stood, self.assumed = stood, assumed
        self.items = spec["items"]
        self.groups, self.rest = placed
        self.undivided = {}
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

    def say(self, text):
        """The translation of a sentence of the spec file, or the sentence itself."""
        translated = self.words.translation(text)
        return rich(translated) if translated else self.original(text)

    def value(self, key, text):
        return self.label(key).replace("{v}", self.say(text))

    def sources(self, *texts):
        """The sentences as the spec file has them. The text file leaves them out."""
        return "".join(f"<p data-skip>{self.original(t)}</p>" for t in dict.fromkeys(texts) if t)

    def translated(self, texts):
        return [t for t in texts if self.words.translation(t)]

    def fold(self, title, content):
        """Details that stay closed until the reader opens them."""
        return f'<details><summary data-skip>{self.label(title)}</summary>{content}</details>' if content else ""

    def marks(self, item):
        """The marks of a row: an AC or a BC of the task, and an AC without a test."""
        found = []
        if self.stood and item["id"] not in self.stood:
            found.append("task")
        if is_ac(item["id"]) and item["fields"].get("Not verified"):
            found.append("no_test")
        return "".join(f'<span class="mark {key}">{self.label(key)}</span>' for key in found)

    def facts(self, item):
        """How the item is checked: the layer, or the reason and the steps for a person."""
        lines = []
        for field, key in (("Not verified", "why"), ("Steps", "steps"), ("Layer", "layer"), ("Check", "check")):
            lines += [self.value(key, x) for x in item["fields"].get(field, [])]
        return "".join(f"<p>{line}</p>" for line in lines)

    def checked_by(self, item):
        return [x for f in ("Not verified", "Steps", "Layer", "Check") for x in item["fields"].get(f, [])]

    # -- One AC: situation, ID and marks, expected behavior

    def parts(self, text):
        """The condition and the response as HTML. The condition is None when the text stays in one part."""
        translated = self.words.translation(text)
        if not translated:
            condition, response = divide(text)
            return (self.original(condition) if condition else condition), self.original(response)
        if ARROW in translated:
            condition, response = translated.split(ARROW, 1)
            return rich(condition), rich(response)
        if divide(text)[0] == "":
            return "", rich(translated)
        self.undivided[text] = True
        return None, rich(translated)

    def ac_row(self, item):
        text = item["text"] or item["name"]
        condition, response = self.parts(text)
        failure = text.startswith("IF ")
        kinds = "".join(k for k, on in ((" odd", failure), (" whole", condition is None)) if on)
        case = f'<p class="case">{self.label("failure_case")}</p>' if failure else ""
        when = "" if condition is None else f'<div class="when">{case}<p>{condition or self.label("always")}</p></div>'
        more = self.fold(
            "more_hand" if item["fields"].get("Steps") else "more_test",
            self.facts(item) + self.sources(text, *self.translated(self.checked_by(item))),
        )
        return (
            f'<li class="flow{kinds}" id="{item["id"].lower()}">{when}'
            f'<div class="mid"><div class="id">{item["id"]}</div><div class="arrow"></div><div class="marks">{self.marks(item)}</div></div>'
            f'<div class="then">{case if condition is None else ""}<p>{response}</p>{more}</div></li>'
        )

    def ac_rows(self, items):
        if not items:
            return ""
        heads = f'<div class="heads" data-skip><div>{self.label("situation")}</div><div></div><div>{self.label("behavior")}</div></div>'
        return f'{heads}<ol class="flows">{"".join(self.ac_row(i) for i in items)}</ol>'

    # -- One BC: preconditions, operation, postconditions, and the invariants

    def operation(self, bc):
        return self.say(bc["name"]) if bc["name"] else bc["id"]

    def terms(self, bc, term):
        texts = bc["fields"].get(term)
        if not texts:
            return ""
        lines = "".join(f"<p>{self.say(t)}</p>" for t in texts)
        return f'<div class="{term.lower()}"><h3>{self.label(term)}</h3>{lines}</div>'

    def bc_row(self, bc):
        arrow = '<div class="arrow"></div>'
        steps = [self.terms(bc, "Precondition"), f'<div class="op">{self.operation(bc)}</div>', self.terms(bc, "Postcondition")]
        said = [bc["name"], bc["text"], *(x for t in TERMS for x in bc["fields"].get(t, [])), *self.checked_by(bc)]
        text = f'<p>{self.say(bc["text"])}</p>' if bc["text"] else ""
        more = self.fold("more_bc", self.facts(bc) + self.sources(*self.translated(said)))
        return (
            f'<div class="bc" id="{bc["id"].lower()}"><div class="tab"><div class="id">{bc["id"]}</div>{self.marks(bc)}</div>'
            f'{text}<div class="rule">{arrow.join(s for s in steps if s)}</div>{self.terms(bc, "Invariant")}{more}</div>'
        )

    def bc_section(self, bc, inside, outside):
        out = ""
        if outside:
            title = self.label("out_of_range", id=bc["id"])
            out = f'<div class="frame none" id="frame-out-{bc["id"].lower()}"><h3>{title}</h3>{self.ac_rows(outside)}</div>'
        return (
            f'<section class="band"><h2>{self.operation(bc)}</h2>'
            f'<div class="frame" id="frame-{bc["id"].lower()}">{self.bc_row(bc)}{self.ac_rows(inside)}</div>{out}</section>'
        )

    def rest_title(self):
        given = all(any(bc["fields"].get(name) for name in LISTS) for bc, _, _ in self.groups)
        return self.label("no_bc" if given else "bc_not_given")

    def rest_section(self):
        if not self.rest:
            return ""
        return f'<section class="band"><div class="frame none" id="frame-none"><h2>{self.rest_title()}</h2>{self.ac_rows(self.rest)}</div></section>'

    # -- The top and the assumptions

    def task_links(self):
        """Links to the ACs and the BCs of the task, when others stood before it."""
        if not self.stood:
            return ""
        new = [i["id"] for i in self.items if i["id"] not in self.stood]
        new.sort(key=lambda found: not is_ac(found))
        links = "".join(f'<a href="#{found.lower()}">{found}</a>' for found in new)
        return f'<p class="links" id="task"><span>{self.label("task_links")}</span>{links}</p>' if links else ""

    def assumption_section(self):
        texts = self.spec["assumptions"]
        if not texts:
            return ""
        earlier = [text for text in texts if text in self.assumed]
        new = [text for text in texts if text not in self.assumed]
        parts = []
        if new:
            parts.append(f'<p class="note">{self.label("assumptions_note", n=len(new))}</p>{self.assumption_list(new)}')
        if earlier:
            title = self.label("earlier_assumptions", n=len(earlier))
            parts.append(f'<details id="earlier-assumptions"><summary>{title}</summary>{self.assumption_list(earlier)}</details>')
        return "".join(parts) + self.fold("original", self.sources(*self.translated(texts)))

    def assumption_list(self, texts):
        lines = []
        for text in texts:
            shown = self.words.translation(text) or text
            first = re.match(r"(.+?(?:。|[.!?](?=\s+[A-Z`])))\s*(.+)", shown)
            show = rich if self.words.translation(text) else self.original
            rest = f'<p class="more">{show(first[2])}</p>' if first else ""
            lines.append(f"<li><p>{show(first[1] if first else shown)}</p>{rest}</li>")
        return f'<ol class="assumptions">{"".join(lines)}</ol>'

    def footer(self):
        now = f"{datetime.datetime.now():%Y-%m-%d %H:%M}"
        source = self.label("source").replace("{path}", f"<code>{html.escape(self.path)}</code>")
        return f'<p>{source}</p><p>{self.label("built", time=now)}</p>'

    def page(self):
        feature = self.spec["feature"] or os.path.basename(os.path.dirname(self.path))

        def section(key, content):
            return f'<section class="band" id="{key}"><h2>{self.label(key)}</h2>{content}</section>' if content else ""

        read_note = " ".join(self.label(k) for k in (("read_bc", "read_ac") if self.groups else ("read_ac",)))
        sections = "".join((
            section("assumptions", self.assumption_section()),
            f'<section class="band"><p class="note">{read_note}</p></section>',
            *(self.bc_section(*group) for group in self.groups),
            self.rest_section(),
        ))
        description = self.spec["description"]
        lead = f'<p class="lead">{self.say(description)}</p>' if description else ""
        source = self.fold("original", self.sources(*self.translated([description])))
        about = (
            f"Acceptance criteria and behavior contracts of the feature {feature}, drawn as figures, "
            "for comparing them with the request before the implementation. "
            "A solid frame is the range of one behavior contract, and an arrow leads from each situation to the expected behavior. "
            "Read which assumptions were made and which criteria the task added or changed."
        )
        return f"""<!DOCTYPE html>
<html lang="{html.escape(self.lang)}"><head><meta charset="utf-8"><title>{self.label("title", feature=feature)}</title>
<meta name="claude:search" content="{html.escape(about)}">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="atdd-kit:spec-hash" content="{self.spec_hash}">
<style>
{read(os.path.join(HERE, "page.css"))}</style></head><body>
<header class="band top"><h1>{self.label("title", feature=feature)}</h1>
<p class="purpose" id="purpose">{self.label("purpose")}</p>{lead}{source}{self.task_links()}</header>
<main>{sections}</main>
<footer class="band">{self.footer()}</footer>
</body></html>
"""


class Text(HTMLParser):
    """The text of a page, one block on each line, without the parts marked data-skip."""

    BLOCKS = {"p", "h1", "h2", "h3", "li", "div", "section", "article", "small", "details", "header", "footer"}
    VOID = {"meta", "br"}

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
    if not any(is_ac(i["id"]) for i in spec["items"]):
        die(f"'{args.spec}' has no AC. Write a heading such as '### AC-1' first.")
    placed = frames(spec["items"])

    path = shell("norm_path", args.spec)
    stem = os.path.join(PAGE_DIR, os.path.splitext(path.replace("/", "__"))[0])
    words_path = f"{stem}.{lang}.json"
    words = Words(lang, spec_lang, words_path)
    stood, assumed = before_task(args.spec, spec["assumptions"])
    builder = Builder(spec, path, words, lang, stood, assumed, placed)
    page = builder.page()

    os.makedirs(PAGE_DIR, exist_ok=True)
    ignore = os.path.join(PAGE_DIR, ".gitignore")
    if not os.path.exists(ignore):
        write(ignore, "*\n")
    write(f"{stem}.html", page)
    write(f"{stem}.txt", str(Text(page)))
    if words.missing:
        added = {text: "" for text in words.missing if text not in words.known}
        write(words_path, json.dumps({**words.known, **added}, ensure_ascii=False, indent=2) + "\n")
    print(f"Page: {stem}.html")
    print(f"Text: {stem}.txt")
    if os.path.exists(words_path):
        print(f"Translations: {words_path}")
    for text in words.missing:
        print(f"untranslated: {text}")
    for text in builder.undivided:
        print(f"undivided: {text}")


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    main()

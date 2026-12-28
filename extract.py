"""List the units of an English Markdown file that need a translation.

usage: extract.py <file.md>            prints one line for each unit: <id> TAB <kind> TAB <text>
A unit is a heading, a line of a paragraph, a list item, a table cell, or the alt text of an image.
Code blocks, link definitions, and separator rows have no unit.
"""
import re
import sys


def units(text):
    out, fence, n = [], False, 0
    for ln in text.split("\n"):
        if ln.startswith("```"):
            fence = not fence
            out.append(("raw", ln, None))
            continue
        if fence or not ln.strip() or re.match(r"^\[[a-z0-9-]+\]: \S+$", ln) or re.match(r"^\|[-| :]+\|$", ln):
            out.append(("raw", ln, None))
            continue
        m = re.match(r"^(#{1,6} )(.+)$", ln)
        if m:
            n += 1
            out.append(("heading", m.group(1), [(f"u{n:03d}", m.group(2))]))
            continue
        m = re.match(r"^\[日本語\]\(([^)]+)\.ja\.md\)$", ln)
        if m:
            out.append(("raw", f"[English]({m.group(1)}.md)", None))
            continue
        m = re.match(r"^!\[([^\]]*)\]\(([^)]+)\)$", ln)
        if m:
            n += 1
            out.append(("image", m.group(2), [(f"u{n:03d}", m.group(1))]))
            continue
        if ln.startswith("|"):
            cells = [c.strip() for c in ln.strip().strip("|").split("|")]
            row = []
            for c in cells:
                n += 1
                row.append((f"u{n:03d}", c))
            out.append(("row", "", row))
            continue
        m = re.match(r"^(\s*(?:[-*]|\d+\.) )(.+)$", ln)
        if m:
            n += 1
            out.append(("item", m.group(1), [(f"u{n:03d}", m.group(2))]))
            continue
        n += 1
        out.append(("line", "", [(f"u{n:03d}", ln)]))
    return out


if __name__ == "__main__":
    for kind, pre, us in units(open(sys.argv[1], encoding="utf-8").read()):
        for uid, text in us or []:
            print(f"{uid}\t{kind}\t{text}")

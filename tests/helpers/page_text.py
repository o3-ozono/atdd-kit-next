"""Read a page the way a browser shows it. Used by the tests of page.py.

text <html> [anchor]   the visible text of the page, or of the element with that id
open <html> [anchor]   the same text without what stands in a closed details element. The summary of such an element stays.
label <html> <anchor>  the text of the summary of the details element with that id
count <html> <anchor>  how many elements have that id
tags <html>            the names of the elements, one on each line
loads <html>           everything that a browser would load from somewhere else
folded <html> <anchor> "yes" when the element with that id is inside a details element that is closed, "no" otherwise
"""
import re
import sys
from html.parser import HTMLParser

VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"}
HIDDEN = {"style", "script", "head"}
LOADING = {"src", "srcset", "href", "poster", "data", "action", "formaction", "background", "xlink:href"}


class Page(HTMLParser):
    def __init__(self, anchor=None):
        super().__init__(convert_charrefs=True)
        self.anchor = anchor
        self.stack = []
        self.tags = []
        self.found = 0
        self.text = []
        self.open_text = []
        self.label = []
        self.loads = []
        self.folded = False

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        self.tags.append(tag)
        if self.anchor and attrs.get("id") == self.anchor:
            self.found += 1
            self.folded = any(closed for _, _, closed in self.stack) or (tag == "details" and "open" not in attrs)
        for name in LOADING & set(attrs):
            if not (attrs[name] or "").startswith("#"):
                self.loads.append(f"{tag} {name}={attrs[name]}")
        self.check_css(attrs.get("style") or "")
        if tag not in VOID:
            self.stack.append((tag, attrs.get("id"), tag == "details" and "open" not in attrs))

    def handle_endtag(self, tag):
        while self.stack:
            if self.stack.pop()[0] == tag:
                break

    def handle_data(self, data):
        names = {t for t, _, _ in self.stack}
        if "style" in names:
            self.check_css(data)
        if "script" in names:
            self.loads.append("script " + data[:60])
        if names & HIDDEN:
            return
        if self.anchor is None or self.anchor in {i for _, i, _ in self.stack}:
            self.text.append(data)
            if self.is_open():
                self.open_text.append(data)
        for n, (tag, i, _) in enumerate(self.stack[:-1]):
            if tag == "details" and i == self.anchor and self.stack[n + 1][0] == "summary":
                self.label.append(data)

    def is_open(self):
        """Tell whether the current place is outside every closed details element, or in the summary of the outermost one."""
        closed = [n for n, (_, _, c) in enumerate(self.stack) if c]
        return not closed or (len(closed) == 1 and [t for t, _, _ in self.stack[closed[0] + 1:]][:1] == ["summary"])

    def check_css(self, css):
        self.loads += re.findall(r"@import[^;]*|url\([^)]*\)", css)


mode, path = sys.argv[1:3]
page = Page(sys.argv[3] if len(sys.argv) > 3 else None)
with open(path, encoding="utf-8") as f:
    page.feed(f.read())
if mode == "text":
    print(re.sub(r"\s+", " ", " ".join(page.text)).strip())
elif mode == "open":
    print(re.sub(r"\s+", " ", " ".join(page.open_text)).strip())
elif mode == "label":
    print(re.sub(r"\s+", " ", " ".join(page.label)).strip())
elif mode == "count":
    print(page.found)
elif mode == "tags":
    print("\n".join(page.tags))
elif mode == "loads":
    print("\n".join(page.loads))
elif mode == "folded":
    print("yes" if page.folded else "no")

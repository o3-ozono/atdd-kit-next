"""Read a page the way a browser shows it. Used by the tests of page.py.

text <html> [anchor]   the visible text of the page, or of the element with that id
count <html> <anchor>  how many elements have that id
tags <html>            the names of the elements, one on each line
loads <html>           everything that a browser would load from somewhere else
frames <html> <anchor> the ids of the frames around the element with that id
links <html> <anchor>  the targets of the links inside the element with that id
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
        self.loads = []
        self.frames = []
        self.links = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        self.tags.append(tag)
        if self.anchor and attrs.get("id") == self.anchor:
            self.found += 1
            self.frames += [i for _, i in self.stack if (i or "").startswith("frame-")]
        if tag == "a" and self.anchor in {i for _, i in self.stack}:
            self.links.append(attrs.get("href") or "")
        for name in LOADING & set(attrs):
            if not (attrs[name] or "").startswith("#"):
                self.loads.append(f"{tag} {name}={attrs[name]}")
        self.check_css(attrs.get("style") or "")
        if tag not in VOID:
            self.stack.append((tag, attrs.get("id")))

    def handle_endtag(self, tag):
        while self.stack:
            if self.stack.pop()[0] == tag:
                break

    def handle_data(self, data):
        names = {t for t, _ in self.stack}
        if "style" in names:
            self.check_css(data)
        if "script" in names:
            self.loads.append("script " + data[:60])
        if names & HIDDEN:
            return
        if self.anchor is None or self.anchor in {i for _, i in self.stack}:
            self.text.append(data)

    def check_css(self, css):
        self.loads += re.findall(r"@import[^;]*|url\([^)]*\)", css)


mode, path = sys.argv[1:3]
page = Page(sys.argv[3] if len(sys.argv) > 3 else None)
with open(path, encoding="utf-8") as f:
    page.feed(f.read())
if mode == "text":
    print(re.sub(r"\s+", " ", " ".join(page.text)).strip())
elif mode == "count":
    print(page.found)
elif mode == "tags":
    print("\n".join(page.tags))
elif mode == "loads":
    print("\n".join(page.loads))
elif mode == "frames":
    print("\n".join(page.frames))
elif mode == "links":
    print("\n".join(page.links))

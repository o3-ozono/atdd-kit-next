# Helpers for the tests that read a page in a headless Chrome. Source assert.sh
# and cart.sh first: the helpers write into $work.

# find_browser: set $browser to the command of Chrome or Chromium, or to the
# empty text after a failed check when there is none.
find_browser() {
  browser=""
  for b in "${CHROME_BIN:-}" google-chrome chromium chromium-browser "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"; do
    if [ -n "$b" ] && command -v "$b" >/dev/null 2>&1; then
      browser="$b"
      return 0
    fi
  done
  fail "no Chrome or Chromium was found. Set CHROME_BIN to the command."
  return 1
}

# in_frame <html file> <width> <script file>: open the page in a frame of that
# width and print the text that the script returns. The script is the body of a
# JavaScript function. It gets the document of the page as `d`, its window as
# `w`, and the helpers below:
#   holder(text)  the element that holds a text node with exactly that text
#   size(e)       the computed font size of an element, in px
#   weight(e)     its computed font weight, as a number
#   ground(e)     the computed background color of the nearest element around
#                 it that has one, or "none"
in_frame() {
  python3 - "$1" "$2" "$3" > "$work/frame.html" <<'PY'
import html, sys
with open(sys.argv[1], encoding="utf-8") as f:
    page = html.escape(f.read(), quote=True)
with open(sys.argv[3], encoding="utf-8") as f:
    script = f.read()
helpers = """
function holder(text) {
  var walker = d.createTreeWalker(d.body, 4), node;
  while ((node = walker.nextNode())) { if (node.data.trim() === text) { return node.parentElement; } }
  throw new Error("no text: " + text);
}
function size(e) { return parseFloat(w.getComputedStyle(e).fontSize); }
function weight(e) { var v = w.getComputedStyle(e).fontWeight; return v === "bold" ? 700 : v === "normal" ? 400 : parseInt(v, 10); }
function ground(e) {
  for (; e && e !== d.documentElement; e = e.parentElement) {
    var c = w.getComputedStyle(e).backgroundColor;
    if (c !== "rgba(0, 0, 0, 0)" && c !== "transparent") { return c; }
  }
  return "none";
}
"""
print('<!doctype html><meta charset="utf-8"><title>loading</title>'
      f'<iframe id="f" style="width:{int(sys.argv[2])}px;height:800px;border:0" srcdoc="{page}"></iframe>'
      '<script>f.onload = function () { var d = f.contentDocument, w = f.contentWindow; var result;'
      ' try { result = (function () {' + helpers + script + '})(); } catch (e) { result = "error: " + e.message; }'
      ' document.title = "result=" + result; };</script>')
PY
  flags=(--headless=new --disable-gpu --no-first-run "--user-data-dir=$work/chrome" --disable-features=MacAppCodeSignClone --virtual-time-budget=5000)
  [ -z "${CI:-}" ] || flags+=(--no-sandbox)
  "$browser" "${flags[@]}" --dump-dom "file://$work/frame.html" 2>/dev/null | sed -n 's#.*<title>result=\(.*\)</title>.*#\1#p' | head -n 1
}

# look_sheet: the sheet for the tests of the look of the page: a table, an
# output, and steps with and without a mark.
look_sheet() {
  write_sheet <<'JSON'
{
  "kind": "New feature #7",
  "title": "The cart runs its steps",
  "parts": [
    {"table": "What the cart shows", "columns": ["Step", "Before", "After"],
     "rows": [["Step one", "Shows nothing", "Shows one"], ["Step two", {"same": true}, {"same": true}]]},
    {"output": "What the cart prints", "now": "total: none", "after": "total: 0"},
    {"steps": "How the cart runs", "items": [
      "Open the cart",
      {"text": "Run the first step", "change": "changed", "note": "It was the last step"},
      {"text": "Run the new step", "change": "added"},
      "Close the cart"
    ]}
  ]
}
JSON
}

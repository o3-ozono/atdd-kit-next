#!/usr/bin/env bash
# AC-29 of specs/spec-page/spec.md: the page fits into a window 360 px wide.
# A headless Chrome opens the page in a frame of that width and measures it.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

browser=""
for b in "${CHROME_BIN:-}" google-chrome chromium chromium-browser "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"; do
  if [ -n "$b" ] && command -v "$b" >/dev/null 2>&1; then
    browser="$b"
    break
  fi
done
[ -n "$browser" ] || fail "no Chrome or Chromium was found. Set CHROME_BIN to the command."

# measure <html file>: print the width that the page needs and the width of the frame.
measure() {
  python3 - "$1" > "$work/frame.html" <<'PY'
import html, sys
with open(sys.argv[1], encoding="utf-8") as f:
    page = html.escape(f.read(), quote=True)
print('<!doctype html><meta charset="utf-8"><title>loading</title>'
      f'<iframe id="f" style="width:360px;height:800px;border:0" srcdoc="{page}"></iframe>'
      '<script>f.onload = function () { var d = f.contentDocument.documentElement;'
      ' document.title = "needs=" + d.scrollWidth + " frame=" + d.clientWidth; };</script>')
PY
  flags=(--headless=new --disable-gpu --no-first-run "--user-data-dir=$work/chrome" --disable-features=MacAppCodeSignClone --virtual-time-budget=5000)
  [ -z "${CI:-}" ] || flags+=(--no-sandbox)
  "$browser" "${flags[@]}" --dump-dom "file://$work/frame.html" 2>/dev/null | sed -n 's#.*<title>\(needs=[0-9]* frame=[0-9]*\)</title>.*#\1#p' | head -n 1
}

# The spec file holds a long path, a long sentence, and a BC with an AC in and out of its range.
new_page narrow
add_ac 3
sed 's#show 3#write `plugins/atdd-kit/skills/atdd/scripts/a-file-with-a-long-name-that-has-no-space.sh` and https://example.com/a/very/long/address/without/any/space/in/it#' "$spec" > spec.new && mv spec.new "$spec"
list_acs 'ACs in range: AC-1' 'ACs out of range: AC-3'
reset_records
# The sheet holds a table with three columns, an output, and steps, each with a long text without a space.
write_task <<'JSON'
{
  "title": "The cart writes `plugins/atdd-kit/skills/atdd/scripts/a-file-with-a-long-name-that-has-no-space.sh`",
  "request": "Write `plugins/atdd-kit/skills/atdd/scripts/a-file-with-a-long-name-that-has-no-space.sh`",
  "why": {"from": "a-source-with-a-long-name-that-has-no-space-in-it-at-all",
          "summary": ["https://example.com/a/very/long/address/without/any/space/in/it/and/some/more"]},
  "test": {"untested": ["a-phrase-with-a-long-name-that-has-no-space-in-it-at-all-and-goes-on"]},
  "what": {"all": ["a-condition-with-a-long-name-that-has-no-space-in-it", "Short", "https://example.com/a/very/long/address/without/any/space"], "details": [
    {"table": "Steps of the cart", "columns": ["A-column-with-a-long-name-that-has-no-space", "Now", "After"],
     "rows": [["plugins/atdd-kit/skills/atdd/scripts/a-file-with-a-long-name-that-has-no-space.sh", "Shows nothing",
               {"text": "https://example.com/a/very/long/address/without/any/space/in/it", "not": "a-phrase-with-a-long-name-that-has-no-space", "note": "a-note-with-a-long-name-that-has-no-space-in-it-at-all"}],
              ["Step 2", {"same": true}, {"same": true}]],
     "note": "a-note-with-a-long-name-that-has-no-space-in-it-at-all-and-goes-on-and-on"},
    {"output": "What the cart prints", "now": "$ cart plugins/atdd-kit/skills/atdd/scripts/a-file-with-a-long-name-that-has-no-space.sh --and-a-long-option-without-a-space",
     "after": "[[https://example.com/a/very/long/address/without/any/space/in/it/and/some/more/of/it]]"}
  ]},
  "how": {"path": ["a-module-with-a-long-name-that-has-no-space-in-it", "Cart", "plugins/atdd-kit/skills/atdd/scripts/a-file-with-a-long-name.sh"], "details": [
    {"steps": "How the cart runs", "items": [
      {"text": "plugins/atdd-kit/skills/atdd/scripts/a-file-with-a-long-name-that-has-no-space.sh", "change": "added", "note": "a-note-with-a-long-name-that-has-no-space-in-it-at-all"}]}
  ]}
}
JSON
run_page
assert_eq "AC-29: exit code of page.py" "0" "$page_code"
# A closed part needs no width, so the test measures the page with every part open.
sed 's/<details /<details open /g' "$html_file" > opened.html
# A scrollbar can take a part of the 360 px, as it does on Linux, so the frame
# can be narrower. The page fits when it needs no more width than the frame has.
fits() {
  local needs frame
  needs="${1#needs=}"
  needs="${needs%% *}"
  frame="${1##*frame=}"
  case "$needs$frame" in '' | *[!0-9]*) return 1 ;; esac
  [ "$frame" -gt 300 ] && [ "$frame" -le 360 ] && [ "$needs" -le "$frame" ]
}
if [ -n "$browser" ]; then
  for file in "$html_file" opened.html; do
    measured="$(measure "$file")"
    if fits "$measured"; then
      pass
    else
      fail "AC-29: the page needs more width than a frame 360 px wide has ($file): '$measured'"
    fi
  done
fi

finish

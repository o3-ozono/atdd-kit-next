#!/usr/bin/env bash
# AC-67-2 of specs/spec-page/spec.md: a horizontal line stands above each part,
# as a solid top border of the part that is at least 1 px wide.
# A headless Chrome opens the page in a frame and computes the borders.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/chrome.sh"

new_page part-line
look_sheet
run_page
assert_eq "AC-67-2: exit code of page.py" "0" "$page_code"

cat > "$work/lines.js" <<'JS'
return [1, 2, 3].map(function (n) {
  var style = w.getComputedStyle(d.getElementById("part-" + n));
  return style.borderTopStyle + ":" + parseFloat(style.borderTopWidth);
}).join(" ");
JS

# three_lines <measured>: each of the three parts has a solid top border of 1 px or more.
three_lines() {
  python3 - "$1" <<'PY'
import sys
borders = sys.argv[1].split()
ok = len(borders) == 3
for border in borders:
    style, _, width = border.partition(":")
    try:
        ok = ok and style == "solid" and float(width) >= 1
    except ValueError:
        ok = False
sys.exit(0 if ok else 1)
PY
}

if find_browser; then
  for width in 360 720; do
    measured="$(in_frame "$html_file" "$width" "$work/lines.js")"
    if three_lines "$measured"; then
      pass
    else
      fail "AC-67-2: in a frame $width px wide, a part has no solid top border of 1 px or more: '$measured'"
    fi
  done
fi

finish

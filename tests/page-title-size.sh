#!/usr/bin/env bash
# AC-67-1 of specs/spec-page/spec.md: the heading of each section is at least
# 1.2 times as large as the largest text of the tables and of the steps.
# A headless Chrome opens the page in a frame and computes the font sizes.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/chrome.sh"

new_page title-size
look_sheet
run_page
assert_eq "AC-67-1: exit code of page.py" "0" "$page_code"

cat > "$work/sizes.js" <<'JS'
var titles = ["Why", "How it is built", "What must hold", "How it is tested"].map(function (t) { return size(holder(t)); });
var texts = ["Step", "Before", "After", "Step one", "Shows nothing", "Shows one", "Step two",
             "Open the cart", "Run the first step", "Run the new step", "Close the cart"].map(function (t) { return size(holder(t)); });
return "title=" + Math.min.apply(null, titles) + " text=" + Math.max.apply(null, texts);
JS

# large_enough <measured>: the smallest heading is at least 1.2 times the largest text.
large_enough() {
  python3 - "$1" <<'PY'
import re, sys
found = re.fullmatch(r"title=([0-9.]+) text=([0-9.]+)", sys.argv[1])
sys.exit(0 if found and float(found.group(2)) > 0 and float(found.group(1)) >= 1.2 * float(found.group(2)) else 1)
PY
}

if find_browser; then
  for width in 360 720; do
    measured="$(in_frame "$html_file" "$width" "$work/sizes.js")"
    if large_enough "$measured"; then
      pass
    else
      fail "AC-67-1: in a frame $width px wide, the smallest heading is not 1.2 times the largest text of a table or a step: '$measured'"
    fi
  done
fi

finish

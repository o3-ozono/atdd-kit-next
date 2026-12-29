#!/usr/bin/env bash
# AC-67-3 of specs/spec-page/spec.md: the text of a step with a mark has the
# font weight of a step without a mark, and the step stands on another
# background color.
# A headless Chrome opens the page in a frame and computes the styles.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/chrome.sh"

new_page step-mark
look_sheet
run_page
assert_eq "AC-67-3: exit code of page.py" "0" "$page_code"

cat > "$work/steps.js" <<'JS'
function look(text) { var e = holder(text); return weight(e) + "/" + ground(e).replace(/ /g, ""); }
return ["Open the cart", "Run the first step", "Run the new step", "Close the cart"].map(look).join(" ");
JS

# marks_differ <measured>: the four steps have one font weight, the two steps
# without a mark have one background color, and each step with a mark has another.
marks_differ() {
  python3 - "$1" <<'PY'
import sys
steps = [s.partition("/") for s in sys.argv[1].split()]
if len(steps) != 4 or any(not s[2] for s in steps):
    sys.exit(1)
weights = {s[0] for s in steps}
plain = {steps[0][2], steps[3][2]}
marked = {steps[1][2], steps[2][2]}
sys.exit(0 if len(weights) == 1 and len(plain) == 1 and not (plain & marked) else 1)
PY
}

if find_browser; then
  for width in 360 720; do
    measured="$(in_frame "$html_file" "$width" "$work/steps.js")"
    if marks_differ "$measured"; then
      pass
    else
      fail "AC-67-3: in a frame $width px wide, a step with a mark differs in weight from a step without one, or has its background color: '$measured'"
    fi
  done
fi

finish

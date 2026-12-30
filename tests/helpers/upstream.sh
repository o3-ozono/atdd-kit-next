# Helpers for the tests that run a skill of the plugin atdd-kit-upstream with
# `claude -p` on a sample project. Source assert.sh and live.sh first.
plugin="$root/plugins/atdd-kit-upstream"

# The verdict of a run also depends on this file, so add it to the key of live.sh.
eval "$(declare -f live_key | sed '1s/^live_key/live_key_base/')"
live_key() {
  { live_key_base; cat "$root/tests/helpers/upstream.sh"; } | { sha256sum 2>/dev/null || shasum -a 256; } | cut -d ' ' -f 1
}

# shop_sample: create the sample of a small shop and enter it. Commit it with
# commit_sample after the test has added its own files.
shop_sample() {
  new_sample
  cat > receipt.py <<'PY'
"""Receipts of a small shop."""


def total(items):
    t = 0
    for _, price in items:
        t += price
    return t


def tax(price):
    return int(price * 0.1 + 0.5)
PY
  cat > test_receipt.py <<'PY'
import unittest

from receipt import tax, total


class ReceiptTest(unittest.TestCase):
    def test_total(self):
        self.assertEqual(total([("tea", 300), ("cake", 450)]), 750)

    def test_tax(self):
        self.assertEqual(tax(305), 31)


if __name__ == "__main__":
    unittest.main()
PY
}

# run_upstream <skill> <request>: the first turn of a skill of the plugin.
# A run without that skill can still write the files of the test, because Claude
# then takes another skill with a similar description. So check that the session
# had the skill.
run_upstream() {
  run_claude "/atdd-kit-upstream:$1 $2"
  if session_has_command "atdd-kit-upstream:$1"; then
    pass
  else
    fail "the session has no skill atdd-kit-upstream:$1. Transcript: $transcript"
  fi
}

# session_has_command <name>: whether the session of the last run offered the
# command of that name.
session_has_command() {
  python3 - "$transcript" "$1" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as f:
    for line in f:
        try:
            event = json.loads(line)
        except ValueError:
            continue
        if event.get("type") == "system" and event.get("subtype") == "init":
            sys.exit(0 if sys.argv[2] in (event.get("slash_commands") or []) else 1)
sys.exit(1)
PY
}

# written: the files of the sample that the runs created, changed, or removed,
# one in each line, as `git status --porcelain` prints them.
written() { git -C "$proj" status --porcelain --untracked-files=all; }

# headings <file> <level>: the headings of that level outside code blocks,
# joined with " | ".
headings() {
  python3 - "$1" "$2" <<'PY'
import sys

marker = "#" * int(sys.argv[2]) + " "
out, fenced = [], False
with open(sys.argv[1], encoding="utf-8") as f:
    for line in f:
        if line.startswith("```"):
            fenced = not fenced
        elif not fenced and line.startswith(marker):
            out.append(line[len(marker):].strip())
print(" | ".join(out))
PY
}

# section <file> <heading>: the lines under a level-2 heading, up to the next one.
section() {
  awk -v h="## $2" '$0 == h { on = 1; next } /^## / { on = 0 } on' "$1"
}

# without_status: the lines of an ADR on standard input, without the lines under
# the heading ## Status.
without_status() {
  awk '$0 == "## Status" { print; skip = 1; next } /^## / { skip = 0 } !skip'
}

# japanese <text>: succeed when the text holds a hiragana or a katakana character.
japanese() {
  printf '%s' "$1" | python3 -c 'import re, sys
sys.exit(0 if re.search("[\u3041-\u3096\u30a1-\u30fa]", sys.stdin.read()) else 1)'
}

# The PRD, the Design Doc, and the numbered Markdown files of the sample.
prd_of_sample() { ls "$proj"/docs/issues/*/prd.md 2>/dev/null | head -n 1; }
doc_of_sample() { ls "$proj"/docs/issues/*/design-doc.md 2>/dev/null | head -n 1; }
numbered_of_sample() { find "$proj" -name '[0-9]*-*.md' -not -path '*/.git/*' | sort; }

# found_in_sample <file name>: the paths of the files of the sample with that
# name, from the root of the sample, joined with a space.
found_in_sample() {
  (cd "$proj" && find . -name "$1" -not -path './.git/*' | sed 's#^[.]/##' | sort | tr '\n' ' ' | sed 's/ $//')
}

# named_folder <path> <file name as a pattern>: succeed when the path is that
# file in a folder of docs/issues/ whose name starts with a lowercase letter and
# holds only lowercase letters, digits, and hyphens.
named_folder() {
  printf '%s' "$1" | LC_ALL=C grep -Eq "^docs/issues/[a-z][a-z0-9-]*/$2\$"
}

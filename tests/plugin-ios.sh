#!/usr/bin/env bash
# AC-107-15 of specs/xcode-test/spec.md: the marketplace definition lists the
# plugin atdd-kit-ios, and the plugin holds the skill xcode-test and no other.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
cd "$root" || exit 1

assert_eq "AC-107-15: the source of atdd-kit-ios" "./plugins/atdd-kit-ios" "$(python3 -c '
import json
with open(".claude-plugin/marketplace.json", encoding="utf-8") as f:
    print("\n".join(p["source"] for p in json.load(f)["plugins"] if p["name"] == "atdd-kit-ios"))')"
assert_eq "AC-107-15: the skills of atdd-kit-ios" "xcode-test" "$(ls plugins/atdd-kit-ios/skills 2>/dev/null)"
skill=plugins/atdd-kit-ios/skills/xcode-test/SKILL.md
assert_file "AC-107-15: the skill" "$skill"
assert_eq "AC-107-15: the name in the frontmatter" "name: xcode-test" \
  "$(awk '/^---$/ { n++; next } n == 1 && /^name:/' "$skill" 2>/dev/null)"

finish

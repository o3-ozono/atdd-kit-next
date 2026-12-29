#!/usr/bin/env bash
# A regression test for norm_path in lib.sh (specs/completion-check/spec.md):
# a relative path stays as it is without "./" at its start, an absolute path
# that starts with $PWD loses that start, and an absolute path whose folder
# does not exist stays as it is.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/plugins/atdd-kit/skills/atdd/scripts/lib.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/project/specs/cart"
: > "$work/project/specs/cart/spec.md"
cd "$work/project" || exit 1

assert_eq "a relative path" "specs/cart/spec.md" "$(norm_path specs/cart/spec.md)"
assert_eq "./ at the start" "specs/cart/spec.md" "$(norm_path ./specs/cart/spec.md)"
assert_eq "./ twice at the start" "specs/cart/spec.md" "$(norm_path ././specs/cart/spec.md)"
assert_eq "a relative path of a file that does not exist" "specs/none/spec.md" "$(norm_path specs/none/spec.md)"
assert_eq "a relative path to a file outside" "../outside/a.md" "$(norm_path ../outside/a.md)"
assert_eq "the key of a guard with a name" "guard/tidy" "$(norm_path guard/tidy)"
assert_eq "an absolute path that starts with \$PWD" "specs/cart/spec.md" "$(norm_path "$PWD/specs/cart/spec.md")"
assert_eq "\$PWD and a folder that does not exist" "specs/none/spec.md" "$(norm_path "$PWD/specs/none/spec.md")"
assert_eq "an absolute path whose folder does not exist" "/no-such-folder-of-this-test/a.md" "$(norm_path /no-such-folder-of-this-test/a.md)"

finish

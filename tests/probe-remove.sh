#!/usr/bin/env bash
# AC-48-2 of specs/skill-tests/spec.md: when the path of the folder for
# temporary files holds a space, remove_probes removes every folder that
# new_probe created, with everything inside it, and nothing outside them.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/probe.sh"
. "$root/tests/helpers/tmpdir.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

tmp="$work/a b"
use_tmpdir "$tmp" "$work/bin" "$work/made"

# What the paths name when they are cut at the space: the folder "a" beside the
# folder for temporary files, and "b/<name>" under the current folder.
mkdir -p "$work/a" "$work/here"
echo keep > "$work/a/keep"
(
  cd "$work/here" || exit 1
  new_probe
  first="$box"
  new_probe
  second="$box"
  mkdir -p "b/$(basename "$first")" "b/$(basename "$second")"
  echo keep > "b/$(basename "$first")/keep"
  echo keep > "b/$(basename "$second")/keep"
  printf '%s\n%s\n' "$first" "$second" > "$work/boxes"
  remove_probes
)
first="$(sed -n 1p "$work/boxes")"
second="$(sed -n 2p "$work/boxes")"

case "$first" in
  "$tmp"/*) pass ;;
  *) fail "new_probe created '$first', which is not in the folder with a space" ;;
esac
assert_no_file "the folder of the first probe" "$first"
assert_no_file "the folder of the second probe" "$second"
assert_file "a file outside the folders, at the path before the space" "$work/a/keep"
assert_file "a file outside the folders, at the path after the space (first)" "$work/here/b/$(basename "$first")/keep"
assert_file "a file outside the folders, at the path after the space (second)" "$work/here/b/$(basename "$second")/keep"

finish

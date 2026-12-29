#!/usr/bin/env bash
# AC-50-3 of specs/spec-page/spec.md: for a spec file that is given as an
# absolute path, page.py writes the files that it writes for the path of the
# spec file relative to the current folder, with the same names and content.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/paths.sh"

# content <folder>: the content of the files of a folder under their names,
# without the time of the build, which changes from one minute to the next.
content() {
  (cd "$1" && for f in $(ls -A); do
    echo "== $f"
    sed 's/Built at [0-9][0-9 :-]*\.//' "$f"
  done)
}

# pages: the HTML files of the page folder. The page of a spec file outside the
# current folder has a name that starts with a dot.
pages() { find .atdd-kit/page -name '*.html'; }

# same_pages <label> <relative path> <absolute path>: build the page of a spec
# file by both paths, and compare the names and the content of the files.
same_pages() {
  rm -rf .atdd-kit/page "$work/relative"
  python3 "$page" "$2" >/dev/null 2>&1
  assert_eq "$1, relative path: exit code" 0 "$?"
  mv .atdd-kit/page "$work/relative"
  python3 "$page" "$3" >/dev/null 2>&1
  assert_eq "$1, absolute path: exit code" 0 "$?"
  assert_eq "$1: names of the files" "$(ls -A "$work/relative")" "$(ls -A .atdd-kit/page)"
  if [ "$(content "$work/relative")" = "$(content .atdd-kit/page)" ]; then pass; else fail "$1: the content of the files differs"; fi
  if pages | xargs grep -q -F -e "$work" /dev/null; then fail "$1: the page holds an absolute path"; else pass; fi
}

# shows_path <label> <path>: the page shows a path as the path of the spec file.
shows_path() {
  if pages | xargs grep -q -F -e "<code>$2</code>" /dev/null; then pass; else fail "$1: the page does not show the path $2"; fi
}

new_page project
through_link

# A spec file inside the current folder, by a path that does not start with $PWD.
same_pages inside "$spec" "$real/$spec"
assert_file "inside: the page" ".atdd-kit/page/specs__cart__spec.html"
shows_path inside "specs/cart/spec.md"

# A spec file outside the current folder.
mkdir -p "$outside/specs/cart"
cp "$spec" "$outside/specs/cart/spec.md"
same_pages outside "$outside_rel/specs/cart/spec.md" "$outside/specs/cart/spec.md"
shows_path outside "$outside_rel/specs/cart/spec.md"

finish

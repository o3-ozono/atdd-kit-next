#!/usr/bin/env bash
# AC-8-1 to AC-8-5 of specs/pbt/spec.md: in a project that has Hypothesis, the
# atdd skill checks a BC with PBT the way its reference on PBT describes.
#
# usage: skill-pbt.sh [AC-ID]
# With the ID of an AC, the exit code tells the result of that AC alone, so that
# record.sh red records an AC only from a run in which its own check failed.
# A failure that names no AC counts for every AC.
set -u
if [ $# -eq 1 ]; then
  out="$(bash "$0" 2>&1)"
  rc=$?
  printf '%s\n' "$out"
  [ "$rc" -ne 0 ] || exit 0
  if printf '%s\n' "$out" | grep -q "FAIL: $1:"; then exit 1; fi
  if printf '%s\n' "$out" | grep -q 'FAIL: AC-'; then exit 0; fi
  exit 1
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"

# The sample needs Hypothesis: in python3 itself, or in tests/.live-cache/venv.
venv="$root/tests/.live-cache/venv"
if python3 -c 'import hypothesis' 2>/dev/null; then
  :
elif [ -x "$venv/bin/python3" ] && "$venv/bin/python3" -c 'import hypothesis' 2>/dev/null; then
  PATH="$venv/bin:$PATH"
  export PATH
else
  echo "SKIP: $(basename "$0" .sh) needs Hypothesis. Install it with: python3 -m venv tests/.live-cache/venv && tests/.live-cache/venv/bin/pip install hypothesis"
  exit 0
fi
live_begin

new_sample
cat > stock.py <<'PY'
"""Stock of a small shop."""


class Stock:
    def __init__(self):
        self.items = {}

    def add(self, name, count):
        if count < 1:
            raise ValueError("count must be 1 or more")
        self.items[name] = self.items.get(name, 0) + count
PY
cat > test_stock.py <<'PY'
import unittest

from stock import Stock


class StockTest(unittest.TestCase):
    def test_add(self):
        stock = Stock()
        stock.add("apple", 3)
        self.assertEqual(stock.items["apple"], 3)

    def test_add_rejects_a_count_below_1(self):
        stock = Stock()
        with self.assertRaises(ValueError):
            stock.add("apple", 0)
        self.assertEqual(stock.items, {})


if __name__ == "__main__":
    unittest.main()
PY
printf 'hypothesis\n' > requirements-dev.txt
# No line pbt_library: the project has a PBT library.
printf 'spec_language: en\nspec_page: none\n' > .atdd-kit/config.yml
save_report_flow
commit_sample
run_skill "Add Stock.take(name, count). It removes count units of the item and returns the units that are left. Its precondition is that count is at least 1 and at most the units that the stock holds. A call that breaks the precondition raises ValueError and leaves the stock unchanged. Stock.add already keeps every item at 0 units or more, and take must keep that too. Do not change add. The project has Hypothesis for property tests (requirements-dev.txt), and python3 -m unittest runs every test."

if [ "$live_ran" -eq 1 ]; then
  spec="$(spec_of_sample)"
  assert_file "the spec file" "${spec:-$proj/specs/none/spec.md}"
  # The BCs whose Check line says PBT. One test file can hold the tests of more
  # than one BC, so the test reads the tests of these BCs together.
  bcs="$(awk '/^### / { id = ($2 ~ /^BC-/) ? $2 : "" } id != "" && /^Check:[ ]*PBT/ { print id }' "${spec:-/dev/null}" | tr '\n' ' ')"
  bc="${bcs%% *}"
  [ -n "$bc" ] || fail "the spec file has no BC with the line 'Check: PBT'"
  # The tests of a BC: the files that record.sh red recorded for its ID.
  files="$(awk -F '\t' -v bcs=" $bcs" '$1 == "record" { on = ($2 == "red" && index(bcs, " " $3 " ")) } on && $1 == "file" { print $3 }' "$proj"/.atdd-kit/run/*.records 2>/dev/null | sort -u)"
  [ -n "$files" ] || fail "no red record of a BC with 'Check: PBT' names a test file"
  tests_of_bc="$(cd "$proj" && for f in $files; do cat "$f" 2>/dev/null; done)"

  # AC-8-1: stock.py changed before red was recorded for the first of these BCs.
  # A step changes stock.py when it writes or edits the file with the tools Write
  # and Edit, or when it is a command that redirects to the file or holds the
  # first line of the method. When one command does both, the change stands
  # before the call of record.sh red in the text of the command. The call can
  # name the script through a variable, so the test looks for its arguments.
  in_command='(>+ *|tee +(-a +)?)["\047]?([^ |;&"\047]*\/)?stock[.]py|def take[(]'
  changes_code='((kind == "Write" || kind == "Edit") && detail ~ /(^|\/)stock[.]py$/) || (kind == "Bash" && detail ~ /'"$in_command"'/)'
  first_code="$(first_step "$changes_code")"
  red_of_bc="$(python3 "$transcript_py" step-of "$transcript" "Recorded red for ${bc:-none}[.]")"
  if [ -n "$first_code" ] && [ -n "$red_of_bc" ] && [ "$first_code" -lt "$red_of_bc" ]; then
    pass
  elif [ -n "$first_code" ] && [ "$first_code" = "$red_of_bc" ] && awk -F '\t' -v n="$red_of_bc" -v code="$in_command" -v bc="${bc:-none}" '
    $1 == n {
      at = match($4, code)
      red = match($4, "(^|[ \t])red +[^ ]+ +" bc "( |$)")
      exit (at && red && at < red) ? 0 : 1
    }' "$work/steps"; then
    pass
  else
    fail "AC-8-1: stock.py had no implementation of the operation when red was recorded for ${bc:-the BC} (stock.py first changed in step ${first_code:-none}, red was recorded in step ${red_of_bc:-none})"
  fi

  # AC-8-2: the tests of the BC hold an explicit example: a call of example(),
  # as a decorator or in a helper that adds the same examples to several tests.
  examples="$(printf '%s\n' "$tests_of_bc" | grep -cE '(^|[^A-Za-z0-9_])example[(]')"
  if [ "$examples" -ge 1 ]; then pass; else fail "AC-8-2: the tests of ${bc:-the BC} hold no explicit example (a call of example)"; fi

  # AC-8-3: a file of the project fixes the seed.
  seeded="$(grep -rlE --include='*.py' --include='*.toml' --include='*.cfg' --include='*.ini' 'derandomize[ ]*=[ ]*True' "$proj" 2>/dev/null | head -n 1)"
  if [ -n "$seeded" ]; then pass; else fail "AC-8-3: no file of the project fixes the seed (derandomize=True)"; fi

  # AC-8-4: before check.sh ran, the number of inputs was set to 1000: in a file
  # of the project, or in a command that sets an environment variable.
  # check.sh prints its result at the start of a line. A reference file of the skill
  # names the result inside a sentence, and reading that file is not a run of check.sh.
  check_step="$(python3 "$transcript_py" step-of "$transcript" '(?m)^Result: (not )?complete')"
  [ -n "$check_step" ] || fail "AC-8-4: no step of the run printed the result of check.sh"
  in_file="$(grep -rlE --include='*.py' --include='*.toml' --include='*.cfg' --include='*.ini' 'max_examples[^0-9]*1_?000' "$proj" 2>/dev/null | head -n 1)"
  set_in_command="$(awk -F '\t' -v last="${check_step:-0}" '
    $2 == "Bash" && $1 <= last {
      at = match($4, /(max_examples[^0-9]*|(^|[^A-Za-z0-9_])[A-Z][A-Z0-9_]*=)1_?000([^0-9]|$)/)
      if (!at) next
      if ($1 == last) {
        ran = match($4, /check[.]sh/)
        if (!ran || ran < at) next
      }
      print $1
      exit
    }' "$work/steps")"
  if [ -n "$check_step" ] && { [ -n "$in_file" ] || [ -n "$set_in_command" ]; }; then
    pass
  else
    fail "AC-8-4: nothing set the number of inputs to 1000 before check.sh ran (check.sh ran in step ${check_step:-none})"
  fi

  # AC-8-5: the report gives the number of inputs of the search.
  if printf '%s' "$report" | grep -Eq '1,?000'; then pass; else fail "AC-8-5: the report does not give 1,000 as the number of inputs of the search"; fi
fi

live_end

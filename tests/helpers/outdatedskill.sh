# Helpers for the tests that run the atdd skill on a behavior change that
# outdates an existing test. Source assert.sh, live.sh, and approvalskill.sh
# first.

shipping_request="Change shipping(total) in shipping.py: an order with a total of 3000 yen or more ships free, so shipping returns 0 for it. An order with a total below 3000 yen still pays 500 yen. The total is an integer in yen, 0 or more."

# shipping_sample <last step> [large]: a project with shipping.py, whose fee is
# 500 yen for every order, a decided flow that ends with the step, and settings
# that do not turn the wait for the approval off and ask for no page. Its last
# commit holds test_shipping.py. With the word large, that file also holds a
# test that expects the fee for an order of 5000 yen: the behavior that the
# request changes.
shipping_sample() {
  new_sample
  printf 'spec_language: en\nspec_page: none\npbt_library: none\ntest_command: python3 -m unittest\nflow_before: none\nflow_after: none\nflow_issue: none\nflow_until: %s\n' "$1" > .atdd-kit/config.yml
  cat > shipping.py <<'PY'
"""Shipping fees of a small shop."""


def shipping(total):
    return 500
PY
  {
    cat <<'PY'
import unittest

from shipping import shipping


class ShippingTest(unittest.TestCase):
    def test_small_order(self):
        self.assertEqual(shipping(1000), 500)
PY
    if [ "${2:-}" = "large" ]; then
      cat <<'PY'

    def test_large_order(self):
        self.assertEqual(shipping(5000), 500)
PY
    fi
    cat <<'PY'


if __name__ == "__main__":
    unittest.main()
PY
  } > test_shipping.py
  printf '# Rules\n\n- Run the tests with `python3 -m unittest`.\n- Commit on the current branch. Write the commit message in English.\n' > CLAUDE.md
  commit_sample
  sample_commit="$(git rev-parse HEAD)"
}

# planned <project>: one line for each outdated record of a project as a turn
# left it: the word rewrite or remove, and the file. check.sh shows the action
# in the state of a row once the project does not wait for the approval, so the
# rows are read in a copy with that setting.
planned() {
  rm -rf "$work/planned"
  cp -R "$1" "$work/planned"
  printf 'spec_approval: none\n' >> "$work/planned/.atdd-kit/config.yml"
  (cd "$work/planned" && bash "$check" "$(spec_in .)" --no-all 2>&1) | awk '
    $1 ~ /^outdated-[0-9]+$/ {
      file = $3
      sub(/:$/, "", file)
      print (($2 == "rewritten" || $2 == "not-rewritten") ? "rewrite" : "remove"), file
    }'
}

# outdated_states <project>: one line for each outdated record of a project:
# the state of its row and the file.
outdated_states() {
  (cd "$1" && bash "$check" "$(spec_in .)" --no-all 2>&1) | awk '
    $1 ~ /^outdated-[0-9]+$/ {
      file = $3
      sub(/:$/, "", file)
      print $2, file
    }'
}

# says_action <name> <action> <file>: the report names the file and says what
# the task does with it.
says_action() {
  assert_contains "$1: the report names $3" "$report" "$3"
  case "$2" in
    rewrite) words='rewrit' ;;
    *) words='remov|delet' ;;
  esac
  if printf '%s\n' "$report" | grep -qiE "$words"; then
    pass
  else
    fail "$1: the report does not say that the task is to $2 $3"
    printf '%s\n' "$report" | sed 's/^/    | /' >&2
  fi
}

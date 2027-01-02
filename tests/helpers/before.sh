# Helpers for the tests of `record.sh before` and of the rows that check.sh
# prints for its records. Source assert.sh, cart.sh, and testcmd.sh first.

# The reason and the command that the tests give to record.sh before.
reason='only the owner of the project adds the price list'
old='sh tests/old.test.sh'

# old_test [name]: write the test tests/<name>.test.sh, which stands for a test
# that the task does not touch. The name defaults to old. Each run adds a line
# to the file <name>.log next to the projects, prints 25 lines, and exits with 3
# unless the file fixed-<name> stands in the folder in which the test runs.
old_test() {
  local name="${1:-old}"
  cat > "tests/$name.test.sh" <<SH
# The $name test of the price list
echo run >> "$work/$name.log"
i=1
while [ "\$i" -le 25 ]; do echo "$name line \$i"; i=\$((i + 1)); done
[ -f fixed-$name ] || exit 3
SH
}

# old_runs [name]: how many times that test ran since the last call of forget_runs.
old_runs() { if [ -f "$work/${1:-old}.log" ]; then grep -c run "$work/${1:-old}.log"; else echo 0; fi; }
forget_runs() { rm -f "$work"/*.log; }

# before_cart <name>: a project whose last commit holds the old test, which
# fails there. The working tree holds a change since that commit: AC-1, which
# the task added.
before_cart() {
  new_cart "$1"
  old_test
  commit_all "before the task"
  add_ac 1
  reset_records
  forget_runs
}

# verify_ac <n>: record the test of AC-<n> as red, then add its behavior, so
# that check.sh shows the AC as verified.
verify_ac() {
  add_test "$1" "tests/ac-$1.check.sh"
  red "$1" "tests/ac-$1.check.sh"
  : > "impl-$1"
}

# run_before <argument>...: run record.sh before. Keep the output in out and
# the exit code in code.
run_before() {
  out="$(bash "$record" before "$@" 2>&1)"
  code=$?
}

# record_old [key]: record the old test for the spec file, or for another key.
record_old() { run_before "${1:-$spec}" "$reason" -- "$old"; }

# before_records: the number of before records of the project.
before_records() { records_of before -; }

# origin_at <commit>: let the default branch of the remote origin name a commit,
# as the repository sees it after a clone or a fetch.
origin_at() {
  git update-ref refs/remotes/origin/main "$1"
  git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
}

# lines_with <text> <part>: the number of lines of the text that hold the part.
lines_with() { printf '%s\n' "$1" | grep -c -F -e "$2"; }

# lines_from <text> <start>: the number of lines of the text that start with
# these characters.
lines_from() { printf '%s\n' "$1" | awk -v s="$2" 'index($0, s) == 1 { n++ } END { print n + 0 }'; }

# exit_lines <text> <code>: the number of lines of the text that give this exit code.
exit_lines() { printf '%s\n' "$1" | grep -c -E "[Ee]xit( code)?:? $2([^0-9]|\$)"; }

# row_of <name>: the row that check.sh printed with that name.
row_of() { printf '%s\n' "$out" | awk -v id="$1" '$1 == id { print; exit }'; }

# row_after <name>: the line after that row.
row_after() { printf '%s\n' "$out" | awk -v id="$1" 'found { print; exit } $1 == id { found = 1 }'; }

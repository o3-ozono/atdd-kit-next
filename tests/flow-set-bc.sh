#!/usr/bin/env bash
# BC-79-1 of specs/flow/spec.md: after `flow.sh set` wrote a key, the settings
# file holds exactly one line of the key, in the saved form, and its other lines
# are as before. When set has written each of the four keys, the flow is decided.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"

# other_lines <key>: the lines of the settings file that are no lines of the key.
other_lines() { [ -f "$settings_file" ] && grep -v "^$1:" "$settings_file"; }

# start <n>: write the settings file of the example n. The example 0 has none.
start() {
  case "$1" in
    0) ;;
    1) settings 'spec_language: en' 'spec_page: none' ;;
    2) settings '# flow' 'flow_before: prd' 'spec_language: ja' 'flow_after: none' 'flow_issue: create' 'flow_until: pr' ;;
    3) settings 'flow_until: commit' 'flow_until: deploy' '' 'flow_before: a b' 'flow_before: none' 'pbt_library: none' 'flow_issue: maybe' 'flow_after:' ;;
    4) mkdir -p .atdd-kit; printf 'spec_page: local\nflow_until: release' > "$settings_file" ;;
  esac
}

n=0
while [ "$n" -le 4 ]; do
  # <key>|<value>|<saved form>
  while IFS='|' read -r key value form; do
    new_project "set-$n-$key-$checks"
    start "$n"
    before="$(other_lines "$key")"
    run_flow set "$key" "$value"
    label="BC-79-1: example $n, $key '$value'"
    assert_eq "$label: exit code" 0 "$code"
    assert_eq "$label: the lines of the key" "$key: $form" "$(grep "^$key:" "$settings_file")"
    assert_eq "$label: the other lines" "$before" "$(other_lines "$key")"
  done <<'VALUES'
flow_before|none|none
flow_before|atdd-kit-upstream:prd|atdd-kit-upstream:prd
flow_before| prd,mock ,design|prd, mock, design
flow_after|none|none
flow_after|review|review
flow_after|review , audit|review, audit
flow_issue|create|create
flow_issue|none|none
flow_until|commit|commit
flow_until|pr|pr
flow_until|merge|merge
flow_until|release|release
VALUES
  n=$((n + 1))
done

# Invariant: once set has written each of the four keys, the flow is decided,
# from every example and in every order of the keys.
n=0
while [ "$n" -le 4 ]; do
  for order in 'flow_before flow_after flow_issue flow_until' 'flow_until flow_issue flow_after flow_before' 'flow_issue flow_before flow_until flow_after'; do
    new_project "all-$n-$checks"
    start "$n"
    for key in $order; do
      case "$key" in
        flow_before) run_flow set flow_before 'prd, design' ;;
        flow_after) run_flow set flow_after none ;;
        flow_issue) run_flow set flow_issue create ;;
        flow_until) run_flow set flow_until merge ;;
      esac
    done
    run_flow show
    assert_eq "BC-79-1: example $n, order '$order': exit code of show after the four keys" 0 "$code"
    assert_eq "BC-79-1: example $n, order '$order': the steps after the four keys" "1. interview
2. issue
3. skill prd
4. skill design
5. atdd
6. commit
7. pr
8. merge" "$out"
  done
  n=$((n + 1))
done

finish

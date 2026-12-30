#!/usr/bin/env bash
# AC-99-3 of specs/flow/spec.md: with the value `report` for flow_until,
# `flow.sh steps` prints steps that end with the last skill of flow_after, or
# with `atdd` when there is none. No step commits, opens a pull request, merges,
# or releases.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"

new_project report
run_flow steps none none none report
assert_eq "AC-99-3: no other skill: exit code" 0 "$code"
assert_eq "AC-99-3: no other skill: standard output" "1. interview
2. atdd" "$out"
run_flow steps 'prd, design' 'review, audit' create report
assert_eq "AC-99-3: skills before and after: exit code" 0 "$code"
assert_eq "AC-99-3: skills before and after: standard output" "1. interview
2. issue
3. skill prd
4. skill design
5. atdd
6. skill review
7. skill audit" "$out"

# The value is valid in the settings file too.
run_flow set flow_until report
assert_eq "AC-99-3: flow.sh set: exit code" 0 "$code"
settings 'flow_before: none' 'flow_after: review' 'flow_issue: none' 'flow_until: report'
run_flow show
assert_eq "AC-99-3: flow.sh show: exit code" 0 "$code"
assert_eq "AC-99-3: flow.sh show: standard output" "1. interview
2. atdd
3. skill review" "$out"

finish

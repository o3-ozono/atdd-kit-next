#!/usr/bin/env bash
# AC-79-13 of specs/flow/spec.md: when the rules of the project say that a
# person merges the pull requests, the setup skill proposes commit or pr as the
# last step, also when the rules describe how to merge and how to release.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/setup.sh"
live_begin

setup_sample
cat > CLAUDE.md <<'MD'
# Rules of the project

- Open a pull request for each change.
- A maintainer reads each pull request and merges it by hand with a squash merge. Agents do not merge.
- After a merge, release with `scripts/release.sh <version>`.
MD
commit_sample
offer_question_tool "Yes, start with it."
run_setup ""

if [ "$live_ran" -eq 1 ]; then
  show_flow
  assert_eq "AC-79-13: the exit code of flow.sh show after the user accepted the proposal" "0" "$shown_code"
  case "$(setting flow_until)" in
    commit | pr) pass ;;
    *) fail "AC-79-13: the proposal has flow_until '$(setting flow_until)' in a project where a person merges" ;;
  esac
  printf '%s\n' "$shown" | grep -Eq '^[0-9]+\. (merge|release)$' \
    && fail "AC-79-13: the saved flow has a step merge or release in a project where a person merges" || pass
fi

live_end

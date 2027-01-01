#!/usr/bin/env bash
# Add to .atdd-kit/config.yml a comment for each key of the settings: what the
# key means, its values, and an example. A comment stands directly above the
# line of its key, or at the end of the file when the file holds no such line.
# A key whose comment stands in the file already gets no second one. No other
# line changes. Create the file when it does not exist.
#
# usage: examples.sh
# Run it from the root folder of the project.
set -u
script="examples.sh"
. "$(dirname "$0")/settings.sh"

[ "$#" -eq 0 ] || die "usage: examples.sh"

# The comments. The first line of each starts with "# <key>: ", and the last one
# holds the example. agents.sh looks for the line with the example.
comments() {
  cat <<'COMMENTS'
# agent_research: who reads the project before the acceptance criteria are written.
#   Values: none (the main conversation does it), or the model of a subagent that does it: session (the model of the session), haiku, sonnet, opus, or fable
#   Default: none
#   Example: agent_research: haiku

# agent_ac_reading: who reads the acceptance criteria once without the conversation, to find sentences with two meanings.
#   Values: none (nobody does it), or the model of a subagent that does it: session (the model of the session), haiku, sonnet, opus, or fable
#   Default: haiku
#   Example: agent_ac_reading: haiku

# agent_implementation: who writes the code after the tests of the acceptance criteria have failed.
#   Values: none (the main conversation does it), or the model of a subagent that does it: session (the model of the session), haiku, sonnet, opus, or fable
#   Default: none
#   Example: agent_implementation: sonnet

# agent_skills: who runs the skills of flow_before and flow_after.
#   Values: none (the main conversation runs each skill), or entries <skill> <model value> with commas between them
#   A model value is session (the model of the session), haiku, sonnet, opus, or fable. The main conversation runs a skill without an entry.
#   Default: none
#   Example: agent_skills: atdd-kit-upstream:prd opus, atdd-kit-upstream:design-doc session

# flow_before: the skills to call before the acceptance criteria are written, in this order.
#   Values: none, or names of skills with commas between them
#   Default: no default, because the user decides the flow
#   Example: flow_before: atdd-kit-upstream:prd, atdd-kit-upstream:design-doc

# flow_after: the skills to call after the implementation, in this order.
#   Values: none, or names of skills with commas between them
#   Default: no default, because the user decides the flow
#   Example: flow_after: none

# flow_issue: whether to create an issue for a request that names none.
#   Values: create or none
#   Default: no default, because the user decides the flow
#   Example: flow_issue: create

# flow_until: the last step that the agent takes without the user.
#   Values: report, commit, pr, merge, or release
#   Default: no default, because the user decides the flow
#   Example: flow_until: pr

# spec_language: the language of the sentences in the spec files.
#   Values: a language code, such as en or ja
#   Default: the language of the spec files that exist. Without one, the skill asks once.
#   Example: spec_language: en

# spec_dir: the folder of the spec files.
#   Values: a path from the root folder of the project
#   Default: specs
#   Example: spec_dir: specs

# e2e_skill: the skill that writes the end-to-end tests through the screens.
#   Values: the name of a skill
#   Default: no skill
#   Example: e2e_skill: e2e

# gui_test: whether the skill asks to set up a way to test through the screens.
#   Values: none, when the project declined
#   Default: the skill asks once, when a test needs it
#   Example: gui_test: none

# test_runner: whether the skill asks to add a test runner.
#   Values: none, when the project declined
#   Default: the skill asks once, when the project has no test runner
#   Example: test_runner: none

# test_command: the command that runs every test of the project. The completion check runs it.
#   Values: a command of one line, as the project runs it. Save it with tests.sh all.
#   Default: no default. The skill reads the command from the project and saves it before the first completion check.
#   Example: test_command: sh ci/test.sh

# test_select_command: the command that runs the tests that the project selects for a change. The completion check runs it in place of test_command.
#   Values: a command of one line, or none (the completion check runs every test). Save it with tests.sh select.
#   Default: no line. The completion check runs every test, and says so when that run takes more than 3 minutes.
#   Example: test_select_command: sh ci/changed-tests.sh

# pbt_library: whether the skill asks to add a library for property-based testing.
#   Values: none, when the project declined
#   Default: the skill asks once, when the project has no such library
#   Example: pbt_library: none

# spec_page: where the page of the acceptance criteria goes.
#   Values: artifact (a private web page), local (a file only), or none (no page)
#   Default: the skill asks once
#   Example: spec_page: local

# spec_approval: whether the skill waits until the user has approved the acceptance criteria, before it writes a test.
#   Values: none, when the project does not wait
#   Default: the skill waits for the approval of each request that changes the behavior of code
#   Example: spec_approval: none

# writing_check: the check for the text of the page of the acceptance criteria.
#   Values: the name of a skill or a command
#   Default: no check
#   Example: writing_check: write-well
COMMENTS
}

tmp="$(mktemp)" || die "cannot create a temporary file"
old="$settings"
[ -f "$old" ] || old=/dev/null
# The first file is the list of the comments, and the settings file follows two
# times: once to see what it holds, and once to print it.
if ! comments | awk '
  function add(key) {
    if (last != "") print ""
    printf "%s", comment[key]
    last = "#"
  }
  FNR == 1 { part++ }
  part == 1 {
    if ($0 == "") { key = ""; next }
    if (key == "") {
      key = $2
      sub(/:$/, "", key)
      order[++n] = key
    }
    comment[key] = comment[key] $0 "\n"
    next
  }
  part == 2 {
    for (i = 1; i <= n; i++) if (index($0, "# " order[i] ": ") == 1) has[order[i]] = 1
    next
  }
  {
    for (i = 1; i <= n; i++) {
      if (index($0, order[i] ":") == 1 && !has[order[i]]) {
        add(order[i])
        has[order[i]] = 1
      }
    }
    print
    last = $0
  }
  END { for (i = 1; i <= n; i++) if (!has[order[i]]) add(order[i]) }
' - "$old" "$old" > "$tmp"; then
  rm -f "$tmp"
  die "cannot read $settings"
fi
replace_settings "$tmp"

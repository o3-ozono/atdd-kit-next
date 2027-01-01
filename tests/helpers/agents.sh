# Helpers for the tests of agents.sh and examples.sh. Source assert.sh and
# helpers/flow.sh first: they give new_project, settings, state, and err_start.
agents="$root/plugins/atdd-kit/skills/atdd/scripts/agents.sh"
examples="$root/plugins/atdd-kit/skills/atdd/scripts/examples.sh"
agent_keys="agent_research agent_ac_reading agent_implementation agent_skills"
all_keys="$agent_keys flow_before flow_after flow_issue flow_until spec_language spec_dir e2e_skill gui_test test_runner test_command test_select_command pbt_library spec_page spec_approval writing_check"

# run_agents <argument>... / run_examples: run the script in the project. Keep
# the standard output in out, the standard error in err, and the exit code in code.
run_agents() { run_script "$agents" "$@"; }
run_examples() { run_script "$examples" "$@"; }
run_script() {
  bash "$@" > "$work/stdout" 2> "$work/stderr"
  code=$?
  out="$(cat "$work/stdout")"
  err="$(cat "$work/stderr")"
}

# comment_of <key>: the comment of a key in the settings file, from its line
# `# <key>: ` to its line with the example.
comment_of() {
  awk -v key="$1" '
    index($0, "# " key ": ") == 1 { on = 1 }
    on && index($0, "#") != 1 { exit }
    on { print }
    on && index($0, "#   Example: " key ": ") == 1 { exit }
  ' "$settings_file"
}

# example_of <key>: the value in the example of the comment of a key.
example_of() { comment_of "$1" | sed -n "s/^#   Example: $1: //p"; }

# comments_of <key>: the number of lines that start the comment of a key.
comments_of() { awk -v key="$1" 'index($0, "# " key ": ") == 1 { n++ } END { print n + 0 }' "$settings_file"; }

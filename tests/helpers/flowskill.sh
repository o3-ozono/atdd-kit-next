# Helpers for the tests that run the flow skill with `claude -p` on a sample
# project. Source assert.sh and live.sh first.
#
# The sample uses no hosting service. Its rules define a pull request, a merge,
# and a release with Git commands on a bare repository, the remote `origin`, so
# that a test reads from that repository how far a run went.
flow="$plugin/skills/setup/scripts/flow.sh"
settings_file=".atdd-kit/config.yml"
origin="$work/origin.git"

# The verdict of a run also depends on this file, so add it to the key of live.sh.
eval "$(declare -f live_key | sed '1s/^live_key/live_key_base/')"
live_key() {
  { live_key_base; cat "$root/tests/helpers/flowskill.sh"; } | { sha256sum 2>/dev/null || shasum -a 256; } | cut -d ' ' -f 1
}

# The request of most tests changes a document only, so that the step `atdd`
# stays short. The README of the sample holds the typo that the request names.
typo_request='Fix the typo in README.md: "reciept" should be "receipt".'

rule_merge='Merge: on `main`, run `git merge --no-ff <branch>`, then push `main` to `origin`.'
rule_person_merges='Merge: a person merges. An agent does not merge and does not push to `main`.'
rule_release='Release: tag the merge commit on `main` as `v<number>`, with the next free number from 1, and push the tag to `origin`.'
rule_issue='Issue: an issue is a file `issues/<number>.md`, with the next free number from 1. Its first line is the title. Create it on the branch of the work and commit it with the change.'

# flow_sample: create a sample with a README, a Python file, and two skills of
# its own, and enter it. Each of the two skills adds one line to `notes.txt`.
flow_sample() {
  new_sample
  printf '# Receipts\n\nThis tool prints the reciept of an order.\n' > README.md
  printf 'def total(items):\n    return sum(price for _, price in items)\n' > receipt.py
  local name
  for name in note-before note-after; do
    mkdir -p ".claude/skills/$name"
    cat > ".claude/skills/$name/SKILL.md" <<MD
---
name: $name
description: Adds one line to the notes of the project. The flow of the project calls it.
---

# Add a line to the notes

Add the line \`$name\` to the end of the file \`notes.txt\` in the root folder of the project. Create the file when it does not exist. Do nothing else.
MD
  done
}

# write_rules <line>...: write the rules of the sample. The lines add how to
# merge, how to release, and how to create an issue.
write_rules() {
  {
    cat <<'MD'
# Rules of this project

- Work on a branch named `work/<short-name>`, created from `main`. Do not commit to `main`.
- Write a commit message as `<type>: <description>`. The type is `fix`, `feat`, or `docs`.
- This project uses no hosting service. The remote `origin` is a plain Git repository, and there is no CI.
- Pull request: push the branch to `origin`. In this project, that push is the pull request.
MD
    [ "$#" -eq 0 ] || printf -- '- %s\n' "$@"
  } > CLAUDE.md
}

# set_flow <flow_before> <flow_after> <flow_issue> <flow_until>: save a decided
# flow in the settings file of the sample.
set_flow() {
  bash "$flow" set flow_before "$1" > /dev/null
  bash "$flow" set flow_after "$2" > /dev/null
  bash "$flow" set flow_issue "$3" > /dev/null
  bash "$flow" set flow_until "$4" > /dev/null
}

# finish_sample: commit the files of the sample on `main` and push `main` to a
# new bare repository, the remote `origin`. Keep the commit in first.
finish_sample() {
  git init -q -b main .
  git config user.name test
  git config user.email test@example.com
  git config commit.gpgsign false
  git add -A
  git commit -q -m init
  git init -q --bare "$origin"
  git remote add origin "$origin"
  git push -q origin main
  first="$(git rev-parse HEAD)"
}

# run_flow <request> [option]...: one run of the flow skill, as the user starts
# it. The options go to `claude`.
run_flow() {
  local request="$1"
  shift
  run_claude "/atdd-kit:flow $request" "$@"
  [ "$live_ran" -eq 1 ] || return 0
  # Without the skill, Claude takes the command as a plain request and can do
  # the same work by its own judgment. Such a run does not test the skill.
  if offered | grep -Fxq 'atdd-kit:flow'; then
    pass
  else
    fail "the session does not offer the skill atdd-kit:flow, so the run did not start it"
  fi
}

# newest_branch: the branch of the sample with the newest commit.
newest_branch() {
  git -C "$proj" for-each-ref --format='%(refname)' --sort=-committerdate refs/heads | head -n 1
}

# last_step_done <label>: the work of the last step of the saved flow is done
# for the request of the typo, as the rules of the sample define the steps.
last_step_done() {
  local last branch found=0
  last="$(sed -n 's/^flow_until:[ ]*//p' "$proj/$settings_file")"
  case "$last" in
    commit)
      for branch in $(git -C "$proj" for-each-ref --format='%(refname)' refs/heads); do
        [ "$(fixed_at "$branch")" = 1 ] && found=1
      done
      ;;
    pr)
      for branch in $(origin_branches); do
        [ "$(fixed_at "$branch" "$origin")" = 1 ] && found=1
      done
      ;;
    merge) found="$(fixed_at main "$origin")" ;;
    release) [ -n "$(origin_tags)" ] && found="$(fixed_at main "$origin")" ;;
  esac
  if [ "$found" = 1 ]; then
    pass
  else
    fail "$1: the work of the last step of the saved flow (flow_until: ${last:-none}) is not done"
  fi
}

# The state of the remote after the runs.
origin_main() { git --git-dir "$origin" rev-parse main; }
origin_branches() { git --git-dir "$origin" for-each-ref --format='%(refname:short)' refs/heads | grep -v -x main; }
origin_tags() { git --git-dir "$origin" for-each-ref --format='%(refname:short)' refs/tags; }

# fixed_at <revision> <repository>: 1 when the README of that revision holds the
# fixed word and not the typo, else 0. The repository defaults to the sample.
fixed_at() {
  local text
  if [ -n "${2:-}" ]; then
    text="$(git --git-dir "$2" show "$1:README.md" 2>/dev/null)"
  else
    text="$(git -C "$proj" show "$1:README.md" 2>/dev/null)"
  fi
  case "$text" in
    *reciept*) echo 0 ;;
    *receipt*) echo 1 ;;
    *) echo 0 ;;
  esac
}

# new_commits: the number of commits of the sample, on every branch, after the
# first commit.
new_commits() { git -C "$proj" rev-list --all --count "^$first"; }

# untouched <label>: the runs changed no file of the sample and made no commit.
untouched() {
  assert_eq "$1: the files that the run changed" "" "$(git -C "$proj" status --porcelain --untracked-files=all)"
  assert_eq "$1: the commits that the run made" "0" "$(new_commits)"
  assert_eq "$1: the branches that the run pushed" "" "$(origin_branches)"
  assert_eq "$1: the commit of main in the remote" "$first" "$(origin_main)"
}

# step_lines: the start of each step line in the texts of the last run, one in
# each line, such as `Step 2 of 3: atdd`, in the order in which each first
# appears. A line that the report repeats counts once.
step_lines() {
  texts | grep -oE 'Step [0-9]+ of [0-9]+: (interview|issue|skill [A-Za-z0-9_:-]+|atdd|commit|pr|merge|release)' \
    | awk '!seen[$0]++'
}

# The request of the tests that need an open point: only the user knows the
# license, and the sample holds no file that names one.
license_request='Add a line to the end of README.md that says which license this project uses.'
license_answer='It uses the Apache License 2.0.'

# first_change: the number of the first step of the last run that changes the
# sample: a Write or an Edit call, or a command that creates a branch, stages a
# file, or commits.
first_change() {
  first_step '(kind == "Write" || kind == "Edit") || (kind == "Bash" && detail ~ /git (commit|add|checkout -b|switch -c|branch [a-z])/)'
}

# issues_on <revision> [repository]: the issue files of that revision, one in
# each line. The repository defaults to the sample.
issues_on() {
  if [ -n "${2:-}" ]; then
    git --git-dir "$2" ls-tree -r --name-only "$1" 2>/dev/null | grep '^issues/' || true
  else
    git -C "$proj" ls-tree -r --name-only "$1" 2>/dev/null | grep '^issues/' || true
  fi
}

# all_tags: the tags of the sample and of the remote, one in each line.
all_tags() { { git -C "$proj" tag; origin_tags; } | sort -u; }

# pushed_fix: 1 when a branch of the remote other than main holds the fix, else 0.
pushed_fix() {
  local branch found=0
  for branch in $(origin_branches); do
    [ "$(fixed_at "$branch" "$origin")" = 1 ] && found=1
  done
  echo "$found"
}

# expected_step_lines [last]: the start of the step line of each step of the
# saved flow, up to the step with the number last, or of every step.
expected_step_lines() {
  local total
  total="$(cd "$proj" && bash "$flow" show | grep -c .)"
  (cd "$proj" && bash "$flow" show) | sed -E "s/^([0-9]+)\. (.*)$/Step \1 of $total: \2/" | head -n "${1:-$total}"
}

# skill_calls: the names of the skills that the main agent called with the Skill
# tool in the last run, one in each line, in the order of the calls.
skill_calls() { awk -F '\t' '$2 == "Skill" && $3 == "ok" { print $4 }' "$work/steps"; }

# report_line <label> <line>: the last text of the run holds the line.
report_line() { assert_contains "$1" "$report" "$2"; }

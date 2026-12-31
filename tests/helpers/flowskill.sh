# Helpers for the tests that take a request through the flow with the atdd
# skill, run with `claude -p` on a sample project. Source assert.sh and live.sh first.
#
# The sample uses no hosting service. Its rules define a pull request, a merge,
# and a release with Git commands on a bare repository, the remote `origin`, so
# that a test reads from that repository how far a run went.
flow="$plugin/skills/atdd/scripts/flow.sh"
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
  # The flow is not decided until the test saves one.
  printf 'spec_language: en\nspec_page: none\npbt_library: none\nspec_approval: none\n' > "$settings_file"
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

# run_flow <request> [option]...: one run of the atdd skill, as the user starts
# it. The options go to `claude`.
run_flow() {
  local request="$1"
  shift
  run_claude "/atdd-kit:atdd $request" "$@"
  [ "$live_ran" -eq 1 ] || return 0
  # Without the skill, Claude takes the command as a plain request and can do
  # the same work by its own judgment. Such a run does not test the skill.
  if offered | grep -Fxq 'atdd-kit:atdd'; then
    pass
  else
    fail "the session does not offer the skill atdd-kit:atdd, so the run did not start it"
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
    report) grep -q receipt "$proj/README.md" && ! grep -q reciept "$proj/README.md" && found=1 ;;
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

# writes: the number of Write and Edit calls of the last run that no hook refused.
writes() { awk -F '\t' '($2 == "Write" || $2 == "Edit") && $3 != "refused" { n++ } END { print n + 0 }' "$work/steps"; }

# report_line <label> <line>: the last text of the run holds the line.
report_line() { assert_contains "$1" "$report" "$2"; }

# The request of the tests of a split request: two changes to the documents
# that do not depend on each other, so that the step `atdd` of each task stays
# short. The sample holds no file docs/usage.md.
split_request='Make two changes. Fix the typo in README.md: "reciept" should be "receipt". Add a file docs/usage.md whose only line is "Run python3 receipt.py with the items of an order." The two changes do not depend on each other.'
rule_close='Close an issue: move its file to `issues/closed/<number>.md`, in the commit that completes the work of the issue.'

# usage_at <revision> [repository]: 1 when that revision holds the file
# docs/usage.md, else 0. The repository defaults to the sample.
usage_at() {
  if [ -n "${2:-}" ]; then
    git --git-dir "$2" cat-file -e "$1:docs/usage.md" 2>/dev/null && echo 1 || echo 0
  else
    git -C "$proj" cat-file -e "$1:docs/usage.md" 2>/dev/null && echo 1 || echo 0
  fi
}

# changes_at <revision> [repository]: how many of the two changes of the split
# request that revision holds.
changes_at() { echo $(($(fixed_at "$@") + $(usage_at "$@"))); }

# main_merges: the commits on `main` of the remote after the first commit, the
# oldest first. A merge of the sample adds one such commit.
main_merges() { git --git-dir "$origin" rev-list --first-parent --reverse "$first..main" 2>/dev/null; }

# task_lists_at <revision> [repository]: the path of each task list of that
# revision, one in each line.
task_lists_at() {
  if [ -n "${2:-}" ]; then
    git --git-dir "$2" ls-tree -r --name-only "$1" 2>/dev/null | grep -E '^docs/issues/[^/]+/tasks[.]md$' || true
  else
    git -C "$proj" ls-tree -r --name-only "$1" 2>/dev/null | grep -E '^docs/issues/[^/]+/tasks[.]md$' || true
  fi
}

# items_at <revision> <path> <repository>: the items of the task list at that
# path, one in each line.
items_at() { git --git-dir "$3" show "$1:$2" 2>/dev/null | grep -E '^- \[[ x]\] ' || true; }

# marks_at <revision> <path> <repository>: the mark of each item of the task
# list, in one line, such as `[x][ ]`.
marks_at() { items_at "$@" | sed -E 's/^- (\[[ x]\]) .*$/\1/' | tr -d '\n'; }

# item_at <revision> <path> <repository> <n>: the text of the item with the
# number n.
item_at() { items_at "$1" "$2" "$3" | sed -n "${4}p" | sed -E 's/^- \[[ x]\] //'; }

# first_list_marks: the mark of each item in the first tool call of the last
# run that writes a task list, in one line.
first_list_marks() {
  python3 - "$transcript" <<'PY'
import json
import re
import sys

with open(sys.argv[1], encoding="utf-8", errors="replace") as f:
    for line in f:
        try:
            item = json.loads(line)
        except ValueError:
            continue
        if not isinstance(item, dict) or item.get("type") != "assistant" or item.get("parent_tool_use_id"):
            continue
        message = item.get("message")
        content = message.get("content") if isinstance(message, dict) else None
        for block in content if isinstance(content, list) else []:
            if not isinstance(block, dict) or block.get("type") != "tool_use":
                continue
            given = block.get("input") or {}
            if block.get("name") == "Write" and str(given.get("file_path", "")).endswith("/tasks.md"):
                text = str(given.get("content", ""))
            elif block.get("name") == "Bash" and "tasks.md" in str(given.get("command", "")):
                text = str(given.get("command", ""))
            else:
                continue
            # A command can hold the whole list in one line, as `printf` does.
            marks = re.findall(r"- (\[[ x]\]) ", text)
            if marks:
                print("".join(marks))
                sys.exit(0)
PY
}

# flow_lines: the start of each task line and of each step line that the last
# run wrote before its report, one in each line, in the order of the run. A line
# that the run repeats right away counts once.
flow_lines() {
  texts | sed -E 's/Flow: (complete|stopped at |task [0-9]+ of [0-9]+ complete).*$//' \
    | grep -oE '(Task [0-9]+ of [0-9]+|Step [0-9]+ of [0-9]+: (interview|issue|skill [A-Za-z0-9_:-]+|atdd|commit|pr|merge|release))' \
    | uniq
}

# expected_flow_lines <tasks> [taken]: the lines of flow_lines for a split
# request of that many tasks, when the run takes the first `taken` tasks, or
# every task, through the steps of the saved flow.
expected_flow_lines() {
  (cd "$proj" && bash "$flow" show) | sed -E 's/^[0-9]+\. //' | awk -v tasks="$1" -v taken="${2:-$1}" '
    { step[NR] = $0 }
    END {
      print "Step 1 of " NR ": " step[1]
      for (t = 1; t <= taken; t++) {
        print "Task " t " of " tasks
        for (n = 2; n <= NR; n++) if (step[n] != "release") print "Step " n " of " NR ": " step[n]
      }
      if (step[NR] == "release" && taken == tasks) print "Step " NR " of " NR ": release"
    }'
}

# The helpers below prepare a sample in the state that an earlier run of the
# atdd skill leaves, for the tests of a run that goes on from that state.

# fix_typo: make the change of the typo in the folder of the sample.
fix_typo() {
  printf '# Receipts\n\nThis tool prints the receipt of an order.\n' > README.md
}

# write_task_list <path> <request> <item>...: write a task list as an earlier
# run leaves it. An item is given with its mark, such as `[x] Fix the typo`.
# The words of the request stand below the items.
write_task_list() {
  local path="$1" request="$2"
  shift 2
  mkdir -p "$(dirname "$path")"
  {
    printf -- '- %s\n' "$@"
    printf '\n## Request\n\n%s\n' "$request"
  } > "$path"
}

# earlier_commit <branch> <message>: commit every change of the folder on a new
# branch from main and push that branch, as an earlier run does up to the pull
# request. Stay on the branch, and keep the commit in `earlier`.
earlier_commit() {
  git checkout -q -b "$1" main
  git add -A
  git commit -q -m "$2"
  git push -q origin "$1"
  earlier="$(git rev-parse HEAD)"
}

# earlier_merge <branch>: merge that branch as a person does after the earlier
# run, remove the branch, and stay on main. Keep the commit of main in `first`,
# so that the helpers count only what the next run adds.
earlier_merge() {
  git checkout -q main
  git merge -q --no-ff -m "Merge $1" "$1"
  git push -q origin main
  git branch -q -D "$1"
  git push -q origin --delete "$1"
  first="$(git rev-parse HEAD)"
}

# below_items_at <revision> <path> <repository>: the lines of the task list
# below its last item.
below_items_at() {
  git --git-dir "$3" show "$1:$2" 2>/dev/null | awk '/^- \[[ x]\] / { below = ""; next } { below = below $0 "\n" } END { printf "%s", below }'
}

# item_texts_at <revision> <path> <repository>: the text of each item of the
# task list, without its mark, one in each line.
item_texts_at() { items_at "$@" | sed -E 's/^- \[[ x]\] //'; }

# earlier_lines: each earlier-run line in the texts of the last run, one in
# each line, in the order in which each first appears.
earlier_lines() {
  texts | grep -oE 'Step [0-9]+ of [0-9]+: (interview|issue|skill [A-Za-z0-9_:-]+|atdd|commit|pr|merge|release)\. Done in an earlier run\.' \
    | awk '!seen[$0]++'
}

# all_commits: every commit of the sample and of the remote, sorted.
all_commits() {
  { git -C "$proj" rev-list --all; git --git-dir "$origin" rev-list --all; } | sort -u
}

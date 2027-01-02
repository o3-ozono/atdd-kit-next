#!/usr/bin/env bash
# Run a test command and record the result for the atdd skill.
# The result is recorded only when it is the expected one:
#   red     the command must fail, because the implementation does not exist yet
#   held    the command must pass before the implementation, for an AC or a BC
#           that stood before the task and whose text the task changed
#   broken  the command must fail against code that is broken on purpose, before
#           held records the same test, or before guard records a test that was
#           added in the task
#   guard   the command must pass, before a bug fix or a behavior-preserving
#           change. Before a bug fix, a test file that is new or changed since
#           the last commit also needs a run that broken recorded
#   change  any result, after the user approved a change to a recorded test
#   before  the command must fail in the working tree, in a copy of the last
#           commit, and in a copy of the default branch of origin when the
#           repository knows it: the test failed before the task, and no
#           commit that origin lacks brought the failure. It needs a reason
# One kind runs no command:
#   outdated  a test file of the last commit that expects a behavior that the
#             task changes, with what the task does with it, rewrite or remove,
#             and a note. The user approves these records with the ACs and the
#             BCs, so this kind records before the approval
# While the project waits for the approval of the ACs and the BCs, no test is
# recorded for a spec file before `record.sh approve` wrote down their text and
# its outdated records.
# check.sh reads the records. Run this script from the project root.
set -u

here="$(cd "$(dirname "$0")" && pwd)"
. "$here/lib.sh"

usage() {
  cat >&2 <<'USAGE'
Usage:
  record.sh approve <spec-file>
  record.sh outdated <spec-file> <rewrite|remove> <test-file> '<note>'
  record.sh red    <spec-file> <ID> <test-file>... -- '<command>'
  record.sh held   <spec-file> <ID> <test-file>... -- '<command>'
  record.sh broken <spec-file> <ID> <test-file>... -- '<command>'
  record.sh broken <spec-file> guard <test-file>... -- '<command>'
  record.sh change <spec-file> <ID> <test-file>... -- '<command>'
  record.sh change <spec-file> guard-<n> <test-file>... -- '<command>'
  record.sh guard  <spec-file> <test-file>... -- '<command>'
  record.sh guard  <name> <test-file>... -- '<command>'
  record.sh before <spec-file> '<reason>' -- '<command>'
  record.sh before <name> '<reason>' -- '<command>'
  record.sh reset  <spec-file>
  record.sh reset  --guard <name>

approve writes down the text of every AC and BC of the spec file, and its
outdated records, after the user has approved them. Unless the settings hold
spec_approval: none, the kinds that run a command record nothing for a spec file
with an AC, a BC, or an outdated record that is not approved.
outdated records an existing test that expects a behavior that the task changes.
<test-file> is a file of the last commit, and <note> says in one line what the
test expects and what becomes of it. The call runs nothing and changes no file of
the project. A second call for the same file takes the place of the first.
reset starts a new task: it removes the records of the earlier task, its
outdated records among them, and its approval. For a spec file it also writes
down which ACs stood before the task.

<ID> is an AC or BC of the spec file, such as AC-1, or AC-12-1 with the number
of an issue.
held records a test that passes before the implementation. It takes only an ID
that stood before the task with another text. A new AC or BC needs red.
broken records a run of a test that fails against code that you broke on purpose.
held records an ID only after such a run with the same test files and the same
command.
With the word guard in place of an ID, broken records the run for the guards of
the spec file: the guard that you record next has no number yet.
guard-<n> is a guard of the spec file, with the number that check.sh shows.
<test-file> is a file that holds the test. One of the files must name the AC or BC ID.
<command> runs the test. Give it as one quoted argument.
guard takes a spec file for a bug fix: record the tests of behavior that works now
and must still work after the fix. An argument that holds a slash is a spec file.
A test file that is new or changed since the last commit holds a test that was
added in the task. guard records it only after a run that broken recorded for
the guards with the same test files and the same command.
<name> is a short name for a behavior-preserving change: letters, digits, ., _ and -.
before records a test that fails before the task, and that the task cannot make
pass. <command> runs that test alone, and <reason> says in one line why the task
cannot make it pass. The command must fail in the working tree, in a copy of the
last commit, and, when the repository holds refs/remotes/origin/HEAD with another
commit, in a copy of that commit too. Such a record never makes a task complete.
USAGE
  exit 2
}

die() {
  echo "record.sh: $*" >&2
  exit 2
}

[ $# -ge 1 ] || usage
kind="$1"
shift

check_name() {
  case "$1" in
    "" | *[!A-Za-z0-9._-]*) die "bad name '$1'. Use letters, digits, ., _ and -." ;;
  esac
}

# one_line <text>: the text is one line and holds a character that is no space.
one_line() {
  case "$1" in
    *"
"*) return 1 ;;
  esac
  [ -n "${1//[[:space:]]/}" ]
}

if [ "$kind" = "reset" ]; then
  [ $# -ge 1 ] || usage
  if [ "$1" = "--guard" ]; then
    [ $# -eq 2 ] || usage
    check_name "$2"
    key="guard/$2"
  else
    [ $# -eq 1 ] || usage
    key="$1"
    write_base "$key" || die "cannot write to $RUN_DIR"
  fi
  rm -f "$(record_file_for "$key")" "$(approved_file_for "$key")" "$(outdated_file_for "$key")" "$(outdated_approved_file_for "$key")"
  echo "Removed the records of $(norm_path "$key")."
  exit 0
fi

# Succeed when the project builds a page, the spec file has a page, and the
# outdated records differ from the ones that page.py read for that page.
page_behind_outdated() {
  local python setting page
  python="${ATDD_KIT_PYTHON:-python3}"
  setting="$(page_setting)"
  [ "$setting" = "local" ] || [ "$setting" = "artifact" ] || return 1
  command -v "$python" >/dev/null 2>&1 || return 1
  page="$(page_file_for "$spec")"
  [ -f "$page" ] || return 1
  [ "$(page_outdated_hash "$page")" != "$(outdated_hash "$spec")" ]
}

# The page of the spec file lets the user compare the ACs with the request
# before the first test. While the settings ask for a page, stop when no page was
# built from the spec file and from its outdated records as they stand. $1 says
# what to do after the build, and $2 what did not happen. With the word records
# as $3, only the outdated records are compared: a guard needs no page, and an
# older list of the tests that change still misleads the user.
# Without Python 3 no page can be built, so go on.
need_page() {
  local python setting page problem=""
  python="${ATDD_KIT_PYTHON:-python3}"
  setting="$(page_setting)"
  [ "$setting" = "local" ] || [ "$setting" = "artifact" ] || return 0
  command -v "$python" >/dev/null 2>&1 || return 0
  page="$(page_file_for "$spec")"
  if [ "${3:-}" = "records" ]; then
    ! page_behind_outdated || problem="the page of $(norm_path "$spec") is older than the outdated records"
  elif [ ! -f "$page" ]; then
    problem="there is no page of $(norm_path "$spec")"
  elif [ "$(page_hash "$page")" != "$(hash_file "$spec")" ]; then
    problem="the page of $(norm_path "$spec") is older than the spec file"
  elif page_behind_outdated; then
    problem="the page of $(norm_path "$spec") is older than the outdated records"
  fi
  [ -n "$problem" ] || return 0
  {
    echo "record.sh: the settings ask for a page (spec_page: $setting), and $problem. Build the page with the command below, $1. $2"
    echo "  $python $(shell_quote "$here/page.py") $(shell_quote "$spec")"
    echo "Add --lang and the language of the conversation, such as --lang ja, when it differs from the language of the spec file."
  } >&2
  exit 1
}

if [ "$kind" = "approve" ]; then
  [ $# -eq 1 ] || usage
  spec="$1"
  [ -f "$spec" ] || die "no spec file at '$spec'"
  [ -n "$(spec_table "$spec")" ] || die "the spec file has no AC and no BC. There is nothing to approve."
  need_page "tell the user where it is, and ask for the approval again" "No approval was recorded."
  ids="$({ unapproved_ids "$spec"; unapproved_outdated "$spec" | sed 's/^/outdated-/'; } | paste -sd ' ' -)"
  write_approved "$spec" && write_outdated_approved "$spec" || die "cannot write to $RUN_DIR"
  if [ -n "$ids" ]; then
    echo "Recorded the approval of the user for: $ids"
  else
    echo "Recorded the approval of the user. Nothing had changed since the last one."
  fi
  exit 0
fi

# The user decides whether the ACs and the BCs match the request, and a wrong AC
# costs least before the first test exists. Stop while the spec file holds an AC
# or a BC that the user has not approved.
# The same holds for an outdated record: the user decides whether the task may
# rewrite or remove a test that stood before it.
stop_when_open() {
  local ids names
  [ -n "$spec" ] && project_waits || return 0
  ids="$(unapproved_ids "$spec" | paste -sd ' ' -)"
  names="$(unapproved_outdated "$spec" | sed 's/^/outdated-/' | paste -sd ' ' -)"
  [ -n "$ids$names" ] || return 0
  {
    if [ -n "$ids" ]; then
      echo "record.sh: the user has not approved these ACs and BCs of $(norm_path "$spec") as they stand: $ids. An AC or a BC that is not approved gets no test. Nothing was recorded."
    fi
    if [ -n "$names" ]; then
      echo "record.sh: the user has not approved these outdated records of $(norm_path "$spec"): $names. They are not approved, so their test files stay as in the last commit. Nothing was recorded."
      if page_behind_outdated; then
        echo "The page of $(norm_path "$spec") is older than the outdated records. Build it again before you ask: $(shell_quote "${ATDD_KIT_PYTHON:-python3}") $(shell_quote "$here/page.py") $(shell_quote "$spec")"
      fi
      echo "Name the file of each of those records in the question, and say whether the task rewrites or removes it."
    fi
    echo "End the turn with the place of the page, or with the path of the spec file, and with one question: whether the ACs and the BCs are right. After the user has said so, run this command and record again:"
    echo "  bash $(shell_quote "$here/record.sh") approve $(shell_quote "$spec")"
  } >&2
  exit 1
}

# An outdated test stood before the task and expects a behavior that the task
# changes. A test that is rewritten without notice can be fitted to the code, so
# the user sees each such file with the ACs, before the task changes it. The
# record runs nothing and changes no file of the project.
if [ "$kind" = "outdated" ]; then
  form="Give a spec file, the word rewrite or remove, a file of the last commit, and a note: record.sh outdated <spec-file> <rewrite|remove> <test-file> '<note>'. Nothing was recorded."
  [ $# -eq 4 ] || die "the call is not in the form of record.sh outdated. $form"
  spec="$1"
  action="$2"
  note="$4"
  [ -f "$spec" ] || die "no spec file at '$spec'. $form"
  case "$action" in
    rewrite | remove) ;;
    *) die "the word after the spec file must be rewrite or remove, and it is '$action'. $form" ;;
  esac
  case "$3" in
    "" | *"$TAB"* | *"
"*) die "the path of the file must be one line without a tab. $form" ;;
  esac
  one_line "$note" || die "the note must be one line that says what the test expects and what becomes of it. $form"
  if ! git rev-parse -q --verify 'HEAD^{commit}' > /dev/null 2>&1; then
    echo "record.sh: the project is not inside a Git repository with a commit, so no test stood before the task. Nothing was recorded." >&2
    exit 2
  fi
  path="$(norm_path "$3")"
  if ! file_of_last_commit "$path"; then
    echo "record.sh: '$path' is not a file of the last commit. An outdated test stood before the task. A file that the task added needs no such record. Nothing was recorded." >&2
    exit 2
  fi
  ensure_run_dir || die "cannot create $RUN_DIR"
  of="$(outdated_file_for "$spec")"
  [ -f "$of" ] || : > "$of" || die "cannot write to $RUN_DIR"
  # A record for the same file takes the place of the earlier one, in its line.
  FILE="$path" ACTION="$action" NOTE="$note" awk -F '\t' '
    $1 == ENVIRON["FILE"] { found = 1; printf "%s\t%s\t%s\n", $1, ENVIRON["ACTION"], ENVIRON["NOTE"]; next }
    { print }
    END { if (!found) printf "%s\t%s\t%s\n", ENVIRON["FILE"], ENVIRON["ACTION"], ENVIRON["NOTE"] }
  ' "$of" > "$of.new" && mv "$of.new" "$of" || die "cannot write to $RUN_DIR"
  number="$(FILE="$path" awk -F '\t' '$1 == ENVIRON["FILE"] { print NR; exit }' "$of")"
  echo "Recorded outdated-$number: the task is to $action $path."
  if ! project_waits; then
    echo "check.sh shows the row outdated-$number. Name the file in the report."
  elif unapproved_outdated "$spec" | grep -qx -e "$number"; then
    echo "The user has not approved this record. Leave the file as in the last commit until then."
    # The place of the ACs, as the reply that asks for the approval gives it.
    place="the path of the spec file, $(norm_path "$spec")"
    setting="$(page_setting)"
    if { [ "$setting" = "local" ] || [ "$setting" = "artifact" ]; } && command -v "${ATDD_KIT_PYTHON:-python3}" > /dev/null 2>&1; then
      place="the place of the page, which you build again first"
    fi
    echo "Ask for the approval in a reply that gives $place, names $path, says that the task is to $action it, and ends with one question: whether the ACs and the BCs are right."
  else
    echo "The user approved that the task is to $action this file. Only the note changed: build the page again when the project builds one."
  fi
  exit 0
fi

# A test that fails before the task is none of the tests of the task. A way to
# set a failing test aside becomes the usual way when it is easy, so the record
# asks for a reason, and for a failure that neither the change of the task nor
# a commit that the default branch of origin lacks can have brought.
if [ "$kind" = "before" ]; then
  form="Give a key, a reason, the word --, and the command: record.sh before <spec-file> '<reason>' -- '<command>'. Nothing was recorded."
  { [ $# -eq 4 ] && [ "$3" = "--" ]; } || die "the call is not in the form of record.sh before. $form"
  one_line "$2" || die "the reason must be one line that says why the task cannot make the test pass. $form"
  one_line "$4" || die "the command must be one line. $form"
  spec=""
  case "$1" in
    */*)
      spec="$1"
      [ -f "$spec" ] || die "no spec file at '$spec'"
      key="$spec"
      ;;
    *)
      check_name "$1"
      key="guard/$1"
      ;;
  esac
  reason="$2"
  cmd="$4"
  stop_when_open

  last="$(git rev-parse -q --verify 'HEAD^{commit}' 2>/dev/null)" || last=""
  if [ -z "$last" ]; then
    echo "record.sh: the project is not inside a Git repository with a commit, so there is no code before the task to run the command against. Nothing was recorded." >&2
    exit 2
  fi
  if [ -z "$(git status --porcelain 2>/dev/null)" ]; then
    echo "record.sh: the working tree holds no change since the last commit, so the last commit is not the code before the task. Nothing was recorded." >&2
    exit 2
  fi
  prefix="$(git rev-parse --show-prefix 2>/dev/null)"
  # The ref is read as it stands. Fetch before the call to see the remote as it is now.
  remote="$(git rev-parse -q --verify 'refs/remotes/origin/HEAD^{commit}' 2>/dev/null)" || remote=""
  [ "$remote" != "$last" ] || remote=""

  tmp="$(mktemp -d)" || die "cannot create a folder for temporary files. Nothing was recorded."
  copies=()
  # Remove the copies of the commits, so that the list of worktrees is as before.
  drop_copies() {
    local c
    for c in ${copies[@]+"${copies[@]}"}; do
      git worktree remove --force "$c" > /dev/null 2>&1
    done
    rm -rf "$tmp"
  }
  trap drop_copies EXIT

  # run_at <label> <folder> <name of the output file>: run the command in the
  # folder and print its exit code and the last lines of its output. Set RC.
  # In a copy that has no such folder, the command could not run.
  run_at() {
    if [ -d "$2" ]; then
      (cd "$2" && sh -c "$cmd") > "$tmp/$3" 2>&1 < /dev/null
      RC=$?
    else
      echo "the copy has no folder '$prefix'" > "$tmp/$3"
      RC=127
    fi
    echo "$1: exit $RC"
    tail -n 20 "$tmp/$3" | sed 's/^/  | /'
  }
  # copy_commit <commit> <name>: make the copy of a commit in the folder $tmp/<name>.
  copy_commit() {
    git worktree add --detach -q "$tmp/$2" "$1" > /dev/null 2>&1 \
      || die "cannot make a copy of the commit $1 with 'git worktree add'. Nothing was recorded."
    copies+=("$tmp/$2")
  }
  # stop_unless_ran <where>: stop when the command could not run there.
  stop_unless_ran() {
    if [ "$RC" -eq 126 ] || [ "$RC" -eq 127 ]; then
      echo "record.sh: the command could not run $1 (exit $RC). Give a command that runs the test there too. Nothing was recorded." >&2
      exit 2
    fi
  }

  echo "Command: $cmd"
  echo "Reason: $reason"
  run_at "Run in the working tree" . tree
  rc_tree="$RC"
  stop_unless_ran "in the working tree"
  if [ "$rc_tree" -eq 0 ]; then
    echo "record.sh: the command passes in the working tree, so there is no failure to record. Nothing was recorded." >&2
    exit 1
  fi
  copy_commit "$last" last
  run_at "Run in a copy of the last commit (${last:0:7})" "$tmp/last/$prefix" last.out
  rc_last="$RC"
  stop_unless_ran "in the copy of the last commit"
  if [ "$rc_last" -eq 0 ]; then
    echo "record.sh: the command passes against the last commit, so the change of the task causes the failure. Fix the implementation. Nothing was recorded." >&2
    exit 1
  fi
  rc_remote="-"
  if [ -n "$remote" ]; then
    copy_commit "$remote" remote
    run_at "Run in a copy of the default branch of origin (${remote:0:7})" "$tmp/remote/$prefix" remote.out
    rc_remote="$RC"
    stop_unless_ran "in the copy of the default branch of origin"
    if [ "$rc_remote" -eq 0 ]; then
      echo "record.sh: the command passes against the default branch of origin (${remote:0:7}), so that branch does not have this failure: it holds a repair, or a commit that it does not hold brought the failure. Take that branch in, or repair those commits. Nothing was recorded." >&2
      exit 1
    fi
  fi

  ensure_run_dir || die "cannot create $RUN_DIR"
  rf="$(record_file_for "$key")"
  count=0
  [ ! -f "$rf" ] || count="$(grep -c "^record${TAB}before${TAB}" "$rf")"
  {
    printf 'record\tbefore\t-\t%s\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$rc_tree"
    printf 'cmd\t%s\n' "$cmd"
    printf 'reason\t%s\n' "$reason"
    printf 'commit\t%s\n' "$last"
    printf 'codes\t%s\t%s\t%s\n' "$rc_tree" "$rc_last" "$rc_remote"
    printf 'end\n'
  } >> "$rf" || die "cannot write to $RUN_DIR"
  echo "Recorded before-$((count + 1)): the command fails in the working tree and against the code before the task."
  echo "Compare the last lines of the runs above. The record holds only when each run fails for the same cause: a copy holds no file that Git ignores, so a run there can fail for a missing file."
  echo "check.sh shows the row before-$((count + 1)). The row never makes the task complete, and the test stays as it is: do not change it, skip it, or repair it."
  exit 0
fi

# id is "-" for a guard, and the word guard for a run that broken records for
# the guards. in_spec is 1 when id is an AC or BC of the spec file.
spec=""
in_spec=0
case "$kind" in
  red | held | broken | change)
    [ $# -ge 2 ] || usage
    spec="$1"
    id="$2"
    shift 2
    [ -f "$spec" ] || die "no spec file at '$spec'"
    key="$spec"
    if is_id "$id"; then
      in_spec=1
      spec_table "$spec" | cut -f 1 | grep -qx -e "$id" \
        || die "the spec file has no heading for $id. Write the AC in the spec file first."
    else
      case "$kind $id" in
        "broken guard") ;;
        "change guard-"[1-9]*)
          case "${id#guard-}" in *[!0-9]*) die "bad guard '$id'. Use the number that check.sh shows, such as guard-1." ;; esac
          ;;
        *) die "bad ID '$id'. Use an ID such as AC-1 or BC-1, or one that carries the number of an issue, such as AC-12-1 or BC-12-1." ;;
      esac
    fi
    ;;
  guard)
    [ $# -ge 1 ] || usage
    case "$1" in
      */*)
        spec="$1"
        [ -f "$spec" ] || die "no spec file at '$spec'"
        key="$spec"
        ;;
      *)
        check_name "$1"
        key="guard/$1"
        ;;
    esac
    id="-"
    shift
    ;;
  *) usage ;;
esac

stop_when_open

files=()
while [ $# -gt 0 ] && [ "$1" != "--" ]; do
  files+=("$1")
  shift
done
[ $# -ge 1 ] || die "the command is missing. End the test files with -- and give the command as one quoted argument."
shift
[ $# -eq 1 ] || die "give the command as one quoted argument after --, such as -- 'npm test'"
cmd="$1"
[ -n "$cmd" ] || die "the command is empty"
case "$cmd" in
  *"
"*) die "the command must be one line" ;;
esac
[ "${#files[@]}" -gt 0 ] || die "name at least one test file before --"

named=0
for f in "${files[@]}"; do
  [ -f "$f" ] || die "no test file at '$f'"
  case "$f" in
    *"$TAB"* | *"
"*) die "a test file path must not contain a tab or a newline" ;;
  esac
  if [ "$in_spec" -eq 1 ] && holds_id "$id" "$f"; then
    named=1
  fi
done
if [ "$in_spec" -eq 1 ] && [ "$named" -eq 0 ]; then
  die "no test file names $id. Put the ID in the name of the test or in a comment next to it."
fi

if [ "$in_spec" -eq 1 ]; then
  need_page "tell the user where it is, and record again" "Nothing was recorded."
elif [ -n "$spec" ] && [ "$kind" != "guard" ]; then
  need_page "tell the user where it is, and record again" "Nothing was recorded." records
fi

rf="$(record_file_for "$key")"
earlier_red=0
earlier_held=0
guards=0
if [ -f "$rf" ]; then
  [ "$in_spec" -eq 0 ] || earlier_red="$(grep -c "^record${TAB}red${TAB}${id}${TAB}" "$rf")"
  [ "$in_spec" -eq 0 ] || earlier_held="$(grep -c "^record${TAB}held${TAB}${id}${TAB}" "$rf")"
  guards="$(grep -c "^record${TAB}guard${TAB}" "$rf")"
fi
if [ "$kind" = "change" ]; then
  if [ "$in_spec" -eq 0 ]; then
    [ "${id#guard-}" -le "$guards" ] || die "the spec file has no $id. It has $guards guards."
  elif [ "$earlier_red" -eq 0 ] && [ "$earlier_held" -eq 0 ]; then
    die "$id has no red record. Use 'record.sh red' for a test that was not red before."
  fi
fi

# An ID can be held only when it stood before the task with another text.
if [ "$kind" = "held" ]; then
  [ -f "$(base_file_for "$key")" ] || write_base "$key" || die "cannot write to $RUN_DIR"
  # The kind of an ID is AC or BC. The number of an issue is no part of it.
  what="${id%%-*}"
  now="$(spec_texts "$spec" | awk -F '\t' -v k="$id" '$1 == k { print; exit }')"
  if grep -Fxq -e "$now" "$(base_file_for "$key")"; then
    echo "record.sh: $id stands with the same text as before this task, so it needs no record. check.sh shows it as earlier. Nothing was recorded." >&2
    exit 1
  fi
  if ! cut -f 1 "$(base_file_for "$key")" | grep -qx -e "$id"; then
    echo "record.sh: $id is new in this task. A new $what needs red: its test must fail before the implementation. Nothing was recorded." >&2
    exit 1
  fi
fi

# Succeed when a test was recorded as red for the spec file and every such test
# passes now. A guard or a held test that is recorded then does not show what
# worked before the implementation.
fixed_already() {
  local c any=1
  [ -f "$rf" ] || return 1
  awk -F '\t' '
    $1 == "record" { id = $3; if ($2 == "red") red[id] = 1; next }
    $1 == "cmd" { cmd[id] = substr($0, 5) }
    END { for (id in red) print cmd[id] }
  ' "$rf" > "$tmp/red"
  while IFS= read -r c <&3; do
    any=0
    sh -c "$c" > /dev/null 2>&1 < /dev/null || return 1
  done 3< "$tmp/red"
  return "$any"
}

# Print the time of the last run that record.sh broken recorded for $1, an ID or
# the word guard, with the same command and the same test files: the same paths
# with the same content, in any order. Fail when there is no such run.
# The test passes now with those files, so the code changed after that run.
broken_run() {
  local f
  [ -f "$rf" ] || return 1
  for f in "${files[@]}"; do
    printf '%s\t%s\n' "$(hash_file "$f")" "$(norm_path "$f")"
  done > "$tmp/files"
  CMD="$cmd" awk -F '\t' -v id="$1" -v now="$tmp/files" '
    BEGIN { while ((getline line < now) > 0) { want[line] = 1; n++ } }
    $1 == "record" { open = ($2 == "broken" && $3 == id); time = $4; same = 0; m = 0; other = 0; next }
    open && $1 == "cmd" { same = (substr($0, 5) == ENVIRON["CMD"]); next }
    open && $1 == "file" { m++; if (!(($2 "\t" $3) in want)) other = 1; next }
    open && $1 == "end" { if (same && !other && m == n) found = time; open = 0 }
    END { if (found == "") exit 1; print found }
  ' "$rf"
}

# The temporary files stand in a folder of their own, which mktemp creates.
tmp="$(mktemp -d)" || die "cannot create a folder for temporary files. Nothing was recorded."
trap 'rm -rf "$tmp"' EXIT
out="$tmp/out"
sh -c "$cmd" > "$out" 2>&1 < /dev/null
rc=$?

echo "Command: $cmd"
echo "Exit code: $rc"
echo "Last lines of the output:"
tail -n 30 "$out" | sed 's/^/  | /'

if [ "$rc" -eq 126 ] || [ "$rc" -eq 127 ]; then
  die "the command could not run (exit $rc). Nothing was recorded."
fi
if [ "$kind" = "red" ] && [ "$rc" -eq 0 ]; then
  echo "record.sh: not red. The command passed, so the test cannot fail yet for $id. Nothing was recorded." >&2
  exit 1
fi
if [ "$kind" = "broken" ] && [ "$rc" -eq 0 ]; then
  if [ "$in_spec" -eq 1 ]; then
    echo "record.sh: the test passes, so it does not fail against the broken code. Break the code of the behavior that $id describes, or fix the test when it checks nothing. Nothing was recorded." >&2
  else
    echo "record.sh: the command passes, so the guarding test does not fail against the broken code. Break the code of the behavior that it guards, or fix the test when it checks nothing. Nothing was recorded." >&2
  fi
  exit 1
fi
if [ "$kind" = "held" ] && [ "$rc" -ne 0 ]; then
  echo "record.sh: the test fails, so $id is not held. Record the test with 'record.sh red'. Nothing was recorded." >&2
  exit 1
fi
if [ "$kind" = "held" ] && fixed_already; then
  echo "record.sh: every test that was red passes already. An AC is recorded as held before the implementation. Nothing was recorded." >&2
  exit 1
fi
if [ "$kind" = "held" ] && ! broken_run "$id" > /dev/null; then
  echo "record.sh: no run of this command with these test files is recorded as failing against broken code for $id. Break the code of that behavior on purpose, run 'record.sh broken' with the same test files and the same command, undo the edit by hand, and record held again. Nothing was recorded." >&2
  exit 1
fi
if [ "$kind" = "guard" ] && [ "$rc" -ne 0 ]; then
  echo "record.sh: the guarding tests fail before the change. Nothing was recorded." >&2
  exit 1
fi
if [ "$kind" = "guard" ] && [ -n "$spec" ] && fixed_already; then
  echo "record.sh: every test that was red passes already. A guard must be recorded before the fix. Nothing was recorded." >&2
  exit 1
fi
# A test file of a guard that is new or changed since the last commit holds a
# test that was added in the task. Such a guard needs a run that record.sh broken
# recorded for the guards of the spec file with the same command and the same
# test files.
# A guard with a name, for a behavior-preserving change, needs none.
seen=""
if [ "$kind" = "guard" ] && [ -n "$spec" ]; then
  seen="$(broken_run guard)"
  if [ -z "$seen" ]; then
    added=""
    for f in "${files[@]}"; do
      in_last_commit "$f" || added="${added:+$added, }$(norm_path "$f")"
    done
    if [ -n "$added" ]; then
      echo "record.sh: new or changed since the last commit: $added. A test file like that holds a test that was added in this task, and no run of this command with these test files is recorded as failing against broken code. Break the code of the guarded behavior on purpose, run 'record.sh broken <spec-file> guard' with the same test files and the same command, undo the edit by hand, and record the guard again. Nothing was recorded." >&2
      exit 1
    fi
  fi
fi

ensure_run_dir && mkdir -p "$RUN_DIR/files" || die "cannot create $RUN_DIR"
if [ -n "$spec" ] && [ ! -f "$(base_file_for "$key")" ]; then
  write_base "$key" || die "cannot write to $RUN_DIR"
fi
{
  printf 'record\t%s\t%s\t%s\t%s\n' "$kind" "$id" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$rc"
  printf 'cmd\t%s\n' "$cmd"
  if [ "$in_spec" -eq 1 ]; then
    printf 'text\t%s\n' "$(spec_texts "$spec" | awk -F '\t' -v k="$id" '$1 == k { print $2; exit }')"
  fi
  # The time of the run against broken code that this guard was recorded after.
  if [ -n "$seen" ]; then
    printf 'broken\t%s\n' "$seen"
  fi
  for f in "${files[@]}"; do
    h="$(hash_file "$f")" || die "cannot hash '$f'"
    [ -f "$(copy_of "$h")" ] || cp "$f" "$(copy_of "$h")" || die "cannot copy '$f'"
    printf 'file\t%s\t%s\n' "$h" "$(norm_path "$f")"
  done
  printf 'end\n'
} >> "$rf"

case "$kind" in
  red)
    echo "Recorded red for $id."
    if [ "$earlier_red" -gt 0 ]; then
      echo "This is red record number $((earlier_red + 1)) for $id. check.sh will show that it was recorded again."
    fi
    echo "Read the output above. Confirm that the test fails for the reason it was written to detect, not for a typo or a missing import."
    ;;
  held)
    echo "Recorded $id as held. Its test passes before the implementation, so this task does not see it red."
    echo "Say in the report that 'record.sh broken' recorded its failing run against code that you broke on purpose."
    ;;
  broken)
    if [ "$in_spec" -eq 1 ]; then
      echo "Recorded the failing run of the test of $id against broken code."
      echo "Undo the edit by hand. Then record $id with 'record.sh held', the same test files, and the same command."
    else
      echo "Recorded the failing run of the guarding tests against broken code."
      echo "Undo the edit by hand. Then record the guard with 'record.sh guard', the same test files, and the same command."
    fi
    ;;
  change)
    echo "Recorded a change to the test of $id. check.sh will show that the test changed after it was recorded."
    ;;
  guard)
    if [ -n "$spec" ]; then
      echo "Recorded guard-$((guards + 1)) for the spec file. Its tests pass before the fix."
      if [ -n "$seen" ]; then
        echo "'record.sh broken' recorded their failing run against broken code at $seen. check.sh will show that."
      fi
    else
      echo "Recorded the guarding tests. They pass before the change."
    fi
    ;;
esac

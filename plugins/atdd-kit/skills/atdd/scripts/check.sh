#!/usr/bin/env bash
# Check the completion conditions of the atdd skill.
# For each AC of the spec file, one of these must hold:
#   - a red record exists, the recorded command passes now, and the recorded
#     test files have not changed since the record, except for lines that were
#     added before another ID was recorded with the same file
#   - a held record exists, with the same conditions on the command and the files
#   - the AC stood with the same text before this task, and the command for all
#     tests passes
#   - the spec file gives a reason and steps under the AC (Not verified: / Steps:)
# Unless the settings hold spec_approval: none, the user must also have approved
# the text of each AC and each BC that the task added or changed, and each removal.
# Each AC must also hold a sentence with SHALL, and each ID must appear once.
# Each guard of the spec file must pass now with unchanged test files, in the same sense.
# The row of a guard says when its tests failed against broken code before the
# guard was recorded: record.sh broken recorded that run.
# The command for all tests must pass as well. Without --all and --no-all, the
# settings give that command: test_command runs every test, and a command in
# test_select_command runs the tests that the project selects in its place.
# A test that record.sh before recorded failed before the task. Its row shows
# whether it still fails, and never counts as something to fix: the command for
# all tests decides. When that command fails and such a test still fails, two
# lines say which rows those are, and whether that command is all that is left.
# An outdated record names a test file of the last commit that the task rewrites
# or removes. Its row shows whether the task has done so, and fails only while
# the user has not approved the record. A row also fails for a test of an
# earlier task from which the task took a line without such a record: a file of
# the last commit that holds the ID of an AC or a BC that stood in the spec file
# before the task.
# With --guard, the conditions of a behavior-preserving change are checked instead:
# the guarding tests were recorded as passing, pass now, and have not changed.
# Exit 0 when complete, 1 when not complete, 2 on a usage error or when the
# folder for temporary files cannot be created.
# Run this script from the project root.
set -u

here="$(cd "$(dirname "$0")" && pwd)"
. "$here/lib.sh"

usage() {
  [ $# -eq 0 ] || echo "check.sh: $*" >&2
  cat >&2 <<'USAGE'
Usage:
  check.sh <spec-file>
  check.sh <spec-file> --all '<command>'
  check.sh <spec-file> --no-all
  check.sh --guard <name>
  check.sh --guard <name> --all '<command>'
  check.sh --guard <name> --no-all

Without --all and --no-all, the command comes from .atdd-kit/config.yml: the
command of test_select_command when the project saved one, and the command of
test_command otherwise. 'tests.sh show' prints it, and 'tests.sh all' saves it.
--all gives the command that runs every test of the project, as one quoted argument.
--no-all skips that run. Use it only when the project has no test command.
USAGE
  exit 2
}

spec=""
guard=""
all_mode=""
all_cmd=""
while [ $# -gt 0 ]; do
  case "$1" in
    --guard)
      [ $# -ge 2 ] || usage
      guard="$2"
      shift 2
      ;;
    --all)
      [ $# -ge 2 ] || usage
      all_mode="run"
      all_cmd="$2"
      shift 2
      ;;
    --no-all)
      all_mode="skip"
      shift
      ;;
    --*) usage ;;
    *)
      [ -z "$spec" ] || usage
      spec="$1"
      shift
      ;;
  esac
done
if [ -n "$guard" ]; then
  [ -z "$spec" ] || usage "give a spec file or --guard, not both"
  case "$guard" in
    "" | *[!A-Za-z0-9._-]*) usage "bad name '$guard'" ;;
  esac
  key="guard/$guard"
else
  [ -n "$spec" ] || usage
  [ -f "$spec" ] || usage "no spec file at '$spec'"
  key="$spec"
fi

# Without --all and --no-all, the settings give the command. every_cmd is the
# command of test_command, and select_mode is 1 when the command that runs is
# the selection command of the project.
chosen=0
select_mode=0
every_cmd=""
selection=""
if [ -z "$all_mode" ]; then
  every_cmd="$(command_setting test_command)"
  if [ -z "$every_cmd" ]; then
    echo "check.sh: test_command is not set in .atdd-kit/config.yml, so there is no command to run. No command was run." >&2
    echo "Save the command that runs every test of the project with 'tests.sh all', a script in the folder of check.sh. Or give --all '<command>', or --no-all when the project has no test command." >&2
    exit 2
  fi
  selection="$(command_setting test_select_command)"
  chosen=1
  all_mode="run"
  all_cmd="$(selection_command)"
  if [ -n "$all_cmd" ]; then
    select_mode=1
  else
    all_cmd="$every_cmd"
  fi
fi
all_words="all tests pass"
all_name="all tests"
if [ "$select_mode" -eq 1 ]; then
  all_words="the selected tests pass"
  all_name="the selected tests"
fi

# The limit for a slow run, in seconds.
slow_limit=180
case "${ATDD_KIT_SLOW_SECONDS:-}" in
  '' | *[!0-9]*) ;;
  *) slow_limit=$((10#$ATDD_KIT_SLOW_SECONDS)) ;;
esac

# Without the folder for temporary files, no command runs and no answer is given.
if ! tmp="$(mktemp -d)"; then
  echo "check.sh: cannot create a folder for temporary files. No command was run." >&2
  exit 2
fi
trap 'rm -rf "$tmp"' EXIT
: > "$tmp/index"
: > "$tmp/failed"
problems=0
ncmd=0
# The rows that fail only because the command for all tests did not pass, and
# the names of the rows whose test fails now as it failed before the task.
depends=0
failed_before=""

# Run a command once and remember the result. Sets RC to its exit code.
run_cached() {
  local n
  n="$(CMD="$1" awk '
    { t = index($0, "\t") }
    substr($0, t + 1) == ENVIRON["CMD"] { print substr($0, 1, t - 1); exit }
  ' "$tmp/index")"
  if [ -z "$n" ]; then
    ncmd=$((ncmd + 1))
    n="$ncmd"
    sh -c "$1" > "$tmp/out.$n" 2>&1 < /dev/null
    echo $? > "$tmp/rc.$n"
    printf '%s\t%s\n' "$n" "$1" >> "$tmp/index"
    if [ "$(cat "$tmp/rc.$n")" -ne 0 ]; then
      echo "$n" >> "$tmp/failed"
    fi
  fi
  RC="$(cat "$tmp/rc.$n")"
}

# Succeed when a recorded test file only grew, and its state now was recorded
# with another ID or guard. That is what adding the test of the next AC looks like.
# $1 is the recorded hash, $2 the hash now, and $3 the path.
only_grew() {
  local copy
  copy="$(copy_of "$1")"
  [ -f "$copy" ] || return 1
  awk -F '\t' -v h="$2" -v p="$3" '($1 == "F" || $1 == "H") && $3 == h && $4 == p { found = 1 } END { exit !found }' "$tmp/rec" || return 1
  awk '
    BEGIN { n = 0; i = 0 }
    FILENAME == ARGV[1] { old[n++] = $0; next }
    i < n && $0 == old[i] { i++ }
    END { exit (i < n) }
  ' "$copy" "$3"
}

# Compare the files of one record with their recorded hashes.
# $1 is the line type (F or H) and $2 is the ID or the guard number.
# Sets CHANGED to the paths that differ or are missing, and GREW to the paths
# that only got more lines for another ID or guard.
compare_files() {
  local h p now
  CHANGED=""
  GREW=""
  awk -F '\t' -v t="$1" -v k="$2" '$1 == t && $2 == k { print $3 "\t" $4 }' "$tmp/rec" > "$tmp/files"
  while IFS="$TAB" read -r h p <&4; do
    if [ ! -f "$p" ]; then
      CHANGED="$CHANGED $p (missing)"
      continue
    fi
    now="$(hash_file "$p")"
    [ "$now" != "$h" ] || continue
    if [ -n "$spec" ] && only_grew "$h" "$now" "$p"; then
      GREW="$GREW $p"
    else
      CHANGED="$CHANGED $p"
    fi
  done 4< "$tmp/files"
  CHANGED="${CHANGED# }"
  GREW="${GREW# }"
}

id_width=7
row() {
  printf "%-${id_width}s %-13s %s\n" "$1" "$2" "$3"
}

# Print the command of the latest record. $1 is C or G, and $2 is the ID or the guard number.
recorded_cmd() {
  awk -v t="$1" -v k="$2" '
    index($0, t "\t" k "\t") == 1 { print substr($0, length(t) + length(k) + 3); exit }
  ' "$tmp/rec"
}

# Print one row for each guard in $tmp/guards.
guard_rows() {
  local g cmd changes detail seen
  while read -r g <&3; do
    cmd="$(recorded_cmd G "$g")"
    changes="$(awk -F '\t' -v k="$g" '$1 == "K" && $2 == k { print $3 }' "$tmp/rec")"
    seen="$(awk -F '\t' -v k="$g" '$1 == "B" && $2 == k { print $3 }' "$tmp/rec")"
    run_cached "$cmd"
    compare_files H "$g"
    if [ "$RC" -ne 0 ]; then
      row "guard-$g" "FAIL" "the guarding tests fail now (exit $RC): $cmd"
      problems=$((problems + 1))
    elif [ -n "$CHANGED" ]; then
      row "guard-$g" "FAIL" "a guarding test file changed after it was recorded: $CHANGED"
      problems=$((problems + 1))
    else
      detail="test files unchanged"
      [ -z "$GREW" ] || detail="lines were added to $GREW for another ID"
      [ "$changes" -eq 0 ] || detail="$detail; changed after it was recorded"
      [ -z "$seen" ] || detail="failed against broken code at $seen, passed before the change, passes now, $detail"
      [ -n "$seen" ] || detail="passed before the change, passes now, $detail"
      row "guard-$g" "verified" "$detail: $cmd"
    fi
  done 3< "$tmp/guards"
}

# Print two lines for each before record in $tmp/befores: the row, and the
# reason that record.sh before got. Such a row is nothing to fix.
before_rows() {
  local b cmd commit why
  while read -r b <&3; do
    commit="$(awk -F '\t' -v k="$b" '$1 == "P" && $2 == k { print substr($3, 1, 7); exit }' "$tmp/rec")"
    cmd="$(awk -v k="$b" '
      index($0, "P\t" k "\t") == 1 { rest = substr($0, length(k) + 4); print substr(rest, index(rest, "\t") + 1); exit }
    ' "$tmp/rec")"
    why="$(recorded_cmd Q "$b")"
    run_cached "$cmd"
    if [ "$RC" -ne 0 ]; then
      row "before-$b" "failed-before" "failed against the commit $commit before the task, and fails now (exit $RC): $cmd"
      failed_before="$failed_before before-$b"
    else
      row "before-$b" "passes-now" "failed against the commit $commit before the task, and passes now: $cmd"
    fi
    row "" "" "reason: $why"
  done 3< "$tmp/befores"
}

# Print two lines for each outdated record in $tmp/outdated: the row, and the
# note that record.sh outdated got. The row fails while its number stands in
# $tmp/open, the records that the user has not approved. In every other state
# it is nothing to fix: a test that was named and needed no change passes as it
# is, and the report says so.
outdated_rows() {
  local n=0 path action note
  while IFS="$TAB" read -r path action note <&3; do
    n=$((n + 1))
    if grep -qx -e "$n" "$tmp/open"; then
      row "outdated-$n" "FAIL" "$path: not approved. The user has not approved that the task is to $action this file. Leave it as in the last commit, ask for the approval, then run 'record.sh approve'."
      problems=$((problems + 1))
    elif [ "$action" = "rewrite" ]; then
      if in_last_commit "$path"; then
        row "outdated-$n" "not-rewritten" "$path: recorded to rewrite, and it is as in the last commit. Say so in the report."
      else
        row "outdated-$n" "rewritten" "$path: recorded to rewrite, and it differs from the last commit"
      fi
    elif [ -e "$path" ] || [ -L "$path" ]; then
      row "outdated-$n" "not-removed" "$path: recorded to remove, and the working tree still holds it. Say so in the report."
    else
      row "outdated-$n" "removed" "$path: recorded to remove, and the working tree no longer holds it"
    fi
    row "" "" "note: $note"
  done 3< "$tmp/outdated"
}

# Print a failing row for each test of an earlier task from which the task took
# a line, and that no outdated record names. The skill writes the ID of an AC
# into its test, so a file of the last commit that holds an earlier ID of the
# spec file is such a test. Markdown files and the files under the spec folder
# and under .atdd-kit name IDs without being tests. Added lines do not count,
# because the tests of the task can go into an existing file.
unrecorded_rows() {
  local folder added removed path id
  git rev-parse -q --verify 'HEAD^{commit}' > /dev/null 2>&1 || return 0
  if [ -f "$(base_file_for "$spec")" ]; then
    cut -f 1 "$(base_file_for "$spec")" | sort -u > "$tmp/earlier"
  elif git show "HEAD:./$(norm_path "$spec")" > "$tmp/committed" 2> /dev/null; then
    spec_texts "$tmp/committed" | cut -f 1 | sort -u > "$tmp/earlier"
  else
    return 0
  fi
  [ -s "$tmp/earlier" ] || return 0
  folder="$(norm_path "$(setting_of spec_dir)")"
  folder="${folder%/}"
  [ -n "$folder" ] || folder=specs
  git -c core.quotepath=false diff --numstat --no-renames --relative HEAD -- . 2> /dev/null > "$tmp/numstat"
  while IFS="$TAB" read -r added removed path <&3; do
    case "$removed" in
      '' | - | 0) continue ;;
    esac
    case "$path" in
      *.md | "$folder"/* | .atdd-kit/*) continue ;;
    esac
    ! cut -f 1 "$tmp/outdated" | grep -Fqx -e "$path" || continue
    git show "HEAD:./$path" > "$tmp/before" 2> /dev/null || continue
    while read -r id <&4; do
      if holds_id "$id" "$tmp/before"; then
        row "-" "FAIL" "$path: the task removed or changed a line of this file of the last commit, which holds $id of an earlier task, and no outdated record names it. Take the file back from the last commit, run 'record.sh outdated' for it, and ask the user for the approval before you change it."
        problems=$((problems + 1))
        break
      fi
    done 4< "$tmp/earlier"
  done 3< "$tmp/numstat"
}

# Read the records into lines that are easy to filter:
#   I <ID> <red count> <change count> <held count> <time of the last red or held>
#   C <ID> <command of the latest record>
#   F <ID> <hash> <path>       files of the latest record
#   G <n> <command>            one guard, with the command of its latest record
#   K <n> <change count>       approved changes to that guard
#   B <n> <time>               the run against broken code that the guard was
#                              recorded after, when record.sh guard found one
#   H <n> <hash> <path>        files of the latest record of that guard
#   P <n> <commit> <command>   one before record
#   Q <n> <reason>             the reason of that before record
rf="$(record_file_for "$key")"
if [ -f "$rf" ]; then
  awk -F '\t' '
    $1 == "record" { kind = $2; id = $3; time = $4; cmd = ""; files = ""; ran = ""; why = ""; at = ""; open = 1; next }
    open && $1 == "cmd" { cmd = substr($0, 5); next }
    open && $1 == "reason" { why = substr($0, 8); next }
    open && $1 == "commit" { at = $2; next }
    open && $1 == "broken" { ran = $2; next }
    open && $1 == "file" { files = files $2 "\t" $3 "\n"; next }
    open && $1 == "end" {
      open = 0
      if (kind == "before") {
        b++
        bcmd[b] = cmd
        bwhy[b] = why
        bat[b] = at
        next
      }
      if (kind == "guard") {
        g++
        gcmd[g] = cmd
        gfiles[g] = files
        gran[g] = ran
        next
      }
      if (kind != "red" && kind != "change" && kind != "held") next
      if (id ~ /^guard-/) {
        k = substr(id, 7) + 0
        gchange[k]++
        gcmd[k] = cmd
        gfiles[k] = files
        next
      }
      if (!(id in seen)) { seen[id] = 1; order[++count] = id }
      if (kind == "red") { red[id]++; when[id] = time }
      else if (kind == "held") { held[id]++; if (!red[id]) when[id] = time }
      else { change[id]++ }
      lastcmd[id] = cmd
      lastfiles[id] = files
    }
    END {
      for (j = 1; j <= count; j++) {
        id = order[j]
        printf "I\t%s\t%d\t%d\t%d\t%s\n", id, red[id], change[id], held[id], when[id]
        printf "C\t%s\t%s\n", id, lastcmd[id]
        n = split(lastfiles[id], lines, "\n")
        for (i = 1; i < n; i++) printf "F\t%s\t%s\n", id, lines[i]
      }
      for (j = 1; j <= g; j++) {
        printf "G\t%d\t%s\n", j, gcmd[j]
        printf "K\t%d\t%d\n", j, gchange[j]
        if (gran[j] != "") printf "B\t%d\t%s\n", j, gran[j]
        n = split(gfiles[j], lines, "\n")
        for (i = 1; i < n; i++) printf "H\t%d\t%s\n", j, lines[i]
      }
      for (j = 1; j <= b; j++) {
        printf "P\t%d\t%s\t%s\n", j, bat[j], bcmd[j]
        printf "Q\t%d\t%s\n", j, bwhy[j]
      }
    }
  ' "$rf" > "$tmp/rec"
else
  : > "$tmp/rec"
fi

# Run all tests first, because the state of an AC of an earlier task depends on them.
all_rc=""
all_seconds=0
if [ "$all_mode" = "run" ]; then
  all_start="$(date +%s)"
  run_cached "$all_cmd"
  all_rc="$RC"
  all_seconds=$(($(date +%s) - all_start))
fi

awk -F '\t' '$1 == "G" { print $2 }' "$tmp/rec" > "$tmp/guards"
awk -F '\t' '$1 == "P" { print $2 }' "$tmp/rec" > "$tmp/befores"
# The first column is as wide as the longest name of a row, such as before-12.
id_width="$(awk -v w="$id_width" '{ n = length("before-" $0); if (n > w) w = n } END { print w }' "$tmp/befores")"
# The outdated records of the spec file, and the numbers of the ones that the
# user has not approved. A project that does not wait counts each as approved.
: > "$tmp/outdated"
: > "$tmp/open"
if [ -n "$spec" ]; then
  [ ! -s "$(outdated_file_for "$spec")" ] || cp "$(outdated_file_for "$spec")" "$tmp/outdated"
  ! project_waits || unapproved_outdated "$spec" > "$tmp/open"
  id_width="$(awk -v w="$id_width" 'END { n = length("outdated-" NR); if (NR > 0 && n > w) w = n; print w }' "$tmp/outdated")"
fi
if [ -n "$guard" ]; then
  echo "Guarding tests of '$guard'"
  row "Guard" "State" "Detail"
  if [ ! -s "$tmp/guards" ]; then
    row "-" "FAIL" "no guard record. Record the guarding tests with 'record.sh guard' before the change."
    problems=$((problems + 1))
  fi
  guard_rows
  before_rows
else
  spec_table "$spec" > "$tmp/spec"
  # The ID column is as wide as the longest ID, such as AC-123-10.
  id_width="$(cut -f 1 "$tmp/spec" | awk -v w="$id_width" '{ if (length($0) > w) w = length($0) } END { print w }')"
  spec_texts "$spec" > "$tmp/texts"
  base="$(base_file_for "$key")"
  [ -f "$base" ] || base=/dev/null
  echo "Spec file: $(norm_path "$spec")"
  row "ID" "State" "Detail"
  if ! grep -q '^AC-' "$tmp/spec"; then
    row "-" "FAIL" "the spec file has no AC heading such as '### AC-1'"
    problems=$((problems + 1))
  fi
  cut -f 1 "$tmp/spec" | sort | uniq -d > "$tmp/dups"
  while read -r id <&3; do
    row "$id" "FAIL" "the ID appears more than once in the spec file"
    problems=$((problems + 1))
  done 3< "$tmp/dups"
  awk -F '\t' '!seen[$1]++' "$tmp/spec" > "$tmp/ids"
  while IFS="$TAB" read -r id has_reason has_steps has_shall reason <&3; do
    case "$id" in
      AC-* | *-AC-*)
        if [ "$has_shall" -eq 0 ]; then
          row "$id" "FAIL" "no sentence with SHALL under the heading. Write the AC as one EARS sentence."
          problems=$((problems + 1))
          continue
        fi
        ;;
    esac
    info="$(awk -F '\t' -v k="$id" '$1 == "I" && $2 == k { print $3 "\t" $4 "\t" $5 "\t" $6 }' "$tmp/rec")"
    reds=0
    changes=0
    helds=0
    redtime=""
    if [ -n "$info" ]; then
      reds="$(printf '%s' "$info" | cut -f 1)"
      changes="$(printf '%s' "$info" | cut -f 2)"
      helds="$(printf '%s' "$info" | cut -f 3)"
      redtime="$(printf '%s' "$info" | cut -f 4)"
    fi
    if [ "$reds" -gt 0 ]; then
      cmd="$(recorded_cmd C "$id")"
      run_cached "$cmd"
      compare_files F "$id"
      if [ "$RC" -ne 0 ]; then
        row "$id" "FAIL" "the test fails now (exit $RC): $cmd"
        problems=$((problems + 1))
      elif [ -n "$CHANGED" ]; then
        row "$id" "FAIL" "a test file changed after it was recorded: $CHANGED. If the user approved the change, record it with 'record.sh change'."
        problems=$((problems + 1))
      else
        detail="red at $redtime, passes now, test files unchanged"
        [ -z "$GREW" ] || detail="red at $redtime, passes now; lines were added to $GREW for another ID"
        [ "$reds" -le 1 ] || detail="$detail; red recorded $reds times"
        [ "$changes" -eq 0 ] || detail="$detail; changed after red, and red was not seen again"
        row "$id" "verified" "$detail"
      fi
    elif [ "$helds" -gt 0 ]; then
      cmd="$(recorded_cmd C "$id")"
      run_cached "$cmd"
      compare_files F "$id"
      if [ "$RC" -ne 0 ]; then
        row "$id" "FAIL" "the test fails now (exit $RC): $cmd"
        problems=$((problems + 1))
      elif [ -n "$CHANGED" ]; then
        row "$id" "FAIL" "a test file changed after it was recorded: $CHANGED. If the user approved the change, record it with 'record.sh change'."
        problems=$((problems + 1))
      else
        detail="passed before the implementation at $redtime, passes now, test files unchanged"
        [ -z "$GREW" ] || detail="passed before the implementation at $redtime, passes now; lines were added to $GREW for another ID"
        [ "$changes" -eq 0 ] || detail="$detail; changed after it was recorded"
        row "$id" "held" "$detail. This task did not see it red."
      fi
    elif [ "$has_reason" -eq 1 ]; then
      case "$id" in
        AC-* | *-AC-*)
          if [ "$has_steps" -eq 1 ]; then
            row "$id" "not-verified" "$reason"
          else
            row "$id" "FAIL" "the reason has no steps. Add a 'Steps:' line that tells a person how to verify the AC."
            problems=$((problems + 1))
          fi
          ;;
        *) row "$id" "not-verified" "$reason" ;;
      esac
    else
      text="$(awk -F '\t' -v k="$id" '$1 == k { print; exit }' "$tmp/texts")"
      earlier=0
      if grep -Fxq -e "$text" "$base"; then earlier=1; fi
      if [ "$earlier" -eq 1 ] && [ "$all_rc" = "0" ]; then
        row "$id" "earlier" "stood with the same text before this task, and $all_words. This task did not see it red."
        continue
      fi
      case "$id" in
        AC-* | *-AC-*)
          if [ "$earlier" -eq 1 ]; then
            row "$id" "FAIL" "stood before this task, but no passing run of $all_name shows that it still holds."
            depends=$((depends + 1))
          elif cut -f 1 "$base" | grep -qx -e "$id"; then
            row "$id" "FAIL" "the text changed in this task, and there is no red record. Record red before implementing, or 'record.sh held' when the test passes before the implementation."
          else
            row "$id" "FAIL" "no red record and no reason. Record red before implementing, or give 'Not verified:' and 'Steps:' in the spec file."
          fi
          problems=$((problems + 1))
          ;;
        *) row "$id" "no-record" "no test was recorded for this BC. List it in the report as not verified." ;;
      esac
    fi
  done 3< "$tmp/ids"
  if project_waits; then
    unapproved_ids "$spec" > "$tmp/unapproved"
    while read -r id <&3; do
      if grep -q "^$id$TAB" "$tmp/spec"; then
        row "$id" "FAIL" "not approved: the user has not approved this text. Ask for the approval, then run 'record.sh approve'."
      else
        row "$id" "FAIL" "not approved: the spec file no longer holds it, and the user has not approved that. Ask for the approval, then run 'record.sh approve'."
      fi
      problems=$((problems + 1))
    done 3< "$tmp/unapproved"
  fi
  outdated_rows
  unrecorded_rows
  guard_rows
  before_rows
fi

# What is left to fix apart from the command for all tests and the rows that
# fail only because of it.
others=$((problems - depends))

if [ "$select_mode" -eq 1 ]; then
  if [ "$all_rc" -eq 0 ]; then
    echo "Selected tests: pass ($all_cmd)"
  else
    echo "Selected tests: FAIL (exit $all_rc) ($all_cmd)"
    problems=$((problems + 1))
  fi
  echo "All tests: not run (test_command: $every_cmd). The project selects the tests of the completion check with test_select_command, so every test is left to a later stage of the project."
elif [ "$all_mode" = "run" ]; then
  if [ "$all_rc" -eq 0 ]; then
    echo "All tests: pass ($all_cmd)"
  else
    echo "All tests: FAIL (exit $all_rc) ($all_cmd)"
    problems=$((problems + 1))
  fi
  # Only a project that has not said what to do about a slow run gets the line.
  if [ "$chosen" -eq 1 ] && [ -z "$selection" ] && [ "$all_seconds" -gt "$slow_limit" ]; then
    echo "Slow run: every test took $all_seconds seconds, more than the limit of $slow_limit seconds. The project can select the tests of the completion check: save a command with 'tests.sh select', or save the word none with it to keep every test."
  fi
else
  echo "All tests: not run (--no-all)"
fi

if [ "$all_mode" = "run" ] && [ "$all_rc" -ne 0 ] && [ -n "$failed_before" ]; then
  echo "Failed before the task:$failed_before"
  echo "  The recorded tests of these rows still fail. The command above runs more tests than these, and check.sh does not see which of its tests fail: read its output."
  if [ "$others" -eq 0 ]; then
    echo "Only the command fails: no other row is left to fix."
    echo "  When every test that fails in the output of that command has a row above, follow references/before.md of the skill: ask the user whether to stop or to go on. The task is not complete."
  fi
fi

while read -r n <&3; do
  echo
  echo "Last lines of the failed command: $(awk -v k="$n" '{ t = index($0, "\t") } substr($0, 1, t - 1) == k { print substr($0, t + 1); exit }' "$tmp/index")"
  tail -n 20 "$tmp/out.$n" | sed 's/^/  | /'
done 3< "$tmp/failed"

echo
if [ "$problems" -eq 0 ]; then
  echo "Result: complete"
  exit 0
fi
echo "Result: not complete ($problems to fix)"
exit 1

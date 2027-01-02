# Shared functions of record.sh and check.sh. Source this file.
# Run both scripts from the project root.

RUN_DIR="${ATDD_KIT_RUN_DIR:-.atdd-kit/run}"
TAB="$(printf '\t')"

# Print the SHA-256 of a file.
hash_file() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{ print $1 }'
  elif command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{ print $1 }'
  elif command -v openssl >/dev/null 2>&1; then
    openssl dgst -sha256 "$1" | awk '{ print $NF }'
  else
    echo "no SHA-256 tool found (shasum, sha256sum, or openssl)" >&2
    return 1
  fi
}

# Print the path of a file relative to the current directory.
# A relative path stays as it is, without "./" at its start.
# An absolute path is compared with the current directory after the symbolic
# links in both are resolved, so that one file gets one path. The path of a file
# outside the current directory starts with "../".
# An absolute path whose folder does not exist only loses $PWD at its start.
norm_path() {
  local p="$1" dir base here up=""
  case "$p" in
    /*)
      dir="${p%/*}"
      base="${p##*/}"
      if [ -n "$base" ] && dir="$(cd -P -- "${dir:-/}" 2>/dev/null && pwd -P)"; then
        here="$(pwd -P)"
        [ "$dir" != / ] || dir=""
        [ "$here" != / ] || here=""
        p="$dir/$base"
        if [ "$p" = "$here" ]; then
          p=.
        else
          # Go up from the current directory until it holds the file.
          while [ -n "$here" ] && [ "${p#"$here"/}" = "$p" ]; do
            here="${here%/*}"
            up="../$up"
          done
          p="$up${p#"$here"/}"
        fi
      else
        case "$p" in
          "$PWD"/*) p="${p#"$PWD"/}" ;;
        esac
      fi
      ;;
  esac
  while [ "${p#./}" != "$p" ]; do
    p="${p#./}"
  done
  printf '%s' "$p"
}

# Print the record file for a key. A key is a spec file path or guard/<name>.
record_file_for() {
  printf '%s/%s.records' "$RUN_DIR" "$(norm_path "$1" | sed 's#/#__#g')"
}

# Print the base file for a key. It holds the text of each AC and BC that stood
# in the spec file before the current task.
base_file_for() {
  printf '%s/%s.base' "$RUN_DIR" "$(norm_path "$1" | sed 's#/#__#g')"
}

# Print the kept file for a key. It holds the text of each AC and BC that an
# earlier task recorded and that the last commit does not hold.
kept_file_for() {
  printf '%s/%s.kept' "$RUN_DIR" "$(norm_path "$1" | sed 's#/#__#g')"
}

# Print the approved file for a key. It holds the text of each AC and BC that
# the user approved.
approved_file_for() {
  printf '%s/%s.approved' "$RUN_DIR" "$(norm_path "$1" | sed 's#/#__#g')"
}

# Print the file with the outdated records of a spec file. An outdated test is
# a test file of the last commit that expects a behavior that the task changes.
# The file holds one line for each record: the path of the test file, the word
# rewrite or remove, and the note, with a tab between them. The number of a
# record is the number of its line, so the records stand in the order in which
# their files were first recorded.
outdated_file_for() {
  printf '%s/%s.outdated' "$RUN_DIR" "$(norm_path "$1" | sed 's#/#__#g')"
}

# Print the file with the outdated records that the user approved: the path and
# the word of each.
outdated_approved_file_for() {
  printf '%s/%s.outdated-approved' "$RUN_DIR" "$(norm_path "$1" | sed 's#/#__#g')"
}

# Print the path of the kept copy of a recorded test file with this hash.
copy_of() {
  printf '%s/files/%s' "$RUN_DIR" "$1"
}

ensure_run_dir() {
  mkdir -p "$RUN_DIR" || return 1
  [ -f "$RUN_DIR/.gitignore" ] || printf '*\n' > "$RUN_DIR/.gitignore"
}

# Print the value of a key in the settings, without quotes and comments.
# Print nothing when the settings file or the key is missing.
setting_of() {
  [ -f .atdd-kit/config.yml ] || return 0
  awk -v key="$1:" '
    index($0, key) == 1 {
      v = substr($0, length(key) + 1)
      sub(/^[ \t]*/, "", v)
      sub(/[ \t]+#.*$/, "", v)
      gsub(/^["\047]|["\047][ \t\r]*$|[ \t\r]+$/, "", v)
      print v
      exit
    }
  ' .atdd-kit/config.yml
}

page_setting() { setting_of spec_page; }

# command_setting <key>: the value of a key that holds a command: the text after
# the key and its colon in the first line of the key, without the white space
# around it. A text in one pair of quotes gives the text between the quotes.
# Nothing is cut off at a #, because a command can hold one.
command_setting() {
  [ -f .atdd-kit/config.yml ] || return 0
  awk -v key="$1:" '
    index($0, key) == 1 {
      v = substr($0, length(key) + 1)
      gsub(/^[ \t\r]+|[ \t\r]+$/, "", v)
      n = length(v)
      q = substr(v, 1, 1)
      if (n >= 2 && (q == "\"" || q == "\047") && substr(v, n, 1) == q && index(substr(v, 2, n - 2), q) == 0) {
        v = substr(v, 2, n - 2)
      }
      print v
      exit
    }
  ' .atdd-kit/config.yml
}

# selection_command: the selection command of the project: the value of
# test_select_command, unless that value is empty or the word none.
selection_command() {
  local v
  v="$(command_setting test_select_command)"
  [ -z "$v" ] || [ "$v" = none ] || printf '%s\n' "$v"
}

# chosen_command: the command that check.sh runs when it gets neither --all nor
# --no-all: the selection command when the project has one, and the command of
# test_command otherwise. Without test_command it is nothing, also when the
# project has a selection command.
chosen_command() {
  local every selection
  every="$(command_setting test_command)"
  [ -n "$every" ] || return 0
  selection="$(selection_command)"
  printf '%s\n' "${selection:-$every}"
}

# Succeed while the project waits for the approval of the ACs and the BCs. Only
# the value none turns the wait off, so that a misspelled value still waits.
project_waits() { [ "$(setting_of spec_approval)" != "none" ]; }

# Print the path of the page that page.py writes for a spec file.
page_file_for() {
  local p
  p="$(norm_path "$1" | sed 's#/#__#g')"
  case "$p" in
    ?*.*) p="${p%.*}" ;;
  esac
  printf '.atdd-kit/page/%s.html' "$p"
}

# Print the hash of the spec file that page.py wrote into a page.
page_hash() {
  sed -n 's/.*<meta name="atdd-kit:spec-hash" content="\([0-9a-f]*\)">.*/\1/p' "$1" | head -n 1
}

# Print the hash of the outdated records that page.py read when it wrote a
# page. A page without that line was built from no outdated record.
page_outdated_hash() {
  local found
  found="$(sed -n 's/.*<meta name="atdd-kit:outdated-hash" content="\([0-9a-f]*\)">.*/\1/p' "$1" | head -n 1)"
  [ -n "$found" ] || found="$(hash_file /dev/null)"
  printf '%s' "$found"
}

# Print the hash of the outdated records of a spec file as they stand.
outdated_hash() {
  local file
  file="$(outdated_file_for "$1")"
  [ -s "$file" ] || file=/dev/null
  hash_file "$file"
}

# Print the number of each outdated record of a spec file that the user has not
# approved, one in each line. A record is approved while it stands with the file
# and the word that it had when record.sh approve ran. Its note can change.
unapproved_outdated() {
  local records known
  records="$(outdated_file_for "$1")"
  [ -s "$records" ] || return 0
  known="$(outdated_approved_file_for "$1")"
  [ -f "$known" ] || known=/dev/null
  awk -F '\t' -v known="$known" '
    BEGIN { while ((getline line < known) > 0) held[line] }
    !(($1 "\t" $2) in held) { print NR }
  ' "$records"
}

# Write down the outdated records of a spec file as approved.
write_outdated_approved() {
  local records file
  records="$(outdated_file_for "$1")"
  file="$(outdated_approved_file_for "$1")"
  ensure_run_dir || return 1
  if [ -s "$records" ]; then
    cut -f 1,2 "$records" > "$file.new" && mv "$file.new" "$file"
  else
    rm -f "$file"
  fi
}

# Succeed when the last commit holds a path as a file.
file_of_last_commit() {
  [ "$(git cat-file -t "HEAD:./$(norm_path "$1")" 2>/dev/null)" = "blob" ]
}

# Succeed when the last commit holds a file with the same content as the file
# has now. A file that Git does not track, a file with a change that is not
# committed, and every file of a project without a commit are not in the last
# commit.
in_last_commit() {
  local p
  p="$(norm_path "$1")"
  git cat-file -e "HEAD:./$p" 2>/dev/null || return 1
  git diff --quiet HEAD -- "$p" 2>/dev/null
}

# Print an argument in single quotes for a command line that a shell can run.
shell_quote() {
  printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"
}

# An ID is AC-<n> or BC-<n>, or carries the number of an issue between its
# letters and its own number, such as AC-12-1. The whole ID is one name: AC-12-1,
# AC-2-1, AC-12, and AC-1 differ.
id_pattern='^(AC|BC)-[0-9]+(-[0-9]+)?$'
is_id() { [[ "$1" =~ $id_pattern ]]; }

# Succeed when a file holds an ID as a whole: no letter, digit, or hyphen right
# before it, and neither a digit nor a hyphen with a digit right after it. So a
# file that holds only AC-12-1 does not hold AC-12, and one that holds only
# AC-12-10 does not hold AC-12-1.
holds_id() { grep -Eq "(^|[^0-9A-Za-z-])$1(\$|[^0-9-]|-(\$|[^0-9]))" "$2"; }

# Read a spec file. The first argument selects the output, one line for each
# AC and BC heading. See spec_table and spec_texts.
# A heading counts when it starts with the ID, such as "### AC-1" or "### AC-12-1".
# Headings inside fenced code blocks do not count.
spec_scan() {
  awk -v mode="$1" '
    function flush() {
      if (id != "" && mode == "table") printf "%s\t%d\t%d\t%d\t%s\n", id, (reason != ""), steps, shall, reason
      if (id != "" && mode == "texts") printf "%s\t%s\n", id, text
      id = ""; reason = ""; steps = 0; shall = 0; text = ""
    }
    function text_after(line, marker,   s) {
      s = line
      sub(/^[ \t]*([-*][ \t]+)?/, "", s)
      if (index(s, marker) != 1) return ""
      s = substr(s, length(marker) + 1)
      gsub(/\t/, " ", s)
      gsub(/^ +| +$/, "", s)
      return s
    }
    /^[ \t]*(```|~~~)/ { fence = !fence; next }
    fence { next }
    /^#+[ \t]/ {
      flush()
      s = $0
      sub(/^#+[ \t]+/, "", s)
      if (match(s, /^(AC|BC)-[0-9]+(-[0-9]+)?/)) {
        rest = substr(s, RLENGTH + 1)
        if (rest !~ /^[0-9A-Za-z_-]/) id = substr(s, 1, RLENGTH)
      }
      next
    }
    id != "" {
      t = text_after($0, "Not verified:")
      if (t != "" && reason == "") reason = t
      if (text_after($0, "Steps:") != "") steps = 1
      if ($0 ~ /(^|[^A-Za-z])SHALL([^A-Za-z]|$)/) shall = 1
      if ($0 !~ /^[ \t]*([-*][ \t]+)?(Layer|Check|Steps|ACs in range|ACs out of range):/) {
        s = $0
        gsub(/[ \t\r]+/, " ", s)
        gsub(/^ | $/, "", s)
        if (s != "") text = (text == "" ? s : text " " s)
      }
    }
    END { flush() }
  ' "$2"
}

# <ID> TAB <reason given: 1 or 0> TAB <steps given: 1 or 0> TAB <SHALL found: 1 or 0> TAB <reason>
spec_table() { spec_scan table "$1"; }

# <ID> TAB <text on one line>
# The Layer:, Check:, Steps:, ACs in range:, and ACs out of range: lines are left
# out, because a change to them does not change what the AC or the BC asks for.
spec_texts() { spec_scan texts "$1"; }

# Print the ID of each AC and each BC of a spec file that the user has not
# approved, one in each line: a text that is new or changed, and an ID that the
# spec file no longer holds. The texts are compared with the approved ones. While
# nothing is approved, they are compared with the ones that stood before the
# task, because the user does not read again what the task leaves as it is.
unapproved_ids() {
  local known
  known="$(approved_file_for "$1")"
  [ -f "$known" ] || known="$(base_file_for "$1")"
  [ -f "$known" ] || known=/dev/null
  spec_texts "$1" | awk -F '\t' -v known="$known" '
    BEGIN { while ((getline line < known) > 0) { held[line]; split(line, part, "\t"); before[++n] = part[1] } }
    { now[$1] }
    !($0 in held) && !seen[$1]++ { print $1 }
    END { for (i = 1; i <= n; i++) if (!(before[i] in now) && !seen[before[i]]++) print before[i] }
  '
}

# Write down the text of each AC and BC of a spec file as approved.
write_approved() {
  local file
  file="$(approved_file_for "$1")"
  ensure_run_dir || return 1
  spec_texts "$1" | sort -u > "$file.new" && mv "$file.new" "$file"
}

# Write down which ACs and BCs stood before the current task.
# The sources are:
#   - the spec file in the last commit
#   - the ACs and BCs that were red or held in the records of the earlier task
#   - the ACs and BCs that an earlier call kept, of which the spec file still
#     holds the ID
# An AC or a BC of the last two sources is kept for the next call, in the kept
# file, while the last commit does not hold it with the same ID and the same
# text. The base of an earlier call is no source: it would bring back what a
# commit removed or reworded since then.
# None of the sources holds an AC of the current task that skipped red, also
# when this runs late in the task.
write_base() {
  local base kept records list head
  base="$(base_file_for "$1")"
  kept="$(kept_file_for "$1")"
  records="$(record_file_for "$1")"
  ensure_run_dir || return 1
  list="$(mktemp)" || return 1
  head="$(mktemp)" || { rm -f "$list"; return 1; }
  if git show "HEAD:./$(norm_path "$1")" > "$list" 2>/dev/null; then
    spec_texts "$list" > "$head"
  fi
  : > "$list"
  [ ! -f "$1" ] || spec_texts "$1" | cut -f 1 > "$list"
  {
    [ ! -f "$records" ] || awk -F '\t' '
      $1 == "record" { id = $3; next }
      $1 == "text" { text[id] = $2 }
      END { for (id in text) printf "%s\t%s\n", id, text[id] }
    ' "$records"
    [ ! -f "$kept" ] || awk -F '\t' -v ids="$list" '
      BEGIN { while ((getline id < ids) > 0) now[id] }
      $1 in now
    ' "$kept"
  } | awk -v committed="$head" '
    BEGIN { while ((getline line < committed) > 0) held[line] }
    !($0 in held)
  ' | sort -u > "$kept.new"
  sort -u "$head" "$kept.new" > "$base.new"
  rm -f "$list" "$head"
  if [ -s "$kept.new" ]; then
    mv "$kept.new" "$kept"
  else
    rm -f "$kept.new" "$kept"
  fi
  mv "$base.new" "$base"
}

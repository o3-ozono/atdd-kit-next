# Helpers for the tests of page.py. Source assert.sh and cart.sh first.
page="$root/plugins/atdd-kit/skills/atdd/scripts/page.py"
page_text="$root/tests/helpers/page_text.py"

# new_page <name>: a project with one definition, an AC for a test, an AC for a
# person, and a BC in its spec file, which is written in English.
new_page() {
  new_cart "$1"
  mkdir -p .atdd-kit
  printf 'spec_language: en\nspec_approval: none\n' > .atdd-kit/config.yml
  cat > "$spec" <<'SPEC'
# cart

The cart holds the items of one user.

## Definitions

- A price is an amount in yen.

## Acceptance criteria

### AC-1
WHEN step 1 runs, the system SHALL show 1.

Layer: unit

### AC-2
The system SHALL show the total in a size that is easy to read.

Not verified: No test can decide whether the size is easy to read.
Steps: Open the cart on a phone and read the total.

## Behavior contracts

### BC-1 add an item to the cart
- Precondition: the quantity is 1 or more.
- Postcondition: the total grows by the price.
- Invariant: no quantity is above the stock.

Check: examples
SPEC
}

# run_page [argument]...: build the page of the spec file.
run_page() {
  page_out="$(python3 "$page" "$spec" "$@" 2>&1)"
  page_code=$?
  html_file="$(path_after 'Page: ')"
  text_file="$(path_after 'Text: ')"
  words_file="$(path_after 'Translations: ')"
}

path_after() { printf '%s\n' "$page_out" | sed -n "s/^$1//p" | head -n 1; }

# shown [anchor]: the text that a reader of the page sees.
shown() { python3 "$page_text" text "$html_file" "$@" 2>&1; }

# translate <sentence> <translation>: fill in one entry of the translation file.
translate() {
  python3 - "$words_file" "$1" "$2" <<'PY'
import json, sys
path, source, target = sys.argv[1:]
with open(path, encoding="utf-8") as f:
    words = json.load(f)
if source not in words:
    sys.exit(f"the translation file has no entry for: {source}")
words[source] = target
with open(path, "w", encoding="utf-8") as f:
    json.dump(words, f, ensure_ascii=False)
PY
}

# entry <sentence>: print the entry of the translation file as [text], or "none".
entry() {
  python3 - "$words_file" "$1" <<'PY'
import json, sys
try:
    with open(sys.argv[1], encoding="utf-8") as f:
        words = json.load(f)
except OSError:
    words = {}
print("[" + words[sys.argv[2]] + "]" if sys.argv[2] in words else "none")
PY
}

# The sheet of the task, next to the page of the spec file.
sheet_file=".atdd-kit/page/specs__cart__spec.sheet.json"

# write_sheet: write standard input as the sheet of the task.
write_sheet() {
  mkdir -p .atdd-kit/page
  cat > "$sheet_file"
}

# write_task: write a whole sheet of the task. Standard input holds one JSON
# object with the keys that differ from the sheet below. The keys of a section
# are laid over the section, and a key with the value null is left out.
write_task() {
  mkdir -p .atdd-kit/page
  python3 -c '
import json, sys
sheet = {
    "kind": "New feature #7",
    "title": "The cart runs its steps",
    "request": "Let the cart run steps.",
    "why": {"from": "Issue #7", "summary": ["The user runs each step alone today."]},
    "how": {"from": "Issue #7", "summary": ["One loop calls the steps."]},
    "what": {"summary": ["Every step tells its number."]},
    "test": {"summary": ["A command starts the cart."], "untested": []},
}
for key, value in json.load(sys.stdin).items():
    if isinstance(value, dict) and isinstance(sheet.get(key), dict):
        sheet[key] = {k: v for k, v in {**sheet[key], **value}.items() if v is not None}
    elif value is None:
        sheet.pop(key, None)
    else:
        sheet[key] = value
with open(sys.argv[1], "w", encoding="utf-8") as f:
    json.dump(sheet, f, ensure_ascii=False, indent=2)
' "$sheet_file"
}

# shown_open [anchor]: the text that a reader sees while every folded part of the
# page is closed. The labels of the folded parts are in it.
shown_open() { python3 "$page_text" open "$html_file" "$@" 2>&1; }

# label_of <anchor>: the label of a folded part.
label_of() { python3 "$page_text" label "$html_file" "$1" 2>&1; }

# count_of <anchor>: how many elements of the page have that id.
count_of() { python3 "$page_text" count "$html_file" "$1" 2>&1; }

# folded <anchor>: "yes" when the element is in a part of the page that stays
# closed until the reader opens it, and "no" otherwise.
folded() { python3 "$page_text" folded "$html_file" "$1" 2>&1; }

# second_task: the first task ends with a commit. The second task changes AC-1
# and adds AC-3. AC-2, AC-4, and BC-1 stand unchanged.
second_task() {
  add_ac 4
  commit_all "first task"
  sed 's/step 1 runs/step 1 ends/' "$spec" > spec.new && mv spec.new "$spec"
  add_ac 3
  reset_records
}

# in_order <name> <text> <part>...: the text holds the parts in this order.
in_order() {
  order_name="$1"
  order_rest="$2"
  shift 2
  for order_part in "$@"; do
    case "$order_rest" in
      *"$order_part"*) order_rest="${order_rest#*"$order_part"}" ;;
      *)
        fail "$order_name: '$order_part' is missing or in the wrong place"
        printf '    | %s\n' "$order_rest" >&2
        return
        ;;
    esac
  done
  pass
}

# list_acs <line>...: add lines about ACs to the last BC of the spec file.
list_acs() { printf '%s\n' "$@" >> "$spec"; }

# add_bc <n>: add BC-<n> to the spec file.
add_bc() { printf '\n### BC-%s run step %s\n- Postcondition: step %s is done.\n\nCheck: examples\n' "$1" "$1" "$1" >> "$spec"; }

# Helpers for the tests of page.py. Source assert.sh and cart.sh first.
page="$root/plugins/atdd-kit/skills/atdd/scripts/page.py"
page_text="$root/tests/helpers/page_text.py"

# new_page <name>: a project with one assumption, an AC for a test, an AC for a
# person, and a BC in its spec file, which is written in English.
new_page() {
  new_cart "$1"
  mkdir -p .atdd-kit
  printf 'spec_language: en\n' > .atdd-kit/config.yml
  cat > "$spec" <<'SPEC'
# cart

The cart holds the items of one user.

## Assumptions

- Prices are in one currency.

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

# frame_of <anchor>: the ids of the frames around a row of the page, on one line.
frame_of() { python3 "$page_text" frames "$html_file" "$1" 2>&1 | paste -sd ' ' -; }

# links_in <anchor>: the targets of the links inside an element, on one line.
links_in() { python3 "$page_text" links "$html_file" "$1" 2>&1 | paste -sd ' ' -; }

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

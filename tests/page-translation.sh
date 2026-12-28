#!/usr/bin/env bash
# AC-6 of spec-page: a translated sentence is shown together with its original.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page translated
run_page --lang ja
translate "WHEN step 1 runs, the system SHALL show 1." "手順 1 を実行すると 1 を表示する。"
translate "Prices are in one currency." "価格の通貨は 1 種類とする。"
translate "add an item to the cart" "カートに商品を追加する"
translate "the total grows by the price." "合計は価格の分だけ増える。"
run_page --lang ja
assert_eq "AC-6: exit code" "0" "$page_code"
row="$(shown ac-1)"
assert_contains "AC-6: the translation of the AC" "$row" "手順 1 を実行すると 1 を表示する。"
assert_contains "AC-6: the original of the AC" "$row" "WHEN step 1 runs, the system SHALL show 1."
assert_contains "AC-6: a label of the row" "$row" "テストの層と原文"
all="$(shown)"
for part in "価格の通貨は 1 種類とする。" "Prices are in one currency." "カートに商品を追加する" \
  "add an item to the cart" "合計は価格の分だけ増える。" "the total grows by the price."; do
  assert_contains "AC-6: the page" "$all" "$part"
done
assert_not_contains "AC-6: a translated sentence is not listed" "$page_out" "untranslated: Prices"

finish

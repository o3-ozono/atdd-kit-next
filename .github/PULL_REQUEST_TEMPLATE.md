<!-- To write in English, add "template=en.md" to the query of the URL of this page, or copy .github/PULL_REQUEST_TEMPLATE/en.md. -->
<!-- タイトルは「<type>: <内容>」の形で書き、type は feat、fix、docs、ci、chore、test から選ぶ。 -->

## Summary

<!-- 何をなぜ変更したかを 1〜3 文で書く。 -->

## Changes

### Changed behavior

<!-- 変更後の動作を箇条書きで書き、変更前の動作との違いが分かるようにする。 -->

### Unchanged behavior

<!-- 読み手が変更されたと考えそうな動作のうち、変更していないものを箇条書きで書く。無いときは「なし」と書く。 -->

## Checks

<!-- 実行した項目には結果を書き、実行しなかった項目には「対象外」と理由を書く。 -->

| 項目 | 結果 |
|---|---|
| 全テスト（`bash ci/test.sh`） | |
| 完了の検査（`check.sh`） | |
| スキルを動かすテスト（手元で実行） | |
| 英語の文章の検出器（`avoid-ai-writing`） | |

### ACs and BCs

<!-- 追加または変更した AC と BC の ID と、その仕様ファイルを書く。無いときは「なし」と書く。 -->

### Changes after red was recorded

<!-- atdd スキルが実装の前にテストの失敗（red）を記録したあとで、変更したテスト、AC、BC と、変更した理由を書く。無いときは「なし」と書く。 -->

## Notes

<!-- レビューで先に見てほしい箇所と、この PR で扱わないことを書く。無いときは「なし」と書く。 -->

Closes #

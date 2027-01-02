# Japanese versions of the documents

The documents in `docs/methodology/` exist in English (`.md`) and in Japanese (`.ja.md`).
The English file is the original.
This file gives the rules for writing and updating the Japanese files.

## Files

- Put the Japanese file next to the English file, with the same name and the extension `.ja.md`.
- Start the English file with a link to the Japanese file, and the Japanese file with a link to the English file.
- Keep the headings, tables, lists, and code blocks of the English file, in the same order.
- In a Japanese file, link to the Japanese version of another file when it exists.
- When you change an English file, change its Japanese file in the same pull request.

## What stays in English

- Code blocks, commands, file names, and identifiers.
- The names of the patterns of EARS (Easy Approach to Requirements Syntax), such as Event-driven.
- The names of the test layers: E2E (end-to-end) Test, Integration Test, Unit Test.
- The labels and titles of sources, such as `[Hendrickson 2008]`.
- Figures and their alternative text.
- A quotation. Put its meaning in Japanese in parentheses after it.
- The states and the results of the completion check: verified, earlier, held, not-verified, FAIL, complete, not complete.
- The link text of a document that has no Japanese file, such as the documents in `docs/optional-skills/`.

## Style

- Write in the plain style (da/dearu).
- Translate sentence by sentence. Add no explanation, example, or judgment that the English file does not have.
- Use one Japanese term for one English term. The table below fixes the terms.
- Write BC as BC, and its full name as "behavior contract". Do not translate "contract".
- At the first use of an abbreviation, give its full name in English in parentheses, after the Japanese term when the table below has one: 受け入れ基準（acceptance criterion、AC）, PRD（product requirements document）.

## Terms

| English | Japanese |
|---|---|
| task, task type | タスク、タスクの種類 |
| new feature, behavior change, bug fix, behavior-preserving change | 新機能、動作の変更、バグ修正、動作を変えない変更 |
| user, request, report | ユーザー、依頼、報告 |
| rule | 決まり |
| step 1 | 手順 1 |
| behavior | 動作 |
| spec file, page | 仕様ファイル、ページ |
| acceptance criterion, acceptance test | 受け入れ基準、受け入れテスト |
| precondition, postcondition, invariant | 事前条件、事後条件、不変条件 |
| term of a BC | 項目 |
| situation of an AC, range of a BC | 場面、範囲 |
| assumption | 前提 |
| definition of a word, a point that the request does not decide | 定義、依頼から決まらない点 |
| gap in the ACs | 抜け |
| reader without context | 文脈の無い読み手 |
| path to the same outcome, entry point | ルート、入口 |
| screen map, state table | 画面の地図、状態の表 |
| test layer, double loop | テストの層、ダブルループ |
| a test passes, a test fails | 成功する、失敗する |
| red (a test fails before the implementation), held | red、held |
| regression test, guarding test, guard | regression test |
| a test guards a behavior, guarded behavior | 保護する、regression test で保護した動作 |
| break the code on purpose, restore the code | コードを意図的に壊す、コードを元に戻す |
| steps to reproduce, reproduction test | 再現手順、再現テスト |
| completion check, completion conditions | 完了の検査、完了の条件 |
| the check, writing check, limit of the check | 検査、文章の検査、限界 |
| an AC that stood before the task | タスクの前からある AC |
| outdated test, outdated record | 古くなるテスト、古くなるテストの記録 |
| rewrite a test, remove a test, note of an outdated record | 書き換える、削除する、メモ |
| property, seed, generator, shrinking | プロパティ、シード、ジェネレーター、縮小 |
| explicit example, example-based test, empty implementation | 明示的な例、例示ベースのテスト、空の実装 |
| search, one-time check, run on a schedule | 探索、1 回だけの確認、定期実行 |
| optional skill, project settings, one-time question | 任意のスキル、プロジェクトの設定、1 回だけの質問 |
| item of the settings, fall back | 設定項目、フォールバックする |
| trial run, open point | 試行、未決の点 |
| nearby practice, risk tier, log of decisions | 近い実践、リスクの階層、判断のログ |
| pull request, main branch, transcript | プルリクエスト、main ブランチ、トランスクリプト |
| Yes, No in a table | はい、いいえ |
| translation, original, text of a sentence | 訳、原文、文面 |
| version | バージョン |
| Rules:, Why:, Source: | 決まり:、理由:、出典: |
| External, External parts, Author's material, Original | 外部、要素は外部、作者の資料、独自 |
| Talk, Column | 講演、コラム |

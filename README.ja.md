# atdd-kit-next

[English](README.md)

atdd-kit-next は Claude Code で受け入れテスト駆動開発（acceptance test-driven development、ATDD）を行うためのプラグインを配布するリポジトリである。ATDD では完成の条件を確かめるテストを実装より先に書き、そのテストが成功するまで実装する。

コーディングエージェントは実装を見てからテストを書くと、コードがすでに行っている動作を確認するだけのテストを書きやすい。そこで `atdd-kit` はテストを実装より先に書かせ、完了をスクリプトで判定する。

配布しているプラグインは 2 つある。

| プラグイン | 内容 |
|---|---|
| `atdd-kit` | atdd スキルが 1 つのコーディングのタスクを、完成の条件を書くところから完了の検査まで進める。依頼をコミットやマージまで順に進める flow スキルも入っている。 |
| `atdd-kit-upstream` | `atdd-kit` の前に使う任意のプラグイン。要求や設計のドキュメントを書くスキルが入っている。 |

## 何ができるか

atdd スキルは 1 つのタスクを 4 つの手順で進める。手順の説明と図では、次の用語を使う。

| 用語 | 意味 |
|---|---|
| AC | 受け入れ基準（acceptance criterion）の略。完成したタスクが満たさなければならない条件の 1 つで、1 つの場面で起きる動作を 1 文で書く。 |
| BC | behavior contract の略。カートへの商品の追加のような操作の、事前条件、事後条件、不変条件を書く。事後条件と不変条件は、事前条件を満たすどの場面でも成り立つ。 |
| 受け入れテスト | 1 つの AC を確かめるテスト。 |
| red | 実装がまだ無いために、テストが失敗している状態。 |
| 仕様ファイル（Spec file） | AC と BC を保存するファイル。 |
| ページ（Page） | 利用者が実装の前に確認する点をまとめた HTML のページ。 |

次の図は 4 つの手順と、それぞれの手順が残すもの、スキルが利用者の答えを待つ場面を示す。

![The four steps, what each one leaves behind, and when it waits for an answer](docs/methodology/figures/steps.svg)

### 1. タスクを分類する

タスクを新機能、動作の変更、バグ修正、動作を変えない変更の 4 種類に分類し、種類に合わせて書く AC の量を決める。

![How the behavior changes in each of the four task types](docs/methodology/figures/task-types.svg)

### 2. AC と BC を書く

AC を EARS（Easy Approach to Requirements Syntax）で書く。EARS は要求を書くための文型の集まりで、「WHEN 条件、システムは SHALL 動作」のような形をしている。操作には BC も書く。

AC は例を 1 つ使う受け入れテストで確かめ、BC は原則として PBT（property-based testing）で確かめる。PBT は条件を満たす入力をテストが多数生成し、どの入力でも決めた性質が成り立つことを確かめる方法である。次の図はカートに商品を追加する操作の AC と BC を示す。

![The range of a BC with the situations of AC-1 and AC-2 inside it and AC-3 outside it](docs/methodology/figures/ac-bc.svg)

AC と BC を仕様ファイルに保存し、確認する点を 5 つまでに絞ったページを作って、利用者が実装の前に AC と BC を依頼と比較できるようにする。

### 3. テストを先に書いてから実装する

AC ごとに受け入れテストを先に書き、テストが失敗すること（red）を記録してから実装する。実装は関数やモジュールのような部分に分けて進める。部分ごとに Unit Test（1 つの関数やモジュールを直接呼び出すテスト）を書き、失敗を確かめてから実装するループを、受け入れテストが成功するまでくり返す。

![The outer loop for each AC and the inner loop for each part](docs/methodology/figures/double-loop.svg)

### 4. 完了を検査して報告する

スクリプト `check.sh` が手順 3 の記録といまのテストの結果から完了を判定する。スキルは完了の検査のあとに AC ごとの結果を報告する。

## 導入方法

Claude Code が必要である。AC と BC のページを作るには、Python 3 も必要である。次のコマンドで、このリポジトリをマーケットプレイスとして追加し、プラグインをインストールする。

```bash
claude plugin marketplace add o3-ozono/atdd-kit-next
claude plugin install atdd-kit@atdd-kit-next
```

## 使用方法

Claude Code のセッションで、依頼を付けて atdd スキルを呼び出す。

```text
/atdd-kit:atdd 合計が 10000 円以上のとき、10% 引きにする
```

スキルは「何ができるか」に並べた順にタスクを進める。AC と BC を仕様ファイル `specs/<機能>/spec.md` に保存し、最初のテストを書く前に、AC と BC を読む場所としてページの場所を伝える。ページを作らない設定のプロジェクトでは、仕様ファイルのパスを伝える。完了の検査のあとに AC ごとの結果を報告する。

AC を書く言語のようにプロジェクトごとに決まることは、スキルが初めて必要になったときに質問し、答えを `.atdd-kit/config.yml` に保存して、次からは質問しない。

## 依頼を流れに沿って進める

`atdd-kit` には flow スキルも入っていて、1 つの依頼をプロジェクトの流れの最後の手順まで進める。流れは依頼がたどる手順の並びである。flow スキルが依頼の未決の点を質問するところから始まり、コミット、プルリクエスト（PR）、マージ、リリースのうちプロジェクトが決めた手順で終わる。

```text
/atdd-kit:flow 合計が 10000 円以上のとき、10% 引きにする
```

| スキル | 動作 |
|---|---|
| `/atdd-kit:flow <依頼>` | 依頼を流れの手順に沿って進め、途中で atdd スキルを呼び出す。手順を始めるたびに、いまの手順と次の手順を 1 行で伝える。利用者がこのコマンドを入力したときだけ始まる。 |
| `/atdd-kit:setup [変更]` | プロジェクトの流れを利用者と決める。決めた流れを変更するときにも使う。 |

流れは `.atdd-kit/config.yml` の 4 つの設定で表す。流れが決まっていないプロジェクトで flow スキルを始めると、setup スキルがセッションにあるスキルとプロジェクトのルールから 4 つの設定の値の案を 1 つ作って見せ、その案で始めるかを 1 回だけ質問する。

| 設定 | 決めること |
|---|---|
| `flow_before` | atdd スキルの前に呼び出すスキル |
| `flow_after` | atdd スキルのあとに呼び出すスキル |
| `flow_issue` | Issue を示していない依頼に Issue を作成するかどうか |
| `flow_until` | エージェントが進める最後の手順。`commit`、`pr`、`merge`、`release` のどれか |

flow スキルは最後の手順まで利用者の承認を求めずに進め、その先の手順は行わない。コミットメッセージの書式やマージの方法は、`CLAUDE.md` などのプロジェクトのルールから読む。次の場合は最後の手順より前で止まり、止まった手順と理由を報告する。

- `flow_before` か `flow_after` に書いたスキルがセッションに無い。
- 「マージは人が行う」のように、流れにある手順を人が行うことをプロジェクトのルールが決めている。
- Claude Code がマージのコマンドを拒否した。
- リリースの方法がプロジェクトのルールに書かれていない。
- atdd スキルがタスクを未完了と報告した。
- 手順のコマンドが失敗し、flow スキルでは直せない。

互いに依存しない変更を 2 つ以上含む依頼は 1 つのタスクに収まらないので、flow スキルがタスクに分けて 1 つずつ順に進める。分けたタスクは `docs/issues/` の下の `tasks.md` に一覧として書き、タスクをコミットするたびにそのタスクの項目にチェックを付ける。atdd スキルの呼び出し、コミット、PR はタスクごとに行う。1 回の実行でどこまで進めるかは `flow_until` で決まる。

| `flow_until` | 1 回の実行で進める範囲 |
|---|---|
| `commit`、`pr` | タスクを 1 つ、その手順まで進めて終わる。残りのタスクは報告に書く。 |
| `merge` | すべてのタスクを順にマージする。 |
| `release` | すべてのタスクを順にマージし、最後にリリースを 1 回行う。 |

タスクを残して終わったときも途中の手順で止まったときも、flow スキルをもう一度始めると続きから進む。このときの報告は続きを始めるコマンドの行で終わる。

```text
To go on: /atdd-kit:flow #12
```

`#12` は Issue の番号で、Issue が無い依頼ではタスクの一覧のパスか依頼の文がここに入る。flow スキルは実行のたびに、依頼のブランチ、コミット、PR、マージ、タスクの一覧を調べて、前の実行が済ませた手順を見分ける。済んでいる手順はくり返さず、その手順には `Done in an earlier run.` で終わる行を書いて、済んでいない最初の手順から進める。分けた依頼では前のタスクがマージされるまで次のタスクを始めないので、`flow_until` が `commit` か `pr` のときは、人がタスクをマージしてから、報告の最後の行にあるコマンドを入力する。タスクの一覧には依頼の文も書くので、次の実行は前の会話が無くても残りのタスクを進められる。

## atdd-kit-upstream

`atdd-kit-upstream` は任意のプラグインで、atdd スキルの前に使うスキルが 2 つ入っている。2 つのスキルは次の 3 種類のドキュメントを書く。

| ドキュメント | 書くこと |
|---|---|
| PRD（product requirements document） | 依頼が解決する問題、ゴール、ノンゴール、起きてはならないこと、未決の点 |
| Design Doc | タスクで変更するモジュールの境界やデータの形と、採用しなかった案とその理由 |
| ADR（architecture decision record） | アーキテクチャについての 1 つの決定と、その背景と影響 |

どちらのスキルも最初にドキュメントが必要かどうかを判定し、必要でなければファイルを書かない。

| スキル | 動作 |
|---|---|
| `/atdd-kit-upstream:prd <依頼>` | 依頼に PRD が必要かどうかを判定する。必要なときは 1 回に 1 つずつ質問し、PRD を `docs/issues/<Issue の番号>/prd.md` に書く。 |
| `/atdd-kit-upstream:design-doc <タスク>` | タスクに設計の記録が必要かどうかを判定する。必要なときは Design Doc（`docs/issues/<Issue の番号>/design-doc.md`）か ADR（既定では `docs/adr/`）、またはその両方を書く。 |

次のコマンドでインストールする。

```bash
claude plugin install atdd-kit-upstream@atdd-kit-next
```

## 仕組み

atdd スキルが従う決まりは、理由と出典を付けて [`docs/methodology/`](docs/methodology/README.ja.md) に書いてある。要求の聞き取りや E2E Test（end-to-end test、アプリケーション全体を起動して使うテスト）の作成のように、atdd スキルの前後で使う任意のスキルの決まりは [`docs/optional-skills/`](docs/optional-skills/README.md) にある。任意のスキルのうち、PRD のスキルと、Design Doc と ADR のスキルは `atdd-kit-upstream` に入っている。そのほかの任意のスキルはまだ実装していない。

## ライセンス

ライセンスは MIT License である。全文は `LICENSE` にある。

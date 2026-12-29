# atdd-kit-next

[English](README.md)

atdd-kit-next は Claude Code で受け入れテスト駆動開発（ATDD）を行うためのプラグインを配布するリポジトリである。いま配布しているプラグインは 2 つある。`atdd-kit` は、1 つのコーディングのタスクを、受け入れ基準（AC）を書くところから完了の検査まで進める。`atdd-kit-upstream` は `atdd-kit` の前に使う任意のプラグインで、PRD（要求のドキュメント）、Design Doc（設計のドキュメント）、ADR（アーキテクチャの決定の記録）を書くスキルが入っている。

コーディングエージェントは実装を見てからテストを書くと、コードがすでに行っている動作を確認するだけのテストを書きやすい。そこで `atdd-kit` はテストを実装より先に書かせ、完了をスクリプトで判定する。

## 何ができるか

- タスクを新機能、動作の変更、バグ修正、動作を変えない変更の 4 種類に分類し、種類に合わせて書く AC の量を決める。
- AC を EARS（「WHEN 条件、システムは SHALL 動作」のような決まった文型）で書き、操作の事前条件、事後条件、不変条件を BC（behavior contract）として書く。
- AC ごとに受け入れテストを先に書き、テストが失敗することを記録してから実装する。
- スクリプト `check.sh` が記録とテストの結果から完了を判定する。
- AC と BC を仕様ファイルに保存し、そのファイルから作ったページで、利用者が実装の前に AC と BC を依頼と比較できるようにする。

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

## atdd-kit-upstream

`atdd-kit-upstream` は任意のプラグインで、atdd スキルの前に使うスキルが 2 つ入っている。どちらのスキルも最初に成果物が必要かどうかを判定し、必要でなければファイルを書かない。

| スキル | 動作 |
|---|---|
| `/atdd-kit-upstream:prd <依頼>` | 依頼に PRD が必要かどうかを判定する。必要なときは 1 回に 1 つずつ質問し、問題、ゴール、ノンゴール、起きてはならないこと、未決の点を `specs/<機能>/prd.md` に書く。 |
| `/atdd-kit-upstream:design <タスク>` | タスクに設計の記録が必要かどうかを判定する。必要なときは Design Doc（`specs/<機能>/design-doc.md`）か ADR（既定では `docs/adr/`）、またはその両方を書く。 |

次のコマンドでインストールする。

```bash
claude plugin install atdd-kit-upstream@atdd-kit-next
```

## 仕組み

atdd スキルが従う決まりは、理由と出典を付けて [`docs/methodology/`](docs/methodology/README.ja.md) に書いてある。要求の聞き取りや E2E Test の作成のように、atdd スキルの前後で使う任意のスキルの決まりは [`docs/optional-skills/`](docs/optional-skills/README.md) にある。任意のスキルのうち、PRD のスキルと、Design Doc と ADR のスキルは `atdd-kit-upstream` に入っている。そのほかの任意のスキルはまだ実装していない。

## ライセンス

ライセンスは MIT License である。全文は `LICENSE` にある。


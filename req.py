"""Write the requirements of the Japanese version of one file. usage: req.py <folder> <name> <what the file says>"""
import os, sys
folder, name, claim = sys.argv[1:4]
os.makedirs(f"{folder}/{name}", exist_ok=True)
open(f"{folder}/{name}/要件.md", "w", encoding="utf-8").write(f"""# 要件定義書: ドキュメント `docs/{folder}/{name}.md` の日本語版

## 1. 依頼
英語のドキュメント `docs/{folder}/{name}.md` と同じ内容の日本語版を書く。

## 2. 書く理由
日本語で読む人が、atdd スキルの決まりと、その理由と出典を日本語で確かめられるようにする。

## 3. 公開する場所と読み手
GitHub のリポジトリにあるドキュメント。読み手は、atdd-kit を使う開発者か、この方法論を検討する開発者である。ソフトウェアのテストと Claude Code を知っている。ATDD、EARS、PBT の細かい点は知らないことがある。

## 4. 範囲と範囲外
範囲は、英語版に書いてあることのすべて。範囲外は、英語版に無い説明、例、評価。

## 5. 制約
英語版と同じ構成（見出し、表、箇条書き、コード例、リンク）にする。コード、コマンド、ファイル名、識別子、出典の題名は英語版のままにする。用語は、用語のファイルの日本語版に合わせる。

## 6. 読んだあと
- 英語版と同じ決まり、理由、出典が分かる
- 英語版の同じ箇所を見つけられる

## 7. 書き手の立場
このプロジェクトが、決まりを定めるドキュメントとして書く。

## 8. 言いたいこと
{claim}

## 9. 文章の形
種類: 技術文書（方法論の決まりとその説明）。長さ: 英語版と同じ。媒体: GitHub の Markdown。文体: 文語の常体。表の欄は名詞で終わってよい。
""")

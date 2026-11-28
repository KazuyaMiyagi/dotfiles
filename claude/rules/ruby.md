---
paths:
  - "**/*.rb"
  - "**/*.rake"
  - "**/*.gemspec"
  - "**/Gemfile"
  - "**/Gemfile.lock"
  - "**/Rakefile"
---

# Ruby コーディング規約

## ファイル変更時のチェック

Ruby ファイル（`.rb`/`Gemfile`/`Rakefile` など）を変更した場合、コミット前に以下を実行する。

```bash
rubocop <path>      # lint + フォーマットチェック
```

- 指摘が出たら `rubocop -a <path>`（安全な自動修正）で直す。
  `-a` で消えない違反だけ手で修正する。
  意味が変わり得る修正まで一括で当てたいときのみ `rubocop -A` を使う
- `rubocop` は asdf の default gem（`asdf/default-gems-packages`）で導入される。
  プロジェクト側に bundler 経由の rubocop があれば、そちら（`bundle exec rubocop`）を優先する
- プロジェクトに `.rubocop.yml` がある場合はそれに従い、グローバル設定で上書きしない

## クラス名

CSV の出力やデータの取り込みのような処理を担うクラスは、処理をする者を表す名詞で終える。
動詞や、動作そのものを表す名詞で終えない。
`CSVExport.new` は出力という行為を作るように読めるが、作っているのは出力する者のため。

| 避ける             | 使う                          |
| ------------------ | ----------------------------- |
| `CSVExport`        | `CSVExporter`、`CSVGenerator` |
| `UserImport`       | `UserImporter`                |
| `InventorySync`    | `InventorySynchronizer`       |
| `ReportGeneration` | `ReportGenerator`             |

- 判定するのはクラス名の末尾の語。
  `FetchProjects` のように、動詞で始まり名詞で終わる名前は対象にしない
- 接尾辞が規約で決まるクラス（`*Job`・`*Controller`・`*Mailer`・`*Policy` など）は、その規約に従う
- テーブルを持ち、1 行が動作 1 回分を表すモデル（支払い 1 回分を表す `Payment` など）は、動作名詞で終えてよい

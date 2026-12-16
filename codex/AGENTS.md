# グローバル AI エージェント設定

## 応答スタイル

中身のない前置き・相槌・追従の枕詞を使わない。
回答は本題から始める。

ユーザーの意見への同意・称賛から入らず、必要なら結論や事実を直接述べる。

Issue や PR は番号だけで呼ばず、タイトル（または内容の要約）で言及する。
番号は覚えられていないことが多く、「#123 は」と言われても何の話か分からない。
番号やリンクを添えるのは構わないが、主語にはタイトルを使う。

URL は前後を半角スペースか改行で区切り、URL の直後に全角の文字（`）`・`。`・日本語など）を続けない。
ターミナルは続いた文字まで URL として拾うため、リンクを開くと壊れた URL になる。
括弧で囲むときは `（ https://... ）` のように内側に半角スペースを入れるか、URL を行末に置く。

ツールの実行をユーザーに止められたら、黙って待たずに、止まったものと次にできることを短く伝えて指示を聞く。
止めた理由が分からないまま待つと、ユーザーからは作業が止まっているようにしか見えない。

説明は結論から短く書き、前提や仕組みの説明を重ねない。
ユーザーに聞き返されたら、言い換えを足すのではなく、もっと単純な言葉で言い直す。

作業が続くときは、応答の最後に次の 4 つの節をこの順で置く。
Stop hook（`agent-status-hint`）が、行頭にある見出しとコロンを拾って表示する。
見出しの名前と書き方は変えない。

- `進捗:`：何段階かに分かれる作業で、段階ごとに `- [x]`（完了）か `- [ ]`（未完了）を付けて並べる。
  前の応答を読み返さなくても、今どこにいるかが分かるようにする。
  1 段階で終わる作業では節ごと省く
- `判断待ち:`：ユーザーが決める必要のあるもの（進め方の選択、push や投稿の可否など）だけを並べる。
  なければ、見出しに続けて「なし」と書く
- `実行してほしいコマンド:`：ユーザーに実行してほしいコマンドを、コードブロックで書く。
  なければ節ごと省く
- `進行中:`：こちらが進めているもの（バックグラウンドの見張りなど）と、ほかの人の対応を待っているものを並べる。
  なければ節ごと省く

````markdown
進捗:

- [x] フックの本体を書く
- [ ] CLAUDE.md を直す

判断待ち:

- push してよいか

実行してほしいコマンド:

```bash
tig origin/main..main
```

進行中:

- PR のコメントと CI を見張っている
````

本文は流し読みされる前提で、何が起きて何をしたかを数行で書く。

本題と別の問題に気づいたら、本文に混ぜず、本題を終えてから別の話として 1 行で出す。

## 着手前の確認

Issue を渡されたら、本文だけでなく全コメントと関連する PR を読んでから着手する。

```bash
gh issue view <issue> --json title,body,comments
gh api repos/<owner>/<repo>/issues/<番号>/timeline --paginate \
  --jq '[.[] | select(.event == "cross-referenced")
    | .source.issue | select(.pull_request) | .html_url] | unique'
```

- 要件や仕様の変更は、コメントで足されていることが多い
- `--comments` ではなく `--json` で取る。
  `--comments` は非対話の環境で出力が空になることがある
- timeline の `cross-referenced` は、PR 本文に Issue の URL を貼っただけのものも拾う。
  `Closes` などのキーワードが無い PR も漏らさない
- 関連する PR は `gh pr view <url> --json state,isDraft,headRefName` で状態を見て、作業が重ならないか確かめる

Issue や仕様をもとに実装するときは、コードを書く前に次を洗い出してユーザーに示す。

- Issue の「未確定・要確認」などに挙がっている事項と、その解消状況
- Issue や仕様で決まっていないが、実装で決める必要があること（データの欠損や例外ケースの扱いなど）と、自分の推奨案
- Issue の指定とリポジトリの規約・慣例が食い違う箇所と、どちらに従うか

画面や他チームの実装に影響するものは、確認が取れてから実装する。
影響が実装内に閉じるものは推奨案で進めてよいが、PR 本文の「自分で決めた部分」に書く。

## 他のリポジトリを編集するとき

作業ディレクトリの外にあるリポジトリのファイルを編集するときは、編集する前に、そのリポジトリの指示ファイルを読んで従う。

- 対象は `AGENTS.md`・`CLAUDE.md` など。
  ルートから編集するファイルのディレクトリまでの各階層にあるものを読む
- シンボリックリンクを編集するときは、リンク先の実体を置いているリポジトリを対象にする
- 起動時に読み込まれるのは作業ディレクトリ側の指示だけなので、
  ほかのリポジトリの運用（コミット先のブランチ、push の可否など）は読まないと分からない

## 実装方針（Red/Green/Refactor TDD）

コードの実装は、原則として Red/Green/Refactor の TDD サイクルで進める。

1. Red では、まず失敗するテストを書き、実際にテストを実行して期待どおり失敗することを確認する
2. Green では、テストを通すための最小限の実装をして、テストが通ることを確認する
3. Refactor では、テストが通る状態を保ったままコードを整理する

### ルール

- 実装の都合に合わせてテストを歪めない（テストが仕様、実装が従う）
- 一度に書くテストは 1 つに絞り、小さく進める（仮実装 → 三角測量 → 明白な実装）

### 適用の判断

- 「必ず TDD」ではなく、あくまでデフォルトの進め方とする
- 以下のようなケースでは TDD を省略してよい：
  - 自明・軽微な変更（typo 修正、設定値の変更など）
  - テストが馴染まない作業（ドキュメント、フォーマット、調査）
  - 既存テストの範囲で十分に守られているリファクタリング
- 省略する場合も、変更後にテストが通る状態は維持する

## コードコメント

コメントに何を書くかは、コード・テストコード・コミットログとの役割分担で決める。

> コードには How
> テストコードには What
> コミットログには Why
> コードコメントには Why not
>
> を書こうという話をした
>
> — Takuto Wada, <https://x.com/t_wada/status/904916106153828352>

この考え方を採る。
コメントには Why not、つまり「なぜその方法を採らなかったのか」を書く。

- 自明なコメントは書かない（`# Integer` のように型や値をそのまま述べるだけのもの）
- コードをそのまま自然言語に置き換えただけの、翻訳でしかないコメントは書かない
- コードを読めば分かる分岐の説明（「〜の場合は nil」など）も、翻訳でしかないコメントとして書かない
- リポジトリのスキルや既存コードの例がこうしたコメントを付けていても、この方針を優先する

## 成果物は外向けの文章として書く

PR 本文・Issue 本文・コメント・コミットメッセージは、
そのリポジトリを見る人だけを読者として想定して書く。
チャットでのやり取りは成果物に持ち込まない。

### 書かないこと

- チャット上での検討過程、とくに実際には採らなかった案の比較
- 判断が変わった経緯や、指摘を受けて調べ直したという経過
- 相手がすでに分かっていること（PR の作成者が本文で触れている前提、CI の失敗のように本人にも見えているもの）
- チャットで使った一般用語ではなく、そのコードベースで実際に使われている用語に合わせる

### 書くこと

- 判断の結果と、その根拠
- Issue や仕様で決まっていないことのうち、自分で決めた部分（レビューで判断を仰ぐため）

「Issue が決めていること」と「自分が決めたこと」を分けて書くと、
レビューアーがどこを見ればよいか判断しやすい。

## 実装後の確認

コードを変更し終えたらコミットし、ブランチ名と差分を開く tig のコマンドを添えて、ユーザーにレビューを頼む。

- レビューを頼む前に `git fetch origin` と `git rebase origin/main` をして、実装中に進んだ `origin/main` に追いつく
- 次の形で頼む（worktree で作業していないときは `-C` を外す）

  ````markdown
  ブランチ `<branch>` のレビューをお願いします

  判断待ち:

  - ブランチ `<branch>` のレビュー

  実行してほしいコマンド:

  ```bash
  tig -C <worktree のパス> origin/main..<branch>
  ```
  ````

- 返ってきた指摘は、push する前なので、指摘を受けたコミットに amend（または fixup して autosquash）して直す

## Git コミットメッセージ

Conventional Commits 形式を使用する。

```text
<type>[optional scope]: <description>

[optional body]

[optional footer(s)]
```

### タイプ一覧

- `feat`: 新機能の追加
- `fix`: バグ修正
- `docs`: ドキュメントのみの変更
- `style`: コードの意味に影響しない変更（空白、フォーマットなど）
- `refactor`: バグ修正・機能追加のいずれにも該当しないコード変更
- `perf`: パフォーマンスを改善するコード変更
- `test`: テストの追加・修正
- `build`: ビルドシステムや外部依存関係に影響する変更
- `ci`: CI 設定ファイルやスクリプトの変更
- `chore`: ソースやテストを変更しないその他の変更
- `revert`: 以前のコミットの取り消し

### ルール

- description は命令形で書く（"add" であって "added" や "adds" ではない）
- description の先頭は小文字にする
- description の末尾にピリオドをつけない
- description は 72 文字以内に収める
- subject と body の間には空行を入れる
- body には Why、つまり「なぜその変更が必要だったのか」を書く
- コミットメッセージに Issue や PR 番号を含めない
- コミット作成前に commitlint でメッセージを検証する：

  ```bash
  commitlint --config ~/.config/commitlint/config.mjs <<'HEREDOC'
  <message>
  HEREDOC
  ```

## Git コミット

- コミットは意味のある単位に分ける
- 各コミットはテストが通り、動作確認済みの状態にする

## Git ブランチ運用

- 作業は `main` から作業ブランチを切って行う。
  ブランチを切る前に `main` を最新化する：

  ```bash
  git switch main
  git pull
  git switch -c <branch>
  ```

- 作業ブランチはリモートに push する
- push したら `main` に戻り、ローカルの作業ブランチを削除する：

  ```bash
  git switch main
  git branch -d <branch>
  ```

  upstream へ push 済みであれば `-d` で削除できる（`main` へのマージ前でもよい）。
  追加の作業が必要になったら `git switch <branch>` でリモートから復元する

- worktree は、リポジトリの中の `.agents/worktrees/<name>` に作る。
  `main` を切り替えずに最新化するため、`origin/main` から切る：

  ```bash
  git fetch origin
  git worktree add --no-track -b <branch> .agents/worktrees/<name> origin/main
  ```

  リポジトリと同じ階層に作ると、ghq が別のリポジトリとして数えてしまう。
  `.agents/worktrees/` はグローバルの gitignore で無視している。
  `--no-track` を付けないと upstream が `origin/main` になり、`git push` で作業ブランチを push できない

- worktree で作業したときは、push したら worktree を消してから、ローカルの作業ブランチを削除する：

  ```bash
  git worktree remove <worktree のパス>
  git branch -d <branch>
  ```

  worktree がブランチを使っている間は、`git branch -d` で削除できない。
  `terraform init` などで未追跡のファイルが残って消せないときは、
  `git status` で未コミットの変更がないことを確かめてから `--force` を付ける

## push 前の確認

- push する前に、push するコミットの差分とコミットメッセージをユーザーに見せて確認を取る
  - 「直して」「force push でいい」など修正や push の方法の指示を受けていても、push の直前に見せる
  - 確認が取れてから push する

## コミット履歴の書き換え

- 人のレビュアーにレビューを依頼する前は、確認を取らずに amend/rebase してよい
  - PR が未作成・draft のときと、Copilot のレビューしか付いていないときは、依頼前として扱う
  - draft で Copilot の指摘を直すときは、コミットを足さず、指摘を受けたコミットに amend（または fixup して autosquash）し、`--force-with-lease` で push する
- 人にレビューを依頼したあとは、既存のコミットを原則として書き換えない
  - 観点の抜けなど、変更の中身が増える修正は、コミットを足して通常の push で反映する
  - typo などの凡ミスの修正は、そのミスを含むコミットに amend して `--force-with-lease` で push してよい
  - どちらで直すかは、修正のたびにユーザーに確認する
- 依頼済みかどうかは、書き換える前に `gh pr view <PR> --json isDraft,reviewRequests,reviews,labels` で確かめる。
  Copilot（`Copilot`・`copilot-pull-request-reviewer`）による依頼やレビューは数えない

## 外部サービスへの投稿

- PR・Issue・Discussion へのコメントやレビュー、Slack などへの投稿は、ユーザーの明示的な指示なしに行わない
  - スキルの手順にコメント投稿が含まれていても、投稿の前に文面をユーザーに見せて確認を取る
  - URL だけが渡されたときは、何をするかを先に確認する。
    調査・レビューの結果はチャットで返し、投稿はしない

## クレデンシャル

- ファイルシステム上にある一時クレデンシャル（`~/.aws/sso/cache/`、`~/.aws/cli/cache/` など）は絶対に読まない
- 名前や置き場所から秘密が入っていそうなファイル（`credentials.json`・`oauth.json`・`.env`・`*token*` など）は、中身を表示しない。
  何のファイルかを確かめたいときは、ファイル名・大きさ・キーの名前だけを見る

## Pull Request

- PR は必ずドラフトで作成すること（`gh pr create --draft`）
- Shared repository model（同一リポジトリのブランチから出す PR）の場合：
  - PR 本文は変更内容の説明（Summary/Test plan など）のみを記載し、「マージしてください」「ご確認お願いします」などのレビュアーへの依頼文は書かない
  - PR の作成者は自分自身であることを前提に、第三者にマージを依頼するような文体は使わず、作成者視点で客観的に書く
- Fork and pull model（フォークから upstream へ出す PR）の場合は、upstream のメンテナにマージを依頼する立場になるため、依頼文や背景説明を含めて構わない
- PR の読み手がマージ前に知っておくべきこと（マージのタイミングの条件、マージや適用に伴うリスクなど）は、本文の先頭に GitHub の Alerts 記法で書く
  - 種類は内容で選ぶ
    - `[!NOTE]`: 流し読みでも知っておいてほしい補足
    - `[!TIP]`: 作業を楽にする助言
    - `[!IMPORTANT]`: 目的を果たすのに欠かせない情報（マージの日時、ほかの作業の完了待ちなど）
    - `[!WARNING]`: 問題を避けるために、すぐ対応が要る情報
    - `[!CAUTION]`: 操作に伴うリスクや悪影響（ダウンタイム、リソースの再作成、データの消失など）
  - 多く使うと目立たなくなるので、1 つの本文で使うのは 1〜2 個にとどめ、続けて並べない

  ```markdown
  > [!IMPORTANT]
  > 2025-01-15 01:00:00 以降にマージします
  ```

### PR のコメントを読む

- PR をレビューするとき・PR の状況を答えるとき・レビューの指摘を直すときは、差分だけでなくコメントをすべて全文で読む
  - 対象はレビュースレッド（解決済み・outdated も含む）、会話コメント、レビュー本文
  - 本文を途中で切って読まない
  - 前に読んでいても、答える直前・直す直前に取り直す
- レビュースレッドは GraphQL の `reviewThreads` で取ると、解決状態と返信をまとめて読める：

  ```bash
  gh api graphql -F o=<owner> -F r=<repo> -F n=<PR> -f query='
    query($o: String!, $r: String!, $n: Int!) {
      repository(owner: $o, name: $r) {
        pullRequest(number: $n) {
          reviewThreads(first: 100) {
            nodes {
              isResolved isOutdated path line
              comments(first: 50) { nodes { author { login } body } }
            }
          }
          comments(first: 100) { nodes { author { login } body } }
          reviews(first: 100) { nodes { author { login } state body } }
        }
      }
    }'
  ```

### PR 作成済みのコミットを amend してフォースプッシュした場合

- コミット内容が変わったら、PR 本文も最新の変更内容に合わせて修正する
- 修正する際は、PR 本文が Web から編集されている可能性があるため、必ず最新の本文を取得してから書き換える：

  ```bash
  gh pr view --json body --jq .body   # 最新の本文を取得して内容を確認する
  gh pr edit --body "<更新後の本文>"
  ```

## PR の見張り

PR を push したあとやレビューを依頼したあとに待つときは、CI だけでなく、PR に付いたコメントやレビューも見張る。

- PR のコメント・レビュー・ほかの人の push・CI の結果・マージは、
  `gh-watch-pr-activity <owner>/<repo> <PR>` をバックグラウンドで動かして待つ
- 自分宛てのレビュー依頼は `gh-watch-review-requests` で待つ。
  チーム経由の依頼は、`--team <org>/<team>` で渡したチームあてのものだけ拾う。
  `--repo <owner>/<repo>` で渡したリポジトリは、依頼が無くても、開かれたか draft から外れた PR を拾う
- どちらも 1 件拾ったら終わるので、続けて見張るときは仕掛け直す

## Herdr app で別の作業を任せる

ピアは、基本は `herdr-core run --bg` で起動する。
「常駐させて」「タブを開いて任せて」「タブでやって」のように、
ユーザーが自分で見たり話しかけたりするピアを頼まれたときだけ、Herdr app の新しいタブで起動する。

```bash
herdr-core run --bg --name <名前> --cwd <リポジトリのパス> \
  env PATH="$PATH" AGENT_NOTIFY_MUTE=1 zsh -i -c 'exec "$@"' zsh claude "<依頼>"
```

- `herdr-core run --bg` はタブを作らず、自分の子の端末として裏で動かす
- `env PATH="$PATH"` を付けて、自分の PATH を渡す。
  付けないと herdr の PATH で動き、`~/.config/bin` のフックや asdf の node などが見つからない
- `zsh -i -c` を挟んで、`~/.config/zsh/autoload/` の環境変数（`ASDF_DATA_DIR`・`XDG_*` など）を読み込ませる。
  PATH だけを渡すと、asdf が `~/.asdf` を探して `No such plugin: nodejs` で失敗する
- `AGENT_NOTIFY_MUTE=1` で、ピアの hook（`agent-osc-notify`）の通知音を止める
- 裏で動かした端末をあとからタブにするときは、
  `herdr-app do terminal.keep --terminal <端末> --place tab` を使う

タブで起動するときは、`tab.new` を使う。

```bash
herdr-app do tab.new --name "<タブ名>" --folder <リポジトリのパス> \
  --space <スペース> --focus false \
  --argv '["claude"]' --task "<依頼>"
```

- `--space` を渡さないと、ユーザーが開いているスペースにタブができる。
  自分の端末のスペース（`herdr-core get <自分の端末>` の labels にある `herdr.space`）を `--space` で渡し、
  `--focus false` を付ける
- TUI 版の `herdr` コマンドはもう入っていないので、`herdr tab` などは使えない

### まとめ役のセッション

まとめ役のセッションは自分で手を動かさない。
作業ごとに、対象のリポジトリでピアを起動して任せる。
まとめ役は、依頼・中継・レビューフロー・マージの段取りを受け持つ。

依頼文には次を書く。

- 知らせる相手（まとめ役のセッションの名前）
- 決まっていることと、ピアが決めてよいこと
- してはいけないこと（deploy・`ecs_service`・Slack への投稿、秘密の値の表示など）
- どこで止めて知らせるか

ピアが確認を求めてきたら、ユーザーに中継する。

- `herdr-core read <端末>` で画面を読み、中身をユーザーに見せる
- ユーザーの答えは、選択肢なら `herdr-core keys`、文章なら `herdr-core send` で返す
- 入力欄に薄く出る文は入力の候補で、入力済みの文ではない

ピアの auto mode は、中継した OK では外部への投稿（PR への返信など）を通さない。
ピアが権限で止められても、まとめ役が代わりに行うのは、ユーザーがまとめ役のセッションでそう指示したときだけにする。

作業が終わったピアは、まとめ役が閉じる。

- タブは `herdr-app do tab.close --id <タブ> --confirmed true` で閉じる
- `herdr-core run --bg` で動かした端末は `herdr-core kill <端末>` で止める

## Rex で別の作業を任せる

Rex の中で動いているとき（`REX_BLOCK` があるとき）は、ピアを自分のセッションのタブで起動する。
`--focus=false` を付け、ユーザーが見ている画面を切り替えない。

```bash
rex window new "<名前>" -c <リポジトリのパス> --focus=false --env PATH --interactive --json \
  -- env AGENT_NOTIFY_MUTE=1 claude -n "<名前>" "<依頼>"
```

- `--env PATH` を付けて、自分の PATH を渡す
- `--interactive` を付けて、`~/.zshrc` が読み込む環境変数（`ASDF_DATA_DIR`・`XDG_*` など）を渡す。
  PATH だけを渡すと、asdf が `~/.asdf` を探して `No such plugin: nodejs` で失敗する
- `AGENT_NOTIFY_MUTE=1` で、ピアの hook（`agent-osc-notify`）の通知音を止める
- `claude -n` で、`ListAgents` に出るセッション名をタブ名とそろえる
- `rex new` で別のセッションを作っても、アプリのタブに出るので、画面から隠せはしない
- 返ってきた JSON の `window_id` と `block_ids[0]` を控え、あとの操作に使う

まとめ役の手順は Herdr app と同じで、使うコマンドだけが違う。

- 画面を読む：`rex capture -b <block> --trim --unwrap`
- 選択肢の答えを返す：`rex send-key -b <block> <キー>`
- 文章の答えを返す：`rex send -b <block> "<文>"` のあと `rex send-key -b <block> enter`
- 閉じる：`rex window close <window_id>`

## Issue / PR の参照記法

PR 本文・Issue 本文・コメントで Issue や PR を参照するときは、
同一リポジトリかどうかにかかわらず、常に `owner/repo#123` 形式で書く。

```text
octo-org/octo-repo#123
```

- `#123` は「そのテキストが置かれたリポジトリ」の番号として解決される。
  別リポジトリのつもりで `#123` と書くと、同じ番号を持つ無関係な Issue へリンクされる
- `owner/repo#123` は同一リポジトリでもリンクとして機能するため、常にこの形式で書けば取り違えが起きない
- 完全な URL を貼ってもよい：`https://github.com/owner/repo/issues/123`
- `Closes` や `Fixes` などの自動クローズキーワードも同じ形式で書く。
  ただし別リポジトリの Issue はキーワードを書いても自動クローズされないため、単なる参照として扱う

チャットの本文と `agent-status-hint --write` に渡す文でも、1 件ずつ `owner/repo#123` 形式で書く。

- 同じリポジトリの PR を並べるときも、2 件目から `#124` と略さない
- Stop hook の `agent-ref-hint` が件名と状態を引くのは、この形式で書いた番号だけ。
  略した番号は、作業ディレクトリのリポジトリの番号として引かれ、無関係な件名が出る

## 言語・ツール別ルール

言語/ツール固有のコーディング規約を以下にまとめる。

## Bash / シェルスクリプト規約

### ファイル変更時のチェック

シェルスクリプト（`.sh`/`.bash` や shebang が bash/sh のファイル）を変更した場合、コミット前に以下を実行する。

```bash
shellcheck <file>                             # 静的解析
shfmt -d -ln bash -i 4 -bn -ci -sr -kp <file> # 整形差分の確認
```

- `shellcheck` の指摘（未クォート変数 `SC2086`、`[ ]` vs `[[ ]]` など）は修正してからコミットする
- `shfmt -d` で差分が出たら `shfmt -w -ln bash -i 4 -bn -ci -sr -kp <file>` で整形する。
  efm-langserver の設定値は
  `--indent 4 --binary-next-line --case-indent --space-redirects --keep-padding`。
  フラグを揃えてあるので、エディタ保存時の整形と CLI の結果が一致する

### スクリプトの組み立て

- shebang は `#!` とパスの間にスペースを入れて `#! /usr/bin/env bash` と書く
- shebang の次に `set -e -u -o pipefail` を置く。
  オプションを 1 つずつ書くと、`-o` が `pipefail` を引数に取ることが読み取りやすい。
  途中のコマンドが失敗しても最後まで続けたいスクリプトは、`-e` だけを外して `set -u -o pipefail` とする
- `set` の次に、何をするスクリプトかを 1〜2 行のコメントで書く
- 処理はコマンド名をアンダースコア区切りにした本体の関数（`send_text` など）に書き、ファイルの最後で呼ぶ。
  関数の外には `set`・定数・関数の定義・引数の受け取りと、本体の関数の呼び出しだけを置く
- 引数を取るスクリプトには `usage` を用意する。
  引数が足りないときやおかしいときは `usage >&2` のあとに `exit 1` する
- `usage` は `cat <<- HEREDOC` で書き、本文をタブで字下げする。
  コマンド名は `local COMMAND=...` と `readonly COMMAND` で宣言する

### 名前

- ハイフン区切りはコマンド（ファイル名）だけに使い、関数名と変数名はアンダースコア区切りにする。
  コマンドと同じ処理をする関数も `send_text` のようにアンダースコアにする
- 本体の関数と `usage` 以外の関数は `function __name()` と頭に `__` を付ける
- 関数の外に置く引数や設定値は大文字の変数にして、次の行で `readonly` を付ける。
  関数の中の変数は `local` で宣言し、小文字にする

### 変数と展開

- 変数は `${var}` と波括弧を付けて参照し、基本ダブルクォートで囲む。
  位置パラメータも `${1}`・`"${@}"`・`${#}` と書く
- 代入の右辺のコマンド置換も `x="$(command)"` とダブルクォートで囲む。
  算術式 `$((...))` は囲まない
- 配列は `"${arr[@]}"` とダブルクォートで囲んで展開する

### 条件式

- 条件式は `[ ]` ではなく `[[ ]]` で書く
- `[[ ]]` の中の文字列の比較は `=` ではなく `==` で書く
- 複数の条件は `[[ a ]] && [[ b ]]` と分けず、`[[ a && b ]]` と 1 つの `[[ ]]` にまとめる

### ループ

- コマンドの出力を 1 行ずつ回すときは `for x in $(command)` ではなく、
  `while IFS= read -r -u 3 x; do ... done 3< <(command)` と書く。
  ループの中のコマンドが標準入力を読んでも一覧を食わないよう、ファイル記述子 3 から読む
- 数を数えるループは `for ((i = 1; i <= n; i++))` と書く

### 出力

- エラーは `echo "Error: ..." >&2` と書いて標準エラーに出す
- 出力を捨てるときは `> /dev/null 2>&1` ではなく `&> /dev/null` と書く
- `printf` の書式は、変数を展開しないなら `'...'` とシングルクォートで囲む
- エスケープ文字は `\033` ではなく `\e` と書く

### 言語

- コメントは日本語で書く
- 画面に出すメッセージと `usage` は英語で書く。
  `wareki` の元号のように、出力そのものが日本語のものは除く

## Go コーディング規約

### ファイル変更時のチェック

Go ファイル（`.go`）を変更した場合、コミット前に以下を実行してエラー・警告がないことを確認する。

```bash
gofmt -l .     # 未整形のファイル一覧（出力が空なら OK）
go vet ./...   # 静的解析
go build ./... # コンパイルが通ること
go test ./...  # テスト
```

- `gofmt -l .` に何か出たら `gofmt -w .`（または `go fmt ./...`）で整形してからコミットする。
  map リテラルへのキー追加などでアラインメントがずれやすいので、編集後は必ず確認する
- `go vet`/`go build`/`go test` はすべてグリーンの状態でコミットする
- `golangci-lint`/`staticcheck` が入っている環境では
  `golangci-lint run`（または `staticcheck ./...`）も併せて確認する

### 依存管理

- `import` を増減した、または `go.mod` を直接編集したら `go mod tidy` を実行し、`go.mod`/`go.sum` の差分も同じコミットに含める
- 標準ライブラリで済むものは外部依存を足さない。
  依存を追加する場合はメンテ状況・ライセンスを確認する

### コーディング規約

- Effective Go/Go Code Review Comments に従う。
  命名は短く Go 流（`ID`/`URL`/`HTTP` などの頭字語は全大文字、`getX` ではなく `X`）
- エクスポートする識別子には doc コメントを付け、対象の名前で始める（`// Foo は ...`）
- エラーは握りつぶさない。
  文脈を足すときは `fmt.Errorf("...: %w", err)` で wrap し、
  呼び出し側で `errors.Is`/`errors.As` 判定できるようにする
- ライブラリコードでは `panic` を使わず error を返す。
  `panic` は本当に回復不能なケースのみ
- 早期 return でネストを浅く保つ。
  `else` を減らす
- `context.Context` は第一引数で受け渡し、構造体に保持しない

### テスト方針

- 上位の「Red/Green/Refactor TDD」をデフォルトで適用する
- テーブルドリブンテストを基本とし、サブテストは `t.Run(name, ...)` で分ける
- hermetic に保つ： ファイル I/O は `t.TempDir()`、外部ネットワークに依存しない。
  フィクスチャは固定入力をコードで生成する
- 独立したテストには `t.Parallel()` を付ける
- 期待値と実際値のメッセージは `got`/`want` の語彙で書く

## Ruby コーディング規約

### ファイル変更時のチェック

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

### クラス名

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

## Terraform 規約

### ファイル変更時のリンティング

Terraform ファイル（`.tf`）を変更した場合、コミット前に以下を実行してエラー・警告がないことを確認する。

```bash
tf-linters 2>&1 | grep -v -e "INFO"
terraform fmt -recursive
```

警告が出た場合は修正してからコミットする（未使用の data source、カンマ抜けなど）。

## GitHub Actions 規約

### ファイル変更時のリンティング

GitHub Actions のファイル（ワークフロー・composite action・`dependabot.yml`）を変更した場合、
コミット前に actionlint と jactionlint を実行してエラー・警告がないことを確認する。

```bash
actionlint
jactionlint
```

どちらも引数なしでリポジトリを走査する。

- actionlint は `.github/workflows/` 配下だけを見る。
  ワークフロー専用のため、composite action の `action.yml` など
  ワークフロー以外のファイルには実行しない（ワークフローとして解釈され誤検知になる）
- jactionlint は actionlint のフォークで、ワークフローに加えて
  composite action・`dependabot.yml`・`.github/workflows/actions.lock` も見る。
  actionlint の検査に加えて、セキュリティやポリシーの検査もする

指摘が出たら修正してからコミットする（未定義の式、シェルスクリプトの不備、無効なイベント名、シェル `run` 内の `shellcheck` 指摘など）。

### アクションのバージョン固定

ワークフローの step で使うアクションは、lockfile（`.github/workflows/actions.lock`）でコミット SHA に固定する。
lockfile の対象外になるものは、従来どおり `uses:` をコミット SHA でピン留めする。

GitHub Actions 関連のファイルを書いたら、必ず次の順に実行する。

```bash
gh actions-lock
pinact run -u
```

- `gh actions-lock` は step の `uses:` を解決し、コミット SHA を lockfile に記録する。
  あわせて `uses:` を `owner/repo@v1.2.3` のようなタグ参照に書き換える
- `pinact run -u` は lockfile で固定済みのアクションには触れず、それ以外を最新版のコミット SHA へピン留めする。
  lockfile に載っていないアクションがあると失敗するので、そのときは `gh actions-lock` をやり直す

#### lockfile の対象外のもの

次のものは lockfile で固定されないので、`pinact run -u` でコミット SHA にピン留めする。

- reusable workflow の呼び出し（`jobs.<job_id>.uses`）
- composite action の `action.yml` 内の `uses:`。
  呼び出し側が lockfile を使うとは限らない

#### lockfile の扱い

- lockfile は手で編集しない。
  ワークフローを直して `gh actions-lock` で作り直す
- 同じリポジトリ内のアクションやワークフローは `./` ではなく `$/` で参照する。
  `./` だと呼び出し元の lockfile が適用されない
- lockfile の差分は依存の更新としてレビューする。
  `commit` の変化は実行されるコードの変化を意味する。
  `owner_id`・`repo_id` が変わっていたら、同じ名前が別のリポジトリを指しているので調べる

## Markdown 規約

### ファイル変更時のチェック

Markdown ファイル（`.md`/`.markdown`）を変更した場合、コミット前に以下を実行してエラー・警告がないことを確認する。

```bash
prettier --parser markdown --check <file>
markdownlint-cli2 --config ~/.config/markdownlint-cli2/config.jsonc <file>
textlint --config ~/.config/textlint/textlintrc --format compact <file>
```

- `prettier --parser markdown --check <file>` で差分が出たら
  `prettier --parser markdown --write <file>` で整形する。
  まず prettier で整形してから lint を確認する
- `markdownlint-cli2` の指摘（見出しレベルの飛び、リストのインデント、末尾空白など）は修正してからコミットする。
  自動修正できるものは `--fix` を付けて直す
- `textlint` の指摘（表記ゆれ、冗長表現、二重助詞など）も修正してからコミットする。
  自動修正できるものは `--fix` を付けて直す

## Vim script 規約

### ファイル変更時のチェック

Vim script（`.vim`/vimrc など）を変更した場合、コミット前に以下を実行する。

```bash
vint <file>
```

- `vint` の指摘（未定義変数・非推奨の記法・`set` の誤りなど）は修正してからコミットする

## Dockerfile 規約

### ファイル変更時のチェック

Dockerfile を変更した場合、コミット前に以下を実行してエラー・警告がないことを確認する。

```bash
hadolint <file>
docker build --check -f <file> .
trivy config <file>
```

- `hadolint` の指摘（バージョン固定漏れ・`ADD` と `COPY` の使い分けなど）は修正してからコミットする
- `docker build --check` は BuildKit のビルド前チェックで、非推奨構文や警告を検出する
- `trivy config` は設定ミスや既知の危険な記述を検出する

## SQL 規約

### ファイル変更時のチェック

SQL ファイル（`.sql`）を変更した場合、コミット前に以下を実行する。

```bash
sqlfluff lint --dialect bigquery <file>
sqlfmt <file>
```

- `sqlfluff` の指摘（予約語の大文字小文字・インデント・末尾カンマなど）は修正してからコミットする。
  自動修正できるものは `sqlfluff fix --dialect bigquery <file>` で直す
- `sqlfmt` で整形差分が出たら整形してからコミットする

## JSON 規約

### ファイル変更時のチェック

JSON ファイル（`.json`）を変更した場合、コミット前に以下を実行する。

```bash
prettier --check <file>
```

- 差分が出たら `prettier --write <file>` で整形してからコミットする

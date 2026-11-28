# install.sh を mise bootstrap に置き換える設計

- 日付: 2026-11-28
- 対象リポジトリ: takaheraw/dotfiles（public）
- 前提バージョン: mise 2026.11.14

## 意図と背景

`install.sh` は、Homebrew、mise、sheldon のインストール、シンボリックリンクの作成、`mise install`、skills のインストール、壊れたリンクの削除を、上から順に命令として書いたスクリプトである。既にある場合はスキップする、といった判定もスクリプトの中に自分で書いている。

mise には `mise bootstrap` という機能がある。マシンのあるべき状態を `mise.toml` に宣言しておくと、現状との差分だけを適用する。これを使えば、手続きを書いたスクリプトを宣言的な設定に置き換えられ、管理がシンプルになる。これが今回の目的である。

## ゴール

1. 何もない Mac で、Homebrew の手動インストールと次の 2 コマンドを実行すると、今の `install.sh` 実行後と同じ環境になる。

   ```sh
   curl -fsSL https://mise.run | sh
   ~/.local/bin/mise bootstrap --from https://github.com/takaheraw/dotfiles.git \
     --from-dir ~/ghq/github.com/takaheraw/dotfiles --config-dir .config/mise
   ```

2. 今使っている Mac を、既存の環境を失わずに新しい構成へ移行できる（フェーズ 1）。
3. フェーズ 1 のあと、今の Mac をわざと何もない状態に近づけてからゴール 1 の手順を実行し、成功する（フェーズ 2）。
4. フェーズ 2 が成功したら、`install.sh` を削除し、CLAUDE.md と README を新しい手順に更新する。
5. `mise bootstrap` を 2 回続けて実行しても、2 回目は何も変更しない（冪等である）。

## 対象外

- アプリ（`brew-cask:`、`mas:`）と macOS の設定（`[bootstrap.settings.macos]`）の管理
- skills の配布方法の再設計（TODO。今の仕組みをそのまま移す）
- 次の改善候補（別の作業で扱う）
  - eza の backend 変更
  - `tool_update.global_auto`、`auto_update`
  - `mise.lock`
  - `idiomatic_version_file_enable_tools`
  - `~/.claude/settings.json` の `merge = true` 化
  - Claude Code の SessionStart フック
  - `disable_backends`
  - npm のツールを aqua に移すこと
- Homebrew 本体の廃止

## 絶対に避けること

- 既存の設定ファイルや秘密情報（`~/.zshrc.local`、`~/.zshenv.local`、`~/.ssh`）を、バックアップなしに失うこと
- 今の Mac で `--force`、`--force-dotfiles`、`mise bootstrap packages prune` を使うこと。衝突したら止まる動きに任せ、1 件ずつ手で解決する。
- 秘密情報をリポジトリにコミットすること
- master に直接コミットすること。作業は feature ブランチで行い、PR を経由する。

## 制約

- Homebrew は残す。`.zshrc` の `brew shellenv` と、brew で入れている CLI（git、curl、awscli など）はそのまま使う。
- mise は mise.run 版（`~/.local/bin/mise`）に統一する。`.zshenv` がすでに `~/.local/bin` を PATH に追加している。ただし、`.zshrc` の `brew shellenv` が `/opt/homebrew/bin` を先頭に追加するので、brew 版の mise は必ずアンインストールする。
- `[bootstrap.mise_shell_activate]` は使わない。シンボリックリンクの `~/.zshrc` への書き込みを mise が拒否することを確認済みで、そもそも `.zshrc` に activate の行が書いてある。
- `~/.config/mise` は `--config-dir` によって、ディレクトリごとリポジトリの `.config/mise` へのリンクになる。今の Mac は `~/.config/mise` が実ディレクトリなので、移行時に退避する必要がある。
- `.gitignore` の `*.local` と、`.zshrc.local` などの秘密情報の運用は変えない。
- clone の中に gitignore されたファイルとして置かれている、マシン固有の中身がある。`.config/git/config_work`、`.agents/`（find-skills、yomiyasu、`.skill-lock.json`）、`.claude/settings.local.json` の 3 つで、clone し直すと消える。リンクをリンクのまま保存する tar では、中身は保存されない。

## 検討した方式

| 方式 | 内容 | 長所 | 短所 |
|---|---|---|---|
| **A（採用）** `--from` と `--config-dir` | リポジトリの `.config/mise/config.toml` をグローバル設定として扱い、`[dotfiles]`、`[tools]`、`[tasks.bootstrap]` を書く。初回は `--from` で clone とリンクを同時に行う。 | スクリプトが不要。mise 公式のレイアウトにそのまま合う。2 回目以降は `mise bootstrap --update` だけで済む。 | `~/.config/mise` がディレクトリ単位のリンクになる。今の Mac には移行作業が必要。 |
| B 薄い `bootstrap.sh` と `mise bootstrap` | shibayu36 さんの方式。シェルスクリプトでリンクや前提の準備を行い、残りを bootstrap に任せる。 | 実績がある。細かい制御ができる。 | スクリプトが残り、「install.sh をなくす」という目的から外れる。 |
| C リポジトリ直下の `mise.toml` をプロジェクト設定にする | `mise -C <repo> bootstrap` を実行する。 | グローバル設定を動かさない。 | `mise trust` が必要になる。グローバルな `[tools]` との二重管理になる。 |

A を選んだ理由：リポジトリの構成（`.config/mise/config.toml` がすでにある）がドキュメントの dotfiles checkout レイアウトと一致し、スクリプトを一切残さずに済むため。

## 決まったこと

### 新しいマシンの手順

1. 手動で Homebrew をインストールする（Xcode Command Line Tools も一緒に入る）。
2. `curl -fsSL https://mise.run | sh`
3. `~/.local/bin/mise bootstrap --from https://github.com/takaheraw/dotfiles.git --from-dir ~/ghq/github.com/takaheraw/dotfiles --config-dir .config/mise`
4. 新しいシェルを開く（`exec zsh`）。

### `.config/mise/config.toml` に追加するもの

- `min_version`：bootstrap の dotfiles 機能を使う前提を明示する。値は作業者が決める（2026.11.14 以下で、使う機能が動く版）。
- `[settings] dotfiles.root = "~/ghq/github.com/takaheraw/dotfiles"`
- `[tools]` に `sheldon` を追加する（registry の `aqua:rossmacarthur/sheldon`）。
- `[dotfiles]`：`install.sh` のリンク処理と同じ結果になるようにする。

  | install.sh | `[dotfiles]` |
  |---|---|
  | `.zshrc`、`.zshenv`、`.vimrc` | `symlink`（`{}`） |
  | `.config/{ghostty,git,hunk,sheldon}` をファイル単位で | 各ディレクトリを `symlink-each` |
  | `.config/mise` | 書かない（`--config-dir` がリンクする） |
  | `.zsh/{sync,defer}` をファイル単位で | `symlink-each` |
  | `.claude/{agents,assets,commands,rules,scripts,skills}` をファイル単位で（`dd-*` のようなシンボリックリンクも含む） | 存在するディレクトリを `symlink-each` |
  | `.claude/settings.json` | `symlink`（今回は `merge` にしない） |
  | `.agents` をディレクトリごと | `symlink` |
  | `~/.gitconfig` の退避 | 書かない（何もない Mac には存在しない） |
  | 壊れたリンクの削除 | `symlink-each` の自動削除に任せる |

- `[tasks.bootstrap]`：`install.sh` の次のコマンドを、中身を変えずに移す。tools のステップより後に実行されるので、node と npx が使える。毎回実行されるので、何度実行しても同じ結果になることを確認する。
  - `npx -y skills add datadog-labs/agent-skills --skill dd-pup --skill dd-monitors --skill dd-logs --skill dd-apm --skill dd-docs --full-depth -y`（作業ディレクトリはリポジトリ）
  - `npx -y skills add planetscale/database-skills --skill postgres --full-depth -y`（同上）
  - `playwright-cli install --skills`（同上。コマンドが存在するときだけ実行）
  - 最後に `mise dot apply`（確認を省略するオプション付き）を実行する。**（Claude の判断）** bootstrap は dotfiles のステップ（4）を tools（7）や task（9）より先に実行するため、何もない状態からの 1 回目では、task が生成する `.agents/`、`.claude/skills/dd-*`、`postgres`、`playwright-cli/` がまだ存在せず、リンクできない。task の最後でリンクし直せば、1 回の実行で揃い、2 回目は変更なしで終わる。リンク元が存在しない `[dotfiles]` エントリが、1 回目の実行をエラーで止めずに警告だけで進むかどうかは、要検証 5 で確かめる。

### `config_work` の移動（ユーザーの決定）

- `.config/git/config_work`（仕事用の git ユーザー情報）は、`.zshrc.local` と同じく、リポジトリの外の `~/.config/git/config_work` に実ファイルとして置く。今のリンクを実ファイルに置き換え、clone の中のファイルは削除する。
- `.config/git` を `symlink-each` で扱うときに `config_work` を巻き込まないよう、`exclude` を指定するなどして明示的に外す。
- `.config/git/config` の `includeIf` のパス（`~/.config/git/config_work`）は変わらないので、そのままでよい。
- 新しいマシンでは、`config_work` は手で作成する。README の手順にその旨を書く。

### `.zshrc` の変更

- sheldon がないときに curl でインストールする処理を削除する。sheldon は mise が管理するようになり、`mise activate` のあとに `sheldon source` が実行されるので問題ない。
- `brew shellenv` と `mise activate` の行はそのまま残す。

### 片付け

- リポジトリ直下の、dry-run の試験用に作った `mise.toml` を削除する。
- 未コミットの変更（`.claude/settings.json`、`.config/git/ignore`、`.zshrc`、`skills-lock.json`）と未追跡の `eMudhra.md` は、作業を始める前に、コミットするか退避するかをユーザーと決める。

## 安全策と進め方

### PR の分け方（Claude の判断）

`--from` はブランチを指定しないと既定ブランチ（master）を clone する。手順書のコマンドと実際に試すコマンドを一致させるため、次の順に進める。

1. PR 1：新しい設定、`.zshrc` の変更、`config_work` の移動。`install.sh` は残す。フェーズ 1 の成功を確認してからマージする。
2. フェーズ 2 を master に対して実行する。
3. PR 2：`install.sh` を削除し、CLAUDE.md と README を更新する。

### 共通

- feature ブランチで作業する。`install.sh` は、フェーズ 2 が成功するまで削除しない。
- 適用は必ず次の順に行う。
  1. `mise bootstrap --dry-run`、`mise dot status`、`mise dot diff` で差分を確認する。
  2. 想定どおりなら適用する。
- 想定外の差分や衝突が出たら、その場で止めてユーザーに報告する。

### フェーズ 1：今の Mac を移行する

1. **バックアップ**：scratchpad ではなく、再起動しても消えない場所（例：`~/backup/dotfiles-migration-<日時>/`）に保存する。
   - tar（シンボリックリンクはリンクのまま保存）：`~/.config`、`~/.zshrc`、`~/.zshenv`、`~/.zsh`、`~/.vimrc`、`~/.claude`（巨大なキャッシュ類は作業者の判断で除外してよいが、除外したものは記録する）、`~/.agents`
   - 一覧：`brew leaves`、`brew list --cask`、`mise ls`、`mise doctor` の出力
   - リンクの一覧：`$HOME` 配下でリポジトリを指しているシンボリックリンクの一覧（比較の基準にする）
   - clone の中にだけある、gitignore された中身の実体コピー：`.config/git/config_work`、`.agents/`、`.claude/settings.local.json`（リンクをたどって中身を保存する）
2. brew 版の mise をアンインストールし、mise.run 版をインストールする。
3. `~/.config/mise` を退避し（中身はリンク 1 本だけのはず）、`--config-dir` でリンクできる状態にする。
4. dry-run → 確認 → 適用。
5. 検証（下記）。

### フェーズ 2：何もない状態からの 1 発

**実行するのはユーザー本人で、Claude Code の外の普通のターミナルで行う（ユーザーの決定）。** Claude Code のセッション自体が clone の中で動いており、`~/.claude/settings.json`、Bash の安全チェック用フック（`deny-check.sh`）、ステータスラインが clone へのリンクであるため、セッションの中で削除すると足場を失う。また、禁止ルールが `rm -rf` などを拒否する。

Claude の担当は次の 2 つ。
- 削除と実行の手順書（コピーして実行できるコマンド、各ステップの確認方法、失敗時に戻す手順）を事前に作成する。
- 実行後、新しいセッションで検証する。

手順書に含める内容：

1. その時点の状態を、もう一度 tar でバックアップする。`.agents/` と `.claude/settings.local.json` は実体をコピーする。
2. **戻す手順を先に書いて確認してから**、次のものを削除または退避する。
   - mise.run 版の mise（`~/.local/bin/mise`）、`~/.local/share/mise`、mise のキャッシュ（`~/Library/Caches/mise`）と状態ディレクトリ
   - `~/.config/mise`、dotfiles のリンク一式
   - sheldon 本体と、そのデータ
   - 生成された skills（`.agents/`、`.claude/skills/dd-*` など）
   - リポジトリの clone（削除せずに別の場所へ移動する）
3. 残すもの：Homebrew 本体とそのパッケージ、`~/.zshrc.local`、`~/.zshenv.local`、`~/.config/git/config_work`（フェーズ 1 で実ファイルにしたもの）、`~/.ssh`、アプリとそのデータ、他のリポジトリ
4. 「新しいマシンの手順」の 2〜4 を実行する。
5. バックアップから `.agents/` の中身（find-skills、yomiyasu、`.skill-lock.json`）と `.claude/settings.local.json` を新しい clone に戻す。これは skills の再設計（TODO）が終わるまでの暫定的な手作業である。
6. 検証（下記）。失敗したら tar から戻す。

### 検証

- フェーズ 1 の前に記録したリンクの一覧と、適用後の一覧が一致する。差分がある場合は、すべて説明できる。
- `mise dot status` がすべて `applied` になる。
- `mise doctor` で問題が出ない。`which -p mise` が `~/.local/bin/mise` を指す。
- 新しいシェル（`exec zsh`）がエラーなく起動し、sheldon のプラグイン、補完、プロンプトが動く。
- `mise ls` で、すべてのツールがインストール済みになっている。
- skills（自作の 6 個、dd-* の 5 個、postgres、playwright-cli）が `~/.claude/skills` から見える。
- `mise bootstrap` をもう一度実行すると、変更なしで終わる。

## 作業者に任せること

- `[dotfiles]` の具体的なエントリと書き方（`source` の指定方法、`exclude` など）
- `min_version` の値
- `[tasks.bootstrap]` の書き方（`run` の配列にするか、スクリプトにするか、`dir` を指定するか）
- バックアップの細かい対象と除外

## 要検証（作業者が実装中に確かめる）

1. `symlink-each` が、`.claude/skills/dd-*` のようにリンク元自体がシンボリックリンクのものをどう扱うか。今と同じく「リポジトリ内のリンクを指すリンク」になり、`~/.agents` 経由で解決できるか。
2. `--from` に指定した `--from-dir` にすでにリポジトリがある場合（フェーズ 1）、clone し直さずにそのまま使うか。使わない場合、フェーズ 1 は `~/.config/mise` を手でリンクしてから `mise bootstrap` を実行する方法に切り替える。
3. `install.sh` が作ったリンクと同じ場所を指す既存のリンクを、`[dotfiles]` が衝突扱いせず、そのまま受け入れるか。
4. `.claude/settings.json` を、Claude Code の実行中に symlink し直しても問題ないか。
5. リンク元がまだ存在しない `[dotfiles]` エントリ（何もない状態での `~/.agents` など）が、bootstrap の実行全体を止めるのか、警告だけで進むのか。止める場合は、該当するエントリを `[dotfiles]` から外し、task の中で作るなどの代わりの方法を作業者が考える。

### 検証結果（2026-11-28、隔離した仮の HOME、mise 2026.11.14）

1. **OK**：`symlink-each` は、リンク元自体がシンボリックリンクのもの（`dd-pup`）について、「リポジトリ内のリンクを指すリンク」を作る。`~/.agents` 経由で解決され、`SKILL.md` を読める。ディレクトリは実ディレクトリとして作り、その中のファイルを 1 つずつリンクする（`install.sh` と同じ）。
2. **OK（条件付き）**：`--from-dir` に既存の clone があれば、clone し直さずにそのまま使い、`~/.config/mise` をリンクする。ただし、clone の origin の URL が `--from` の URL と完全に一致しない場合はエラーになる。今の Mac の origin は `ssh://git@github.com/takaheraw/dotfiles.git` なので、フェーズ 1 では `--from` にこの URL をそのまま指定する。
3. **OK**：`install.sh` が作ったリンクと同じ場所を指す既存のリンクは、`up to date` として扱われ、衝突にならない。
4. 未確認（フェーズ 1 の dry-run で確認する。検証 3 から、リンク先が同じなら変更は起きないと見込んでいる）。
5. **NG**：リンク元が存在しないエントリがあると、`mise dot apply` も `mise bootstrap` も `sources do not exist` のエラーで止まり、ほかのエントリも適用されない。clone した直後には `.agents/`（gitignore 対象）が存在しないので、このままでは何もない Mac での 1 回目が失敗する。**対応（Claude の判断）**：`.gitignore` を `.agents/` から `.agents/*` と `!.agents/.gitkeep` に変え、`.agents/.gitkeep` をコミットする。こうすると、clone した時点で `.agents/` が必ず存在する。`.claude/skills` の中の `dd-*` などは、`symlink-each` の走査対象に含まれないだけなので問題ない。

## TODO（今回の対象外、別の作業）

- skills の配布方法の調査と再設計（`npx skills`、`gh skill`、`$HOME` に直接入れる方式など）。管理外の skills（yomiyasu、find-skills、japanese-tech-writing、cognitive-rhythm-writing、skill-creator、synced）の扱いも含む。
- 「対象外」に挙げた改善候補
- アプリと macOS の設定の宣言化

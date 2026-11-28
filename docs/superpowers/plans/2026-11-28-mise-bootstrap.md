# install.sh を mise bootstrap に置き換える実装計画

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Homebrew の手動インストールのあと、`curl mise.run | sh` と `mise bootstrap --from ...` の 2 コマンドで、今の `install.sh` と同じ環境を作れるようにする。

**Architecture:** リポジトリの `.config/mise/config.toml` をグローバル設定として扱い、`[dotfiles]`、`[tools]`、`[tasks.bootstrap]` で `install.sh` の処理を宣言的に置き換える。初回は `--from --from-dir --config-dir` で clone と `~/.config/mise` のリンクを行う。今の Mac への適用（フェーズ 1）は Claude が行う。何もない状態からの再構築（フェーズ 2）は、Claude が作った手順書に沿ってユーザーが実行する。

**Tech Stack:** mise 2026.11.14（mise.run 版）、zsh、sheldon、Homebrew、git

**Spec:** `docs/superpowers/specs/2026-11-28-mise-bootstrap-design.md`

## Global Constraints

- このリポジトリにはテストの仕組みがない。各タスクの「テスト」は、実行するコマンドと期待される出力で示す。
- 今の Mac で `--force`、`--force-dotfiles`、`mise bootstrap packages prune` を使わない。
- 本物の `$HOME` に変更を加える前に、必ず dry-run（`mise bootstrap --dry-run`、`mise dot status`、`mise dot diff`）を実行する。想定外の差分が出たら止めて、ユーザーに報告する。
- master に直接コミットしない。ブランチは `feat/mise-bootstrap`、push と PR はユーザーの承認を得てから行う。
- コミットメッセージは `<type>(<scope>): <日本語の説明>` の形式にする（既存の履歴に合わせる）。
- 秘密情報（`~/.zshrc.local`、`~/.zshenv.local`、`~/.config/git/config_work` の中身）をコミットしない。
- バックアップは `~/backup/dotfiles-migration-<YYYYmmdd-HHMM>/` に置く。以下では `$BK` と書く。
- リポジトリのパスは `~/ghq/github.com/takaheraw/dotfiles`。以下では `$REPO` と書く。
- skills を入れるコマンド（`npx skills add ...`、`playwright-cli install --skills`）は、`install.sh` にある中身を変えずに移す。

## Review Focus

1. **セットアップ途中で新しいターミナルを開く**：mise や sheldon がまだない状態でも、`.zshrc` がエラーで止まらず、シェルが使える（Task 4 で sheldon の存在確認を追加する）。
2. **brew 版の mise が残っている**：`brew shellenv` の影響で、brew 版の mise が `~/.local/bin/mise` より優先されてしまう。移行後は `which -p mise` が `~/.local/bin/mise` を指す（Task 5 で確認）。
3. **新しいマシンに `config_work` がない**：`includeIf` の読み込み先がなくても git はエラーを出さず、仕事用リポジトリで個人のユーザー名でコミットされてしまう。README に手順を書き、Task 5 で仕事用リポジトリの `user.email` を確認する。
4. **Claude Code の実行中に `~/.claude` のリンクを張り直す**：リンク先が同じなら変更は起きず、セッションは影響を受けない（Task 2 の検証 3 と、Task 5 の dry-run で確認する）。
5. **2 回目以降の `mise bootstrap`**：変更なしで終わり、task も同じ結果になる（Task 5 と Task 8 で、2 回実行して確認する）。

---

### Task 0: 準備（未コミットの変更、ブランチ、設計書）

**Files:**
- Delete: `mise.toml`（リポジトリ直下。dry-run を試したときの残り）
- Create: `docs/superpowers/specs/2026-11-28-mise-bootstrap-design.md`（作成済み）、この計画書

**Interfaces:**
- Produces: ブランチ `feat/mise-bootstrap`、きれいな作業ツリー

- [ ] **Step 1: 未コミットの変更（`.claude/settings.json`、`.config/git/ignore`、`.zshrc`、`skills-lock.json`）と `eMudhra.md` をどうするか、ユーザーに確認する**

  選択肢は 3 つ：別ブランチでコミットする、stash する、`$BK` に退避する。ユーザーが決めるまで先に進まない。

- [ ] **Step 2: 決まった方法で片付け、リポジトリ直下の `mise.toml` を削除する**

  確認：`git status --short` が、設計書と計画書（未追跡）だけを表示する。

- [ ] **Step 3: ブランチを作り、設計書と計画書をコミットする**

  ```bash
  git switch -c feat/mise-bootstrap
  git add docs/superpowers/
  git commit -m "docs(mise): install.sh を mise bootstrap に置き換える設計と計画を追加"
  ```

### Task 1: フェーズ 1 のバックアップ

**Files:**
- Create: `$BK/home.tar`、`$BK/deref/`、`$BK/lists/`

**Interfaces:**
- Produces: `$BK/lists/links-before.txt`（Task 5 の比較の基準）。形式は、`<リンクのパス> -> <リンク先>` を 1 行ずつ並べ、ソートしたもの。

- [ ] **Step 1: `$BK` を作り、tar で保存する（シンボリックリンクはリンクのまま）**

  対象：`~/.config ~/.zshrc ~/.zshenv ~/.zsh ~/.vimrc ~/.claude ~/.agents`。`~/.claude` の中の巨大なキャッシュ（`projects/` の transcript など）を除外する場合は、除外したものを `$BK/README.txt` に記録する。
  確認：`tar tf $BK/home.tar | grep -c .` が 0 より大きく、`.zshrc`、`.config/mise/config.toml`、`.claude/settings.json` が含まれている。

- [ ] **Step 2: clone の中にだけある実体を、リンクをたどってコピーする**

  `cp -RL` で `$REPO/.config/git/config_work`、`$REPO/.agents`、`$REPO/.claude/settings.local.json` を `$BK/deref/` にコピーする。
  確認：`$BK/deref/.agents/skills/yomiyasu/SKILL.md` が実ファイルとして存在する。

- [ ] **Step 3: 状態の一覧を保存する**

  `brew leaves`、`brew list --cask`、`mise ls`、`mise doctor` の出力を `$BK/lists/` に保存する。`links-before.txt` には、`~/.zshrc ~/.zshenv ~/.vimrc ~/.zsh ~/.config ~/.claude ~/.agents` の配下にあって、リンク先が `$REPO` を含むシンボリックリンクを記録する。
  確認：`wc -l $BK/lists/links-before.txt` が 30 行以上になる（ファイル単位でリンクしているため）。

### Task 2: 隔離した HOME で、要検証の項目を確かめる

本物の `$HOME` には一切触らない。`HOME`、`MISE_CONFIG_DIR`、`MISE_DATA_DIR`、`MISE_STATE_DIR`、`MISE_CACHE_DIR` を scratchpad 配下の仮の場所に向け、`$REPO` のコピー（`git clone $REPO`。生成された skills も再現するため、`.agents` と `.claude/skills/dd-*` などはコピーで追加する）を使う。

**Files:**
- Modify: `docs/superpowers/specs/2026-11-28-mise-bootstrap-design.md`（「要検証」に結果を書く）

**Interfaces:**
- Produces: 要検証 1〜5 の結論。Task 3 の `[dotfiles]` の書き方は、この結論に従う。

- [ ] **Step 1: 検証 1。`symlink-each` で、リンク元自体がシンボリックリンクのもの（`.claude/skills/dd-*`）を扱う**

  仮の HOME で `mise dot apply` を実行し、`readlink ~/.claude/skills/dd-pup` の結果を記録する。期待するのは、`install.sh` と同じく「`$REPO/.claude/skills/dd-pup` を指すリンク」になり、`cat ~/.claude/skills/dd-pup/SKILL.md` が読めること。違う動きなら、代わりの方法を設計書に書き、ユーザーに報告する。

- [ ] **Step 2: 検証 3。既存のリンクと同じ場所を指すエントリを、そのまま受け入れるか**

  仮の HOME に、`install.sh` と同じ形のリンクを先に作っておいてから `mise dot status` を実行する。期待するのは、`applied` と表示され、`conflict` にならないこと。

- [ ] **Step 3: 検証 5。リンク元が存在しないエントリ（`.agents` がない状態）で実行が止まるか**

  `.agents` を消したコピーで `mise dot apply` を実行し、終了コードとメッセージを記録する。止まる場合は、`~/.agents` のエントリを `[dotfiles]` から外し、task の中で作る方法に変える。

- [ ] **Step 4: 検証 2。`--from-dir` にすでに clone がある場合の `--from` の動き**

  `mise bootstrap --help` と、仮の HOME で `--dry-run` 付きの実行を確かめる。clone し直さずにそのまま使うかを記録する。使わない場合は、フェーズ 1 で `~/.config/mise` を手でリンクしてから `mise bootstrap` を実行する方法に切り替える。

- [ ] **Step 5: 結果を設計書の「要検証」に書き、コミットする**

  ```bash
  git commit -am "docs(mise): bootstrap の要検証項目の結果を追記"
  ```

### Task 3: `.config/mise/config.toml` に bootstrap の宣言を追加する

**Files:**
- Modify: `.config/mise/config.toml`

**Interfaces:**
- Consumes: Task 2 の結論
- Produces: `[dotfiles]`、`[tasks.bootstrap]`、`[tools] sheldon`

- [ ] **Step 1: 期待するリンクの一覧を作る**

  `$BK/lists/links-before.txt` から、`install.sh` が作るリンクの一覧（`.DS_Store` を除く）を `$BK/lists/links-expected.txt` として作る。

- [ ] **Step 2: 宣言を追加する**

  - 先頭に `min_version`（2026.11.14 以下で、Task 2 で動きを確認した版）
  - `[settings] dotfiles.root = "~/ghq/github.com/takaheraw/dotfiles"`
  - `[tools] sheldon = "latest"`
  - `[dotfiles]`：
    - `symlink`：`~/.zshrc`、`~/.zshenv`、`~/.vimrc`、`~/.claude/settings.json`、`~/.agents`
    - `symlink-each`：`~/.zsh`、`~/.config/ghostty`、`~/.config/git`（`config_work` を exclude）、`~/.config/hunk`、`~/.config/sheldon`、`~/.claude/assets`、`~/.claude/rules`、`~/.claude/scripts`、`~/.claude/skills`
    - すべての `symlink-each` で `.DS_Store` を exclude する
  - `[tasks.bootstrap]`：作業ディレクトリは `$REPO`。`install.sh` の 3 つの skills コマンドを中身を変えずに書き（`playwright-cli` は存在するときだけ実行）、最後に `mise dot apply` を確認なしのオプション付きで実行する。

- [ ] **Step 3: 隔離した HOME で、期待どおりのリンクになるか確認する**

  Task 2 と同じ仮の HOME で、`mise bootstrap --skip tools` を実行する。task の中の `npx` は時間がかかるので、ここでは `--skip task` も付けてよい。その後、仮の HOME の「リンクの一覧」を作って `links-expected.txt` と比べる（パスの先頭の HOME 部分は置き換えて比べる）。
  期待：差分は 0 行。差分がある場合は、1 行ずつ理由を説明できる。

- [ ] **Step 4: 2 回目の実行で変更が起きないことを確認する**

  同じ仮の HOME で、もう一度 `mise dot status --missing` を実行する。
  期待：終了コード 0。

- [ ] **Step 5: コミットする**

  ```bash
  git add .config/mise/config.toml
  git commit -m "feat(mise): bootstrap 用に dotfiles、sheldon、bootstrap タスクを宣言"
  ```

### Task 4: `.zshrc` の修正と `config_work` の移動

**Files:**
- Modify: `.zshrc`（sheldon の節）
- Modify: `.config/git/ignore`（`config_work` の行は、ファイルがリポジトリからなくなるので削除してよい。残すかどうかは作業者が判断する）

**Interfaces:**
- Produces: `~/.config/git/config_work`（実ファイル）

- [ ] **Step 1: 確認：今の `.zshrc` は、sheldon がないと curl でインストールしようとする**

  `zsh -n .zshrc` で構文を確認し、該当部分を読む。

- [ ] **Step 2: curl でのインストールを削除し、`sheldon` があるときだけ `eval "$(sheldon source)"` を実行するようにする。`mise activate` の行も、`mise` があるときだけ実行するようにする**

- [ ] **Step 3: 確認：PATH に mise も sheldon もないシェルでも、`.zshrc` がエラーで止まらない**

  `env -i HOME=<仮のHOME> PATH=/usr/bin:/bin zsh -c 'source .zshrc; echo OK'` を実行する。
  期待：最後に `OK` が出て、`command not found` が出ない。

- [ ] **Step 4: `config_work` をリポジトリの外に移す**

  `~/.config/git/config_work` のリンクを、`$BK/deref/config_work` から作った実ファイルに置き換え、`$REPO/.config/git/config_work` を削除する。
  確認：`test ! -L ~/.config/git/config_work && test -f ~/.config/git/config_work` が成功する。仕事用リポジトリ（`~/ghq/github.com-work/` の配下）で `git config user.email` を実行すると、仕事用のアドレスになる。

- [ ] **Step 5: コミットする**

  ```bash
  git add .zshrc .config/git/ignore
  git commit -m "refactor(zsh): sheldon の自動インストールをやめ、mise と sheldon がなくても起動できるようにする"
  ```

### Task 5: フェーズ 1（今の Mac に適用する）

**Interfaces:**
- Consumes: Task 1 の `links-before.txt`、Task 3 と Task 4 のコミット

- [ ] **Step 1: mise.run 版の mise をインストールし、そのあと brew 版をアンインストールする**

  `curl -fsSL https://mise.run | sh` → `~/.local/bin/mise --version` を確認 → `brew uninstall mise`。この Claude Code セッションのシェル関数 `mise` は brew 版のパスを指しているので、以降はセッションの中で `~/.local/bin/mise` をフルパスで使う。
  確認：新しいシェルで `which -p mise` が `~/.local/bin/mise` を指す。

- [ ] **Step 2: `~/.config/mise` を `$BK` に退避し、`--config-dir` 方式（または Task 2 の検証 2 で決めた方法）で、`$REPO/.config/mise` へのリンクにする**

- [ ] **Step 3: dry-run をユーザーに見せる**

  `~/.local/bin/mise bootstrap --dry-run` と `mise dot status` の出力を、そのままユーザーに見せる。想定外の差分がないことを、ユーザーと一緒に確認する。

- [ ] **Step 4: 適用する**

  `~/.local/bin/mise bootstrap`。

- [ ] **Step 5: 検証する**

  - リンクの一覧を作り直して `links-before.txt` と比べる。期待：差分は 0 行（または、`config_work` と `.DS_Store` だけ）。
  - `mise dot status --missing` の終了コードが 0。
  - `mise doctor` に問題が出ない。
  - 新しいシェルがエラーなく起動し、プロンプト、補完、zsh-autosuggestions が動く（ユーザーに確認してもらう）。
  - `ls ~/.claude/skills` に、自作の 6 個、dd-* の 5 個、postgres、playwright-cli が見える。
  - `mise bootstrap` をもう一度実行し、dotfiles に変更が起きない。

- [ ] **Step 6: ユーザーの承認を得てから push し、PR 1 を作成する（`/commit-push-pr`）**

  PR の本文には、バックアップの場所、検証の結果、フェーズ 2 の予定を書く。マージはユーザーが行う。

### Task 6: フェーズ 2 の手順書を作る（PR 1 のマージ後）

**Files:**
- Create: `~/backup/dotfiles-migration-phase2-runbook.md`（リポジトリの外。リポジトリを移動しても読めるようにするため）

- [ ] **Step 1: 手順書を書く**

  コピーして実行できるコマンドで、次の内容を順に書く。
  1. Claude Code を終了する。
  2. その時点のバックアップを取る（tar と、`.agents`、`settings.local.json` の実体のコピー）。
  3. 戻す手順を書く（tar の展開と、リポジトリを元の場所に戻すこと）。**削除の前に読んで確認するよう明記する。**
  4. 削除と退避を行う。
     - 削除：`~/.local/bin/mise`、`~/.local/share/mise`、`~/.local/state/mise`、`~/Library/Caches/mise`、sheldon 本体とそのデータ、dotfiles のリンク一式
     - 退避：`~/.config/mise`、リポジトリ（削除せずに `~/backup` に移動する）
  5. 残っていないかを確認する（`which mise`、`ls ~/.config/mise` などが何も返さない）。
  6. 新しいマシンの手順を実行する（`curl mise.run` → `~/.local/bin/mise bootstrap --from ...` → `exec zsh`）。
  7. `.agents/` の中身と `settings.local.json` を戻す。
  8. Claude Code を起動し、検証を依頼する。

- [ ] **Step 2: ユーザーと一緒に手順書を読み合わせる**

  確認：消すものと残すものの一覧に、ユーザーが同意する。

### Task 7: フェーズ 2 の実行（ユーザー）と検証（Claude）

- [ ] **Step 1: ユーザーが手順書の 1〜8 を実行する**

- [ ] **Step 2: Claude が新しいセッションで、Task 5 の Step 5 と同じ検証を行う**

  比較の基準は `$BK/lists/links-before.txt`。加えて、`~/.config/mise` が `$REPO/.config/mise` へのリンクになっていることを確認する。

- [ ] **Step 3: 失敗した場合は、手順書の「戻す手順」で元に戻し、原因を設計書に記録する**

### Task 8: PR 2（install.sh の削除とドキュメントの更新）

**Files:**
- Delete: `install.sh`
- Modify: `CLAUDE.md`（Key Commands、Symlink Strategy、Tool Management Split、When Modifying の各節）、`README.md`
- Modify: `.gitignore`（`install.sh` についてのコメントがあれば直す）

- [ ] **Step 1: 確認：`install.sh` を参照している箇所を洗い出す**

  `rg -n 'install\.sh' --hidden -g '!.git'` を実行し、すべての該当箇所を記録する。

- [ ] **Step 2: `install.sh` を削除し、ドキュメントを新しい手順に書き換える**

  README に、新しいマシンの手順（Homebrew → `curl mise.run` → `mise bootstrap --from ...` → `exec zsh`）と、`~/.config/git/config_work` を手で作る手順を書く。CLAUDE.md の「Adding a new dotfile / .config app」は、「`.config/mise/config.toml` の `[dotfiles]` にエントリを追加し、`mise dot apply` を実行する」に変える。

- [ ] **Step 3: 確認**

  `rg -n 'install\.sh' --hidden -g '!.git' -g '!docs/superpowers'` の結果が 0 行。

- [ ] **Step 4: コミットし、ユーザーの承認を得てから PR 2 を作成する**

  ```bash
  git commit -am "chore: install.sh を削除し、mise bootstrap による手順にドキュメントを更新"
  ```

- [ ] **Step 5: メモリ `mise-bootstrap-migration` を、完了状態と残っている TODO（skills の再設計、改善候補）に更新する**

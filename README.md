# dotfiles

macOS 開発環境の設定ファイル。ツール、シンボリックリンク、Homebrew のパッケージを、すべて `.config/mise/config.toml` に宣言し、`mise bootstrap` で揃える。

## セットアップ

新しい Mac では、Homebrew を手動でインストールしてから、次を実行する。

```bash
curl -fsSL https://mise.run | sh
~/.local/bin/mise bootstrap --from https://github.com/takaheraw/dotfiles.git \
  --from-dir ~/ghq/github.com/takaheraw/dotfiles --config-dir .config/mise
exec zsh
```

終わったら、「[セットアップ後の作業](#セットアップ後の作業)」を行う。

すでに SSH で clone してある場合は、`--from` を使わずにリンクを張って実行する。

```bash
ln -s ~/ghq/github.com/takaheraw/dotfiles/.config/mise ~/.config/mise
~/.local/bin/mise bootstrap
```

## ディレクトリ構成

```
dotfiles/
├── .zshenv                       # 環境変数・PATH・エイリアス（全シェル）
├── .zshrc                        # brew → mise → sheldon（対話シェル）
├── .vimrc
├── .agents/                      # npx skills が生成する skills の置き場（中身は gitignore）
├── .config/
│   ├── mise/config.toml          # ★ ツール・パッケージ・リンク・bootstrap タスクの宣言
│   ├── ghostty/config            # ターミナル
│   ├── git/{config,ignore}       # git 設定（XDG）、グローバル gitignore
│   ├── hunk/config.toml          # diff の pager
│   └── sheldon/plugins.toml      # zsh プラグイン
├── .zsh/
│   ├── sync/zsh_setting.zsh      # ヒストリ・色（即時読込）
│   └── defer/{completion,git}.zsh # 補完・git エイリアス（遅延読込）
└── .claude/
    ├── settings.json             # Claude Code 設定（権限・フック・プラグイン）
    ├── rules/  scripts/  skills/  assets/
```

`.config/mise/config.toml` の中は、次の 4 つに分かれている。

| テーブル | 中身 |
|---------|------|
| `[tools]` | mise で入れるツール（言語、CLI） |
| `[bootstrap.packages]` | Homebrew の formula（`brew:`）と cask（`brew-cask:`） |
| `[dotfiles]` | リポジトリ → `$HOME` のシンボリックリンク |
| `[tasks.bootstrap]` | 毎回の最後に実行する処理（agent skills のインストール） |

## よく使うコマンド

`mise bootstrap` 系のコマンドは `~` で実行する。プロジェクトの中だと、そのプロジェクトの `mise.toml` が混ざる。

### 状態を見る

| やりたいこと | コマンド |
|-------------|---------|
| 宣言と実際の差をすべて見る | `mise bootstrap status` |
| 差があるかだけを知る（差がなければ何も出ず、終了コード 0） | `mise bootstrap status --missing` |
| 新しい版があるツールを見る | `mise outdated` |
| 実行したら何が起きるかを見る | `mise bootstrap --dry-run` |

`status` が示すのは「宣言とインストール済みのものの差」だけで、新しい版があるかどうかは `outdated` で見る。

### 反映する

| やりたいこと | コマンド |
|-------------|---------|
| 全部を反映する（パッケージ → リンク → ツール → skills） | `mise bootstrap` |
| リンクだけを反映する | `mise dot apply` |
| パッケージだけを反映する | `mise bootstrap packages apply`（`--manager brew-cask` で cask だけ） |
| シェルの設定を読み直す | `exec zsh` |

`git pull` だけで反映されるのは、既存のファイルの中身の変更まで。ファイルやツールが増えたときは `mise bootstrap` を実行する。

### 追加する

| やりたいこと | 手順 |
|-------------|------|
| CLI ツール | `mise use -g <tool>@latest`（`[tools]` に追記してインストール） |
| Homebrew の formula / アプリ | `[bootstrap.packages]` に `"brew:<名前>"` / `"brew-cask:<名前>"` を書き、`mise bootstrap` |
| 設定ファイル | リポジトリに置き、同じコミットで `[dotfiles]` にエントリを足して `mise dot apply`（リンク元が存在しないエントリがあると bootstrap 全体が止まる） |

### 更新する

| やりたいこと | コマンド |
|-------------|---------|
| **すべてまとめて最新にする** | `mise run update`（mise のツール、Homebrew、agent skills。最後に差分が出たら、`git diff` で中身を見てからコミットする） |
| mise のツールを最新にする | `mise upgrade`（`latest` は「インストール済みの最新」なので、これを実行しないと上がらない） |
| Homebrew のパッケージを最新にする | `brew upgrade` |
| mise のツールと Homebrew をまとめて最新にする | `mise bootstrap --upgrade` |
| agent skills（dd-*）を最新にする | dotfiles で `skills update -p` |
| skills CLI の版を上げる（普段は不要） | `mise upgrade --bump npm:skills` → `mise bootstrap` でエラーが出ないことと `skills-lock.json` の差分を確認 → コミット |

アプリ（cask）は自分で更新するので、mise は触らない。skills CLI 自体の版（`[tools]` の `npm:skills`）は固定していて、`mise run update` では上がらない。エラーが出たときや新しい機能を使いたいときだけ、上の手順で上げる。新しい版があるかは `mise outdated --bump` で見られる。task の一覧は `mise tasks` で見られる。

### 掃除する

| やりたいこと | コマンド |
|-------------|---------|
| 宣言にない formula を確認する | `mise bootstrap packages prune --manager brew --dry-run` |
| 宣言にない formula を消す | `mise bootstrap packages prune --manager brew` |
| 使っていない古い版のツールを消す | `mise prune` |

formula の prune は、Homebrew で入れたものも含めて消す。必ず `--dry-run` で確認してから実行する。`brew install` で何かを足したあとにこの dry-run を実行すると、宣言し忘れたものが一覧に出る。

## セットアップ後の作業

1. **push 先を SSH にする**。clone は HTTPS で行われ、SSH 鍵がまだない新しい Mac でも始められるようにしてある。

   ```bash
   git -C ~/ghq/github.com/takaheraw/dotfiles remote set-url origin ssh://git@github.com/takaheraw/dotfiles.git
   ```

2. **マシン固有のファイルを作る**。リポジトリには含まれない。

   | ファイル | 用途 |
   |---------|------|
   | `~/.zshrc.local` | シークレット（トークンなど）。対話シェルでだけ読まれる |
   | `~/.zshenv.local` | マシン固有の環境変数・PATH。すべてのシェルで読まれる |
   | `~/.config/git/config_work` | 仕事用の git ユーザー情報。`~/ghq/github.com-work/` 配下で `includeIf` により読まれる。ないと、仕事用のリポジトリでも個人の名前でコミットされる |

なお、bootstrap の実行中には確認のプロンプトが出る。Docker のインストールでは sudo のパスワードも聞かれる（`/usr/local/bin` にリンクを張るため）。

## ツールとパッケージ

### mise（`[tools]`）

| カテゴリ | ツール |
|---------|--------|
| 言語 | node（lts）, python（3.14）, ruby, go, java（lts）, deno |
| パッケージマネージャ | pnpm, uv |
| CLI | gh, ghq, fzf, jq, eza, ripgrep, bat, fd, delta, sheldon, circleci |
| インフラ | terraform |
| TUI | lazygit, yazi |
| npm 経由 | hunk, playwright-cli, copilot, gemini-cli, codex |
| GitHub Releases 経由 | pup（Datadog）, sentry, mo |

sentry と mo は Homebrew の tap に bottle がなく、mise ではソースからのビルドに失敗するので、GitHub Releases のバイナリを使う。

### Homebrew（`[bootstrap.packages]`）

| 種類 | 宣言しているもの |
|------|----------------|
| formula | awscli, curl, ffmpeg, git, git-lfs, openssl@3, tree, yt-dlp, zsh |
| cask（CLI） | 1password-cli, session-manager-plugin |
| cask（アプリ） | claude, codex-app, docker-desktop, ghostty, google-chrome, visual-studio-code |

- openssl@3 は、mise（aqua）で入れた sheldon が動的リンクしている。消すと sheldon が起動しない。Homebrew のライブラリを消す前には、mise のツールが使っていないかを `otool -L` で確かめる。
- アプリの cask は `[bootstrap.brew] adopt = true` で宣言している。すでに手で入れたアプリがあると、置き換えずに管理下に取り込む（置き換えると macOS の権限の許可が外れることがあるため）。

## シェル

### 読み込み順序

```
.zshenv        → 環境変数・PATH・エイリアス（全シェル） → ~/.zshenv.local
.zshrc         → brew → mise → sheldon（対話シェル）    → ~/.zshrc.local
  └─ sheldon
       ├─ zsh-defer                （遅延読込の基盤）
       ├─ zsh-autosuggestions      （入力補完候補）
       ├─ fast-syntax-highlighting （構文ハイライト）
       ├─ pure                     （プロンプト）
       ├─ .zsh/sync/*              （即時: ヒストリ・色）
       └─ .zsh/defer/*             （遅延: 補完・git エイリアス）
```

### エイリアス

| エイリアス | コマンド | 説明 |
|-----------|---------|------|
| `ll` | `eza -la --icons --git` | ファイル一覧（アイコン・git ステータス付き） |
| `g` | `cd $(ghq list -p \| fzf)` | リポジトリ移動 |
| `gs` | `git status` | git ステータス |
| `gd` | `git diff` | git 差分 |
| `gds` | `git diff --staged` | ステージ済みの差分 |
| `gl` | `git log --oneline --graph --decorate -20` | git ログ |
| `gla` | `git log --oneline --graph --decorate --all` | 全ブランチのログ |
| `gp` | `git pull` | pull |
| `gf` | `git fetch --prune` | fetch（消えたリモートブランチも掃除） |

### シークレット

ハードコードせず `~/.zshrc.local` に置く。

```bash
# ~/.zshrc.local
export GITHUB_PERSONAL_ACCESS_TOKEN="your_token"
```

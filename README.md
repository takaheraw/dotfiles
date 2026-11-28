# dotfiles

macOS 開発環境の設定ファイル。mise + sheldon + XDG 準拠のディレクトリ構成。

## セットアップ

新しい Mac では、Homebrew を手動でインストールしてから、次を実行する。

```bash
curl -fsSL https://mise.run | sh
~/.local/bin/mise bootstrap --from https://github.com/takaheraw/dotfiles.git \
  --from-dir ~/ghq/github.com/takaheraw/dotfiles --config-dir .config/mise
exec zsh
```

`mise bootstrap` は `.config/mise/config.toml` の宣言に従って、次を順に行う。

1. リポジトリを `~/ghq/github.com/takaheraw/dotfiles` に clone し、`~/.config/mise` をリポジトリの `.config/mise` にリンクする
2. `[dotfiles]` のシンボリックリンクを作る（dotfiles → `$HOME`）
3. `[tools]` のツールをインストールする（sheldon も含む）
4. `[tasks.bootstrap]` を実行する（agent skills のインストールと、生成された skills のリンク）

clone は HTTPS で行われるので、SSH で push する場合は origin を変える。

```bash
git -C ~/ghq/github.com/takaheraw/dotfiles remote set-url origin ssh://git@github.com/takaheraw/dotfiles.git
```

マシン固有のファイルはリポジトリに含まれないので、必要に応じて手で作る。

| ファイル | 用途 |
|---------|------|
| `~/.zshrc.local` | シークレット（トークンなど） |
| `~/.zshenv.local` | マシン固有の環境変数・PATH |
| `~/.config/git/config_work` | 仕事用の git ユーザー情報（`~/ghq/github.com-work/` 配下で `includeIf` により読み込まれる） |

```bash
echo 'export GITHUB_PERSONAL_ACCESS_TOKEN="your_token"' >> ~/.zshrc.local
```

## ディレクトリ構成

```
dotfiles/
├── .gitignore
├── .zshenv                       # 環境変数・PATH・エイリアス
├── .zshrc                        # mise + sheldon（最小限）
├── .vimrc                        # Vim 設定
├── .config/
│   ├── ghostty/config            # ターミナル設定
│   ├── git/
│   │   ├── config                # gitconfig（XDG 準拠）
│   │   └── ignore                # グローバル gitignore
│   ├── hunk/config.toml          # diff pager 設定（テーマ・レイアウト）
│   ├── mise/config.toml          # ツール・dotfiles・bootstrap タスクの定義
│   └── sheldon/plugins.toml      # zsh プラグイン定義
├── .zsh/
│   ├── sync/
│   │   └── zsh_setting.zsh       # ヒストリ・色・プロンプト（即時読込）
│   └── defer/
│       ├── completion.zsh        # 補完設定（遅延読込）
│       └── git.zsh              # git エイリアス（遅延読込）
└── .claude/
    ├── rules/                    # Claude Code ルール
    ├── scripts/                  # フック用スクリプト（deny-check 等）
    ├── skills/                   # Claude Code スキル
    ├── assets/                   # 通知音
    └── settings.json             # Claude Code 設定（権限・フック・プラグイン）
```

## ツール管理（mise）

### mise で管理しているツール

| カテゴリ | ツール |
|---------|--------|
| 言語 | node, python, ruby, go, deno |
| パッケージマネージャ | pnpm, uv |
| CLI | gh, ghq, fzf, jq, eza, ripgrep, bat, fd, delta, hunk |
| インフラ | terraform |
| TUI | lazygit, yazi |

### よく使うコマンド

```bash
# ツール一覧を表示
mise ls

# 全ツールを最新にインストール
mise install --yes

# ツールを追加（config.toml に追記 + インストール）
mise use -g <tool>@latest

# 特定バージョンをインストール
mise use -g node@20

# ツールのアップグレード
mise upgrade <tool>

# 利用可能なバージョンを確認
mise ls-remote <tool>
```

### Homebrew で管理しているツール

mise の `[tools]` で扱わないものは、Homebrew のパッケージとして `.config/mise/config.toml` の `[bootstrap.packages]` に宣言する（`brew:` が formula、`brew-cask:` が cask）。`mise bootstrap` が、足りないものをインストールする。

| 種類 | 宣言しているもの |
|------|----------------|
| formula | awscli, curl, ffmpeg, git, git-lfs, openssl@3（sheldon が使う）, tree, yt-dlp, zsh |
| cask（CLI） | 1password-cli, session-manager-plugin |
| cask（アプリ） | claude, codex-app, docker-desktop, ghostty, google-chrome, visual-studio-code |

アプリの cask は `[bootstrap.brew] adopt = true` で宣言している。すでに手で入れたアプリがあると、mise は置き換えずに管理下に取り込む（置き換えると macOS の権限の許可が外れることがあるため）。宣言しているアプリはどれも自分で更新するので、mise はインストール後に触らない。新しい Mac では、`mise bootstrap` がまとめてインストールする（Docker は `/usr/local/bin` にリンクを張るため、sudo のパスワードを聞かれる）。

```bash
# 宣言と実際の状態を比べる
mise bootstrap packages status

# 更新する（mise bootstrap 自体はアップグレードしない）
brew upgrade
```

`mise bootstrap packages prune` は、宣言にない formula を Homebrew で入れたものも含めて削除する。使うときは、先に `--dry-run` で確認する。

## シェル設定

### 読み込み順序

```
.zshenv        → 環境変数・PATH・エイリアス（全セッション）
.zshrc         → brew → mise → sheldon（対話シェルのみ）
  └─ sheldon
       ├─ zsh-defer          （遅延読込の基盤）
       ├─ zsh-autosuggestions（入力補完候補）
       ├─ fast-syntax-highlighting（構文ハイライト）
       ├─ pure               （プロンプトテーマ）
       ├─ .zsh/sync/*        （即時: ヒストリ・色設定）
       └─ .zsh/defer/*       （遅延: 補完・git エイリアス）
.zshrc.local   → シークレット・マシン固有設定（gitignore 対象）
```

### エイリアス

| エイリアス | コマンド | 説明 |
|-----------|---------|------|
| `ll` | `eza -la --icons --git` | ファイル一覧（アイコン・git ステータス付き） |
| `g` | `cd $(ghq list -p \| fzf)` | リポジトリ移動 |
| `gs` | `git status` | git ステータス |
| `gd` | `git diff` | git 差分 |
| `gl` | `git log --oneline --graph -20` | git ログ |

## シークレット管理

ハードコードせず `.zshrc.local` に配置（gitignore 対象）:

```bash
# ~/.zshrc.local
export GITHUB_PERSONAL_ACCESS_TOKEN="your_token"
```

## 設定変更後の反映

```bash
# シェル設定を反映
exec zsh

# シンボリックリンクだけを確認・反映（ファイルを追加したら [dotfiles] にもエントリを足す）
mise dot status
mise dot apply

# 全体を反映し直す（リンク → ツール → skills）。プロジェクトの設定が混ざらないよう ~ で実行する
cd ~ && mise bootstrap
```

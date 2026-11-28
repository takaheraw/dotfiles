# mise まわりの改善タスク

install.sh を mise bootstrap に置き換えたあと（#19、#20）の改善の記録と、残りのタスク。

## 完了

| タスク | PR |
|---|---|
| Homebrew のパッケージを `[bootstrap.packages]` に宣言し、不要なものと重複を整理 | #21 |
| sentry、mo を tap から mise の github バックエンドへ。openssl@3 は sheldon が使うので残す | #21 |
| java を lts、python を 3.14、ruby と terraform を latest に。circleci を追加 | #21 |
| 開発系アプリ（Claude、Codex、Docker、Ghostty、Chrome、VS Code）を brew-cask で宣言し、`adopt` で取り込む | #22 |
| README の構成の見直し、PATH の重複の除去 | #22 |
| `self_update.auto`（mise 本体の自動更新） | 今回 |
| eza を vfox から Homebrew の bottle へ（aqua は macOS ではソースビルドになるため不可） | 今回 |
| `disable_backends = ["asdf", "vfox"]` | 今回 |
| hunk、codex、copilot を npm から aqua へ | 今回 |
| `idiomatic_version_file_enable_tools = ["node", "ruby"]` と、Claude Code の SessionStart フック（`mise hook-env`） | 今回 |
| `tool_update.global_auto = true`（グローバルのツールの自動更新） | 今回 |

## 見送り

| タスク | 理由 |
|---|---|
| `mise.lock` | 自動更新と組み合わせると、lock ファイルが頻繁に変わってコミットが増える |
| `lazy` | 新しい Mac でもツール全部のインストールが数十秒で終わり、利点が小さい |

## 残り（別の作業）

| タスク | メモ |
|---|---|
| skills の配布方法の見直し | 管理外の skills（find-skills、yomiyasu など）が新しい Mac で再現されない。`skills-lock.json` が上流の更新のたびに書き換わる。bootstrap の task の出力がうるさい。`npx skills -g`、`gh skill` などを比較する |
| `~/.claude/settings.json` の管理方法 | Claude Code の書き込みがリンク経由でリポジトリに届き、作業ツリーが汚れる（会社のパスが入りかけた）。`[dotfiles]` の `merge = true` で共有キーだけを管理する案。配列は丸ごと置き換わる点に注意。skills の見直しとあわせて検討する |
| App Store のアプリと macOS の設定 | `mas:`、`[bootstrap.settings.macos]`。今の Mac の棚卸しから始める |
